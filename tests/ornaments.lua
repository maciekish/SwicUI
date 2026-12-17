local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
if not UI.ornaments then assert(loadfile("SwicUI/Ornaments.lua"))("SwicUI",UI) end
local function children(frame)
    local out = {}
    for _,object in ipairs(wow.frames) do
        if object:GetParent()==frame and object.kind=="Texture" then out[#out+1]=object end
    end
    return out
end
local function visible(parts)
    local n=0
    for _,part in ipairs(parts) do if part:IsShown() then n=n+1 end end
    return n
end
local function checkFile(id)
    local file = assert(io.open("SwicUI/Media/Ornaments/"..id..".tga","rb"))
    local header = file:read(18)
    assert(header:byte(3)==2 and header:sub(13,17)==string.char(128,0,128,0,32))
    assert(file:seek("end")==18+128*128*4)
    file:close()
end
for _,kind in ipairs({"window","bar","cell","button"}) do
    local frame = CreateFrame("Frame",nil,UIParent)
    frame:SetSize(208,36)
    local paint = UI.ornaments(frame,kind)
    paint(nil)
    assert(#children(frame)==0)
    paint(UI.themes[1])
    assert(visible(children(frame))==(kind=="cell" and 4 or 0))
    for _,theme in ipairs(UI.themes) do
        paint({id=theme.id,artistic=theme.id,colors=theme.colors})
        local found = {}
        for _,part in ipairs(children(frame)) do
            if part:IsShown() then
                local texture = part:GetTexture()
                found[texture] = (found[texture] or 0)+1
            end
        end
        assert(found[UI.media.."Ornaments\\"..theme.id]==4)
        assert(found[UI.media.."Ornaments\\"..theme.id.."_edge"]>=2)
        assert(found[UI.media.."Ornaments\\"..theme.id.."_vertical"]>=2)
        checkFile(theme.id); checkFile(theme.id.."_edge"); checkFile(theme.id.."_vertical")
    end
    frame:SetSize(8,6)
    for _,part in ipairs(children(frame)) do
        if part:IsShown() then
            assert(part:GetLeft()>=frame:GetLeft()-.001 and part:GetRight()<=frame:GetRight()+.001)
            assert(part:GetBottom()>=frame:GetBottom()-.001 and part:GetTop()<=frame:GetTop()+.001)
        end
    end
    paint(UI.themes[2])
    local count = #children(frame)
    assert(visible(children(frame))==(kind=="cell" and 4 or 0))
    paint(nil)
    assert(visible(children(frame))==0)
    paint({id="fms",artistic="fms",colors=UI.instrumentTheme.colors})
    assert(visible(children(frame))==(kind=="cell" and 4 or 0))
    paint({id="bad",artistic="bad",colors=UI.themes[1].colors})
    assert(visible(children(frame))==(kind=="cell" and 4 or 0))
    paint({id="MAGE",artistic="MAGE",colors=UI.themes[11].colors})
    assert(#children(frame)==count and visible(children(frame))==8)
    frame:SetSize(208,36)
    assert(#children(frame)==count)
end
