local toc = assert(io.open("SwicUI/SwicUI.toc", "r"))
local manifest = toc:read("*a")
toc:close()
assert(manifest:match("## X%-Curse%-Project%-ID: (%d+)") == "1880586", "wrong CurseForge project")

local check = dofile("tests/coverage.lua")
check("SwicUI", {"tests/run.lua","tests/inline.lua","tests/motion.lua","tests/push.lua","tests/hover.lua","tests/actions.lua","tests/themes.lua","tests/theme_sync.lua","tests/language.lua","tests/settings.lua","tests/style.lua","tests/ornaments.lua","tests/menu.lua","tests/inspect.lua","tests/share.lua"})
