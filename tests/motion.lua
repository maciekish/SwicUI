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

-- A removed completed row remains visible as a non-interactive snapshot while
-- the rows below it close the gap, even when the viewport height is capped.
local done = host("Completion",12)
local gone = done.groups[1].rows[1]
local following = done.groups[1].rows[2]
local old = wow.find(function(o) return o.data==gone end)
local below = wow.find(function(o) return o.data==following end)
local oldY = below:GetTop()
table.remove(done.groups[1].rows,1)
local y = done.f:Layout(2,false,"")
done.f:Render(done.groups,{start=y,folds=done.folds,shrinking=true})
local ghost = wow.find(function(o) return o~=old and o.name and o.name:GetText()==gone.label and not o.data end)
assert(ghost:IsVisible() and ghost.icon:GetText()=="C", "completion snapshot must display a tick")
assert(not ghost.mouse and not ghost.action.mouse and not ghost.remove.mouse)
assert(below.data~=following or below:GetTop()==oldY)
done.view:Fire("OnUpdate",.1); done.f:Fire("OnUpdate",.1)
assert(ghost:GetAlpha()>0 and ghost:GetAlpha()<1)
done.view:Fire("OnUpdate",.2); done.f:Fire("OnUpdate",.2)
assert(not ghost:IsShown() and not done.view:GetScript("OnUpdate"))

-- A second completion preserves the first snapshot until its own timeout;
-- disappearing group headings fade too, and a normal redraw cancels both.
local fast = host("FastCompletion",2)
local function renderFast()
    local start=fast.f:Layout(2,false,"")
    fast.f:Render(fast.groups,{start=start,folds=fast.folds,shrinking=true})
end
local first,second = fast.groups[1].rows[1],fast.groups[1].rows[2]
table.remove(fast.groups[1].rows,1); renderFast(); tick(fast,.05)
local firstGhost=wow.find(function(o) return o.name and o.name:GetText()==first.label and not o.data end)
table.remove(fast.groups,1); renderFast()
local secondGhost=wow.find(function(o) return o.name and o.name:GetText()==second.label and not o.data end)
local heading=wow.find(function(o) return o.titleText and o.titleText:GetText()=="first" and not o.section end)
assert(firstGhost:IsShown() and secondGhost:IsShown() and not heading.mouse)
tick(fast,.16)
assert(not firstGhost:IsShown() and secondGhost:IsShown() and heading:IsShown())
fast.draw(); idle(fast)
assert(not secondGhost:IsShown() and not heading:IsShown())

-- A retained row must never be mistaken for an outgoing completion.
local kept = host("RetainedCompletion")
local retained=kept.groups[1].rows[1]
local start=kept.f:Layout(2,false,"")
kept.f:Render(kept.groups,{start=start,folds=kept.folds,shrinking=true})
assert(not kept.view:GetScript("OnUpdate"))
assert(wow.find(function(o) return o.data==retained end):IsShown())

-- Texture snapshots show the completion badge; reused snapshots reset their
-- alpha and cannot dispatch any of the original row actions.
local visual = {rows={{key="one",label="Picture",texture="Interface/Test"},
    {key="two",label="Other",texture="Interface/Test"}}, clicks=0}
local function drawVisual(shrink,completed)
    local start=visual.f:Layout(1,true,"")
    visual.f:Render({{key="items",name="Items",rows=visual.rows}},
        {start=start,compact=true,shrinking=shrink,completed=completed})
end
visual.f=UI.new({id="PictureCompletion",tabs={"Main","Settings"},settings=2,select=function() drawVisual() end,open=function() drawVisual() end,
    redraw=function() drawVisual() end,click=function() visual.clicks=visual.clicks+1 end},
    {enabled={drawer=true}})
drawVisual(); visual.f:Show()
table.remove(visual.rows,1); drawVisual(true)
local pictureGhost=wow.find(function(o) return o.name and o.name:GetText()=="Picture" and not o.data end)
assert(pictureGhost.picture:IsShown() and pictureGhost.tick:IsShown() and not pictureGhost.mouse)
visual.f.viewport:Fire("OnUpdate",.3); visual.f:Fire("OnUpdate",.3)
assert(not pictureGhost:IsShown())
table.remove(visual.rows,1); drawVisual(true)
assert(pictureGhost:IsShown() and pictureGhost:GetAlpha()==1 and pictureGhost.tick:IsShown())
visual.f.viewport:Fire("OnUpdate",.3); visual.f:Fire("OnUpdate",.3)
visual.rows={{key="gone",label="No longer applicable",texture="Interface/Test"}}
drawVisual()
table.remove(visual.rows,1); drawVisual(true,{})
assert(pictureGhost:IsShown() and not pictureGhost.tick:IsShown(),"inapplicable is not complete")
visual.f:Hide()
assert(not pictureGhost:IsShown() and not visual.f.viewport:GetScript("OnUpdate") and visual.clicks==0)

-- Insertion and a rapid reversal must not leave an outgoing copy on top.
local reverse = host("ReverseCompletion",2)
local revived = table.remove(reverse.groups[1].rows,1)
local function redrawReverse()
    local start=reverse.f:Layout(2,false,"")
    reverse.f:Render(reverse.groups,{start=start,folds=reverse.folds,shrinking=true})
end
redrawReverse(); tick(reverse,.05); reverse.f:Fire("OnUpdate",.05)
local oldGhost=wow.find(function(o) return o.name and o.name:GetText()==revived.label and not o.data end)
assert(oldGhost:IsShown())
table.insert(reverse.groups[1].rows,1,revived); redrawReverse()
local live=wow.find(function(o) return o.data==revived and o:IsShown() end)
assert(not oldGhost:IsShown(), "a returning row must replace its outgoing ghost")
assert(live:GetAlpha()<1, "incoming rows must fade in")
tick(reverse,.1); reverse.f:Fire("OnUpdate",.1)
assert(live:GetAlpha()>0 and live:GetAlpha()<1)
tick(reverse,.2); reverse.f:Fire("OnUpdate",.2)
assert(live:GetAlpha()==1); idle(reverse)

-- Insertion pushes existing rows down and the heading itself fades in. Mouse
-- targets are disabled until the transition completes; scrolling settles it.
local insert = host("InsertCompletion",12)
local prior=insert.header("last")
local priorY=prior:GetTop()
local newrow={key="new1",label="New check",on=true}
table.insert(insert.groups,1,{key="new",name="New group",rows={newrow}})
local insertStart=insert.f:Layout(2,false,"")
insert.f:Render(insert.groups,{start=insertStart,folds=insert.folds,shrinking=true})
local newHeader=insert.header("new")
local newLive=wow.find(function(o) return o.data==newrow and o:IsShown() end)
assert(newHeader:GetAlpha()==0 and newLive:GetAlpha()==0 and not newLive.mouse and not newHeader.mouse)
assert(near(prior:GetTop(),priorY), "retained rows and headings must not jump on insertion")
tick(insert,.05); insert.f:Fire("OnUpdate",.05)
assert(newHeader:GetAlpha()>0 and newLive:GetAlpha()>0 and prior:GetTop()<priorY)
insert.f:Fire("OnMouseWheel",-1)
assert(newLive:GetAlpha()==1 and newLive.mouse and newHeader.mouse)
idle(insert)

-- Two disappearing rows have independent snapshots and a returning group
-- replaces both snapshots while growing a compact drawer.
local multi = {rows={{key="m1",label="Multi one"},{key="m2",label="Multi two"}}}
local function drawMulti(shrink)
    local start=multi.f:Layout(1,true,"")
    local groups=#multi.rows>0 and {{key="multi",name="Multi",rows=multi.rows}} or {}
    multi.f:Render(groups,{start=start,compact=true,shrinking=shrink,completed=completed})
end
multi.f=UI.new({id="MultiDrawer",tabs={"Main","Settings"},settings=2,select=function() drawMulti() end,
    open=function() drawMulti() end,redraw=function() drawMulti() end}, {enabled={drawer=true}})
drawMulti(); multi.f:Show()
local m1,m2=multi.rows[1],multi.rows[2]
multi.rows={}; drawMulti(true)
local g1=wow.find(function(o) return o.name and o.name:GetText()==m1.label and not o.data and o:IsShown() end)
local g2=wow.find(function(o) return o.name and o.name:GetText()==m2.label and not o.data and o:IsShown() end)
assert(g1 and g2)
multi.f.viewport:Fire("OnUpdate",.04); multi.f:Fire("OnUpdate",.04)
local alpha=g1:GetAlpha()
multi.rows={m1,m2}; drawMulti(true)
local restored=wow.find(function(o) return o.data==m1 and o:IsShown() end)
assert(not g1:IsShown() and not g2:IsShown() and near(restored:GetAlpha(),alpha))
multi.f:Hide()
assert(restored:GetAlpha()==1 and not multi.f.viewport:GetScript("OnUpdate") and not multi.f:GetScript("OnUpdate"))
print("PASS: incoming, reversal, scroll cancellation and drawer motion")

-- A scroll cancels an outgoing snapshot, and a normal host redraw never
-- animates a newly inserted row even when its key matches a section key.
local cancel = host("ScrollGhost",12)
local removed=table.remove(cancel.groups[1].rows,1)
local cs=cancel.f:Layout(2,false,"")
cancel.f:Render(cancel.groups,{start=cs,folds=cancel.folds,shrinking=true})
local cg=wow.find(function(o) return o.name and o.name:GetText()==removed.label and not o.data and o:IsShown() end)
assert(cg)
cancel.f:Fire("OnMouseWheel",-1)
assert(not cg:IsShown()); idle(cancel)
local collision={key="last",label="Same as section",on=true}
table.insert(cancel.groups[1].rows,1,collision)
cancel.draw(); idle(cancel)
local cl=wow.find(function(o) return o.data==collision and o:IsShown() end)
assert(cl:GetAlpha()==1 and cl.mouse~=false)
