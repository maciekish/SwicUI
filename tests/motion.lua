local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")

local function host(id,extra)
    local a = {folds={},groups={},f=nil}
    local function section(key,count)
        local rows = {}
        for i=1,count do rows[i]={key=key..i,label=key..i,on=true} end
        return {key=key,name=key,rows=rows}
    end
    a.groups = {
        section("first",extra or 1),
        {key="parent",name="Parent",children={section("nested",2),section("sibling",1)}},
        section("last",extra or 1),
    }
    function a.draw()
        a.f:Restore()
        local y = a.f:Layout(2,false,"")
        a.f:Render(a.groups,{start=y,folds=a.folds})
    end
    a.f = UI.new({id=id,tabs={"Main","Settings"},open=a.draw,redraw=a.draw,select=a.draw},{})
    a.draw()
    a.f:Show()
    a.view = a.f.viewport
    function a.header(key)
        return wow.find(function(o)
            return o:GetParent()==a.view.child and o.section==key
        end)
    end
    return a
end
local function tick(a,t)
    a.view:Fire("OnUpdate",t)
end
local function idle(a)
    assert(not a.view:GetScript("OnUpdate") and not a.f:GetScript("OnUpdate"))
end
local function near(a,b)
    return math.abs(a-b)<.001
end

local a,b = host("Folding"),host("Other")
local parent,nested,sibling,last = a.header("parent"),a.header("nested"),a.header("sibling"),a.header("last")
local height,top = a.f:GetHeight(),nested:GetTop()
local siblingTop,lastTop = sibling:GetTop(),last:GetTop()
nested:Click()
assert(a.folds.nested and not b.folds.nested and a.f:GetHeight()==height)
tick(a,.09)
assert(near(a.f:GetHeight(),height-42) and near(nested:GetTop(),top))
assert(near(sibling:GetTop(),siblingTop+42) and near(last:GetTop(),lastTop+42))
assert(b.f:GetHeight()==height)
idle(b)

-- Halfway through a fold, a reversal must not jump to either endpoint.
nested:Click()
assert(near(a.f:GetHeight(),height-42) and not a.folds.nested)
tick(a,.09)
assert(near(a.f:GetHeight(),height-21))
tick(a,.10)
idle(a)
assert(a.f:GetHeight()==height and sibling:GetTop()==siblingTop)
nested:Click();tick(a,.2);idle(a)
assert(a.f:GetHeight()==height-84)
parent:Click();tick(a,.09)
assert(near(a.f:GetHeight(),height-84-43) and a.folds.parent)
tick(a,.10);idle(a)
assert(a.f:GetHeight()==height-170 and not nested:IsShown())
parent:Click();tick(a,.05)
assert(a.f:GetHeight()>height-170 and a.f:GetHeight()<height-84)
a.draw()
idle(a)
assert(a.f:GetHeight()==height-84 and a.folds.nested and a.header("nested")==nested)
parent:Click();tick(a,.05);a.f:Hide()
idle(a)
a.f:Show();a.draw()
assert(a.f:GetHeight()==height-170)
parent:Click();parent:Click()
idle(a)
assert(a.f:GetHeight()==height-170)

-- Rapid opposite clicks must not leave any old snapshot behind.
parent:Click();tick(a,.09)
for _,o in ipairs(wow.frames) do
    if o.remove and o:IsVisible() then assert(o.data, "stale row over a new expansion") end
end
tick(a,.1);idle(a)
a.groups[1].rows = {}
a.draw()
a.header("first"):Click();idle(a)
assert(a.folds.first)

local long = host("LongList",12)
long.f:Fire("OnMouseWheel",-9)
local scroll = long.view:GetVerticalScroll()
local anchor = long.header("parent")
local y = anchor:GetTop()
anchor:Click();tick(long,.09)
assert(long.view:GetVerticalScroll()==scroll and anchor:GetTop()==y)
long.f:Fire("OnMouseWheel",-1)
tick(long,.2);idle(long)
assert(long.view:GetVerticalScroll()==scroll+42)
long.f:Fire("OnMouseWheel",-999)
long.header("last"):Click();tick(long,.09)
assert(near(long.view:GetVerticalScroll(),long.view.child:GetHeight()-long.view:GetHeight()))
tick(long,.2);idle(long)
assert(near(long.view:GetVerticalScroll(),long.view.child:GetHeight()-long.view:GetHeight()))
long.header("last"):Click();tick(long,.05)
long.f:Slide(long.f:GetHeight(),0);tick(long,.02)
assert(not long.view:GetScript("OnUpdate") and long.f:IsClosing())
long.f:Fire("OnUpdate",.21);idle(long)
assert(not long.f:IsShown())
print("PASS: nested motion, fast reversal, scroll range, isolated hosts and interruption")
