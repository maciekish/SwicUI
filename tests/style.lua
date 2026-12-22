local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
assert(#UI.themes == 16)
for _,def in ipairs(UI.themes) do assert(def.id ~= "fms") end
local opts = {background="Title",drawerBackground="Bar"}
local theme = UI.resolveTheme("fms",opts)
assert(theme.id == "fms" and theme.name == "Boeing CDU")
assert(not theme.background and not theme.drawerBackground)
assert(theme.fonts.body:match("IBMPlexMono%.ttf$") and theme.fonts.title:match("BoeingCDU%-Large%.ttf$"))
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
local face = UI.housing(frame)
face(theme.housing,52,52)
assert(theme.fonts.small:match("BoeingCDU%-Small%.ttf$"))
ui.bezel(frame,"window")
local label = ui.label(frame,0,0,180,20,"name",theme.colors.white,"LEFT","Zażółć Привет →")
ui.readout(label,"readout","Gear: 91%")
assert(label.font == theme.fonts.readout)
ui.readout(label,"readout","Zażółć Привет →")
local symbol = ui.symbol(frame,"X",0,0,20,20,"close",theme.colors.white)
assert(label.font == theme.fonts.body and symbol.font == theme.fonts.symbol)
local function visiblePlates()
    local count = 0
    for _,o in ipairs(wow.frames) do
        if o:GetParent() == frame and o.kind == "Texture" and o.texture==UI.instrumentTheme.housing.texture and o:IsShown() then count=count+1 end
    end
    return count
end
assert(not art:IsShown() and not drawer:IsShown() and not crest:IsShown() and not takeoff:IsShown())
assert(visiblePlates() == 8)
face(theme.housing,52,52,false,{100,150})
assert(visiblePlates() == 12)
face(theme.housing,52,0,true,nil,true)
assert(visiblePlates() == 6) -- closed bar has a finished exposed edge
face(theme.housing,52,0,true,nil,false)
assert(visiblePlates() == 5) -- open bar joins the drawer instead
ui.readout(label,"readout","<REPAIR")
assert(label.font==theme.fonts.title)
ui.readout(label,"readout","Zażółć Привет →")
assert(label.font==theme.fonts.body)
frame:SetSize(384,130)
face(theme.housing,52,52)
assert(visiblePlates()==8)
frame:SetSize(100,20)
face(theme.housing,52,52)
assert(visiblePlates()==0)
frame:SetSize(384,400)
local color = theme.colors.white
UI.resolveTheme("default",opts,theme)
ui.restyle()
face(theme.housing,52,52)
assert(theme.colors.white == color and visiblePlates() == 0)
assert(art:IsShown() and art.texture == "Title" and drawer.texture == "Bar" and crest.texture == "Bar")
assert(wideArt:IsShown() and wideArt.texture == "Bar")
assert(label.font == theme.fonts.body and not label.font:match("IBMPlexMono"))
assert(other.colors.gold[1] == unchanged)
UI.resolveTheme("fms",opts,theme)
ui.restyle()
face(theme.housing,52,52)
assert(visiblePlates() == 8 and not art:IsShown() and not wideArt:IsShown() and label.font:match("IBMPlexMono"))
local panel,db
db={enabled={drawer=true},drawerX=0,drawerY=0}
local function display()
    panel:Restore()
    panel:SetProgress({missing=1,total=3},true)
    panel:Layout(1,true)
    panel:Render({{name="Town",key="Town",rows={{key="repair",label="Repair",value="80%"}}}},{compact=true,start=0})
    panel:Show()
end
panel=UI.new({id="Instrument",tabs={"List","Options"},standalone=true,sideDrawers=true,
    open=display,select=display,redraw=display},db)
display()
local width, height=panel:GetSize()
-- The dialog draws above the bar. Even a one-unit border across the join
-- will obscure the meter, although the frame coordinates themselves match.
local function drawerJoin(dock)
    db.drawerDock,db.drawerAnchor=dock,dock
    panel:Resize()
    panel:SetProgress({missing=3,total=17},true)
    local bar = panel.bar
    local border = wow.find(function(o) return o:GetParent()==panel and o.layer=="BORDER" end)
    local meter = wow.find(function(o)
        return o.layer=="OVERLAY" and o.kind=="Texture" and o.color and
            (o:GetParent()==bar or o:GetParent():GetParent()==bar)
    end)
    local function same(a,b)
        assert(math.abs(a-b)<.001,"drawer edge mismatch at "..dock)
    end
    if dock=="LEFT" then same(border:GetLeft(),meter:GetRight())
    elseif dock=="RIGHT" then same(border:GetRight(),meter:GetLeft())
    else
        if bar.growsUp then same(border:GetBottom(),meter:GetTop())
        else same(border:GetTop(),meter:GetBottom()) end
        local outline = wow.find(function(o) return o:GetParent()==bar and o.layer=="BACKGROUND" end)
        same(border:GetLeft(),outline:GetLeft())
        same(border:GetRight(),outline:GetRight())
        -- Refer to both snapped edges rather than rounding a second center.
        local edge = bar.growsUp and "BOTTOM" or "TOP"
        local other = bar.growsUp and "TOP" or "BOTTOM"
        for i,side in ipairs({"LEFT","RIGHT"}) do
            local point,relative,to,x,y = panel:GetPoint(i)
            assert(point==edge..side and relative==bar and to==other..side and x==0 and y==0,
                "drawer must follow the snapped "..side.." edge")
        end
    end
end
for scale=65,125,5 do
    db.scalePercent=scale
    for _,dock in ipairs({"TOP","BOTTOM","LEFT","RIGHT","CENTER"}) do drawerJoin(dock) end
end
db.scalePercent=75
panel:Resize()
for _,dock in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
    db.drawerDock,db.drawerAnchor=dock,dock
    assert(panel:SetTheme("fms"))
    local rail=dock=="LEFT" or dock=="RIGHT"
    assert(panel:GetWidth()==width+152 and panel:GetHeight()==height+(rail and 104 or 52))
    assert(panel.body:GetWidth()==width and panel.body:GetHeight()==height)
    assert(panel.bar:GetWidth()==(rail and 52 or width+152))
    assert(panel:SetTheme("DRUID:art"))
    assert(panel:GetWidth()==width+40 and panel.body:GetWidth()==width)
    assert(panel.body:GetHeight()==height and panel:GetHeight()==height+(rail and 40 or 20))
    assert(panel.bar:GetWidth()==(rail and 92 or width+40))
    assert(panel:SetTheme("default"))
    assert(panel:GetWidth()==width and panel:GetHeight()==height)
end
for _,def in ipairs(UI.themes) do
    local variant=UI.variants[def.id]
    assert(variant.id==def.id..":art" and panel:SetTheme(variant.id))
    assert(panel.theme.artistic==def.id and panel.theme.fonts.title==variant.fonts.title)
    assert(panel:SetTheme(def.id) and not panel.theme.artistic)
end
panel:SetDrawer(false)
panel:SetTheme("winter:art")
assert(panel.body:GetTop()==panel:GetTop()-20 and panel.body:GetRight()==panel:GetRight()-20)
panel:SetTheme("default")
assert(panel.body:GetTop()==panel:GetTop() and panel.body:GetRight()==panel:GetRight())
print("PASS: isolated FMS palette, font, artwork and bezel transitions")
-- Instrument counts stay in the same face even when only the bar is visible.
db.drawerDock,db.drawerAnchor="TOP","TOP"
panel:SetDrawer(true)
panel:SetTheme("fms")
local count = assert(wow.find(function(o)
    return o:GetParent()==panel.bar and o.text=="2 / 3"
end))
assert(count.font==theme.fonts.readout)
panel:Hide()
panel:Resize()
assert(count.font==panel.theme.fonts.readout)
-- Localized clients can supply non-Latin labels, including other host names.
local localized = UI.new({id="Translated",brand="Проверка",tabs={"List","Options"},
    open=function() end,select=function() end,redraw=function() end},{enabled={drawer=true}})
for _,id in ipairs({"DRUID:art","fms","default:art"}) do
    assert(localized:SetTheme(id))
    local n = 0
    for _,o in ipairs(wow.frames) do
        if o.text=="Проверка" then
            assert(o.font==localized.theme.fonts.body)
            n=n+1
        end
    end
    assert(n==2)
end
panel:SetDrawer(false)
display()
panel:Layout(1,false,"Remaining")
local subtitle = assert(wow.find(function(o) return o.text=="Remaining" end))
assert(subtitle.font==panel.theme.fonts.small)
panel:Animate(function(parent)
    local card=CreateFrame("Frame",nil,parent)
    function card:Start() self:Show() end
    return card
end,"Взлёт разрешён")
assert(subtitle.font==panel.theme.fonts.body)
panel:Restore()
-- Legacy switches cannot reactivate SVGs or report them as visible.
panel:SetTheme("DRUID:art")
panel:Show()
local accepted,total=panel:VectorStatus()
assert(accepted==0 and total>0)
for part in pairs(panel.ui.parts) do
    part.SetSVG=function() return true end
    part.ClearSVG=function() end
end
assert(panel:SetVectorArtwork(true)==false)
panel:SetTheme("ROGUE:art")
local vectors,visible=panel:VectorStatus()
assert(vectors==0 and visible==total)
assert(panel:SetVectorArtwork(false)==false)
panel:SetTheme("default")
assert(select(2,panel:VectorStatus())==0)
panel:SetTheme("fms")
-- Decorative line keys follow visible checklist rows, not evenly spaced slots.
panel:SetDrawer(false)
panel:Layout(1,true)
local entries = {}
for i=1,12 do entries[i]={key="case"..i,label="Case "..i} end
panel:Render({{name="Town",key="Town",rows=entries}},{compact=true,start=0})
local function keyCenters()
    local out = {}
    for _,o in ipairs(wow.frames) do
        if o:GetParent()==panel and o.texture==UI.instrumentTheme.housing.texture
            and o.uv and o.uv[3]==80/256 and o:IsShown() then
            out[#out+1]=o:GetTop()-24
        end
    end
    return out
end
local function checkKeys()
    local keys = keyCenters()
    assert(#keys>0 and #keys<=12 and #keys%2==0)
    for _,y in ipairs(keys) do
        local match = false
        for _,o in ipairs(wow.frames) do
            if o.data and o.data.key and o.data.key:match("^case%d+$") and o:IsShown()
                and math.abs(select(2,o:GetCenter())-y)<.01 then match=true end
        end
        assert(match,"key not aligned with a checklist row")
    end
end
checkKeys()
panel:Fire("OnMouseWheel",-3)
checkKeys()
panel:Layout(2,true)
panel:Render({{name="Settings",key="Settings",rows=entries}},{compact=true,start=0})
assert(#keyCenters()==0)
panel:Layout(1,true)
panel:Render({}, {compact=true,start=0})
assert(#keyCenters()==0)

-- Incoming rows change parents during a fold; local offsets aren't screen
-- positions. The line key must follow the visible row even mid-transition.
local folding
local folds={}
local function draw()
    local start=folding:Layout(1,true,"")
    folding:Render({{key="opening",name="Town",rows={entries[1],entries[2]}}},
        {start=start,folds=folds,compact=true})
end
folding=UI.new({id="CaseFold",standalone=true,tabs={"Main","Settings"},
    open=draw,select=draw,redraw=draw},{theme="fms",enabled={drawer=false}})
draw()
folding:Show()
local header = assert(wow.find(function(o) return o.section=="opening" end))
header:Click()
folding.viewport:Fire("OnUpdate",.2)
header:Click()
folding.viewport:Fire("OnUpdate",.09)
local first=assert(wow.find(function(o)
    return o.data==entries[1] and o:IsShown() and o:GetParent()~=folding.viewport.child
end))
local _,center=first:GetCenter()
local matches=0
for _,o in ipairs(wow.frames) do
    if o:GetParent()==folding and o.texture==theme.housing.texture and o:IsShown()
        and o.uv[3]==80/256 and math.abs(o:GetTop()-24-center)<.01 then matches=matches+1 end
end
assert(matches==2,"line keys drift during expansion")
folding.viewport:Fire("OnUpdate",.2)

-- A partly filled top meter must not cover only the first ornament.
-- Both inlays hug the same content edges regardless of font metrics.
panel:SetDrawer(true)
panel:Hide()
panel:SetTheme("HUNTER")
local bar=panel.bar
for _,dock in ipairs({"BOTTOM","TOP","LEFT","RIGHT"}) do
    db.drawerDock,db.drawerAnchor=dock,dock
    for _,scale in ipairs({65,75,100,125}) do
        db.scalePercent=scale
        panel:Resize()
        panel:SetTheme("winter")
        panel:SetTheme("HUNTER")
        for _,n in ipairs({0,3,10}) do
            for _,hide in ipairs({false,true}) do
                panel:SetProgress({total=10,missing=10-n,hideProgress=hide},false)
                local shown=n>0 and not hide
                local pad=shown and panel.theme.metrics.progress or 0
                local corners={}
                for _,o in ipairs(wow.frames) do
                    if o.texture==UI.media.."Corners" and o:GetParent():GetParent()==bar and o:IsVisible() then
                        corners[#corners+1]=o
                    end
                end
                assert(#corners==2,"expected two corner accents")
                local l,r=corners[1],corners[2]
                local function same(a,b) assert(math.abs(a-b)<.001,"corner offset at "..dock..": "..a.." vs "..b) end
                same(l:GetLeft(),bar:GetLeft()+(dock=="RIGHT" and pad or 0))
                same(r:GetRight(),bar:GetRight()-(dock=="LEFT" and pad or 0))
                if dock=="BOTTOM" then
                    same(l:GetBottom(),bar:GetBottom())
                    assert(l.uv[3]>l.uv[4] and r.uv[3]>r.uv[4],"invert bottom corners")
                else
                    same(l:GetTop(),bar:GetTop())
                    assert(l.uv[3]<l.uv[4] and r.uv[3]<r.uv[4],"restore upright corners")
                end
                same(l:GetTop(),r:GetTop())
                assert(l.uv[1]==r.uv[2] and l.uv[2]==r.uv[1],"use the same mirrored artwork")
                assert((bar.ratio>0)==shown)
            end
        end
    end
end
panel:SetTheme("default")
for _,o in ipairs(wow.frames) do
    if o.texture==UI.media.."Corners" and o:GetParent():GetParent()==bar then
        assert(not o:IsShown(),"corner remained on an undecorated theme")
    end
end
print("PASS: mirrored inlays on all edges with hidden, empty, partial and full meters")

-- A temporary drawer meter must not replace the host's count or action.
for _,dock in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
    db.drawerDock,db.drawerAnchor=dock,dock
    panel:Resize()
    panel:SetProgress({total=10,missing=7,hideProgress=true},false)
    bar:SetMeter(1.5)
    assert(bar.ratio==1)
    bar:SetMeter(.5)
    local m=panel.theme.metrics
    local meter=wow.find(function(o)
        if not o.color or o.layer~="OVERLAY" then return end
        local parent=o:GetParent()
        return (parent==bar or parent:GetParent()==bar) and o.color[1]==panel.theme.colors.mint[1]
    end)
    if bar.side then
        assert(meter:GetHeight()==m.sideHeight/2 and meter:GetWidth()==m.progress)
    else
        assert(meter:GetWidth()==m.width/2 and meter:GetHeight()==m.progress)
    end
    panel:Resize()
    assert(bar.ratio==.5 and meter:IsVisible())
    bar:SetMeter(-1)
    assert(bar.ratio==0 and not meter:IsVisible())
    panel:SetProgress({total=10,missing=7},false)
    assert(bar.ratio==.3 and meter:IsVisible())
end
print("PASS independent drawer meter, clamping, resize, restoring checklist progress")

-- Hosts can opt into an explicit zero or a blank rail without changing
-- the legacy zero behavior for other hosts.
for _,dock in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
    db.drawerDock,db.drawerAnchor=dock,dock
    panel:Resize()
    local function zero(show)
        panel:SetProgress({total=0,missing=0,showEmpty=show},false)
        local count=0
        for _,o in ipairs(wow.frames) do
            local parent=o:GetParent()
            if parent and (parent==bar or parent:GetParent()==bar) and o:IsVisible()
                and (o.text=="0" or o.text=="0 / 0") then count=count+1 end
        end
        return count
    end
    assert(zero(nil)==(bar.side and 2 or 0))
    assert(zero(true)==(bar.side and 2 or 1),"missing empty count")
    assert(zero(false)==0,"visible empty count")
end
print("PASS explicit zero and blank counts on all drawer edges")

-- Forever may batch textures within a draw layer in either order.
-- The crest must be behind an addon's ARTWORK logo, including after re-docking.
local logoPrefs={enabled={drawer=true}}
local logos={}
local branded=UI.new({id="Branded",tabs={"Main","Settings"},sideDrawers=true,
    open=display,select=display,redraw=display,logo=function(parent,x,y,size)
        local t=parent:CreateTexture(nil,"ARTWORK")
        t:SetPoint("TOPLEFT",x,-y)
        t:SetSize(size,size)
        t:SetTexture("Brand")
        logos[#logos+1]=t
    end},logoPrefs)
for _,dock in ipairs({"LEFT","TOP","RIGHT","BOTTOM","LEFT"}) do
    logoPrefs.drawerDock,logoPrefs.drawerAnchor=dock,dock
    assert(branded:SetTheme(dock=="RIGHT" and "parchment" or "HUNTER"))
    branded:Resize()
    branded:SetProgress({total=0,missing=0,showEmpty=true},false)
    local found=0
    for _,logo in ipairs(logos) do
        local parent=logo:GetParent()
        if parent:GetParent()==branded.bar and logo:IsVisible() then
            found=found+1
            if branded.bar.side then
                local m=branded.theme.metrics
                assert(logo:GetWidth()==m.sideLogo and logo:GetTop()<=parent:GetTop())
                assert(logo:GetBottom()>parent:GetTop()-m.sideDoneY)
                local sky=wow.find(function(o)
                    return o:GetParent()==parent and o:GetHeight()==m.crestHeight and o.kind=="Texture"
                end)
                assert(sky.layer=="BACKGROUND","rail scenery can paint over addon artwork")
            end
        end
    end
    assert(found==1,"expected one visible drawer logo")
end
print("PASS vertical drawer logo above scenery through redocking and theme changes")

-- A journal shortcut is opt-in. It fits between the count and the gear,
-- including on the portrait rail, without changing another host.
local opened=0
local prefs={enabled={drawer=true}}
local host=UI.new({id="JournalTest",tabs={"Main","Settings"},sideDrawers=true,
    open=display,select=display,redraw=display,journalClick=function() opened=opened+1 end},prefs)
assert(not bar.journalButton)
for i,dock in ipairs({"TOP","BOTTOM","LEFT","RIGHT","CENTER"}) do
    prefs.scalePercent = i%2==1 and 65 or 125
    assert(host:SetTheme(i%2==1 and "parchment" or "HUNTER"))
    prefs.drawerDock,prefs.drawerAnchor=dock,dock
    host:Resize()
    host:SetProgress({total=10,missing=8,hideProgress=true},false)
    local b=assert(host.bar.journalButton)
    assert(b:IsVisible() and b.tip=="Open journal" and host.bar:GetScale()==prefs.scalePercent/100)
    -- A running client may retain an older symbol font across /reload.
    -- Both pages must be present even if no new glyphs are available.
    local left,right=false,false
    for _,piece in ipairs(wow.frames) do
        if piece:GetParent()==b and piece:IsVisible() then
            assert(piece.kind~="FontString","book depends on a cached font")
            if piece.layer=="ARTWORK" and piece.color then
                for i=1,3 do assert(piece.color[i]==host.theme.colors.white[i]) end
                assert(piece:GetLeft()>=b:GetLeft() and piece:GetRight()<=b:GetRight())
                assert(piece:GetBottom()>=b:GetBottom() and piece:GetTop()<=b:GetTop())
                local spine=(b:GetLeft()+b:GetRight())/2
                if piece:GetHeight()>8 and piece:GetWidth()>3 then
                    left=left or piece:GetRight()<spine
                    right=right or piece:GetLeft()>spine
                end
            end
        end
    end
    assert(left and right,"book missing a page")
    local gear=wow.find(function(o) return o:GetParent()==host.bar and o.tip=="Settings" end)
    if host.bar.side then assert(b:GetBottom()>=gear:GetTop())
    else assert(b:GetRight()<=gear:GetLeft()) end
    b:Click()
end
assert(opened==5 and not host:IsShown())
local drawn
local custom=UI.new({id="CustomJournal",tabs={"Main","Settings"},sideDrawers=true,
    open=display,select=display,redraw=display,journalClick=function() opened=opened+1 end,
    journalIcon=function(button) assert(not drawn); drawn=button end},{enabled={drawer=true}})
assert(drawn and drawn==custom.bar.journalButton)
drawn:Click()
assert(opened==6)
print("PASS opt-in journal action on all drawer edges")

-- A host can opt into portraits spanning the two-line text block.
custom:Show()
custom:Layout(1,true)
local pictureRow={key="artwork",name="Artwork",label="Artwork",detail="Date",texture="Test",textHeightIcon=true}
local function renderPicture()
    custom:Render({{key="art",rows={pictureRow}}},{compact=true,start=0})
    return wow.find(function(row) return row.data and row.data.key=="artwork" end)
end
local art=renderPicture()
assert(art.picture:GetWidth()==26 and art.picture:GetHeight()==26,"two-line portrait")
assert(art:GetTop()-art.picture:GetTop()==7.5)
pictureRow.textHeightIcon=nil
assert(renderPicture().picture:GetHeight()==22,"portrait size leaked to another row")
