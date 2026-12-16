local _, UI = ...
local c = UI.colors
local gold,mint,white,dim,edge,night = c.gold,c.mint,c.white,c.dim,c.edge,c.night
local W, ramp = UI.width, UI.ramp

-- A sibling, not a child of the window: Escape and ordinary close actions
-- can hide the whole panel without ever dismissing the bar.
local function drawerBar(ui,opts,db,layout,toggleDrawer)
    local fill,label,button,symbol = ui.fill,ui.label,ui.button,ui.symbol
    local L = opts.translate
    local bar = CreateFrame("Frame",opts.id.."Bar",UIParent)
    bar:Hide()
    bar:SetFrameStrata("MEDIUM")
    bar:SetRoundLayoutToNearestPixel(true)
    bar:SetScale(db.scalePercent/100)
    bar:SetSize(W,42)
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    fill(bar,-1,-1,W+2,44,edge)
    fill(bar,0,0,W,42,night,"BORDER")
    -- Crop the center of the full-height artwork without stretching it.
    local background = opts.drawerBackground or opts.background
    if background then
        local backdrop = ui.art(bar,background,0,0,W,42)
        backdrop:SetTexCoord(0,1,24/88,66/88)
    end
    ui.logo(bar,10,5,31)
    label(bar,50,0,132,40,14,gold,"LEFT",opts.brand)
    local count = label(bar,200,0,91,40,15,white,"RIGHT")
    local progress = fill(bar,0,40,W,2,mint,"ARTWORK")
    local settings = button(bar,302,0,40,40,function() opts.open(opts.settings) end)
    symbol(settings,"G",0,0,40,40,21,background and white or dim)
    local toggle = button(bar,343,0,40,40,toggleDrawer)
    local chevron = symbol(toggle,"D",0,0,40,40,18,gold)
    local function pointChevron()
        chevron:SetText(bar.expanded ~= bar.growsUp and "U" or "D")
    end
    function bar:Update(state,expanded)
        settings.tip = L("Settings")
        self.expanded = not not expanded
        pointChevron()
        local n = state.total-state.missing
        local separator = state.total >= 100 and "/" or " / "
        count:SetText(state.loading and "…" or state.total > 0 and n..separator..state.total or "")
        count:SetTextColor(unpack(n > 0 and n == state.total and mint or white))
        progress:SetShown(n > 0 and not state.loading)
        progress:SetWidth(math.max(1,W*n/math.max(1,state.total)))
    end
    function bar:Place()
        local scale = db.scalePercent/100
        self:SetScale(scale)
        -- Legacy top-left offsets counted downward from the top.
        local anchor = db.drawerAnchor or "TOPLEFT"
        local y = db.drawerAnchor and db.drawerY or -(db.drawerY or (42+opts.slot*54))
        self:ClearAllPoints()
        self:SetPoint(anchor,UIParent,anchor,(db.drawerX or 42)/scale,y/scale)
        local below = self:GetBottom()
        local above = UIParent:GetHeight()/scale-self:GetTop()
        self.growsUp = below < 600 and above > below
        self.room = self.growsUp and above or below
        pointChevron()
    end
    bar:SetScript("OnDragStart",function(self) self:StartMoving() end)
    bar:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        db.drawerAnchor,db.drawerX,db.drawerY = UI.snap(self)
        self:SetUserPlaced(false)
        layout()
    end)
    return bar
end


-- Offset only initial positions. Each host owns its saved anchors and can
-- still dock independently, including when another host is disabled.
local slots, nextSlot = {}, 0
local function identity(text) return text end

function UI.new(opts,db)
    assert(type(opts.id)=="string" and opts.id:match("^[%a_][%w_]*$"), "SwicUI: invalid window id")
    assert(not _G[opts.id.."Panel"] and not _G[opts.id.."Bar"], "SwicUI: window id already in use")
    opts.title = opts.title or opts.id
    opts.brand = opts.brand or opts.title
    opts.translate = opts.translate or identity
    opts.settings = opts.settings or 2
    assert(opts.tabs and opts.tabs[opts.settings] and opts.open and opts.select and opts.redraw,
        "SwicUI: provide tabs, settings, open, select and redraw")
    if not slots[opts.id] then
        slots[opts.id] = nextSlot
        nextSlot = (nextSlot+1)%6
    end
    opts.slot = slots[opts.id]
    db.enabled = db.enabled or {}
    db.scalePercent = UI.scalePercent(db.scalePercent)
    local ui, L = UI.widgets(opts), opts.translate
    local place,fill,button,label,symbol = ui.place,ui.fill,ui.button,ui.label,ui.symbol
    local f = CreateFrame("Frame", opts.id.."Panel", UIParent)
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetRoundLayoutToNearestPixel(true)
    f:SetScale(db.scalePercent/100)
    local slideDrawer
    local drawer = db.enabled.drawer ~= false
    local closing
    local position
    local bar = drawerBar(ui,opts,db,function()
        position()
        if f:IsShown() and not f:IsDeparting() then opts.redraw() end
    end,function()
        if f:IsShown() and not f:IsDeparting() and not closing then
            slideDrawer(f:GetHeight(),0)
        else opts.open(1) end
    end)
    position = function()
        -- Saved offsets are UIParent units even when the panel is scaled.
        local anchor, scale = db.anchor or "LEFT", f:GetScale()
        f:ClearAllPoints()
        f:SetClampedToScreen(not drawer)
        if drawer then
            bar:Place()
            if bar.growsUp then f:SetPoint("BOTTOM",bar,"TOP",0,0)
            else f:SetPoint("TOP",bar,"BOTTOM",0,0) end
        else
            f:SetPoint(anchor, UIParent, anchor, (db.x or (42+opts.slot*40))/scale, (db.y or (32-opts.slot*40))/scale)
        end
    end
    position()
    -- Escape closes floating panels, never a pinned drawer behind another UI.
    local function updateEscape()
        local name = opts.id.."Panel"
        for i,registered in ipairs(UISpecialFrames) do
            if registered == name then
                if drawer then table.remove(UISpecialFrames,i) end
                return
            end
        end
        if not drawer then UISpecialFrames[#UISpecialFrames+1] = name end
    end
    updateEscape()
    local function background(offset, color, layer)
        local tex = f:CreateTexture(nil, layer)
        tex:SetPoint("TOPLEFT", -offset, offset)
        tex:SetPoint("BOTTOMRIGHT", offset, -offset)
        tex:SetColorTexture(unpack(color))
        return tex
    end
    local shadow = background(3, {0,0,0,.48}, "BACKGROUND")
    shadow:SetShown(not drawer)
    background(1, edge, "BORDER")
    background(0, night, "ARTWORK")
    local body = CreateFrame("Frame", nil, f)
    body:SetAllPoints(f)
    local top = place(CreateFrame("Frame", nil, body), 0,0,W,88)
    top:EnableMouse(true)
    top:RegisterForDrag("LeftButton")
    local moving
    top:SetScript("OnDragStart", function() moving = true; f:StartMoving() end)
    local function stopMoving()
        if not moving then return end
        moving = false
        f:StopMovingOrSizing()
        db.anchor,db.x,db.y = UI.snap(f)
        f:SetUserPlaced(false)
        position()
    end
    top:SetScript("OnDragStop",stopMoving)
    if opts.background then ui.art(top,opts.background,0,0,W,88) end
    ui.logo(top,14,15,55)
    label(top,80,18,208,26,18,gold,"LEFT",opts.brand)
    local subtitle = label(top,80,46,210,20,13,white)
    local close = button(top,348,5,30,30,function() f:Hide() end)
    symbol(close,"X",4,4,22,22,18,white)
    local progressRail = fill(body,0,88,W,2,edge)
    local progress = fill(body,0,88,W,2,mint,"ARTWORK")

    local card
    function f:IsDeparting()
        return card and card:IsShown()
    end
    local function restore()
        closing = false
        f:SetScript("OnUpdate",nil)
        f:SetClipsChildren(false)
        if not f:IsDeparting() then return end
        card:Hide()
        f:SetAlpha(1)
        body:SetAlpha(1)
        body:SetClipsChildren(false)
        body:Show()
        position()
    end
    slideDrawer = function(from,to,shifts)
        closing = to == 0
        local t = 0
        local chrome = shifts and to-f.viewport:GetHeight()
        f:SetClipsChildren(true)
        f:SetHeight(math.max(1,from))
        if shifts then f.viewport:SetHeight(from-chrome) end
        f:SetScript("OnUpdate",function(_,elapsed)
            t = ramp(t+elapsed/.2)
            local left = (1-t)^3
            f:SetHeight(math.max(1,to+(from-to)*left))
            if shifts then
                f.viewport:SetHeight(f:GetHeight()-chrome)
                for _,s in ipairs(shifts) do s.obj:SetPoint("TOPLEFT",0,-s.y-s.delta*left) end
            end
            if t == 1 then
                if closing then f:Hide() else restore() end
            end
        end)
    end
    function f:Animate(factory,title,duration)
        local rate = duration and duration > 0 and 2.08/duration or 1
        stopMoving()
        restore()
        card = card or factory(f)
        card:Start(drawer,bar.growsUp)
        subtitle:SetText(title)
        progress:SetWidth(W)
        progress:SetShown(not drawer)
        body:SetClipsChildren(true)
        f:SetClipsChildren(drawer)
        local x,y = f:GetCenter()
        local height, t = f:GetHeight(), 0
        if not drawer then
            f:ClearAllPoints()
            f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
        end
        f:SetScript("OnUpdate",function(_,elapsed)
            t = t+elapsed*rate
            if t >= 2.08 then f:Hide(); return end
            local k = ramp(t/.36)
            local fold = k*k*(3-2*k)
            body:SetAlpha(1-ramp(t/.19))
            if t >= .19 then body:Hide() end
            f:SetSize(W+(card:GetWidth()-W)*fold,height+(card:GetHeight()-height)*fold)
            card:Fly(t)
            local lift = ramp((t-1.8)/.28)
            if drawer and lift > 0 then
                f:SetHeight(math.max(1,card:GetHeight()*(1-lift*lift)))
            elseif lift > 0 then
                f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y+66*lift*lift)
                f:SetAlpha(1-lift*lift)
            end
        end)
    end

    local tabs = {}
    local titles = opts.tabs
    local tabWidth = W/#titles
    for i, name in ipairs(titles) do
        local b = button(body, (i-1)*tabWidth,90,tabWidth,34, function() opts.select(i) end)
        b.caption = label(b,0,0,tabWidth,34,13,white,"CENTER",L(name))
        b.line = fill(b,15,32,tabWidth-30,2,gold)
        tabs[i] = b
    end
    local divider = fill(body,0,124,W,1,edge)

    local foot = CreateFrame("Frame", nil, body)
    foot:SetPoint("BOTTOMLEFT",0,0)
    foot:SetSize(W,38)
    fill(foot,0,0,W,1,edge)
    -- Preview the percentage on a stationary rail; resize only on release.
    local zoom = place(CreateFrame("Frame",nil,foot),0,1,W,37)
    local caption = label(zoom,16,0,86,36,13,white)
    local percent = label(zoom,310,0,58,36,14,gold,"RIGHT")
    local slider = place(CreateFrame("Frame",nil,zoom),102,2,202,32)
    slider:EnableMouse(true)
    fill(slider,5,15,192,3,edge)
    local active = fill(slider,5,15,1,3,gold,"BORDER")
    local knob = fill(slider,0,8,10,17,gold,"ARTWORK")
    local preview
    local function showScale(n)
        local x = (n-65)*192/60
        percent:SetText(n.."%")
        active:SetWidth(math.max(1,x))
        knob:SetPoint("TOPLEFT",x,-8)
    end
    local function resize()
        restore()
        f:SetScale(db.scalePercent/100)
        bar:SetScale(db.scalePercent/100)
        position()
        ui.resize()
        if f:IsShown() then opts.redraw() end
    end
    local function finishScale(save)
        slider:SetScript("OnUpdate",nil)
        local n = preview
        preview = nil
        if save and n and n ~= db.scalePercent then
            db.scalePercent = n
            resize()
        end
        showScale(db.scalePercent)
    end
    local function slide()
        if not IsMouseButtonDown("LeftButton") then finishScale(true); return end
        local x = GetCursorPosition()/slider:GetEffectiveScale() - slider:GetLeft()
        preview = UI.scalePercent(65 + (x-5)*60/192)
        showScale(preview)
    end
    slider:SetScript("OnMouseDown",function(_,key)
        if key == "RightButton" then preview = 75; finishScale(true)
        elseif key == "LeftButton" then slider:SetScript("OnUpdate",slide); slide() end
    end)
    slider:SetScript("OnMouseUp",function(_,key) if key == "LeftButton" then finishScale(true) end end)
    slider:SetScript("OnHide",function() finishScale(false) end)
    f:RegisterEvent("UI_SCALE_CHANGED")
    f:RegisterEvent("DISPLAY_SIZE_CHANGED")
    f:SetScript("OnEvent",resize)


    f.body, f.foot, f.ui, f.options, f.bar = body, foot, ui, opts, bar
    function f:Layout(tab,compact,text)
        close.tip = opts.closeTip and L(opts.closeTip)
        subtitle:SetText(text or "")
        local tabY = drawer and 0 or 90
        top:SetShown(not drawer)
        progressRail:SetShown(not drawer)
        divider:SetShown(not compact)
        divider:SetPoint("TOPLEFT",0,-tabY-34)
        foot:SetShown(not compact)
        for i, b in ipairs(tabs) do
            b:SetShown(not compact)
            b:SetPoint("TOPLEFT",(i-1)*tabWidth,-tabY)
            b.caption:SetText(L(titles[i]))
            b.caption:SetTextColor(unpack(i == tab and gold or dim))
            b.line:SetShown(i == tab)
        end
        zoom:SetShown(tab == opts.settings)
        caption:SetText(L("Scale"))
        showScale(preview or db.scalePercent)

        return compact and 0 or tabY+36
    end
    function f:SetDrawer(enabled)
        restore()
        drawer = enabled
        updateEscape()
        shadow:SetShown(not drawer)
        db.enabled.drawer = enabled
        position()
        bar:SetShown(enabled)
    end
    function f:SetProgress(state,expanded)
        bar:SetShown(drawer)
        if drawer then bar:Update(state,expanded) end
        progress:SetShown(not drawer and state.total > state.missing)
        progress:SetWidth(math.max(1,W*(state.total-state.missing)/math.max(1,state.total)))
    end
    function f:IsClosing() return closing end
    f.Restore = restore
    f.Slide = function(_,from,to,shifts) slideDrawer(from,to,shifts) end
    f:SetScript("OnHide",function()
        stopMoving()
        restore()
        f:ResetSearch()
        if opts.hidden then opts.hidden() end
    end)
    UI.attachList(f,db)
    function f:ResetPosition()
        if drawer then db.drawerAnchor,db.drawerX,db.drawerY = nil,nil,nil
        else db.x, db.y, db.anchor = nil, nil, nil end
        position()
    end
    return f
end
