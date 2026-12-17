local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
assert(#UI.themes == 15)
for _,def in ipairs(UI.themes) do assert(def.id ~= "fms") end
local opts = {background="Title",drawerBackground="Bar"}
local theme = UI.resolveTheme("fms",opts)
assert(theme.id == "fms" and theme.name == "Boeing FMS")
assert(not theme.background and not theme.drawerBackground)
assert(theme.fonts.body:match("IBMPlexMono%.ttf$") and theme.fonts.title == theme.fonts.body)
assert(theme.fonts.symbol:match("Symbols%.ttf$"))
local sidebar = UI.resolveTheme("fms",{sidebar=true,background="Title"})
assert(sidebar.metrics.width == sidebar.metrics.settingsWidth and not sidebar.background)
local function luminance(c)
    local function linear(v) return v <= .04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
    return .2126*linear(c[1])+.7152*linear(c[2])+.0722*linear(c[3])
end
for _,role in ipairs({"gold","mint","amber","white","dim"}) do
    assert((luminance(theme.colors[role])+.05)/(luminance(theme.colors.night)+.05) >= 4.5,role)
end
local other = UI.resolveTheme("citadel",opts)
local unchanged = other.colors.gold[1]
local ui = UI.widgets(opts,theme)
local frame = CreateFrame("Frame",nil,UIParent)
frame:SetSize(384,400)
local art = ui.backdrop(frame,"window",0,0,384,88)
local drawer = ui.backdrop(frame,"drawer",0,0,384,42)
local crest = ui.backdrop(frame,"crest",0,0,52,70)
local takeoff = ui.backdrop(frame,"takeoff",0,0,384,88)
local wide = CreateFrame("Frame",nil,UIParent)
wide:SetSize(640,74)
local wideArt = ui.backdrop(wide,"drawer",0,0,640,74)
assert(not wideArt:IsShown())
ui.bezel(frame)
local label = ui.label(frame,0,0,180,20,"name",theme.colors.white,"LEFT","Zażółć Привет →")
local symbol = ui.symbol(frame,"X",0,0,20,20,"close",theme.colors.white)
assert(label.font == theme.fonts.body and symbol.font == theme.fonts.symbol)
local function visiblePlates()
    local count = 0
    for _,o in ipairs(wow.frames) do
        if o:GetParent() == frame and o.kind == "Texture" and o.color and o:IsShown() then count=count+1 end
    end
    return count
end
assert(not art:IsShown() and not drawer:IsShown() and not crest:IsShown() and not takeoff:IsShown())
assert(visiblePlates() == 19)
local color = theme.colors.white
UI.resolveTheme("default",opts,theme)
ui.restyle()
assert(theme.colors.white == color and visiblePlates() == 0)
assert(art:IsShown() and art.texture == "Title" and drawer.texture == "Bar" and crest.texture == "Bar")
assert(wideArt:IsShown() and wideArt.texture == "Bar")
assert(label.font == theme.fonts.body and not label.font:match("IBMPlexMono"))
assert(other.colors.gold[1] == unchanged)
UI.resolveTheme("fms",opts,theme)
ui.restyle()
assert(visiblePlates() == 19 and not art:IsShown() and not wideArt:IsShown() and label.font:match("IBMPlexMono"))
print("PASS: isolated FMS palette, font, artwork and bezel transitions")
