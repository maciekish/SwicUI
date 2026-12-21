# SwicUI

This is a standalone World of Warcraft: Forever addon, not a collection of
copies embedded in host addons. Work on main unless explicitly asked otherwise.
Read the applicable local coding rules, this guide and the consuming code first.

## Boundaries

- Keep the public API small. SwicUI is the sole exported library table. Use
  unique frame names based on the host ID and scope state to the host.
- Never put character data, host business rules, secrets or machine paths in
  this repository. No silent changes to host SavedVariables or defaults.
- Preserve the public API for already installed addons. Coordinate breaking
  changes before landing them. Test the last supported host as well as new code.
- Use Lua 5.1 and the Forever API, not Retail-only calls. Keep widgets pooled;
  remove OnUpdate handlers as soon as drags or animations finish.
- Design in UI units. Round once at the final physical scale. Rebuild symbols
  with tools/build_icons.py, keep the source and font together, and retain
  Inter's license. Do not replace a screenshot with a generated mockup.

## List ordering

- Show the newest record first in time-based lists by default. In drawers
  docked left, right or bottom, newest goes at the top. When docked to the
  top, newest goes at the bottom. Keep the latest edge visible on open,
  allow scrolling toward older entries, and test re-docking in both directions.
- Preserve an explicit user sort. Chat transcripts and lists whose meaning
  requires a particular order (such as roll scores) keep that natural order.

## Mandatory verification

1. Require automated behavioral tests for every new feature, change and
   regression, including visual interactions, sorting, navigation and
   compatibility fixes. Do not ship a behavior change without tests for
   the new expectation and its edge cases. Keep regression tests in CI.
   Before a bug fix, reproduce it with a failing test. Add a behavioral test for
   every new function or callback, including a failure or edge case. Assert the
   visible result, saved state or event effect, not merely that it returned.
2. Run `lua5.1 tests/check.lua` from the root with luac5.1 on PATH. The gate
   enumerates compiled functions in the TOC, including anonymous callbacks,
   and fails for uncalled functions. This is not branch coverage. Never exempt
   a missing function or weaken an assertion just to make CI pass.
3. Run `python3 -B scripts/test_release.py` and `git diff --check`.
   For shared changes also run the dependent addon's suite against this tree.
4. For every UI or theme change use the host's strict preview renderer.
   Visually compare every theme before and after in the full window, floating
   drawer and four docked layouts (top, bottom, left and right). Review the
   collapsed bar and the Settings, theme selector and Pack list screens too.
   Check two simultaneous hosts,
   scaled dragging, bottom docking, empty and long lists, keyboard focus,
   collapse/reopen and interrupted motion. Check in Forever when available;
   report mocked and in-game results separately. Get an independent review.

## Release

- Only on an authorized release: update the TOC and UI.version together.
  Commit player-facing changes with 2–4 short `Release-note:` lines across
  the release. Plain English, under 60 characters each. Combine related work;
  omit development chores, implementation terms, commit IDs and future plans.
- Preview committed HEAD with
  `python3 -B scripts/release.py vX.Y.Z --output /tmp/new-release-dir`.
  Check notes, one SwicUI/ folder, media, version and release.json.
- CI checks main and pull requests. A matching vX.Y.Z tag (or -beta.N,
  -alpha.N, -rc.N) triggers packaging and publication after tests. Never
  move a published tag. Verify the release and compare downloaded bytes.
  A GitHub release does not authorize publishing elsewhere.

## Project learnings

Keep lessons short and add a regression test. A zero-row flat group still
needs a positive viewport. A shrinking viewport excludes the tabs and footer.
Apply texture coordinates after asset changes. Check inner corner joins on
short bars. A successful SetSVG call did not guarantee correct rendering in
Forever. Keep textures until a live-client comparison confirms otherwise.
