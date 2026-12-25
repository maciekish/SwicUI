# SwicUI

Shared windows, drawers and searchable settings for **World of Warcraft: Forever**.
Install it once. Each addon controls its own data, saves and commands. SwicUI
doesn't open a window of its own.

## Shared themes

In a compatible addon's **Theme** page, turn on **Use global theme** to
follow the last theme picked in any SwicUI addon on this account. Each
addon follows independently and starts with sync off. Turning it back off
restores its own choice. **Match my class** follows the character you
play, including the clean or artistic style. Preflight's instrument panel
stays private to Preflight.

## Shared language

Choose a language or **Automatic** in any compatible addon to change all
of them immediately on this character. Other characters keep their own
choices. Before the first shared choice, the first explicit language found
as addons load takes precedence over automatic defaults.

At login, call `local pick = SwicUI.bindLanguage(id, db.language, apply)`.
The host's `apply(code, initial)` updates its locale and private fallback.
On the initial call, skip redrawing windows that are still being built.
Call `pick(code)` for an explicit language, or `pick(nil)` for Automatic.

## Drawer hover

Hover briefly over a supported header to peek. Move into the drawer to
read it, click the arrow to keep it open, or move away to collapse it.
Hosts opt in with `hoverExpand=true` and persist the per-addon switch in
`db.enabled.expandOnHover` (on unless false). The hover calls `open(1,true)`.
Check `window:IsPeeking()` for temporary openings. Call `window:ClaimDrawer()`
when a real alert takes over; it returns true only for an open peek.

## List navigation

Tabs and sidebar pages slide by default. For nested lists, pass the
current numeric navigation stack size as `depth` to `Render`. Pass
`scroll` in UI units to restore a saved position when going back.
Ordinary list refreshes do not start a slide. Hosts that add artwork
after rendering can use `window:paintSnapshot(row)` to style outgoing
copies. No clicks are dispatched to these copies.

## Installation

Use **Install from URL** in WowUp with https://github.com/maciekish/SwicUI,
or extract the **Forever ZIP** from [Releases](https://github.com/maciekish/SwicUI/releases/latest)
into `_forever_/Interface/AddOns`. The path must be `SwicUI/SwicUI.toc`, not a
GitHub source folder. Restart the game after a first install and enable SwicUI
alongside the addon that uses it.

## Shared group inspection (Forever)

Opt in after login with `SwicUI.inspect.subscribe(function(guid, record) ... end)`.
One scheduler serves all consumers. It respects manual inspection, combat,
range and a one-minute cooldown per GUID. `inspect.members()` returns the
current group by realm-qualified name; `inspect.get(guid)` returns a read-only
snapshot or nil. A successful callback supplies the request time (`checked`),
snapshot time (`at`), class, level, assigned role if known, primary talent
tree and full gear links by slot. Treat ambiguous talents as unknown.
`inspect.request(token, guid, due)` prioritizes a fresh read at or after the
given epoch time; `inspect.cancel(token)` releases that reservation. Keep
host decisions outside the scanner. Account-wide `SwicUIInspectDB` stores
the last successful data for up to seven days. A cached record is never
evidence of a fresh inspection.

## Silent addon messages (Forever)

Call `SwicUI.share.subscribe(scope, topic, function(data, channel, sender) ... end)`
after login. It returns whether registration succeeded. An empty scope uses the
shared SwicUI channel. For host-specific messages choose a stable alphanumeric
scope of up to 8 characters. Topics are 1–24 alphanumeric characters.

Use `SwicUI.share.send(scope, topic, channel, data)` with a nonempty string,
no control characters and at most 230 bytes including the topic and colon.
Supported routes are GUILD, PARTY and INSTANCE_CHAT for dungeon parties.
Choose the current route; never retry on a different audience. A true
result means the client accepted the message, not that a peer received it.
On failure the second result may contain the client error code. The library
allows one send per scope and channel per second. Hosts own queues, settings,
validation and persistence. Treat all incoming reports as untrusted.

## Separate settings windows

SwicUI groups each window with its controls using WoW's top-level frame
behavior. Main panels and drawers use HIGH, and sidebar Settings windows use
DIALOG. Custom main windows should use the same stratum as their main panel
and call `SetToplevel(true)` at construction. Keep child controls parented
to their window so they inherit that stratum.

Pass `standalone=true` to replace the checklist tab strip with a gear button.
For the companion window call `SwicUI.new` with its own ID, saved position,
`enabled.drawer=false` and a `sidebar(key)` callback. Call
`frame:Navigation(items, selectedKey)` with ordered `{key, name, divider}` entries
and render the selected group, or all groups when the search query is nonempty.
The settings frame stays the same size across pages. Use `scaleChanged(n)` and
`host:Resize()` to share the scale, and call `SetTheme` on both frames.
Return `preview=theme` in the row description for a live header sample.

For checklist refreshes pass `shrinking=true` to `Render` when checks change
in either direction. Keep stable, unique row and group keys. Retained rows
move into place as removed rows fade and new rows appear. Pass a `completed`
map keyed by row ID to distinguish completions from inapplicable checks. Do not set this
flag for a new page, search results or an initial inventory load.

## Build an addon with SwicUI

Declare the dependency in your addon's TOC. Do not embed a copy.

```ini
## Interface: 16001
## Title: MyLog
## Dependencies: SwicUI
## SavedVariablesPerCharacter: MyLogDB
MyLog.lua
```

Initialize the panel after saved variables load. This example makes a small
window with a second, searchable Settings tab. Type `/mylog` to open it.

```lua
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
    MyLogDB = MyLogDB or {enabled={drawer=false}, collapsed={}}
    local db, window, tab = MyLogDB, nil, 1
    local function draw()
        window:Restore()
        local start = window:Layout(tab,false,"Field notes")
        start = window:LayoutSearch(start,tab==2)
        local rows = {}
        if tab==2 then
            rows[1] = {key="hints",label="Show hints",on=db.enabled.hints~=false}
        end
        local groups = tab==2 and {{key="display",name="Display",rows=rows}} or {}
        window:Render(groups,{start=start,folds=db.collapsed,
            empty=db.enabled.hints==false and "No entries" or "Add a field note to begin"})
    end
    local function open(index)
        tab = index or 1
        window:ResetSearch()
        window:ResetScroll()
        draw()
        window:Show()
    end
    window = SwicUI.new({
        id="MyLog",tabs={"Notes","Settings"},open=open,select=open,redraw=draw,
        click=function(row) db.enabled[row.key]=not row.on; draw() end,
    },db)
    SLASH_MYLOG1 = "/mylog"
    SlashCmdList.MYLOG = function() open(1) end
end)
```

- **Window.** Give every host a unique `id` and its own saved table. The table stores
  scale, positions and `enabled.drawer`. Tab 2 is Settings by default. Pass a
  `translate(key)` function for localized captions, and optional `brand`,
  `background` (384:88; the drawer crops its middle), an optional `drawerBackground` override, or `logo(parent,x,y,size)`.
- **Drawer.** Call `window:SetDrawer(enabled)` to switch layouts. Call
  `window:SetProgress({total=10,missing=2}, window:IsShown())` after changes,
  including while collapsed. A compact first tab hides chrome; pass
  `compact=true` to both Layout (second argument) and Render. Use
  `shrinking=true` when rows disappear. The user can drag either layout, snap
  within five physical pixels of an edge or twelve of a center axis, and change
  scale from 65% to 125%. A low bar can grow upward.
  Pass `journalClick(button)` to add a book next to Settings on the drawer.
  Optionally draw your own artwork with `journalIcon(button)`.
  Opt in with `sideDrawers=true` to convert left and right docks into portrait
  rails. The panel slides inward. Top and bottom win at corners. Drag away
  from the edge to return to a horizontal bar. Escape closes floating windows but leaves drawers open.
- **Drawer page changes.** Capture the current height (zero when hidden),
  call `window:Restore()`, lay out the new page with Layout and Render,
  then call `window:Reveal(oldHeight)`. This eases the height and fades in
  the incoming controls together. On a data refresh, pass the transition
  returned by `Restore()` back to `Reveal` after rendering if it was non-nil.
  On a new selection, ignore the previous transition.
- **Lists.** Supply stable group keys and names. Nest groups under `children`
  or provide `rows`. Use `flat=true` for a list without headings. Settings
  search filters a temporary view and keeps collapsed preferences intact.
  `describe(row)` can provide detail, value, color, amount or removable state.
  Optional callbacks include `edit(row,groupKey)`, `remove(row)`, `cancel()`
  and `hidden()`. Validation and persistence belong to the host.
- **Row art.** Return `texture` (a game texture path or FileDataID) and
  `complete=true` from `describe(row)` to overlay a green tick. Use `badgeTexture` instead
  for a small texture at the lower right of the picture. Set
  `textHeightIcon=true` on a two-line row to align the picture with the
  title and detail text, independent of the badge. Omit the
  texture for the normal symbol. Pass `wholeRows=true` to Render to avoid
  a half-visible badge at the initial scroll position. No item art is bundled in SwicUI.
- **Context actions.** Return an optional `iconTip` to enable `iconClick(row,button)`
  on a right-click on the leading icon. Left-click keeps the ordinary row action.
  Use `tickColor` to override the completion tick and pass that color instead of
  `true` in the corresponding `completed[key]` for a fading row. With a
  `progressClick(button)` callback, pass `progressTip` in the progress state to
  make the drawer count or window subtitle clickable. Omit the tip to disable it.
  Set `hideProgress=true` in the same state for a count without a progress bar.
  With a zero total, `showEmpty=true` displays 0 / 0 on every edge and
  `showEmpty=false` leaves it blank. Omit it for legacy behavior.
  For a temporary indicator, `window.bar:SetMeter(fraction)` adjusts just the
  drawer fill, not the count or its click action. Zero hides it, one fills it.
  Like normal progress, it stays hidden on a horizontal FMS panel.
  The next `SetProgress` restores the host's normal progress state.
  Use `window.ui.contextMenu(button,generate)` for a themed native menu of
  titles, buttons and submenus. The generator receives the owner and root
  description, as in `MenuUtil.CreateContextMenu`.
- **Row controls.** On read-only values, `describe(row)` can return an
  `infoTip` for a circled i, a `waypointTip` for a navigation arrow and an
  `actionTip` with an `actionIcon` of `"sell"`, `"stash"`, `"buy"`, `"repair"`
  or `"confirm"`. From left to right: arrow, action, info, value. The action
  calls `action(row)`, the arrow calls `waypoint(row)` and neither clicks the
  row. The host handles confirmation and decides when to show the mint tick.
  Use `actionDisabled=true` or `waypointDisabled=true` to dim that control
  and keep its tooltip, even without the callback. Omit a tip to hide its
  control. Unknown action icons hide only the action. Disabled (`on=false`),
  editable and removable rows hide all three controls.
  Instead of a glyph, set `actionTexture` to an in-game icon FileDataID.
  With `actionTip` and the usual `action(row)` callback, the optional
  `bindAction(button,row)` receives each visible textured button after layout,
  opening or scrolling. This includes disabled buttons, never animation copies.
  Buttons are reused: recheck `button:GetParent().data`, visibility and
  `button.disabled` before using a stored reference.
- **Inline numbers.** Give each row a stable `key`, a numeric `goal`, an
  optional `max` and a display `amount`. Provide `commitAmount(row,number)`
  to save and refresh, plus `invalidAmount(max)` for the localized error.
  The value changes in place. Return or the check saves, Escape cancels.
  A refresh follows the same row, group and target rather than the row index.
- **Extras.** `SwicUI.editor(window,submit,cancel)` returns a link and quantity
  form. `window.ui.minimap(db,open)` uses the host's `icon` and `minimapTip`
  with a collector or a standalone drag button. `window:Animate(factory,title,duration)`
  animates a host card with Start and Fly methods. The optional duration is in seconds.
  Fly receives the same 0 to 2.08 timeline at the chosen speed. Restore cancels the motion.
- **Distribution.** Each addon ships its own folder. Set SwicUI as a required
  dependency on the distribution platform as well as in the TOC. The TOC
  controls load order; it cannot download missing files.

## Themes

The 16 presets in [Themes.lua](SwicUI/Themes.lua) include Default, Citadel,
Emberforge, Parchment, all nine Forever classes and both factions, plus Winter Veil. Parchment
is the light option. Use `SwicUI.variants[preset.id]` to get its artistic
counterpart. A Settings row with `theme=preset` and `variant=counterpart`
shows both cards with independent artwork, type and frames. The click handler
receives a third argument, true for the artistic card. Each host can offer its own picker:

```lua
for _, preset in ipairs(SwicUI.themes) do
    -- Use preset.name for display, preset.id as the value.
    if preset.id == "citadel" then window:SetTheme(preset.id) end
end
```

Call `SetTheme` from the selection handler, not the redraw callback. It saves
`db.theme` and restyles existing controls in place. Provide `opts.redraw` to
repaint host content when visible, and draw on open as usual. Use
`window.theme.colors` for dynamic values and pass size roles such as
`"name"` or `"detail"` to `window.ui.label`. Theme IDs are case sensitive;
an unknown saved ID renders Default and an invalid selection returns false.
To follow the character, select the second return value of `UnitClass("player")`.

Artistic borders use textures. The legacy vectorArt option is ignored.
For older hosts, `window:SetVectorArtwork()` returns `false` and
`window:VectorStatus()` returns zero and the visible border piece count.
Fonts and symbol glyphs still scale with the UI.

When designing a new preset, define its palette, title face, ornaments and
artwork in Themes.lua. The shared metrics grid sets margins, padding and
dimensions in design units so switching does not move a panel. The client
rasterizes type and symbols at the effective screen scale. Default uses
the host's art; other themes use separate window, drawer and portrait crops of one landscape atlas.
To rebuild the atlases from their vector source, follow the two commands
in [build_landscapes.cjs](tools/build_landscapes.cjs).

## Development

Run `lua5.1 tests/check.lua` (with `luac5.1` on PATH) and
`python3 -B scripts/test_release.py`. See [AGENTS.md](AGENTS.md) for release gates.
The [Inter](https://github.com/rsms/inter) text font is distributed under
[OFL 1.1](SwicUI/Media/Inter-OFL.txt). The original outline symbols are generated
with `python3 tools/build_icons.py` using FontTools, not drawn every frame.
The optional [Spectral](https://github.com/productiontype/Spectral) display
face is distributed under [OFL 1.1](SwicUI/Media/Spectral-OFL.txt).
