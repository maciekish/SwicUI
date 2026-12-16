local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
local plain = {label="Normal",key="plain",value="3"}
local vendor = {label="Trader",key="vendor",tip="Row",value="2 / 5",
    infoTip="Open hours", waypointTip="Show on map"}
local rows = {vendor,plain}
local f,clicked,marked,acted
local function draw()
    local start = f:Layout(1,true,"")
    f:Render({{key="items",name="Items",rows=rows}},{start=start,compact=true})
end
local function mark(row) marked=row end
local function act(row) acted=row end
f = UI.new({
    id="Actions",tabs={"Items","Settings"},redraw=draw,open=draw,select=draw,
    click=function(row) clicked=row end,waypoint=mark,action=act,
    describe=function(row)
        return {value=row.value,texture=row.texture,complete=row.complete,infoTip=row.infoTip,waypointTip=row.waypointTip,
            waypointDisabled=row.waypointDisabled,
            actionIcon=row.actionIcon,actionTip=row.actionTip,actionDisabled=row.actionDisabled,
            detail="Long description",detailWidth=260,wide=true,amount=row.goal}
    end,
    edit=function() end,
},{})
draw()
f:Show()
local r = wow.find(function(o) return o.data==vendor end)
local other = wow.find(function(o) return o.data==plain end)
assert(not other.info:IsShown() and not other.waypoint:IsShown() and not other.action:IsShown())
vendor.texture = 134123
draw()
assert(r.picture and r.picture:IsShown() and r.picture:GetTexture()==134123)
assert(not r.icon:IsShown() and not r.tick:IsShown())
vendor.complete=true
draw()
assert(r.tick:IsShown() and r.disk:IsShown() and r.picture:IsShown() and r.rim:IsShown())
assert(r.tick:GetRight()<r.name:GetLeft() and r.tick:GetBottom()>r:GetBottom())
local created=#wow.frames
vendor.texture="Interface\\Icons\\INV_Box_01"
vendor.complete=false
draw()
assert(not r.tick:IsShown() and not r.disk:IsShown() and not r.rim:IsShown() and #wow.frames==created)
vendor.texture=nil
draw()
assert(not r.picture:IsShown() and r.icon:IsShown() and not r.pictureBorder:IsShown())
local function checkBounds()
    assert(r.info:IsVisible() and r.waypoint:IsVisible())
    assert(r.name:GetRight() < r.waypoint:GetLeft() and r.detail:GetRight() < r.waypoint:GetLeft())
    if r.action:IsVisible() then
        assert(r.waypoint:GetRight() <= r.action:GetLeft() and r.action:GetRight() <= r.info:GetLeft())
        if r.data==vendor then assert(r.name:GetWidth()>=200) end
    end
    assert(r.waypoint:GetRight() <= r.info:GetLeft() and r.info:GetRight() < r.value:GetLeft())
    assert(r.value:GetRight()<r:GetRight() and r.value:GetWidth()>=r.value:GetUnboundedStringWidth())
end
checkBounds()
local function hover(button,tip)
    button:Fire("OnEnter")
    assert(GameTooltip:IsShown() and GameTooltip.owner==button and GameTooltip.line==tip)
    assert(GameTooltip:GetText()==r.data.label)
end
hover(r,"Row")
hover(r.info,"Open hours")
r:Fire("OnLeave")
assert(GameTooltip:IsShown() and GameTooltip.owner==r.info)
r.info:Click()
assert(not clicked and not marked)
r.info:Fire("OnLeave")
assert(not GameTooltip:IsShown())
hover(r.waypoint,"Show on map")
r.waypoint:Click()
assert(marked==vendor and not clicked)
marked=nil

-- The three targets dispatch independently. A redraw inside a callback
-- must not leave the old tooltip on top of a new confirmation.
assert(not GameTooltip:IsShown() and not r.action:IsShown())
local action = r.action
local function icon(code,color)
    checkBounds()
    assert(r.waypoint.icon:GetText()=="W")
    assert(r.action==action and action:IsVisible() and action.icon:GetText()==code)
    local red,green,blue,alpha=action.icon:GetTextColor()
    assert(red==color[1] and green==color[2] and blue==color[3] and alpha==1)
end
for name,code in pairs({sell="S",stash="T",buy="B",repair="M"}) do
    vendor.actionIcon,vendor.actionTip=name,name
    draw()
    icon(code,UI.colors.dim)
    hover(action,name)
    f.options.action=function(row)
        assert(row==vendor and not GameTooltip:IsShown())
        row.actionIcon,row.actionTip="confirm","Confirm "..name
        draw()
    end
    action:Click()
    assert(not clicked and not marked)
    icon("K",UI.colors.mint)
    hover(action,"Confirm "..name)
    f.options.action=act
    action:Click()
    assert(acted==vendor and not clicked and not marked and not GameTooltip:IsShown())
    acted=nil
end
vendor.actionIcon="unknown"
draw()
assert(not action:IsShown() and r.waypoint:IsVisible())
vendor.actionIcon="buy"
vendor.actionTip=""
draw()
assert(not action:IsShown())
vendor.actionTip="Find a vendor"
f.options.action=nil
draw()
assert(not action:IsShown())
vendor.actionDisabled=true
draw()
icon("B",UI.colors.dim)
assert(action:GetAlpha()>0 and action:GetAlpha()<.6 and r.waypoint:GetAlpha()==1)
hover(action,"Find a vendor")
action:Click()
assert(GameTooltip:IsShown() and not clicked and not acted and not marked)
f.options.action=act
draw()
assert(not GameTooltip:IsShown())
action:Click()
assert(not acted)
r.waypoint:Click()
assert(marked==vendor and not acted and not clicked)
marked=nil

-- A disabled arrow is still a tooltip target and swallows the click.
vendor.waypointDisabled=true
vendor.waypointTip="Install a map addon"
draw()
checkBounds()
assert(r.waypoint:GetAlpha()>0 and r.waypoint:GetAlpha()<.6 and r.info:GetAlpha()==1)
local function checkTint()
    for _,button in ipairs({r.waypoint,r.action,r.info}) do
        local red,green,blue,alpha = button.icon:GetTextColor()
        local c = f.theme.colors.dim
        assert(red==c[1] and green==c[2] and blue==c[3])
        assert(alpha*button.icon:GetAlpha()*button:GetAlpha()==f.theme.disabledAlpha)
    end
end
checkTint()
hover(r.info,"Open hours")
assert(r.info.icon:GetAlpha()==1)
r.info:Fire("OnLeave")
checkTint()
icon("B",UI.colors.dim)
hover(r.waypoint,"Install a map addon")
r.waypoint:Click()
assert(GameTooltip:IsShown() and not marked and not clicked)
r.waypoint:Fire("OnLeave")
assert(not GameTooltip:IsShown())
hover(r.info,"Open hours")
f.options.waypoint=nil
draw()
hover(r.waypoint,"Install a map addon")
r.waypoint:Click()
assert(not marked and not clicked)
f.options.waypoint=mark
hover(action,"Find a vendor")

-- Reuse the same row while hovered. Neither the tooltip nor click target can leak.
rows[1],rows[2]=plain,vendor
draw()
assert(not GameTooltip:IsShown() and r.data==plain and r.waypoint:GetAlpha()==1)
assert(not action:IsShown() and not action.tip and not action.disabled and action:GetAlpha()==1)
action:Click()
assert(not acted)
assert(not r.info:IsShown() and not r.waypoint:IsShown() and not r.info.tip and not r.waypoint.tip)
r.waypoint:Click()
assert(not marked and not clicked)
r:Click()
assert(clicked==plain)
clicked=nil
local second = {key="new",label="Another",value="98765 / 99999",infoTip="More",waypointTip="Travel",on=true,
    actionIcon="stash",actionTip="Store items"}
rows[1]=second
draw()
checkBounds()
assert(r.waypoint:GetAlpha()==1)
icon("T",UI.colors.dim)
assert(action:GetAlpha()==1)
action:Click()
assert(acted==second and not clicked and not marked)
acted=nil
hover(r.info,"More")
r.waypoint:Click()
assert(marked==second and not clicked and GameTooltip:IsShown() and GameTooltip.owner==r.info)
marked=nil
second.on=false
draw()
assert(not GameTooltip:IsShown() and not r.info:IsShown() and not r.waypoint:IsShown() and not action:IsShown())
r.waypoint:Click()
assert(not marked)
second.on=true
second.goal=5
draw()
assert(r.modify:IsVisible() and not r.info:IsShown() and not r.waypoint:IsShown() and not action:IsShown())
second.goal=nil
f.options.waypoint=nil
draw()
assert(r.info:IsVisible() and not r.waypoint:IsShown() and action:IsVisible())
assert(action:GetRight()<=r.info:GetLeft())
second.infoTip=nil
draw()
assert(action:IsVisible() and not r.info:IsShown() and not r.waypoint:IsShown())
assert(action:GetRight()<r.value:GetLeft() and r.detail:GetRight()<action:GetLeft())
f.options.waypoint=mark
second.infoTip=""
draw()
assert(not r.info:IsShown() and r.waypoint:IsVisible())
second.infoTip="Restored"
draw()
checkBounds()

-- Outgoing fold copies are decorative only, including their child controls.
local header = wow.find(function(o) return o.section=="items" end)
header:Click()
local copy = wow.find(function(o) return o.info and not o.data and o.info:IsShown() end)
assert(copy.info.mouse==false and copy.waypoint.mouse==false and copy.action.mouse==false)
copy.action:Click()
assert(not acted)
copy.waypoint:Click()
assert(not marked and not clicked)
f.viewport:Fire("OnUpdate",.20)
assert(not copy.info:IsVisible() and not copy.waypoint:IsVisible() and not copy.action:IsVisible())
local many={}
for i=1,15 do many[i]={key="task"..i,texture=123,complete=true,label="Done"} end
f:Render({{key="tasks",name="Tasks",rows=many}},{start=0,compact=true,wholeRows=true})
assert((f.viewport:GetHeight()-UI.headerHeight)%UI.rowHeight==0,"a task badge would be cut in half")
for i=1,16 do f:Fire("OnMouseWheel",-1) end
assert(f.viewport:GetVerticalScroll()==f.viewport.child:GetHeight()-f.viewport:GetHeight())
print("PASS: row action layout, tooltip ownership, click isolation, reuse and folds")
