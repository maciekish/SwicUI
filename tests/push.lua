local wow=dofile("tests/wow.lua")
local UI=wow.loadAddon("SwicUI","SwicUI")
local f
local function noop() end
local function show(tab,depth,n,scroll)
    local list={}
    for i=1,n do list[i]={label=tab..":"..i,key=tab..":"..i} end
    local start=f:Layout(2,false,"")
    f:Navigation({{key="A",name="A"},{key="B",name="B"}},tab)
    f:Render({{name=tab,key=tab,rows=list}},{start=start,flat=n==0,depth=depth,scroll=scroll,empty="Empty"})
end
f=UI.new({id="PushTest",tabs={"Main","Settings"},open=noop,select=noop,
    sidebar=noop,redraw=noop,iconClick=noop,click=noop},{})
local v=f.viewport
local function row(key)
    return wow.find(function(o) return o.data and o.data.key==key end)
end
local function x(o) return o:GetLeft()-v:GetLeft() end
local function moving() return v:GetScript("OnUpdate")~=nil end
f:Show()
show("A",0,25)
assert(not moving())
local nav=wow.find(function(o) return o.navKey=="A" end)
local left=nav:GetLeft()
show("B",0,2)
assert(moving() and x(row("B:1"))>0,"sidebar pages should push by default")
local ghost=wow.find(function(o) return not o.data and o.name and o.name:GetText()=="A:1" end)
assert(ghost.mouse==false and not ghost.iconButton)
v:Fire("OnUpdate",.08)
assert(x(ghost)<0 and ghost:GetAlpha()<1)
assert(row("B:1").mouse==false and row("B:1").iconButton.mouse==false)
local mid=x(row("B:1"))
show("B",0,2)
assert(moving() and math.abs(x(row("B:1"))-mid)<.01,"same page should resume its slide")
assert(x(row("B:1"))>0 and x(row("B:1"))<v:GetWidth() and nav:GetLeft()==left)
show("A",0,25,84)
assert(x(row("A:3"))<0 and v:GetVerticalScroll()==84)
v:Fire("OnUpdate",1)
assert(row("A:3").mouse and row("A:3").iconButton.mouse)
assert(not moving() and not ghost:IsShown() and x(row("A:3"))==0)
show("A",0,25)
assert(not moving(),"a redraw is not navigation")
show("A",1,1,0)
assert(x(row("A:1"))>0 and moving())
v:Fire("OnUpdate",.05)
show("A",0,25,84)
assert(x(row("A:3"))<0)
f:Fire("OnMouseWheel",-1)
assert(not moving() and x(row("A:3"))==0 and v:GetVerticalScroll()>84)
show("A",1,0,0)
assert(moving())
v:Fire("OnUpdate",1)
assert(not moving())
show("A",0,2)
local blank=wow.find(function(o) return o.text=="Empty" end)
v:Fire("OnUpdate",.06)
assert(x(blank)>0)
f:Hide()
assert(not blank:IsShown())
assert(not moving())
f:Show()
show("B",0,2)
assert(not moving(),"no stale slide on reopen")
local oldCVar=C_CVar
C_CVar={GetCVarBool=function(key) return key=="reducedMotion" end}
show("A",0,2)
assert(not moving())
C_CVar=oldCVar
print("PASS sidebar push/pop, nested history, scroll, interruption, empty list, reduced motion and reopen")
