local _, UI = ...

-- The menu compositor forbids SetFont on pooled strings. Share immutable
-- font objects by face and rounded size.
local menuFonts = {}
local function menuFont(face,size)
    local name = "SwicUIMenu"..face:match("(%w+)%.ttf$")..size
    if not menuFonts[name] then
        local font = CreateFont(name)
        font:SetFont(face,size,"")
        menuFonts[name] = font
    end
    return menuFonts[name]
end

local function contextMenu(theme,owner,generate)
    local c = theme.colors
    -- AnchorRegionToCursor uses UIParent units. Scale the contents, never
    -- the native menu frame, or the cursor and screen edges won't line up.
    local zoom = owner:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local size = math.floor(theme.sizes.name*zoom+.5)
    local height = math.floor(theme.metrics.headerHeight*zoom+.5)
    local style = {}
    function style:GetInset() return {left=6,right=6,top=6,bottom=6} end
    function style:GetChildExtentPadding() return {width=0,height=0} end
    function style:Generate()
        local rim = self:AttachTexture()
        rim:SetDrawLayer("BACKGROUND",-1)
        rim:SetColorTexture(unpack(theme.artistic and c.gold or c.edge))
        rim:SetAllPoints()
        local panel = self:AttachTexture()
        panel:SetDrawLayer("BACKGROUND",0)
        panel:SetColorTexture(unpack(c.night))
        panel:SetPoint("TOPLEFT",1,-1)
        panel:SetPoint("BOTTOMRIGHT",-1,1)
        if theme.artistic then
            for i,point in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do
                local corner = self:AttachTexture()
                local x,y = (i-1)%2,i>2 and 1 or 0
                corner:SetTexture(UI.media.."Ornaments\\"..theme.artistic)
                corner:SetTexCoord(x,1-x,y,1-y)
                corner:SetPoint(point,x*8-4,4-y*8)
                corner:SetSize(16,16)
            end
        end
    end
    local function paint(frame,entry)
        local label,text = frame.fontString,MenuUtil.GetElementText(entry)
        local face = theme.fonts.body
        if frame.highlight then
            frame.highlight:SetBlendMode("BLEND")
            frame.highlight:SetColorTexture(unpack(c.hover))
            if frame.arrow then
                frame.arrow:Hide()
                local chevron = frame:AttachFontString()
                chevron:SetFontObject(menuFont(theme.fonts.symbol,size))
                chevron:SetTextColor(unpack(c.gold))
                chevron:SetJustifyH("CENTER")
                chevron:SetPoint("RIGHT",-2,0)
                chevron:SetSize(height,height)
                chevron:SetText("V")
            end
        else
            if not theme.housing and not text:find("[\128-\255]") then
                face = theme.fonts.group or theme.fonts.title
            end
            local rule = frame:AttachTexture()
            rule:SetColorTexture(unpack(c.edge))
            rule:SetPoint("BOTTOMLEFT",6,0)
            rule:SetPoint("BOTTOMRIGHT",-6,0)
            rule:SetHeight(1)
        end
        label:SetFontObject(menuFont(face,size))
        label:SetTextColor(unpack(frame.highlight and c.white or c.gold))
        label:SetHeight(height)
        label:SetTextToFit(text)
        label:SetPoint("LEFT",6,0)
        return math.ceil(label:GetUnboundedStringWidth())+14+(frame.arrow and height or 0),height
    end
    local function decorate(entry) entry:AddInitializer(paint) end
    -- Forever snapshots menuMixin before population, including for
    -- submenus. Restore it before running any host code on the owner.
    local previous = owner.menuMixin
    owner.menuMixin = style
    return MenuUtil.CreateContextMenu(owner,function(anchor,root)
        owner.menuMixin = previous
        generate(anchor,root)
        MenuUtil.TraverseMenu(root,decorate)
    end)
end

function UI.widgets(opts,theme)
    theme = theme or UI.resolveTheme(nil,opts)
    local c, m = theme.colors, theme.metrics
    local white,field,edge = c.white,c.field,c.edge
    local labels, plates, artLayers, decorations = {}, {}, {}, {}
    local tip = UI.tooltip
    local L = opts.translate
    -- Keep the design sizes, not the rounded result of the previous zoom.
    local fonts, rules, symbols = {}, {}, {}
    local function native(value)
        return not tostring(value):find("[^a-zA-Z0-9 %%:%-%+%./<>()_]")
    end
    local function sizeFont(region, size)
        fonts[region] = size
        local face = symbols[region] and theme.fonts.symbol or theme.fonts[size] or theme.fonts.body
        if size == "barTitle" or size == "title" then
            face = theme.fonts.title
            if (theme.housing and not native(opts.brand)) or
                (theme.artistic and opts.brand and opts.brand:find("[\128-\255]")) then
                face = theme.fonts.body
            end
        end
        local units = theme.sizes[size] or size
        region:SetFont(face, PixelUtil.GetNearestPixelSize(units, region:GetParent():GetEffectiveScale(), 1), "")
    end

    local function sizeRule(line)
        rules[line] = true
        line:SetHeight(PixelUtil.GetNearestPixelSize(m.rule, line:GetParent():GetEffectiveScale(), 1))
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
        plates[t] = color
        t:SetColorTexture(unpack(color))
        return t
    end

    local function art(parent, name, x,y,w,h, color)
        local t = place(parent:CreateTexture(nil, "ARTWORK"), x,y,w,h)
        t:SetTexture(name)
        if color then t:SetVertexColor(unpack(color)) end
        return t
    end

    local function paintArt(t,kind)
        local path = (kind=="drawer" or kind=="crest") and theme.drawerBackground or theme.background
        t:SetTexture(path)
        t:SetShown(path ~= nil)
        if kind=="takeoff" then t:SetVertexColor(unpack(c.tint)) end
        t:SetTexCoord(unpack(theme.coords[kind]))
    end
    local function backdrop(parent,kind,x,y,w,h)
        -- Host logos use ARTWORK on the same rail. Texture creation
        -- order within a layer is not a reliable stacking order.
        local layer = kind=="crest" and "BACKGROUND" or "ARTWORK"
        local t = place(parent:CreateTexture(nil,layer),x,y,w,h)
        artLayers[t] = kind
        paintArt(t,kind)
        return t
    end

    -- Scope diagnostics to this host's real borders; picker cells are samples.
    local parts = {}
    local function bezel(frame,kind)
        local paint = UI.ornaments(frame,kind,opts,parts)
        decorations[#decorations+1] = paint
        paint(theme)
        return paint
    end

    -- The CDU has a restricted alphabet. Never pass markup, accented text or
    -- Cyrillic to an instrument face with missing glyphs.
    local function readout(l,role,value)
        if theme.housing then
            local font = native(value) and role or "input"
            local file = theme.fonts[font] or theme.fonts.body
            local size = PixelUtil.GetNearestPixelSize(theme.sizes[font],l:GetParent():GetEffectiveScale(),1)
            l:SetFont(file,size,"")
        end
        l:SetText(value)
    end

    local function label(parent, x,y,w,h, size, color, align, text)
        local l = place(parent:CreateFontString(nil, "OVERLAY", "GameFontNormal"), x,y,w,h)
        sizeFont(l, size)
        l:SetJustifyH(align or "LEFT")
        l:SetWordWrap(false)
        labels[l] = color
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
        labels[l] = color
        l:SetTextColor(unpack(color))
        l:SetText(code)
        return l
    end

    -- Mirror the ink, not a pair of centered text boxes. Sample inside the
    -- cell's edge pixels so texture filtering cannot pick up its neighbor.
    local cells = {["23"]=0, ["45"]=1, ["67"]=2, ["89"]=3}
    local function corners(parent)
        local size = math.floor(theme.sizes.corner*.405+.5)
        local left = parent:CreateTexture(nil,"OVERLAY")
        local right = parent:CreateTexture(nil,"OVERLAY")
        for _,t in ipairs({left,right}) do
            t:SetRoundLayoutToNearestPixel(true)
            t:SetTexture(UI.media.."Corners")
            t:SetSize(size,size)
        end
        local bottom
        local function paint()
            local cell = cells[theme.ornament]
            left:SetShown(cell~=nil)
            right:SetShown(cell~=nil)
            if not cell then return end
            local u,v = (32*cell+.5)/128, (32*cell+31.5)/128
            local a,b = .5/32,31.5/32
            if bottom then a,b = b,a end
            left:SetTexCoord(u,v,a,b)
            right:SetTexCoord(v,u,a,b)
            left:SetVertexColor(unpack(c.trim))
            right:SetVertexColor(unpack(c.trim))
        end
        local function position(up, x, inset)
            if bottom~=up then
                bottom = up
                left:ClearAllPoints()
                right:ClearAllPoints()
                paint()
            end
            left:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT",x or 0,0)
            right:SetPoint(up and "BOTTOMRIGHT" or "TOPRIGHT",-(inset or 0),0)
        end
        decorations[#decorations+1] = paint
        position(false)
        return position
    end

    local function logo(parent,x,y,d)
        if opts.logo then return opts.logo(parent,x,y,d) end
        symbol(parent,"R",x,y,d,d,d,c.gold,1)
        symbol(parent,"N",x,y,d,d,d,c.needle,2)
        symbol(parent,"F",x,y,d,d,d,c.facet,3)
        symbol(parent,"H",x,y,d,d,d,c.night,4)
    end

    local function button(parent, x,y,w,h, click)
        local b = place(CreateFrame("Button", nil, parent), x,y,w,h)
        fill(b,0,0,w,h,c.hover,"HIGHLIGHT"):SetAllPoints(b)
        b:SetScript("OnClick", click)
        b:SetScript("OnEnter", function(self)
            if not self.tip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.title or opts.title, unpack(tip.title))
            GameTooltip:AddLine(self.tip, tip.text[1],tip.text[2],tip.text[3],true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        end)
        return b
    end

    local function input(parent, x, width, numeric)
        local box = place(CreateFrame("EditBox", nil, parent), x,m.editInset,width,m.editHeight)
        sizeFont(box, "input")
        labels[box] = white
        box:SetTextColor(unpack(white))
        box:SetAutoFocus(false)
        box:SetNumeric(numeric)
        box:SetMaxLetters(numeric and 5 or 512)
        box:SetTextInsets(m.editInset,m.editInset,0,0)
        fill(box,0,0,width,m.editHeight,field)
        fill(box,0,m.editHeight-1,width,1,edge,"BORDER")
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
        local function tooltip(tooltipFrame)
            tooltipFrame:SetText(opts.title, unpack(tip.title))
            tooltipFrame:AddLine(L(opts.minimapTip), unpack(tip.text))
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
        b:SetSize(m.minimap,m.minimap)
        b:SetFrameLevel(Minimap:GetFrameLevel()+8)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:RegisterForDrag("LeftButton")
        logo(b,0,0,m.minimap)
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
    local function restyle()
        for label,color in pairs(labels) do label:SetTextColor(unpack(color)) end
        for plate,color in pairs(plates) do plate:SetColorTexture(unpack(color)) end
        for layer,kind in pairs(artLayers) do paintArt(layer,kind) end
        for _,paint in ipairs(decorations) do paint(theme) end
        resize()
    end
    return {theme=theme, parts=parts, readout=readout, restyle=restyle, backdrop=backdrop, corners=corners, bezel=bezel, place=place, fill=fill, art=art, label=label, symbol=symbol, logo=logo,
            button=button, input=input, minimap=minimapButton, resize=resize,
            contextMenu=function(owner,generate) return contextMenu(theme,owner,generate) end}
end

-- The host owns input validation and persistence. A focused item box can
-- receive links by drag/drop, paste, or the client's secure insertion hook.
function UI.editor(f,submit,cancel)
    local u, body, L = f.ui, f.body, f.options.translate
    local c,m = f.theme.colors,f.theme.metrics
    local gold,white,dim,night,W = c.gold,c.white,c.dim,c.night,m.width
    local place, input, label, button, fill = u.place, u.input, u.label, u.button, u.fill
    local form = place(CreateFrame("Frame", nil, body),0,0,W,m.formHeight-1)
    local link, quantity = input(form,m.formMargin,W-m.formMargin-154,false), input(form,W-147,58,true)
    local hint = label(form,m.padding,40,W-2*m.formMargin-2,20,"hint",dim)
    local placeholder = label(link,m.editInset,0,link:GetWidth()-2*m.editInset,m.editHeight,"placeholder",dim)
    local target = label(form,m.padding,7,W-170,32,"input",white)
    local save = button(form,W-68-m.formMargin,m.editInset,68,m.editHeight,function() submit() end)
    fill(save,0,0,68,m.editHeight,gold)
    local saveText = label(save,0,0,68,m.editHeight,"input",night,"CENTER",L("Add"))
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
