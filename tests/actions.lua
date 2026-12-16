local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
local plain = {label="Normal",key="plain",value="3"}
local vendor = {label="Trader",key="vendor",tip="Row",value="2 / 5",
    infoTip="Open hours", waypointTip="Show on map"}
local rows = {vendor,plain}
local f,clicked,marked
local function draw()
    local start = f:Layout(1,true,"")
    f:Render({{key="items",name="Items",rows=rows}},{start=start,compact=true})
end
local function mark(row) marked=row end
f = UI.new({
    id="Actions",tabs={"Items","Settings"},redraw=draw,open=draw,select=draw,
    click=function(row) clicked=row end,waypoint=mark,
    describe=function(row)
        return {value=row.value,infoTip=row.infoTip,waypointTip=row.waypointTip,
            waypointDisabled=row.waypointDisabled,
            detail="Long description",detailWidth=260,wide=true,amount=row.goal}
    end,
    edit=function() end,
},{})
draw()
f:Show()
local r = wow.find(function(o) return o.data==vendor end)
local other = wow.find(function(o) return o.data==plain end)
assert(not other.info:IsShown() and not other.waypoint:IsShown())
local function checkBounds()
    assert(r.info:IsVisible() and r.waypoint:IsVisible())
    assert(r.name:GetRight() < r.waypoint:GetLeft() and r.detail:GetRight() < r.waypoint:GetLeft())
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

-- A disabled arrow is still a tooltip target and swallows the click.
vendor.waypointDisabled=true
vendor.waypointTip="Install a map addon"
draw()
checkBounds()
assert(r.waypoint:GetAlpha()>0 and r.waypoint:GetAlpha()<.6 and r.info:GetAlpha()==1)
hover(r.waypoint,"Install a map addon")
r.waypoint:Click()
assert(not marked and not clicked)
r.waypoint:Fire("OnLeave")
assert(not GameTooltip:IsShown())
hover(r.info,"Open hours")
f.options.waypoint=nil
draw()
hover(r.waypoint,"Install a map addon")
r.waypoint:Click()
assert(not marked and not clicked)
f.options.waypoint=mark

-- Reuse the same row while hovered. Neither the tooltip nor click target can leak.
rows[1],rows[2]=plain,vendor
draw()
assert(not GameTooltip:IsShown() and r.data==plain and r.waypoint:GetAlpha()==1)
assert(not r.info:IsShown() and not r.waypoint:IsShown() and not r.info.tip and not r.waypoint.tip)
r.waypoint:Click()
assert(not marked and not clicked)
r:Click()
assert(clicked==plain)
clicked=nil
local second = {key="new",label="Another",value="98765 / 99999",infoTip="More",waypointTip="Travel",on=true}
rows[1]=second
draw()
checkBounds()
assert(r.waypoint:GetAlpha()==1)
hover(r.info,"More")
r.waypoint:Click()
assert(marked==second and not clicked)
marked=nil
second.on=false
draw()
assert(not GameTooltip:IsShown() and not r.info:IsShown() and not r.waypoint:IsShown())
r.waypoint:Click()
assert(not marked)
second.on=true
second.goal=5
draw()
assert(r.modify:IsVisible() and not r.info:IsShown() and not r.waypoint:IsShown())
second.goal=nil
f.options.waypoint=nil
draw()
assert(r.info:IsVisible() and not r.waypoint:IsShown())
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
assert(copy.info.mouse==false and copy.waypoint.mouse==false)
copy.waypoint:Click()
assert(not marked and not clicked)
f.viewport:Fire("OnUpdate",.20)
assert(not copy.info:IsVisible() and not copy.waypoint:IsVisible())
print("PASS: row action layout, tooltip ownership, click isolation, reuse and folds")
