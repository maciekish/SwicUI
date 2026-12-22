local wow=dofile("tests/wow.lua")
local UI=wow.loadAddon("SwicUI","SwicUI")
local f,overBar,overList
local db={enabled={drawer=true}}
local function noop() end
local function open(tab)
    assert(tab==1 and f:IsPeeking())
    f:Layout(1,true,"")
    f:Show()
    f.bar:PointChevron(true)
end
f=UI.new({id="HoverTest",tabs={"Main","Settings"},sideDrawers=true,
    hoverExpand=true,open=open,select=noop,redraw=noop},db)
f:SetDrawer(true)
local bar=f.bar
function bar:IsMouseOver() return overBar end
function f:IsMouseOver() return overList end
local driver=assert(bar.hoverDriver,"hover driver missing")
local function enter()
    overBar=true
    bar:Fire("OnEnter")
    driver:Fire("OnUpdate",.2)
end
local function leave()
    overBar,overList=false,false
    driver:Fire("OnUpdate",.4)
    f:Fire("OnUpdate",1)
    assert(not driver:GetScript("OnUpdate"))
end
local function toggle()
    f:SetProgress({total=1,missing=1},f:IsShown())
    wow.find(function(b) return b:GetParent()==bar and b.kind=="Button" and not b.tip end):Click()
end
for _,dock in ipairs({"TOP","LEFT","RIGHT","BOTTOM","CENTER"}) do
    db.drawerDock=dock~="CENTER" and dock or nil
    f:SetDrawer(true)
    overBar=true
    bar:Fire("OnEnter")
    driver:Fire("OnUpdate",.08)
    assert(not f:IsShown())
    leave()
    assert(not f:IsShown())
    enter()
    assert(f:IsShown())
    overBar,overList=false,true
    driver:Fire("OnUpdate",1)
    assert(f:IsShown() and not f:IsClosing())
    leave()
    assert(not f:IsShown())
    enter()
    toggle()
    leave()
    assert(f:IsShown(),"click should keep a peek open")
    toggle()
    f:Fire("OnUpdate",1)
    assert(not f:IsShown())
end
db.enabled.expandOnHover=false
enter()
leave()
assert(not f:IsShown())
db.enabled.expandOnHover=true
wow.mouse(0,0,true)
enter()
assert(not f:IsShown())
wow.mouse(0,0,false)
leave()
enter()
assert(f:ClaimDrawer() and not f:ClaimDrawer())
leave()
assert(f:IsShown())
f:Hide()
enter()
f:SetDrawer(false)
assert(not driver:GetScript("OnUpdate"))
print("PASS drawer hover dwell, all docks, pinned, claimed, disabled and dragging")
