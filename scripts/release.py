"""Build a Forever release from the addon's committed HEAD, not the checkout."""
import argparse
import json
import re
import subprocess
from io import BytesIO
from pathlib import Path
from tarfile import open as open_tar
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


VERSION = re.compile(r"v(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}(?:-(?:alpha|beta|rc)\.[1-9]\d*)?", re.ASCII)
NOTE = re.compile(r"^Release-note\s*:\s*(.*)$", re.I)
SUBJECT = re.compile(r"^(?:feat|fix)(?:\([-\w]+\))?!?: (.+)$")
INTERNAL = re.compile(
    r"\b(?:[0-9a-f]{7,40}|ci|tests?|workflow|refactor|github|commit|merge|build|wip|todo|lua|api)\b"
    r"|https?:|[<>#@\x60\[\]_*|\\]", re.I
)


def git(*args):
    return subprocess.check_output(["git", *args])


def version_key(tag):
    version, _, suffix = tag[1:].partition("-")
    stage, _, number = suffix.partition(".")
    return tuple(map(int, version.split("."))), ("alpha", "beta", "rc", "").index(stage), int(number or 0)


def previous_tag(tag, published):
    # Beta previews should not hide changes from the next stable release.
    tags = git("tag", "--merged", "HEAD").decode().splitlines()
    current = version_key(tag)
    candidates = (t for t in tags if VERSION.fullmatch(t) and version_key(t) < current
                  and ("-" in tag or "-" not in t) and (published is None or t in published))
    return max(candidates, key=version_key, default=None)


def valid_note(line):
    return 0 < len(line) < 60 and line[0].isalpha() and not INTERNAL.search(line)


def whats_changed(base):
    # Prefer curated outcomes, even when other commits have usable subjects.
    revision = f"{base}..HEAD" if base else "HEAD"
    log = git("log", "--no-merges", "-z", "--format=%s%x00%b", revision).decode()
    fields = log.split("\0")
    curated, automatic = [], []
    for title, body in zip(fields[::2], fields[1::2]):
        for line in body.splitlines():
            match = NOTE.match(line)
            if match:
                note = match[1].strip()
                if not valid_note(note):
                    raise ValueError("Invalid Release-note: use plain player-facing text under 60 characters")
                curated.append(note)
        match = SUBJECT.match(title)
        if match and valid_note(match[1]):
            automatic.append(match[1][0].upper() + match[1][1:])
    seen = {}
    for note in curated or automatic:
        seen.setdefault(note.casefold().rstrip("."), note)
    if not seen:
        raise ValueError("No player-facing changes. Add Release-note: lines to a commit before tagging")
    return "## What's changed\n\n" + "".join(f"- {line}\n" for line in list(seen.values())[:4])


def package(addon, tag, output, published=None):
    if not VERSION.fullmatch(tag):
        raise ValueError("Expected vX.Y.Z or vX.Y.Z-{alpha,beta,rc}.N")
    if not re.fullmatch(r"[a-zA-Z][a-zA-Z0-9_-]*", addon):
        raise ValueError("Invalid addon folder name")
    files = {}
    with open_tar(fileobj=BytesIO(git("archive", "--format=tar", "HEAD", "--", addon))) as archive:
        for member in archive:
            if member.isdir():
                continue
            if not member.isfile() or not re.fullmatch(r"[\w/-]+\.(lua|toc|tga|ttf)|[\w/-]+-OFL\.txt|SwicPreflight/Media/(?:Classic|Soft|Short|Harp|Crystal|Forge)\.ogg|SwicUI/Media/BoeingCDU-GPL\.txt", member.name):
                raise ValueError(f"Unexpected addon file: {member.name}")
            files[member.name] = archive.extractfile(member).read()

    toc = files[f"{addon}/{addon}.toc"].decode("utf-8-sig").splitlines()
    if [s for s in toc if s.startswith("## Version:")] != [f"## Version: {tag[1:]}"]:
        raise ValueError("The pushed tag must match the committed TOC version")
    interfaces = [s for s in toc if s.startswith("## Interface:")]
    if len(interfaces) != 1 or not re.fullmatch(r"## Interface: 16[0-9]{3}", interfaces[0]):
        raise ValueError("Expected one Forever interface (16xxx) in the TOC")
    interface = int(interfaces[0].split()[-1])
    for line in toc:
        if line.strip() and not line.startswith("#") and addon + "/" + line.strip().replace("\\", "/") not in files:
            raise ValueError(f"Missing TOC file: {line}")

    if addon == "SwicPreflight":
        settings = files.get("SwicPreflight/Settings.lua", b"").decode("utf-8-sig")
        catalog = re.search(r"local sounds\s*=\s*\{([^}]+)\}", settings)
        if catalog:
            for cue in re.findall(r'"(\w+)"', catalog[1]):
                if f"SwicPreflight/Media/{cue}.ogg" not in files:
                    raise ValueError(f"Missing reminder sound: {cue}.ogg")

    notes = whats_changed(previous_tag(tag, published))
    filename = f"{addon}-{tag[1:]}-forever.zip"
    metadata = {"name": addon, "version": tag[1:], "filename": filename, "nolib": False,
                "metadata": [{"flavor": "forever", "interface": interface}]}
    output.mkdir(parents=True, exist_ok=False)
    # Fix metadata and compression level so the theme atlases travel as a small ZIP.
    with ZipFile(output / filename, "x") as archive:
        for path, content in sorted(files.items()):
            info = ZipInfo(path)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            archive.writestr(info, content, compress_type=ZIP_DEFLATED, compresslevel=6)
    (output / "release.json").write_text(json.dumps({"releases": [metadata]}) + "\n", encoding="utf-8")
    (output / "notes.md").write_text(notes, encoding="utf-8")
    return notes


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag")
    parser.add_argument("--output", type=Path, required=True, help="New directory for ZIP, release.json and notes.md")
    parser.add_argument("--published-tags", type=Path, help="Only consider tags in this file as release baselines")
    args = parser.parse_args()
    addons = [p.stem for p in Path().glob("*/*.toc") if p.parent.name == p.stem]
    if len(addons) != 1:
        parser.error("Run from an addon repository with exactly one Addon/Addon.toc")
    tags = set(args.published_tags.read_text().splitlines()) if args.published_tags is not None else None
    try:
        print(package(addons[0], args.tag, args.output, tags))
    except ValueError as error:
        parser.error(str(error))
