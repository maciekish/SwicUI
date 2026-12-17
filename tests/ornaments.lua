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
    local width = header:byte(13)+256*header:byte(14)
    local height = header:byte(15)+256*header:byte(16)
    assert(header:byte(3)==2 and header:byte(17)==32 and header:byte(18)==8)
    local pixels = file:read("*a")
    assert(#pixels==width*height*4)
    local function opaque(x,y)
        assert(pixels:byte(((height-1-y)*width+x+1)*4)==255,id.." open joint at "..x..","..y)
    end
    if id:match("_edge$") then
        for x=0,width-1 do opaque(x,height-2) end
    elseif id:match("_vertical$") then
        for y=0,height-1 do opaque(width-2,y) end
    else
        -- The inner L-shaped return must not expose the underlay in a
        -- bright theme, even at the hand-off to a straight edge.
        for i=width/2-3,width-1 do
            for j=width/2-3,width/2-1 do opaque(i,j); opaque(j,i) end
        end
    end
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
        local rails = {}
        for _,part in ipairs(children(frame)) do
            if part:IsShown() and (part:GetTexture() or ""):find("_edge") then
                rails[part:GetPoint()] = part
            end
        end
        if kind~="button" then
            assert(rails.BOTTOMLEFT.uv[3]==1 and rails.BOTTOMLEFT.uv[4]==0)
        end
        for _,part in ipairs(children(frame)) do
            if part:IsShown() then
                local texture = part:GetTexture()
                if texture then found[texture] = (found[texture] or 0)+1 end
            end
        end
        assert(found[UI.media.."Ornaments\\"..theme.id]==4)
        if kind=="button" then
            assert(visible(children(frame))==8)
        else
            assert(found[UI.media.."Ornaments\\"..theme.id.."_edge"]>=2)
            assert(found[UI.media.."Ornaments\\"..theme.id.."_vertical"]>=2)
        end
        if kind=="window" then
            checkFile(theme.id); checkFile(theme.id.."_edge"); checkFile(theme.id.."_vertical")
        end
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

-- A folded group can leave less than two caps' height. Its two side
-- rails still have to reach the same inner edge as the bar above/below.
local panel = CreateFrame("Frame",nil,UIParent)
local paint = UI.ornaments(panel,"window")
local style = UI.variants.parchment
for _,join in ipairs({1,2}) do
    panel.joinEdge = join
    panel:SetSize(386,48)
    paint(style)
    local count=0
    for _,part in ipairs(children(panel)) do
        if part:IsShown() and part:GetTexture():find("_vertical") then
            count = count+1
            assert(part:GetWidth()==style.frame.rim,"short rail detached from glass")
            assert(part.uv[3]>0 and part.uv[4]<1,"motif compressed into a short rail")
        end
    end
    assert(count==2)
    panel:SetSize(386,480)
    for _,part in ipairs(children(panel)) do
        if part:IsShown() and part:GetTexture():find("_vertical") then
            assert(part.uv[3]==0 and part.uv[4]==1,"rail still cropped after opening")
        end
    end
end

-- Standalone hosts keep the texture path by default. A host can switch the
-- same pooled regions live, with a bounded per-host fallback on client errors.
local opt = {}
local pane = CreateFrame("Frame",nil,UIParent)
pane:SetSize(400,200)
local draw = UI.ornaments(pane,"window",opt)
draw(style)
local loads=0
for _,part in ipairs(children(pane)) do
    assert(part:GetTexture())
    part.SetSVG=function(self,path)
        loads=loads+1
        self.svg=path
        self.uv=nil -- simulate a client resetting UVs on asset load
        return true
    end
    part.ClearSVG=function(self) self.svg=nil end
end
opt.vectorArt=true
draw(style)
assert(loads==#children(pane) and loads>4,"no vectors loaded")
for _,part in ipairs(children(pane)) do
    assert(part.svg:match("parchment[%w_]*%.svg$"))
    assert(part.uv and #part.uv==4, "loading SVG erased corner or rail orientation")
end
pane:SetSize(401,201)
draw(style)
assert(loads==#children(pane),"resize reparsed SVG")
opt.vectorArt=false
draw(style)
for _,part in ipairs(children(pane)) do
    assert(not part.svg and part:GetTexture():match("parchment[%w_]*$"),"texture restoration")
end
opt.vectorArt=true
local a,b=unpack(children(pane))
a.SetSVG=function() return false end
b.SetSVG=function() error("unsupported") end
draw(UI.variants.DRUID)
assert(not a.hasVector and not b.hasVector and a:GetTexture():find("DRUID") and b:GetTexture():find("DRUID"))
local before=loads
draw(UI.variants.DRUID)
assert(loads==before)
local unsupported = {}
local plain = CreateFrame("Frame",nil,UIParent)
plain:SetSize(400,200)
unsupported.vectorArt=true
UI.ornaments(plain,"window",unsupported)(style)
assert(not children(plain)[1].hasVector and children(plain)[1]:GetTexture())
