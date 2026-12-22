local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
local toc = assert(io.open("SwicUI/SwicUI.toc"))
assert(toc:read("*a"):match("## SavedVariablesPerCharacter: SwicUILanguage%s"))
toc:close()

local seen = {}
local function host(id, previous)
    local function apply(code, initial)
        seen[id] = {code=code, initial=initial}
    end
    local pick = UI.bindLanguage(id,previous,apply)
    assert(seen[id].initial)
    return pick
end

-- An automatic host cannot mask the first existing explicit selection.
SwicUILanguage = "invalid"
SwicUIThemeDB = {id="citadel", enabled={A=true}}
local a = host("A")
assert(not seen.A.code)
local b = host("B","plPL")
assert(seen.A.code=="plPL" and not seen.A.initial and seen.B.code=="plPL")
local c = host("C","deDE")
assert(seen.C.code=="plPL")
a("frFR")
assert(SwicUILanguage=="frFR" and seen.B.code=="frFR" and seen.C.code=="frFR")
b("unsupported")
assert(SwicUILanguage=="frFR" and seen.A.code=="frFR")
assert(SwicUIThemeDB.id=="citadel" and SwicUIThemeDB.enabled.A)
c(nil)
assert(not seen.A.code and not seen.B.code and not seen.C.code)

-- WoW restores the variable for the logging-in character only.
local first = SwicUILanguage
UI = wow.loadAddon("SwicUI","SwicUI")
SwicUILanguage = nil
host("A","esES")
assert(SwicUILanguage=="esES" and seen.A.code=="esES")
UI = wow.loadAddon("SwicUI","SwicUI")
SwicUILanguage = first
a = host("A","ruRU")
assert(not seen.A.code,"Automatic lost to a stale private preference")
local errorSeen
function geterrorhandler() return function(err) errorSeen=err end end
UI.bindLanguage("broken",nil,function(_,initial) if not initial then error("redraw failed") end end)
host("B")
a("ptBR")
assert(errorSeen:find("redraw failed") and seen.B.code=="ptBR" and seen.A.code=="ptBR")
print("PASS per-character languages, host adoption, automatic, reload and callback isolation")
