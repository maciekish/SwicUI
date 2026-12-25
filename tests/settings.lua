local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
local active, scale, clicked, selectedVariant, artSelected
local function host(id, sidebar)
    local f
    local items = {{key=1,name="General"},{key=2,name="Short"},{key=3,name="Items",divider=true}}
    local function draw()
        local top = f:Layout(2,false,"Settings")
        if sidebar then f:Navigation(items,active) end
        local group = {key="rows",name="Settings",rows={}}
        for i=1,active==2 and 1 or 20 do group.rows[i]={key=i,label="Option "..i} end
        if active==1 then
            group.rows[1].preview=UI.themes[2]
            group.rows[1].variant=UI.variants and UI.variants[UI.themes[2].id] or UI.themes[1]
            group.rows[1].on=true
            group.rows[1].variantOn=artSelected
            group.rows[2].preview=UI.themes[1]
            group.rows[3].preview=UI.instrumentTheme
        end
        f:Render({group},{start=top,flat=true})
    end
    local function pick(key)
        active = key
        draw()
    end
    f=UI.new({id=id,tabs={"Main","Settings"},open=function(i) clicked=i end,
        click=function(_,_,variant) selectedVariant=variant end,
        select=pick,redraw=draw,sidebar=sidebar and pick or nil,standalone=not sidebar,
        scaleChanged=function(n) scale=n end},{enabled={drawer=false},anchor="CENTER",x=0,y=0})
    pick(1)
    f:Show()
    return f,items,draw
end
local main=host("Main")
local w,items,draw=host("Preferences",true)
assert(w:GetWidth()>main:GetWidth() and not w.bar:IsShown())
-- A deeply nested button in a checklist must stay below even the
-- background of Settings. Frame levels alone cannot guarantee that.
local function checkStack()
    assert(main:GetFrameStrata()=="HIGH" and w:GetFrameStrata()=="DIALOG",
        "working panels and Settings must use distinct strata")
    assert(main:IsToplevel() and w:IsToplevel(),"group each window's descendants")
    assert(main.viewport.child:GetFrameStrata()=="HIGH")
    assert(w.viewport.child:GetFrameStrata()=="DIALOG" and w.foot:GetFrameStrata()=="DIALOG")
    assert(main.bar:GetFrameStrata()=="MEDIUM")
end
checkStack()
local function nav(key) return wow.find(function(o) return o.navKey==key end) end
local entry=nav(2)
assert(entry:GetRight()<=w.viewport:GetLeft() and entry:GetLeft()>=w:GetLeft())
local height=w:GetHeight()
local card=wow.find(function(o) return o.data and o.data.preview and o:GetParent()==w.viewport.child end)
assert(card.sample:GetTexture()==UI.themes[2].drawerBackground and card.name.font==UI.themes[2].fonts.title)
assert(card.clean:IsShown() and card.art:IsShown() and card.selection:IsShown() and not card.art.selection:IsShown())
assert(card.clean:GetLeft()==card:GetLeft()+3 and card.art:GetRight()==card:GetRight()-3)
assert(card.clean:GetRight()+3==card.art:GetLeft())
assert(card.art.name:GetText()==card.name:GetText())
card.art:Click(); assert(selectedVariant==true)
artSelected=true; draw()
assert(not card.selection:IsShown() and card.art.selection:IsShown())
card.clean:Click(); assert(selectedVariant==false)
artSelected=false; draw()
assert(card.selection:IsShown() and not card.art.selection:IsShown())
assert(w:GetAlpha()<1)
w.body:Fire("OnUpdate",.05)
assert(w:GetAlpha()>0 and w:GetAlpha()<1)
entry:Click()
assert(w.viewport:GetScript("OnUpdate") and card:GetLeft()>=w.viewport:GetRight())
w.viewport:Fire("OnUpdate",.25)
assert(card:GetRight()==w.body:GetRight(),"reused option should regain the full row width")
assert(not card.sample:IsShown() and not card.clean:IsShown() and not card.art:IsShown() and card.name.font==w.theme.fonts.body and card.name:GetHeight()==20)
assert(active==2 and w:GetHeight()==height and not w.viewport:GetScript("OnUpdate"))
w.body:Fire("OnUpdate",.4)
assert(not w.body:GetScript("OnUpdate") and w:GetAlpha()==1)
local last=nav(3)
table.remove(items);draw()
assert(not last:IsVisible())
w:SetTheme("horde")
assert(w.theme.id=="horde" and main.theme.id=="default" and w:GetWidth()>main:GetWidth())
local slider=wow.find(function(o) return o:GetScript("OnMouseDown") and o:GetWidth()>100 and o:GetParent():GetParent()==w.foot end)
wow.mouse(slider:GetRight()*slider:GetEffectiveScale(),0,true)
slider:Fire("OnMouseDown","LeftButton")
slider:Fire("OnMouseUp","LeftButton")
assert(scale==125)
UIParent:SetSize(640,480)
w:Fire("OnEvent","DISPLAY_SIZE_CHANGED")
assert(w:GetWidth()*w:GetScale()<=640 and w:GetHeight()*w:GetScale()<=480)
w:Hide();w:Show()
main:SetDrawer(true)
checkStack()
main:SetDrawer(false)
checkStack()
w:Hide()
assert(not w.body:GetScript("OnUpdate") and w:GetAlpha()==1)
wow.find(function(o) return o.tip=="Settings" end):Click()
assert(clicked==2 and main:IsShown())
print("PASS: standalone window, fixed settings sidebar, fade, resize, localization and host isolation")
