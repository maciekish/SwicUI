local wow = dofile("tests/wow.lua")
local UI = wow.loadAddon("SwicUI","SwicUI")
local owner = CreateFrame("Button",nil,UIParent)
local previous = {}
owner.menuMixin = previous
local created = {}
function CreateFont(name)
    assert(not created[name],"font created twice")
    created[name] = CreateFrame("Font",nil,UIParent)
    return created[name]
end
local function attach(frame)
    return frame:CreateTexture()
end
local function same(a,b)
    for i=1,#b do assert(a[i]==b[i]) end
end
-- Model the native order: capture the owner style before population,
-- then acquire and initialize the popup after population.
MenuUtil = {}
function MenuUtil.GetElementText(entry) return entry.text end
function MenuUtil.TraverseMenu(root,visit)
    for _,entry in ipairs(root) do visit(entry) end
end
function MenuUtil.CreateContextMenu(anchor,generate)
    local style,root = anchor.menuMixin,{}
    function root:AddMenuAcquiredCallback(fn) self.acquired=fn end
    generate(anchor,root)
    assert(anchor.menuMixin==previous)
    local menu = CreateFrame("Frame",nil,UIParent)
    menu.AttachTexture = attach
    style.Generate(menu)
    local inset,pad = style.GetInset(menu),style.GetChildExtentPadding(menu)
    assert(inset.left>0 and inset.right>0 and inset.top>0 and inset.bottom>0 and pad.width>=0 and pad.height>=0)
    if root.acquired then root.acquired(menu) end
    -- Forever's AnchorRegionToCursor supplies offsets in UIParent units.
    menu:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",900,650)
    local ratio=menu:GetEffectiveScale()/UIParent:GetEffectiveScale()
    assert(menu:GetLeft()*ratio==900 and menu:GetTop()*ratio==650,"displaced from cursor")
    for _,entry in ipairs(root) do
        local frame = CreateFrame(entry.title and "Frame" or "Button",nil,menu)
        frame.AttachTexture = attach
        function frame:AttachFontString()
            local label = self:CreateFontString()
            function label:SetFont() error("Forbidden by the menu compositor") end
            function label:SetFontObject(font) self.font,self.fs=font:GetFont() end
            self.lastLabel=label
            return label
        end
        local label = frame:AttachFontString()
        function label:SetTextToFit(text)
            assert(self.font,"measure after applying font")
            self:SetText(text)
            self:SetWidth(self:GetUnboundedStringWidth())
        end
        frame.fontString = label
        if not entry.title then
            frame.highlight = attach(frame)
            function frame.highlight:SetBlendMode(mode) self.blend=mode end
            if entry.child then frame.arrow = attach(frame) end
        end
        local w,h = entry.paint(frame,entry,menu)
        assert(w>=label:GetUnboundedStringWidth()+(entry.child and 14 or 0) and h>=label.fs)
        assert(label.text==entry.text)
        entry.frame=frame
    end
    return menu,root
end
local function generate(anchor,root)
    assert(anchor==owner and anchor.menuMixin==previous)
    root[1]={title=true,text="Snooze: Consumable slots"}
    root[2]={text="10 minutes"}
    root[3]={text="Keep an item",child=true}
    root[4]={title=true,text="Припасы"}
    for _,entry in ipairs(root) do
        function entry:AddInitializer(fn) self.paint=fn end
    end
end
local function check(ui,scale)
    local theme,c=ui.theme,ui.theme.colors
    owner:SetScale(scale)
    local menu,root=ui.contextMenu(owner,generate)
    local bg = wow.find(function(f) return f.parent==menu and f.color and f.color[1]==c.night[1] end)
    same(bg.color,c.night)
    local art=0
    for _,o in ipairs(wow.frames) do
        if o.parent==menu and o.texture then
            assert(theme.artistic and o.texture==UI.media.."Ornaments\\"..theme.artistic)
            art=art+1
        end
    end
    assert(art==(theme.artistic and 4 or 0))
    for _,entry in ipairs(root) do
        local frame=entry.frame
        assert(frame.fontString.fs==math.floor(theme.sizes.name*scale+.5))
        same(frame.fontString.textColor,entry.title and c.gold or c.white)
        if not entry.title then
            assert(frame.fontString.font==theme.fonts.body)
            assert(frame.highlight.blend=="BLEND")
            same(frame.highlight.color,c.hover)
            if entry.child then
                assert(not frame.arrow:IsShown() and frame.lastLabel.font==theme.fonts.symbol)
                same(frame.lastLabel.textColor,c.gold)
            end
        end
    end
    assert(root[4].frame.fontString.font==theme.fonts.body)
    return root[1].frame.fontString
end
local a,b=UI.widgets({}),UI.widgets({},UI.resolveTheme("parchment",{}))
assert(a.contextMenu,"no themed context menus")
for _,id in ipairs({"default","HUNTER:art","fms","parchment","default:art","default"}) do
    UI.resolveTheme(id,{},a.theme)
    local title=check(a,.65)
    check(a,.75)
    check(a,1)
    local color=title.textColor[1]
    check(b,1.25)
    assert(title.textColor[1]==color and b.theme.id=="parchment")
end
print("PASS: owner-scoped context menu themes, fonts, highlights and scaling")
