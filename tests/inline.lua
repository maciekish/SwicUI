local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
local f, saved, count
local function row(key,n) return {key=key,label=key,goal=n,amount=n,max=100} end
local items = {row("a",10),row("b",20)}
local groups = {{key="First",name="First",rows=items},{key="Second",name="Second",rows={items[2]}}}
local function draw()
    f:Restore()
    local start = f:Layout(2,false,"")
    f:Render(groups,{start=start,folds={}})
end
local function commit(data,n)
    count = (count or 0)+1
    saved = data.key..":"..n
    draw()
end
f=UI.new({id="Amounts", tabs={"Main","Settings"},open=draw,select=draw,redraw=draw,
    commitAmount=commit, invalidAmount=function(max) return "1 to "..max end},{})
draw();f:Show()
local function second()
    return wow.find(function(o) return o.data and o.data.key=="b" and o.groupKey=="Second" end)
end
local function begin()
    local r = second()
    assert(r.modify:IsVisible(),"An amount must be editable")
    r.modify:Click()
    assert(f.inline.box:HasFocus() and f.inline.box:GetText()=="20")
    f.inline:Fire("OnUpdate",.12)
    assert(not f.inline:GetScript("OnUpdate"))
end
local height = f:GetHeight()
begin()
local field = f.inline.box
for _,invalid in ipairs({"","0","101","1.5","1e1"}) do
    field:SetText(invalid);field:Fire("OnEnterPressed")
    assert(not saved and field:HasFocus() and GameTooltip.line=="1 to 100")
end
field:SetText("77")
table.insert(items,1,row("inserted",4))
draw()
assert(field:GetText()=="77" and field:HasFocus())
assert(f.inline:GetTop()==second().modify:GetTop())
assert(f.inline:GetLeft()==second().modify:GetLeft())
f.inline.save:Click()
assert(saved=="b:77" and not field:HasFocus() and not f.inline:IsShown())
begin()
field:Fire("OnEscapePressed")
assert(not f.inline:IsShown() and second().modify:IsVisible() and count==1)
begin()
groups[2].rows[1].targetKey="different"
draw()
assert(not f.inline:IsShown() and not field:HasFocus())
field:Fire("OnEnterPressed")
assert(count==1)
begin()
groups[2].rows={}
draw()
assert(not f.inline:IsShown() and not field:HasFocus() and f:GetHeight()==height)
assert(f.inline:Begin(items[1],"First"))
field:SetText("3");field:Fire("OnEnterPressed")
assert(saved=="inserted:3" and count==2)
assert(not f.inline:Begin(items[1],"Second"))
for i=1,24 do items[#items+1] = row("extra"..i,i) end
draw()
assert(f.inline:Begin(items[1],"First"))
f:Fire("OnMouseWheel",-100)
assert(not field:HasFocus() and not f.inline:IsShown() and count==2)
f:Fire("OnMouseWheel",100)
assert(f.inline:Begin(items[1],"First"));f:Hide()
assert(not field:HasFocus() and not f.inline:GetScript("OnUpdate"))
print("PASS: inline validation, row reuse, shared keys, target changes, cancel and save")
