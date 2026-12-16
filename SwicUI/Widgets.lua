local _, UI = ...
local font, media = UI.media.."Inter.ttf", UI.media
local c = UI.colors
local gold, white, edge, field, night, dim = c.gold, c.white, c.edge, c.field, c.night, c.dim
local W = UI.width

function UI.widgets(opts)
    local L = opts.translate
    -- Keep the design sizes, not the rounded result of the previous zoom.
    local fonts, rules, symbols = {}, {}, {}
    local symbolFont = media .. "Symbols.ttf"
    local function sizeFont(region, size)
        fonts[region] = size
        region:SetFont(symbols[region] and symbolFont or font, PixelUtil.GetNearestPixelSize(size, region:GetParent():GetEffectiveScale(), 1), "")
    end

    local function sizeRule(line)
        rules[line] = true
        line:SetHeight(PixelUtil.GetNearestPixelSize(1, line:GetParent():GetEffectiveScale(), 1))
    end

    local function place(obj, x, y, w, h)
        obj:SetRoundLayoutToNearestPixel(true)
        obj:SetPoint("TOPLEFT", x, -y)
        obj:SetSize(w, h)
        return obj
    end

    local function fill(parent, x, y, w, h, color, layer)
        local t = place(parent:CreateTexture(nil, layer or "BACKGROUND"), x,y,w,h)
        if h == 1 then sizeRule(t) end
        t:SetColorTexture(unpack(color))
        return t
    end

    local function art(parent, name, x,y,w,h, color)
        local t = place(parent:CreateTexture(nil, "ARTWORK"), x,y,w,h)
        t:SetTexture(name)
        if color then t:SetVertexColor(unpack(color)) end
        return t
    end

    local function label(parent, x,y,w,h, size, color, align, text)
        local l = place(parent:CreateFontString(nil, "OVERLAY", "GameFontNormal"), x,y,w,h)
        sizeFont(l, size)
        l:SetJustifyH(align or "LEFT")
        l:SetWordWrap(false)
        l:SetTextColor(unpack(color))
        l:SetText(text or "")
        return l
    end

    -- TrueType outlines use the client's font rasterizer at the final pixel size.
    -- Extra room keeps the one-character labels from ellipsizing when rounded.
    local function symbol(parent, code, x,y,w,h, size, color, layer)
        local l = place(parent:CreateFontString(nil,"OVERLAY"), x-3,y-3,w+6,h+6)
        if layer then l:SetDrawLayer("OVERLAY",layer) end
        symbols[l] = true
        sizeFont(l, size)
        l:SetJustifyH("CENTER")
        l:SetJustifyV("MIDDLE")
        l:SetWordWrap(false)
        l:SetTextColor(unpack(color))
        l:SetText(code)
        return l
    end

    local function logo(parent,x,y,d)
        if opts.logo then return opts.logo(parent,x,y,d) end
        symbol(parent,"R",x,y,d,d,d,gold,1)
        symbol(parent,"N",x,y,d,d,d,{.85,.60,.32},2)
        symbol(parent,"F",x,y,d,d,d,{1,.95,.76},3)
        symbol(parent,"H",x,y,d,d,d,night,4)
    end

    local function button(parent, x,y,w,h, click)
        local b = place(CreateFrame("Button", nil, parent), x,y,w,h)
        fill(b,0,0,w,h,{.6,.76,1,.09},"HIGHLIGHT")
        b:SetScript("OnClick", click)
        b:SetScript("OnEnter", function(self)
            if not self.tip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.title or opts.title, unpack(gold))
            GameTooltip:AddLine(self.tip, .9,.93,1,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        end)
        return b
    end

    local function input(parent, x, width, numeric)
        local box = place(CreateFrame("EditBox", nil, parent), x,8,width,30)
        sizeFont(box, 13)
        box:SetTextColor(unpack(white))
        box:SetAutoFocus(false)
        box:SetNumeric(numeric)
        box:SetMaxLetters(numeric and 5 or 512)
        box:SetTextInsets(8,8,0,0)
        fill(box,0,0,width,30,field)
        fill(box,0,29,width,1,edge,"BORDER")
        return box
    end

    -- Use the same registration path as minimap collectors when available.
    -- Standalone clients still get a movable button without a library dependency.
    local function minimapButton(db, open)
        db.minimap = db.minimap or {minimapPos=220+opts.slot*24}
        local pos = db.minimap
        pos.hide = db.enabled.minimap == false
        local function click(_, key)
            if key == "RightButton" then open(opts.settings) else open() end
        end
        local function tooltip(tip)
            tip:SetText(opts.title, unpack(gold))
            tip:AddLine(L(opts.minimapTip), unpack(white))
        end
        local icons = LibStub and LibStub:GetLibrary("LibDBIcon-1.0", true)
        if icons then
            icons:Register(opts.id, {
                type="launcher", label=opts.title, icon=opts.icon,
                iconCoords={0,1,0,1}, OnClick=click, OnTooltipShow=tooltip,
            }, pos)
            return function(show)
                pos.hide = not show
                if show then icons:Show(opts.id) else icons:Hide(opts.id) end
            end
        end

        local b = CreateFrame("Button",opts.id.."MinimapButton",Minimap)
        b:SetSize(30,30)
        b:SetFrameLevel(Minimap:GetFrameLevel()+8)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:RegisterForDrag("LeftButton")
        logo(b,0,0,30)
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        local function position()
            if b:GetParent() ~= Minimap then return end
            local angle = math.rad(pos.minimapPos)
            b:ClearAllPoints()
            b:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*(Minimap:GetWidth()/2+5),
                math.sin(angle)*(Minimap:GetHeight()/2+5))
        end
        local function drag()
            local x,y = GetCursorPosition()
            local cx,cy = Minimap:GetCenter()
            local scale = Minimap:GetEffectiveScale()
            if not cx or not cy then return end
            pos.minimapPos = math.deg(math.atan2(y/scale-cy, x/scale-cx)) % 360
            position()
        end
        local function stop() b:SetScript("OnUpdate",nil) end
        b:SetScript("OnDragStart",function() GameTooltip:Hide(); b:SetScript("OnUpdate",drag) end)
        b:SetScript("OnDragStop",stop)
        b:SetScript("OnHide",stop)
        b:SetScript("OnClick",click)
        b:SetScript("OnEnter",function()
            GameTooltip:SetOwner(b,"ANCHOR_LEFT")
            tooltip(GameTooltip)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        Minimap:HookScript("OnSizeChanged",position)
        position()
        b:SetShown(not pos.hide)
        return function(show) b:SetShown(show) end
    end


    local function resize()
        for region,size in pairs(fonts) do sizeFont(region,size) end
        for line in pairs(rules) do sizeRule(line) end
    end
    return {place=place, fill=fill, art=art, label=label, symbol=symbol, logo=logo,
            button=button, input=input, minimap=minimapButton, resize=resize}
end

-- The host owns input validation and persistence. A focused item box can
-- receive links by drag/drop, paste, or the client's secure insertion hook.
function UI.editor(f,submit,cancel)
    local u, body, L = f.ui, f.body, f.options.translate
    local place, input, label, button, fill = u.place, u.input, u.label, u.button, u.fill
    local form = place(CreateFrame("Frame", nil, body),0,126,W,65)
    local link, quantity = input(form,14,216,false), input(form,237,58,true)
    local hint = label(form,16,40,354,20,11,dim)
    local placeholder = label(link,8,0,200,30,12,dim)
    local target = label(form,16,7,214,32,13,white)
    local save = button(form,302,8,68,30,function() submit() end)
    fill(save,0,0,68,30,gold)
    local saveText = label(save,0,0,68,30,13,night,"CENTER",L("Add"))
    link:SetScript("OnTextChanged", function(self) placeholder:SetShown(self:GetText()=="") end)
    local function insert(value)
        link:SetText(value)
        link:SetCursorPosition(0)
        quantity:SetFocus()
        quantity:HighlightText()
    end
    link:SetScript("OnReceiveDrag",function()
        local kind,id,value = GetCursorInfo()
        if kind == "item" then insert(value or tostring(id)); ClearCursor() end
    end)
    if ChatFrameUtil and ChatFrameUtil.InsertLink then
        hooksecurefunc(ChatFrameUtil, "InsertLink", function(value)
            if link:IsVisible() and link:HasFocus() and value and value:find("|Hitem:",1,true) then
                insert(value)
            end
        end)
    end
    for _, box in ipairs({link,quantity}) do
        box:SetScript("OnEnterPressed", function() submit() end)
        box:SetScript("OnEscapePressed", function() cancel() end)
        box:SetScript("OnTabPressed", function()
            if box == link then quantity:SetFocus(); quantity:HighlightText()
            elseif link:IsVisible() then link:SetFocus() end
        end)
    end

    form.link, form.quantity, form.target, form.hint = link, quantity, target, hint
    function form:Layout(y,editing)
        self:SetPoint("TOPLEFT",0,-y)
        link:SetShown(not editing)
        target:SetShown(editing)
        saveText:SetText(L(editing and "Save" or "Add"))
        placeholder:SetText(L("Paste a link or drop an item"))
    end
    return form
end
