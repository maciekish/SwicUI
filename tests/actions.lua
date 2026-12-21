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
        return {value=row.value,texture=row.texture,badgeTexture=row.badgeTexture,complete=row.complete,infoTip=row.infoTip,waypointTip=row.waypointTip,
            waypointDisabled=row.waypointDisabled,
            actionIcon=row.actionIcon,actionTexture=row.actionTexture,actionTip=row.actionTip,actionDisabled=row.actionDisabled,
            detail="Long description",detailWidth=260,wide=true,amount=row.goal}
    end,
    edit=function() end,
},{})
draw()
f:Show()
local r = wow.find(function(o) return o.data==vendor end)
local other = wow.find(function(o) return o.data==plain end)
local function checkHighlight(row,scrolling)
    local hover = wow.find(function(o) return o:GetParent()==row and o.layer=="HIGHLIGHT" end)
    local left = math.max(hover:GetLeft(),f.viewport:GetLeft())
    local right = math.min(hover:GetRight(),f.viewport:GetRight())
    assert(left==f.body:GetLeft() and right==f.body:GetRight(),"clipped highlight must fill the list")
    if scrolling then
        local track = wow.find(function(o)
            return o:GetParent()==f.body and o:GetScript("OnMouseDown") and o:GetWidth()==f.theme.metrics.track
        end)
        assert(track.mouse and track:GetFrameLevel()>row:GetFrameLevel())
        assert(row.value:GetRight()<track:GetLeft(),"value overlaps scrollbar")
    end
end
checkHighlight(r,false)
assert(not other.info:IsShown() and not other.waypoint:IsShown() and not other.action:IsShown())
vendor.texture = 134123
draw()
assert(r.picture and r.picture:IsShown() and r.picture:GetTexture()==134123)
assert(not r.icon:IsShown() and not r.tick:IsShown())
vendor.badgeTexture=132001
draw()
local badge=assert(r.pictureBadge,"missing picture badge")
assert(badge:GetTexture()==132001 and badge:IsVisible() and not r.tick:IsShown())
assert(badge:GetRight()<r.name:GetLeft() and badge:GetBottom()>r:GetBottom())
vendor.badgeTexture=132002
draw()
assert(r.pictureBadge==badge and badge:GetTexture()==132002)
vendor.badgeTexture=nil
draw()
assert(not badge:IsShown())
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

-- A host can draw the list before opening its window. Bind only live, visible
-- actions after their position is known, never an outgoing animation copy.
local bindings=0
f.options.bindAction=function(b,row)
    assert(b:GetParent().data==row and b:IsVisible() and b.actionTexture:IsVisible())
    assert(b.actionTexture:GetTexture()==row.actionTexture and b:GetLeft()>b:GetParent():GetLeft())
    bindings=bindings+1
end
f:Hide()
second.actionTexture,second.actionIcon,second.actionTip=134123,nil,"Use item"
draw()
assert(bindings==0)
f:Show()
assert(bindings==1)
checkBounds()
local image=action.actionTexture
assert(image:GetWidth()==18 and image:GetHeight()==18 and not action.icon:IsShown())
assert(image.uv[1]>0 and image.uv[2]<1 and image.uv[1]==image.uv[3] and image.uv[2]==image.uv[4])
local idle=image:GetAlpha()
assert(idle<1 and idle>f.theme.disabledAlpha)
hover(action,"Use item")
assert(image:GetAlpha()==1)
action:Fire("OnLeave")
assert(image:GetAlpha()==idle)
action:Click()
assert(acted==second and not clicked)
acted=nil
second.actionDisabled=true
draw()
assert(bindings==2 and action:GetAlpha()==f.theme.disabledAlpha)
hover(action,"Use item")
action:Click()
assert(not acted and not clicked and image:GetAlpha()*action:GetAlpha()==f.theme.disabledAlpha)
action:Fire("OnLeave")
second.actionDisabled,second.actionTexture,second.actionIcon=nil,nil,"repair"
draw()
icon("M",UI.colors.dim)
assert(bindings==2 and not image:IsShown() and not image:GetTexture() and action.icon:IsShown())
second.actionTexture,second.actionIcon,second.actionTip=123,nil,""
draw()
assert(not action:IsShown() and not image:IsShown() and bindings==2)
second.actionTip="New item"
draw()
assert(bindings==3 and image==action.actionTexture and image:GetTexture()==123)
local original=image.SetTexture
image.SetTexture=function(self,path)
    if path then return false end
    return original(self,path)
end
draw()
assert(bindings==3 and not action:IsShown() and not image:IsShown() and not image:GetTexture())
image.SetTexture=original
draw()
assert(bindings==4 and image:IsVisible())

-- Outgoing fold copies are decorative only, including their child controls.
local header = wow.find(function(o) return o.section=="items" end)
header:Click()
local copy = wow.find(function(o) return o.info and not o.data and o.info:IsShown() end)
assert(copy.info.mouse==false and copy.waypoint.mouse==false and copy.action.mouse==false)
assert(copy.action.actionTexture:IsVisible() and bindings==4)
copy.action:Click()
assert(not acted)
copy.waypoint:Click()
assert(not marked and not clicked)
f.viewport:Fire("OnUpdate",.20)
assert(not copy.info:IsVisible() and not copy.waypoint:IsVisible() and not copy.action:IsVisible())
local many={}
for i=1,15 do many[i]={key="task"..i,texture=123,complete=true,label="Done"} end
many[15].actionTexture,many[15].actionTip=456,"Last item"
f:Render({{key="tasks",name="Tasks",rows=many}},{start=0,compact=true,wholeRows=true})
checkHighlight(r,true)
assert(bindings==4 and not image:IsShown() and not image:GetTexture())
assert((f.viewport:GetHeight()-UI.headerHeight)%UI.rowHeight==0,"a task badge would be cut in half")
for i=1,16 do f:Fire("OnMouseWheel",-1) end
assert(f.viewport:GetVerticalScroll()==f.viewport.child:GetHeight()-f.viewport:GetHeight())
assert(bindings>4)
local before=bindings
f:Render({{key="tasks",name="Tasks",rows={many[1]}}},{start=0,compact=true,shrinking=true})
checkHighlight(r,false)
assert(bindings==before,"animation snapshots cannot become active targets")
print("PASS: row action layout, tooltip ownership, click isolation, reuse and folds")

-- Only the leading icon owns a context click. Animated copies are inert.
local menu, selected
local function onIcon(item,owner) menu = {item,owner} end
local function onCount(owner) selected = owner end
local db={enabled={drawer=true}}
local host=UI.new({id="IconActions",standalone=true,tabs={"Tasks","Settings"},select=function() end,open=function() end,
    redraw=function() end,click=function(item) clicked=item end,iconClick=onIcon,progressClick=onCount},db)
local gold={1,.83,.28}
local task={key="test",label="Task",texture=245,iconTip="Options"}
local function render(item)
    host:Render({{key="Tasks",name="Tasks",rows={item}}},{start=0,compact=true})
end
render(task);host:Show()
local lead=wow.find(function(o) return o.data==task end)
local b=assert(lead.iconButton,"missing left icon target")
assert(b:IsVisible() and b:GetRight()<lead.name:GetLeft())
b:Fire("OnEnter")
assert(GameTooltip:GetOwner()==b and GameTooltip.line=="Options")
clicked=nil
b:Click("RightButton")
assert(menu[1]==task and menu[2]==b and not clicked and not GameTooltip:IsShown())
b:Click("LeftButton");assert(clicked==task)
menu=nil
local plainTask={key="other",label="Other",texture=123,complete=true}
render(plainTask); assert(not b:IsVisible())
b:Click("RightButton"); assert(not menu)
task.complete,task.tickColor=true,gold
render(task)
assert(lead.tick:IsVisible() and lead.tick:GetTextColor()==gold[1])
render(plainTask)
assert(lead.tick:GetTextColor()==host.theme.colors.tick[1],"pooled badge tint")
task.complete,task.tickColor=false,nil
render(task)
host:Render({},{start=0,compact=true,shrinking=true,completed={test=gold}})
local ghost=wow.find(function(o) return o.tick and o:GetParent()==lead:GetParent() and o~=lead and o.tick:IsVisible() and not o.data end)
assert(not ghost.iconButton and ghost.tick:GetTextColor()==gold[1])
local state={total=3,missing=1,progressTip="Review"}
host:SetProgress(state,true)
assert(host.bar.progressButton:IsVisible() and not host.progressButton:IsVisible())
host.bar.progressButton:Click()
assert(selected==host.bar.progressButton and selected.tip=="Review")
host:SetDrawer(false)
host:Layout(1,false,"Remaining: 1")
host:SetProgress(state,true)
assert(host.progressButton:IsVisible() and not host.bar.progressButton:IsVisible())
host.progressButton:Click();assert(selected==host.progressButton)
state.progressTip=nil
host:SetProgress(state,true);assert(not selected:IsVisible())
assert(not f.progressButton and not f.bar.progressButton)
host:SetTheme("fms")
host:Layout(1,false,"Remaining: 1")
state.progressTip="Review"
host:SetProgress(state,true)
local status=wow.find(function(o) return o.text=="Remaining: 1" and o:GetParent()==host.progressButton:GetParent() end)
assert(math.abs(status:GetCenter()-host.progressButton:GetCenter())<.01,"center progress on instrument subtitle")
host:SetDrawer(true)
host:SetProgress(state,true)
for _,edge in ipairs({"BOTTOM","TOP"}) do
    db.drawerAnchor,db.drawerDock,db.drawerY=edge,edge,0
    host.bar:Place()
    local count=wow.find(function(o) return o.text=="2 / 3" and o:GetParent()==host.bar end)
    assert(math.abs(count:GetTop()-host.bar.progressButton:GetTop())<.01,"undo must follow count after docking")
end
print("PASS: isolated icon context actions, completion colors and header actions")
