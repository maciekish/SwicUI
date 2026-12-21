local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
assert(#UI.themes == 16 and UI.themes[1].id=="default")
local ids = {}
local function luminance(c)
    local function linear(v)
        return v <= .04045 and v/12.92 or ((v+.055)/1.055)^2.4
    end
    return .2126*linear(c[1])+.7152*linear(c[2])+.0722*linear(c[3])
end
for _,theme in ipairs(UI.themes) do
    assert(not ids[theme.id])
    ids[theme.id] = true
    local c = theme.colors
    for _,role in ipairs({"gold","mint","amber","white","dim"}) do
        local a,b = luminance(c[role]),luminance(c.night)
        assert((math.max(a,b)+.05)/(math.min(a,b)+.05) >= 4.5,theme.name.." "..role)
    end
    if theme.background then
        local path = theme.background:gsub("\\","/"):gsub("^Interface/AddOns/","")
        local file = assert(io.open(path..".tga","rb"))
        local head = file:read(18)
        assert(head:byte(3)==2 and head:sub(13,17)==string.char(0,4,0,2,32))
        assert(file:seek("end")>=18+1024*512*4)
        file:close()
    end
end
local function new(id,db)
    local f,tab
    local data = {label="Example",key="test",on=true,swatch=UI.themes[2].colors}
    local function open(t)
        tab = t or 1
        f:Restore()
        f:SetProgress({total=3,missing=1},true)
        local top = f:Layout(tab,false,"Status")
        f:Render({{key="test",name="Examples",rows={data}}},{start=top})
        f:Show()
    end
    f = UI.new({id=id,brand="HELLO",tabs={"Main","Settings"},background="Title",
        drawerBackground="Bar",sideDrawers=true,open=open,select=open,redraw=open},db)
    open()
    return f,data
end
local db = {theme="unknown"}
local f,data = new("ExampleA",db)
local g = new("ExampleB",{theme="citadel"})
assert(f.theme.id=="default" and g.theme.id=="citadel")
local function part(frame,kind,x)
    return wow.find(function(o)
        return o:GetParent()==frame and o.kind==kind and (not x or select(4,o:GetPoint())==x)
    end)
end
local function icon(b) return part(b,"FontString") end
local function sameColor(a,b)
    for i=1,3 do assert(a[i]==b[i]) end
end
local brand = wow.find(function(o) return o:GetParent()==f.bar and o:GetText()=="HELLO" end)
local sky = wow.find(function(o) return o:GetParent()==f.bar and o.texture=="Bar" end)
local r = wow.find(function(o) return o.data==data end)
local c,other = f.theme.colors.gold, g.theme.colors.gold
local original = other[1]
local layer = f.ui.backdrop(f,"takeoff",0,0,384,88)
local extra = f.ui.art(f,"Static",0,0,16,16,{1,1,1})
local count = #wow.frames
assert(not f:SetTheme("unknown") and db.theme=="unknown")
for _,def in ipairs(UI.themes) do
    assert(f:SetTheme(def.id) and db.theme==def.id)
    assert(#wow.frames==count and c==f.theme.colors.gold and c~=other and other[1]==original)
    assert(brand.font==def.fonts.title and brand.fs>0)
    sameColor(brand.textColor,def.colors.gold)
    sameColor(r.name.textColor,def.colors.white)
    sameColor(r.separator.color,def.colors.rule)
    assert(layer.texture==(def.background or "Title") and layer.uv[4]==def.coords.takeoff[4])
    assert(sky.texture==(def.drawerBackground or "Bar") and sky.uv[3]==def.coords.drawer[3])
    assert(extra.texture=="Static" and g.theme.id=="citadel")
    assert(r.chips[1]:IsShown() and not r.value:IsShown())
    sameColor(r.chips[2].color,UI.themes[2].colors.gold)
end
data.swatch=nil
assert(f:SetTheme("default"))
f.options.open(1)
assert(r.value:IsShown() and not r.chips[1]:IsShown() and sky.texture=="Bar")
assert(UI.resolveTheme("bad",{}).background==nil and UI.widgets({}).theme.id=="default")
local toggle,gear = part(f.bar,"Button",343),part(f.bar,"Button",302)
local function step(button,t) button:Fire("OnUpdate",t) end
step(toggle,.3)
assert(icon(toggle):GetText()=="U")
toggle:Click()
step(toggle,.1)
assert(icon(toggle):GetText()=="V" and f:IsClosing())
toggle:Click()
assert(not f:IsClosing() and icon(toggle):GetText()=="V")
step(toggle,.21)
assert(icon(toggle):GetText()=="U" and not toggle:GetScript("OnUpdate"))
gear:Click()
step(gear,.075)
assert(icon(gear):GetText()~="G")
gear:Click()
step(gear,.34)
assert(icon(gear):GetText()=="G" and not gear:GetScript("OnUpdate"))
gear:Click()
step(gear,.05)
gear:Fire("OnHide")
assert(icon(gear):GetText()=="G" and not gear:GetScript("OnUpdate"))
toggle:Click()
step(toggle,.24)
step(f,.25)
assert(icon(toggle):GetText()=="D" and not f:IsShown())
db.drawerAnchor,db.drawerY="BOTTOM",0
f.bar:Place()
assert(f.bar.growsUp and icon(toggle):GetText()=="U")
toggle:Click()
step(toggle,.21)
assert(icon(toggle):GetText()=="D" and f:IsShown())
local pageHeight=f:GetHeight()
f:Reveal(0)
local function checkClip()
    local mask=f.body:GetParent()
    assert(not f.clip and mask~=f and mask.clip,"clipping the outer frame cuts off its border")
    for _,edge in ipairs({"Left","Right","Top","Bottom"}) do
        assert(math.abs(mask["Get"..edge](mask)-f["Get"..edge](f))<.001)
    end
end
assert(f:GetHeight()==1 and f.body:GetAlpha()==0)
checkClip()
step(f,.11)
assert(math.abs(f:GetHeight()-pageHeight/2)<.01 and f.body:GetAlpha()==.5)
assert(f.body:GetHeight()==pageHeight and f.foot:GetBottom()==f.body:GetBottom())
f:SetPageHeight(pageHeight+30)
assert(f:GetHeight()==(pageHeight+30)/2 and f.body:GetHeight()==pageHeight+30)
local pending=f:Restore()
assert(f.body:GetAlpha()==1 and not f.clip and not f.body:GetParent().clip)
f:SetHeight(pageHeight)
f:Reveal(pending)
assert(f.body:GetAlpha()==.5)
step(f,.12)
assert(f:GetHeight()==pageHeight and not f:GetScript("OnUpdate") and f.body:GetAlpha()==1)
f:Reveal(50)
step(f,.04)
local alpha,h=f.body:GetAlpha(),f:GetHeight()
toggle:Click()
f:SetPageHeight(pageHeight)
assert(f:IsClosing() and f.body:GetAlpha()==alpha and f:GetHeight()==h)
step(f,.3)
assert(not f:IsShown() and not f.clip and not f.body:GetParent().clip)
f:SetDrawer(false)
f:Reveal(0)
assert(not f:GetScript("OnUpdate"))
f:SetDrawer(true)
for _,side in ipairs({"LEFT","RIGHT"}) do
    f.bar:Fire("OnDragStart")
    f.bar:ClearAllPoints()
    f.bar:SetPoint(side,UIParent,side,0,0)
    f.bar:Fire("OnDragStop")
    assert(db.drawerDock==side and f.bar.side==side and f.bar:GetWidth()==52 and f.bar:GetHeight()==218)
    assert(icon(toggle):GetText()==(side=="LEFT" and "V" or "!"))
    assert(f:SetTheme("horde"))
    assert(not sky:IsShown() and not brand:IsShown(),"horizontal banner leaked into rail")
    f.options.open(1)
    f:Slide(0,f:GetHeight())
    step(f,.10)
    checkClip()
    assert(f:GetWidth()>1 and f:GetWidth()<384 and f.body:GetWidth()==384)
    step(f,.15);step(toggle,.3)
    assert(f:GetWidth()==384 and f.body:GetAlpha()==1)
    assert(icon(toggle):GetText()==(side=="LEFT" and "!" or "V"))
    if side=="LEFT" then assert(f:GetLeft()==f.bar:GetRight()) else assert(f:GetRight()==f.bar:GetLeft()) end
    local left = f:GetHeight()
    toggle:Click();step(f,.1)
    checkClip()
    assert(f:GetWidth()<384 and f:GetHeight()==left)
    f.bar:Fire("OnDragStart");f.bar:Fire("OnDragStop")
    assert(f:IsClosing(),"moving a rail cancelled its collapse")
    step(f,.12)
    assert(not f:IsShown() and f:GetWidth()==384 and f.bar:IsShown())
    f.bar:Fire("OnDragStart")
    f.bar:ClearAllPoints()
    f.bar:SetPoint("CENTER",UIParent,"CENTER")
    f.bar:Fire("OnDragStop")
    assert(not db.drawerDock and f.bar:GetWidth()==384 and f.bar:GetHeight()==42)
end
print("PASS: 16 theme pairs, contrast, host isolation, pooled artwork, swatches and interruptible glyphs")
