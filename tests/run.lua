local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
assert(UI == SwicUI and not next(UISpecialFrames))
assert(UI.scalePercent(nil)==75 and UI.scalePercent(0)==65 and UI.scalePercent(130)==125)
assert(UI.scalePercent(72)==70 and UI.scalePercent(73)==75)

local function child(parent,kind,width)
    return wow.find(function(o)
        return o:GetParent()==parent and o.kind==kind and (not width or width==o:GetWidth())
    end)
end
local function control(panel,width)
    return wow.find(function(o)
        return o:GetScript("OnMouseDown") and o:GetWidth()==width and
            (o:GetParent()==panel.body or o:GetParent():GetParent()==panel.foot)
    end)
end
local function step(f,elapsed) f:Fire("OnUpdate",elapsed or .25) end

-- Unrelated addons in the same client must not share callbacks or saved state.
local function example(id,drawer)
    local a = {db={enabled={drawer=drawer}}, tab=1, folds={}, rows={}}
    for i=1,25 do
        a.rows[i] = {key="r"..i,label=id.." "..i,tip="Details",on=true,amount=i,removable=true}
    end
    a.groups = {{key="tools",name="Tools",children={{key="tools:items",name="Items",rows=a.rows}}}}
    local f
    function a.redraw(shrink)
        f:Restore()
        f:SetProgress({total=25, missing=#a.rows},true)
        local y = f:Layout(a.tab,false,"A subtitle")
        y = f:LayoutSearch(y,a.tab==2)
        f:Render(a.groups,{start=y,folds=a.folds,shrinking=shrink,empty="Nothing here"})
    end
    function a.open(i)
        a.tab = i or 1
        f:ResetSearch()
        f:ResetScroll()
        a.redraw()
        f:Show()
    end
    f = UI.new({
        id=id, tabs={"Main","Settings"}, settings=2, open=a.open, select=a.open, redraw=a.redraw,
        background="Interface\\Test", icon="Interface\\Marker", minimapTip="Open",
        click=function(row) row.on = not row.on end,
        edit=function(row,key) a.edited = key..":"..row.key end,
        remove=function(row) a.removed = row end,
    },a.db)
    a.f = f
    a.open()
    return a
end
local a,b = example("North",true), example("South",false)
local f,g = a.f,b.f
assert(#UISpecialFrames==1 and UISpecialFrames[1]=="SouthPanel" and NorthPanel==f and SouthBar==g.bar and f.bar:IsShown() and not g.bar:IsShown())
assert(not pcall(example,"North",true) and NorthPanel==f)
-- Escape should close another window, not a pinned drawer.
UISpecialFrames[2]="AuctionHouseFrame"
AuctionHouseFrame=CreateFrame("Frame",nil,UIParent)
AuctionHouseFrame:Show()
for _,name in ipairs(UISpecialFrames) do _G[name]:Hide() end
assert(f:IsShown() and not g:IsShown() and not AuctionHouseFrame:IsShown())
b.open()
g:SetDrawer(true)
assert(#UISpecialFrames==1 and UISpecialFrames[1]=="AuctionHouseFrame")
assert(f.bar:GetBottom()>g.bar:GetTop())
g:SetDrawer(false)
g:SetDrawer(false)
assert(#UISpecialFrames==2 and UISpecialFrames[2]=="SouthPanel")
local function horizontalBounds(parent)
    local left,right = parent:GetLeft(),parent:GetRight()
    for _,part in ipairs(wow.frames) do
        if part:GetParent()==parent and part.kind=="Texture" and part:IsVisible() then
            left = math.min(left,part:GetLeft())
            right = math.max(right,part:GetRight())
        end
    end
    return left,right
end
local function checkEdges()
    local x1,x2 = horizontalBounds(f)
    local y1,y2 = horizontalBounds(f.bar)
    assert(math.abs(x1-y1)<.001 and math.abs(x2-y2)<.001,"drawer extends past header")
end
checkEdges()
local row = wow.find(function(o) return o.data==a.rows[1] end)
row:Fire("OnEnter")
assert(GameTooltip.owner==row and GameTooltip.line=="Details" and GameTooltip:IsShown())
row:Fire("OnLeave")
assert(not GameTooltip:IsShown())
row:Click(); row.modify:Click(); row.remove:Click()
assert(not a.rows[1].on and b.rows[1].on and a.edited=="tools:items:r1" and a.removed==a.rows[1])
local group = wow.find(function(o) return o.section=="tools" and o:GetParent()==f.viewport.child end)
group:Click()
assert(a.folds.tools and not row:IsShown() and not b.folds.tools)
group:Click()
assert(row:IsShown())

local function barButton(x)
    return wow.find(function(o)
        return o:GetParent()==f.bar and o.kind=="Button" and select(4,o:GetPoint())==x
    end)
end
barButton(302):Click()
assert(a.tab==2 and b.tab==1)
local search = wow.find(function(o) return o.kind=="EditBox" and o:GetWidth()==356 end)
search:SetFocus()
search:SetText("TOOLS North 25")
assert(row.data==a.rows[25] and #a.rows==25 and not a.folds.tools)
search:Fire("OnEnterPressed")
assert(not search:HasFocus())
search:SetText("[")
assert(not row:IsShown())
child(search:GetParent(),"Button"):Click()
assert(search:HasFocus() and search:GetText()=="" and row.data==a.rows[1])
search:SetText("North 9");search:Fire("OnEscapePressed")
assert(not search:HasFocus() and search:GetText()=="")
local match = UI.search({{name="ŁÓDŹ",rows={{label="КНИГА"}}}},"łódź книга")
assert(#match==1)

f:Fire("OnMouseWheel",-1)
assert(f.viewport:GetVerticalScroll()==42 and g.viewport:GetVerticalScroll()==0)
local track = control(f,15)
local function trackAt(y)
    wow.mouse(0,(track:GetTop()-y)*track:GetEffectiveScale(),true)
end
trackAt(235)
track:Fire("OnMouseDown","LeftButton")
local middle = f.viewport:GetVerticalScroll()
assert(middle>42)
trackAt(900);step(track)
assert(f.viewport:GetVerticalScroll()==f.viewport.child:GetHeight()-f.viewport:GetHeight())
track:Fire("OnMouseUp")
assert(not track:GetScript("OnUpdate"))
local slider = control(f,202)
wow.mouse((slider:GetLeft()+201)*slider:GetEffectiveScale(),0,true)
slider:Fire("OnMouseDown","LeftButton")
assert(a.db.scalePercent==75)
slider:Fire("OnMouseUp","LeftButton")
assert(a.db.scalePercent==125 and f:GetScale()==1.25 and g:GetScale()==.75)
slider:Fire("OnMouseDown","RightButton")
assert(a.db.scalePercent==75)
slider:Fire("OnHide")
for _,o in ipairs(wow.frames) do
    if o.font and o.font:find("Symbols.ttf",1,true) then
        local px = o.fs*o:GetEffectiveScale()*2
        assert(math.abs(px-math.floor(px+.5))<.001)
    end
end

local function dock(obj,handle,x,y)
    local old = rawget(obj,"GetCenter")
    handle:Fire("OnDragStart")
    obj.GetCenter = function() return x/obj:GetScale(),y/obj:GetScale() end
    handle:Fire("OnDragStop")
    obj.GetCenter = old
end
for _,uiScale in ipairs({.64,1,1.25}) do
    UIParent:SetScale(uiScale)
    f:Fire("OnEvent","UI_SCALE_CHANGED")
    local px = .5/uiScale
    local w,h = f.bar:GetWidth()*.375,f.bar:GetHeight()*.375
    dock(f.bar,f.bar,w+5*px,900-h-5*px)
    assert(a.db.drawerAnchor=="TOPLEFT")
    dock(f.bar,f.bar,w+6*px,900-h-6*px)
    assert(a.db.drawerAnchor=="CENTER" and a.db.drawerX~=0 and a.db.drawerY~=0)
    dock(f.bar,f.bar,800-12*px,h)
    checkEdges()
    assert(a.db.drawerAnchor=="BOTTOM" and a.db.drawerX==0 and f:GetPoint()=="BOTTOMLEFT")
    dock(f.bar,f.bar,800-13*px,450+12*px)
    assert(a.db.drawerAnchor=="CENTER" and a.db.drawerX~=0 and a.db.drawerY==0)
end
UIParent:SetScale(1)
f:ResetPosition()
assert(f.bar:GetPoint()=="TOPLEFT")
local top = wow.find(function(o) return o:GetParent()==g.body and o:GetScript("OnDragStop") end)
dock(g,top,800,450)
assert(b.db.anchor=="CENTER" and b.db.x==0 and not a.db.anchor)
child(top,"Button"):Click()
assert(not g:IsShown() and f:IsShown())
barButton(343):Click()
assert(f:IsClosing());step(f)
assert(not f:IsShown() and f.bar:IsVisible())
barButton(343):Click()
assert(f:IsShown() and a.tab==1)
local tab = wow.find(function(o) return o.caption and o.caption:GetText()=="Settings" end)
tab:Click()
assert(a.tab==2)
f:SetDrawer(false);a.redraw()
assert(not f.bar:IsShown())
assert(horizontalBounds(f)<f:GetLeft()-1)
f:SetDrawer(true);a.open();checkEdges()
local previous = f:GetHeight()
for i=1,22 do table.remove(a.rows,1) end
a.redraw(true);step(f,.05)
assert(f:GetHeight() < previous and f:GetHeight()>3*42)
step(f)
assert(f.viewport:GetHeight()==24+22+3*42)
assert(f:GetHeight()==36+f.viewport:GetHeight()+38)
assert(not wow.find(function(o) return o.data==a.rows[3] end).separator:IsShown())

-- A flat view may still have its section object after the last row is removed.
f:Render({{key="last",name="Last",rows={}}},{flat=true,compact=true,start=0,empty="Empty"})
assert(f.viewport:GetHeight()==62 and f.viewport:GetVerticalScroll()==0)
assert(child(f.viewport.child,"FontString"):GetText()=="Empty")
a.redraw()

local hit,submitted,cancelled
ChatFrameUtil = {InsertLink=function() end}
function hooksecurefunc(object,method,handler)
    assert(object==ChatFrameUtil and method=="InsertLink")
    hit=handler
end
local form = UI.editor(f,function() submitted=(submitted or 0)+1 end,function() cancelled=true end)
form:Layout(20,false)
hit("|Hitem:33|h")
assert(form.link:GetText()=="")
form.link:SetFocus();hit("|Hitem:33|h")
assert(form.link:GetText()=="|Hitem:33|h" and form.quantity:HasFocus())
form.quantity:Fire("OnTabPressed");assert(form.link:HasFocus())
local cleared
function GetCursorInfo() return "item",99 end
function ClearCursor() cleared=true end
form.link:Fire("OnReceiveDrag")
assert(cleared and form.link:GetText()=="99")
form.quantity:Fire("OnEnterPressed")
child(form,"Button"):Click()
form.link:Fire("OnEscapePressed")
assert(submitted==2 and cancelled)
form:Layout(10,true)
assert(not form.link:IsVisible() and form.target:IsVisible())

local visible = f.ui.minimap(a.db,a.open)
local mini = NorthMinimapButton
mini:Fire("OnEnter");assert(GameTooltip.line=="Open")
mini:Fire("OnLeave");assert(not GameTooltip:IsShown())
mini:Click("RightButton");assert(a.tab==2)
local x,y = Minimap:GetCenter()
wow.mouse(x,y+50,true)
mini:Fire("OnDragStart");step(mini);mini:Fire("OnDragStop")
assert(a.db.minimap.minimapPos==90 and not mini:GetScript("OnUpdate"))
visible(false);assert(not mini:IsShown())
local icons = {}
function icons:Register(id,data) assert(id=="South");self.data=data end
function icons:Show(id) self.active=id end
function icons:Hide(id) assert(id=="South");self.active=nil end
LibStub = {GetLibrary=function() return icons end}
local collected = g.ui.minimap(b.db,b.open)
collected(true);assert(icons.active=="South" and a.db.minimap.minimapPos~=b.db.minimap.minimapPos)
icons.data.OnClick(nil,"LeftButton")
assert(g:IsShown() and b.tab==1)
collected(false);assert(not icons.active and not SouthMinimapButton)

local function badge(parent)
    local card = CreateFrame("Frame",nil,parent)
    function card:Start() self:SetSize(240,50);self:Show() end
    function card:Fly(t) self.elapsed=t end
    local line = UI.line(card,2,UI.colors.white)
    UI.stroke(line,card,0,1,10,1)
    return card
end
for _,host in ipairs({a,b}) do
    host.f:Animate(badge,"Saved")
    step(host.f,.4);assert(host.f:IsDeparting())
    assert(host.f:GetWidth()==240,"drawer anchors must release for a narrower badge")
    host.open();assert(not host.f:IsDeparting())
    if host==a then checkEdges() end
    host.f:Animate(badge,"Saved",2.65)
    step(host.f,2.3);assert(host.f:IsDeparting())
    step(host.f,.36);assert(not host.f:IsShown())
    host.open()
    host.f:Animate(badge,"Saved")
    step(host.f,1.9);step(host.f)
    assert(not host.f:IsShown() and not host.f:GetScript("OnUpdate"))
end
assert(f.bar:IsShown() and not g.bar:IsShown())
print("PASS: two addon hosts, controls, search, docking, editors, minimaps and transitions")
