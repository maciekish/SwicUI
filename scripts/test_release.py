"""Exercise release selection and real Git packaging without publishing anything."""
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from zipfile import ZIP_DEFLATED, ZipFile

from release import git, package, previous_tag, whats_changed


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        # Git hooks and exported GIT_DIR/GIT_WORK_TREE must not target the caller.
        environment = patch.dict(os.environ, PATH=os.environ["PATH"], GIT_CONFIG_NOSYSTEM="1",
                                 GIT_CONFIG_GLOBAL=os.devnull, clear=True)
        environment.start()
        self.addCleanup(environment.stop)
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(directory.name)
        git("init", "-q", "-b", "main")
        git("config", "user.name", "Fixture")
        git("config", "user.email", "fixture@example.invalid")
        Path("Demo").mkdir()
        self.toc = Path("Demo/Demo.toc")
        self.toc.write_text("## Interface: 16001\n## Version: 1.0.0\nMain.lua\n")
        Path("Demo/Main.lua").write_text("-- committed")
        Path("README.md").write_text("Do not ship me")
        self.commit("feat: move the drawer")

    def commit(self, title, *notes):
        git("add", "Demo", "README.md")
        body = "\n".join("Release-note: " + n for n in notes)
        git("commit", "-q", "--allow-empty", "-m", title, "-m", body)

    def test_curated_outcomes_take_precedence(self):
        self.commit("fix: adjust drawer size", "Find settings faster", "Find settings faster.")
        self.commit("chore: update tests")
        self.assertEqual(whats_changed(None), "## What's changed\n\n- Find settings faster\n")

    def test_fallback_filters_and_limits(self):
        for i in range(5):
            self.commit(f"fix(search): find option {i}")
        self.commit("feat: update CI")
        self.commit("docs: change notes")
        lines = whats_changed(None).splitlines()[2:]
        self.assertEqual(lines, [f"- Find option {i}" for i in (4, 3, 2, 1)])

    def test_invalid_or_missing_copy(self):
        for note in ("", "Fix abcdef12", "A" * 60, "Visit https://example.org", "Ping @everyone"):
            self.commit("Update", note)
            with self.assertRaisesRegex(ValueError, "Invalid Release-note"):
                whats_changed("HEAD~1")
        self.commit("fix: update Lua tests")
        with self.assertRaisesRegex(ValueError, "No player-facing"):
            whats_changed("HEAD~1")

    def test_published_and_channel_boundaries(self):
        for tag in ("v0.8.0-beta.1", "v0.8.0", "v0.9.0-beta.1", "v0.9.0-beta.2"):
            self.commit("feat: change the layout")
            git("tag", tag)
        published = {"v0.8.0-beta.1", "v0.8.0", "v0.9.0-beta.1"}
        self.assertEqual(previous_tag("v1.0.0", published), "v0.8.0")
        self.assertEqual(previous_tag("v1.0.0-beta.1", published), "v0.9.0-beta.1")
        self.assertEqual(previous_tag("v1.0.0-beta.1", published - {"v0.9.0-beta.1"}), "v0.8.0")

    def test_zip_matches_wowup_metadata_and_committed_sources(self):
        for version in ("1.0.0", "1.0.1-beta.8"):
            self.toc.write_text(f"## Interface: 16001\n## Version: {version}\nMain.lua\n")
            self.commit("Package", "Choose a drawer or window")
            Path("Demo/Main.lua").write_text("-- uncommitted")
            out = Path(version)
            package("Demo", "v" + version, out)
            package("Demo", "v" + version, Path("again") / out)
            data, = json.loads((out / "release.json").read_text())["releases"]
            self.assertIs(data["nolib"], False)
            self.assertEqual(data["metadata"], [{"flavor": "forever", "interface": 16001}])
            self.assertEqual(data["filename"], f"Demo-{version}-forever.zip")
            path = out / data["filename"]
            self.assertEqual(path.read_bytes(), (Path("again") / path).read_bytes())
            with ZipFile(path) as archive:
                self.assertTrue(all(f.compress_type == ZIP_DEFLATED for f in archive.infolist()))
                self.assertIsNone(archive.testzip())
                self.assertEqual(archive.namelist(), ["Demo/Demo.toc", "Demo/Main.lua"])
                self.assertEqual(archive.read("Demo/Main.lua"), b"-- committed")
            Path("Demo/Main.lua").write_text("-- committed")

    def test_restrict_border_and_audio_assets(self):
        for name, valid, invalid in (("SwicUI", "Ornaments/DRUID_edge.tga", "Ornaments/DRUID_edge.svg"),
                                      ("SwicPreflight", "Classic.ogg", "Other.ogg")):
            folder = Path(name) / "Media"
            (folder / "Ornaments").mkdir(parents=True)
            (folder.parent / (name+".toc")).write_text("## Interface: 16001\n## Version: 1.0.0\n")
            (folder / valid).write_bytes(b"media")
            if name == "SwicPreflight":
                for cue in ("Soft", "Harp", "Crystal", "Forge"):
                    (folder / (cue + ".ogg")).write_bytes(b"sound")
            git("add", name)
            self.commit("Allow", "Try illustrated borders")
            out = Path("ok-"+name)
            package(name,"v1.0.0",out)
            self.assertTrue(list(out.glob("*.zip")))
            (folder / invalid).write_bytes(b"wrong")
            git("add", name)
            self.commit("Reject", "Try illustrated borders")
            with self.assertRaisesRegex(ValueError,"Unexpected addon file"):
                package(name,"v1.0.0",Path("bad-"+name))

    def test_missing_reminder_audio(self):
        folder = Path("SwicPreflight")
        folder.mkdir()
        (folder / "SwicPreflight.toc").write_text("## Interface: 16001\n## Version: 1.0.0\nSettings.lua\n")
        (folder / "Settings.lua").write_text('local sounds = {classic="Classic", harp="Harp"}\n')
        (folder / "Media").mkdir()
        (folder / "Media/Classic.ogg").write_bytes(b"sound")
        git("add", str(folder))
        self.commit("Add sound settings", "Select a sound")
        with self.assertRaisesRegex(ValueError, "Harp.ogg"):
            package("SwicPreflight", "v1.0.0", Path("missing"))

    def test_reject_another_game_flavor(self):
        self.toc.write_text(self.toc.read_text().replace("16001","120001"))
        self.commit("fix: wrong interface")
        with self.assertRaisesRegex(ValueError, "Forever interface"):
            package("Demo", "v1.0.0", Path("bad"))

    def test_refuse_wrong_tags_missing_files_and_links(self):
        for tag in ("v1.0.0/branch", "v01.0.0", "v1.0.1", "v1.0.0-rc.0"):
            with self.assertRaises(ValueError):
                package("Demo", tag, Path("bad"))
        self.toc.write_text(self.toc.read_text() + "Missing.lua\n")
        self.commit("fix: adjust layout")
        with self.assertRaisesRegex(ValueError, "Missing TOC file"):
            package("Demo", "v1.0.0", Path("bad"))
        Path("Demo/Missing.lua").symlink_to("../README.md")
        self.commit("fix: adjust layout")
        with self.assertRaisesRegex(ValueError, "Unexpected addon file"):
            package("Demo", "v1.0.0", Path("bad"))
        self.assertFalse(Path("bad").exists())


if __name__ == "__main__":
    unittest.main()
