local _, UI = ...
local ramp = UI.ramp

-- Interpolate between true outline glyphs. Unlike rotating a texture these
-- remain pixel aligned at all scales; no update handler runs while idle.
local function turn(button,icon,frames,duration)
    local pos,from,target,elapsed = 0,0,0,0
    local function set(value)
        pos = value
        local i = math.floor(pos+.5)%#frames+1
        icon:SetText(frames:sub(i,i))
    end
    local function finish()
        button:SetScript("OnUpdate",nil)
        set(target)
    end
    local function tick(_,dt)
        elapsed = elapsed+dt
        local t = ramp(elapsed/duration)
        if t==1 then finish(); return end
        set(from+(target-from)*t*t*(3-2*t))
    end
    button:SetScript("OnHide",finish)
    return function(goal,snap)
        if not goal then
            pos = pos%#frames
            goal = #frames*2
        elseif goal==target and not snap then return end
        from,target,elapsed = pos,goal,0
        if snap or from==target then finish() else button:SetScript("OnUpdate",tick) end
    end
end

-- A sibling, not a child of the window: Escape and ordinary close actions
-- can hide the whole panel without ever dismissing the bar.
-- The bar's own OnUpdate belongs to host countdowns. Run only during
-- the dwell or a temporary peek, never while an ordinary drawer is open.
local function bindHover(f,bar,db,opts,settings,toggle)
    local driver = CreateFrame("Frame",nil,bar)
    bar.hoverDriver = driver
    local peek,elapsed = false,0
    function f:IsPeeking() return peek end
    function f:ClaimDrawer()
        local was = peek
        peek,elapsed = false,0
        driver:SetScript("OnUpdate",nil)
        return was
    end
    local function tick(_,dt)
        if peek then
            if not f:IsShown() or f:IsClosing() or f:IsDeparting() then
                f:ClaimDrawer()
            elseif bar:IsMouseOver() or f:IsMouseOver() or IsMouseButtonDown("LeftButton") then
                elapsed = 0
            else
                elapsed = elapsed+dt
                if elapsed>=.3 then
                    f:ClaimDrawer()
                    f:Slide(f:GetHeight(),0)
                end
            end
        elseif f:IsShown() or not bar:IsMouseOver() or db.enabled.expandOnHover==false
            or IsMouseButtonDown("LeftButton") then
            f:ClaimDrawer()
        else
            elapsed = elapsed+dt
            if elapsed>=.18 then
                peek,elapsed = true,0
                opts.open(1,true)
                if not f:IsShown() then f:ClaimDrawer() end
            end
        end
    end
    local function enter()
        if not f:IsShown() and db.enabled.expandOnHover~=false then
            driver:SetScript("OnUpdate",tick)
        end
    end
    -- Moving directly onto a button can bypass the parent's OnEnter.
    bar:HookScript("OnEnter",enter)
    settings:HookScript("OnEnter",enter)
    toggle:HookScript("OnEnter",enter)
    if bar.progressButton then bar.progressButton:HookScript("OnEnter",enter) end
    if bar.journalButton then bar.journalButton:HookScript("OnEnter",enter) end
    bar:HookScript("OnHide",function() f:ClaimDrawer() end)
end

local function drawerBar(f,ui,opts,db,layout,toggleDrawer)
    local fill,label,button,symbol = ui.fill,ui.label,ui.button,ui.symbol
    local m,c = ui.theme.metrics,ui.theme.colors
    local W,H,B = m.width,m.drawerHeight,m.drawerButton
    local L = opts.translate
    local bar = CreateFrame("Frame",opts.id.."Bar",UIParent)
    bar:Hide()
    bar:SetFrameStrata("MEDIUM")
    bar:SetRoundLayoutToNearestPixel(true)
    bar:SetScale(db.scalePercent/100)
    bar:SetSize(W,H)
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    local outline = fill(bar,-m.frame,-m.frame,W+2*m.frame,H+2*m.frame,c.edge)
    outline:SetPoint("BOTTOMRIGHT",m.frame,-m.frame)
    local sw,sh = m.sideWidth,m.sideHeight+(opts.journalClick and B or 0)
    local railCase = ui.place(bar:CreateTexture(nil,"BACKGROUND"),0,0,sw,sh)
    railCase:SetTexture(UI.instrumentTheme.housing.texture)
    railCase:SetTexCoord(0,76/256,58/256,70/256)
    railCase:Hide()
    local plate = fill(bar,0,0,W,H,c.night,"BORDER")
    -- Only the expanded horizontal bar bridges the transparent cutouts
    -- to the panel beneath it. A collapsed frame keeps its outer silhouette.
    local bridge = fill(bar,0,0,1,2,c.night,"BORDER")
    bridge:Hide()
    local sky = ui.backdrop(bar,"drawer",0,0,W,H)
    ui.bezel(bar,"bar")
    local housing = UI.housing(bar)
    local trim = ui.place(CreateFrame("Frame",nil,bar),0,0,W,H)
    local placeTrim = ui.corners(trim)
    ui.logo(trim,m.barInset,math.ceil((H-m.drawerLogo)/2)-1,m.drawerLogo)
    local gearX = W-2*B-2
    local countX = opts.journalClick and gearX-B-72 or gearX-102
    local countWidth = opts.journalClick and 68 or 91
    local titleWidth = countX-m.barTitleInset-2
    local brand = label(bar,m.barTitleInset,0,titleWidth,B,"barTitle",c.gold,"LEFT",opts.brand)
    local count = label(bar,countX,0,countWidth,B,"count",c.white,"RIGHT")
    local progress = fill(bar,0,H-m.progress,W,m.progress,c.mint,"OVERLAY")
    -- A portrait crop, not a rotated title. Leave the middle of the rail
    -- available as a drag handle and keep both controls at full hit size.
    local rail = ui.place(CreateFrame("Frame",nil,bar),0,0,sw,sh)
    rail:Hide()
    ui.backdrop(rail,"crest",0,0,sw,m.crestHeight)
    local placeRailTrim = ui.corners(rail)
    ui.logo(rail,(sw-m.sideLogo)/2,m.barInset,m.sideLogo)
    local done = label(rail,0,m.sideDoneY,sw,m.sideCountH,"railCount",c.white,"CENTER")
    local total = label(rail,0,m.sideTotalY,sw,m.sideCountH,"railTotal",c.dim,"CENTER")
    local rule = fill(rail,(sw-m.sideRule)/2,m.sideTotalY-2,m.sideRule,1,c.gold,"ARTWORK")
    local vertical = fill(rail,0,0,m.progress,sh,c.mint,"OVERLAY")
    if opts.progressClick then
        bar.progressButton = button(bar,0,0,countWidth,B,opts.progressClick)
        bar.progressButton:Hide()
    end
    if opts.journalClick then
        local journal = button(bar,gearX-B,0,B,B,opts.journalClick)
        journal.tip = L("Open journal")
        ui.bezel(journal,"button")
        if opts.journalIcon then
            opts.journalIcon(journal)
        else
            -- Draw the pages and cover from the spine out. An existing client
            -- can keep its old symbol font after /reload and show a box instead.
            local mid = B/2
            for _,side in ipairs({-1,1}) do
                local function ink(x,y,w,h)
                    fill(journal,mid+(side<0 and -x-w or x),mid+y,w,h,c.white,"ARTWORK")
                end
                ink(1,-6,7,10)
                ink(3,-7,5,3)
                ink(1,3,3,2)
                ink(9,-5,1.5,12)
                ink(4,5.5,6,1.5)
                ink(0,6.5,5,1.5)
            end
        end
        bar.journalButton = journal
    end
    local spin
    local settings = button(bar,gearX,0,B,B,function()
        spin()
        opts.open(opts.settings)
    end)
    ui.bezel(settings,"button")
    local gear = symbol(settings,"G",0,0,B,B,"gear",c.white)
    spin = turn(settings,gear,"Gopqrstu",.32)
    local toggle = button(bar,W-B-1,0,B,B,toggleDrawer)
    ui.bezel(toggle,"button")
    local chevron = symbol(toggle,"D",0,0,B,B,"chevron",c.gold)
    local flip = turn(toggle,chevron,"DabcdefgVhijklmnU#$%&=JL!",.20)
    function bar:PointChevron(expanded,snap)
        self.expanded = not not expanded
        local join = self.expanded and not self.side and ui.theme.artistic
        bridge:SetShown(not not join)
        if join then
            local depth = ui.theme.frame.rim
            bridge:SetSize(W+4, depth)
            bridge:SetPoint("TOPLEFT",depth-2,self.growsUp and 0 or depth-self:GetHeight())
        end
        if self.caseTop then
            housing(not self.side and ui.theme.housing,self.caseTop,self.caseBottom,true,nil,not self.expanded)
        end
        if self.side then
            flip((self.side=="LEFT")==self.expanded and 24 or 8,snap)
        else
            flip(self.expanded ~= self.growsUp and 16 or 0,snap)
        end
    end
    local inset = 0
    function bar:SetMeter(fraction)
        local ratio = math.max(0,math.min(1,fraction))
        self.ratio = ratio
        progress:SetShown(ratio>0 and not bar.side and not ui.theme.housing)
        vertical:SetShown(ratio>0 and bar.side~=nil)
        if bar.side then
            local pad = ratio>0 and m.progress or 0
            placeRailTrim(false,bar.side=="RIGHT" and pad or 0,bar.side=="LEFT" and pad or 0)
            local height = math.max(1,sh*ratio)
            vertical:SetPoint("TOPLEFT",bar.side=="LEFT" and sw-m.progress or 0,height-sh)
            vertical:SetSize(m.progress,height)
        else
            progress:ClearAllPoints()
            if bar.growsUp then progress:SetPoint("TOPLEFT",inset,-inset)
            else progress:SetPoint("BOTTOMLEFT",inset,inset) end
            progress:SetSize(math.max(1,W*ratio),m.progress)
        end
    end
    function bar:Update(state,expanded)
        settings.tip = L("Settings")
        self:PointChevron(expanded)
        local n = state.total-state.missing
        local separator = state.total >= 100 and "/" or " / "
        local hasTotal = state.total > 0
        count:SetText(state.loading and "…" or (hasTotal or state.showEmpty) and n..separator..state.total or "")
        if self.progressButton then
            self.progressButton.tip = state.progressTip
            self.progressButton:SetShown(state.progressTip~=nil)
        end
        self.complete = n > 0 and n == state.total
        self:RefreshTheme()
        -- Keep the legacy rail when the host has no empty-state preference.
        local show = not state.loading and (hasTotal or state.showEmpty~=false)
        done:SetText(state.loading and "…" or show and tostring(n) or "")
        total:SetText(show and tostring(state.total) or "")
        rule:SetShown(show)
        self:SetMeter(not state.hideProgress and not state.loading and n/math.max(1,state.total) or 0)
    end
    function bar:RefreshTheme()
        if self.side then sky:Hide() end
        if ui.theme.housing then ui.readout(count,"readout",count:GetText() or "") end
        local tint = self.progressButton and self.progressButton.tip and c.gold or self.complete and c.mint or c.white
        count:SetTextColor(unpack(tint))
        done:SetTextColor(unpack(tint))
    end
    function bar:Place()
        local scale = db.scalePercent/100
        self:SetScale(scale)
        -- Legacy top-left offsets counted downward from the top.
        local anchor = db.drawerAnchor or "TOPLEFT"
        local dock = db.drawerDock or anchor
        self.side = opts.sideDrawers and (dock=="LEFT" or dock=="RIGHT") and dock or nil
        local side = self.side~=nil
        local case = not side and ui.theme.housing
        inset = ui.theme.artistic and ui.theme.frame.rim or 0
        local rim,cap = case and case.rim or inset,case and case.cap or 0
        local width,height = (side and sw or W)+2*rim,(side and sh or H+cap)+2*inset
        self:SetSize(width,height)
        outline:SetShown(inset==0)
        -- Let the silhouette show through, backing just the inner lip.
        local lip = inset>0 and inset-2 or (side and ui.theme.housing and 5 or 0)
        railCase:SetShown(side and ui.theme.housing~=nil)
        railCase:SetSize(width,height)
        plate:SetPoint("TOPLEFT",lip,-lip)
        plate:SetSize(width-2*lip,height-2*lip)
        sky:SetPoint("TOPLEFT",inset,-inset)
        rail:SetPoint("TOPLEFT",inset,-inset)
        trim:SetPoint("TOPLEFT",inset,-inset)
        sky:SetShown(not side and ui.theme.drawerBackground~=nil)
        trim:SetShown(not side and not case)
        brand:SetShown(not side)
        count:SetShown(not side)
        rail:SetShown(side)
        if self.progressButton then
            local b = self.progressButton
            b:ClearAllPoints()
            if side then
                b:SetPoint("TOPLEFT",inset,-inset-m.sideDoneY)
                b:SetSize(sw,m.sideTotalY-m.sideDoneY+m.sideCountH)
            else
                b:SetAllPoints(count)
            end
        end
        if side then
            if self.journalButton then self.journalButton:SetPoint("TOPLEFT",inset+(sw-B)/2,3*B+m.sideBottom-sh-inset) end
            settings:SetPoint("TOPLEFT",inset+(sw-B)/2,2*B+m.sideBottom-sh-inset)
            toggle:SetPoint("TOPLEFT",inset+(sw-B)/2,B+m.sideBottom-sh-inset)
        end
        local y = db.drawerAnchor and (db.drawerY or 0) or -(db.drawerY or (H+opts.slot*(H+12)))
        self:ClearAllPoints()
        if side then
            local limit = math.max(0,(UIParent:GetHeight()/scale-height)/2)
            self:SetPoint(self.side,UIParent,self.side,0,math.max(-limit,math.min(limit,y/scale)))
        else
            self:SetPoint(anchor,UIParent,anchor,(db.drawerX or 42)/scale,y/scale)
        end
        local below = self:GetBottom()
        local above = UIParent:GetHeight()/scale-self:GetTop()
        self.growsUp = not side and (dock=="BOTTOM" or (below < 600 and above > below))
        -- The inlays belong on the outer edge, opposite the drawer seam.
        placeTrim(self.growsUp)
        self.room = side and UIParent:GetHeight()/scale or (self.growsUp and above or below)
        local y0 = inset+(self.growsUp and 0 or cap)
        self.caseTop,self.caseBottom = y0,cap-y0
        housing(case,y0,cap-y0,true,nil,not self.expanded)
        if not side then
            if self.journalButton then self.journalButton:SetPoint("TOPLEFT",rim+gearX-B,-y0) end
            settings:SetPoint("TOPLEFT",rim+gearX,-y0)
            toggle:SetPoint("TOPLEFT",rim+W-B-1,-y0)
            brand:SetText(case and opts.brand:gsub(" ","") or opts.brand)
            brand:SetJustifyH(case and "CENTER" or "LEFT")
            brand:SetPoint("TOPLEFT",case and rim+81 or inset+m.barTitleInset,-y0)
            brand:SetWidth(case and W-162-(opts.journalClick and B or 0) or titleWidth)
            count:SetPoint("TOPLEFT",case and rim+8 or inset+countX,-y0)
            count:SetJustifyH(case and "LEFT" or "RIGHT")
        end
        self:SetMeter(self.ratio or 0)
        self:PointChevron(self.expanded,true)
    end
    if opts.hoverExpand then bindHover(f,bar,db,opts,settings,toggle) end
    bar:SetScript("OnDragStart",function(self) self:StartMoving() end)
    bar:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        db.drawerAnchor,db.drawerX,db.drawerY = UI.snap(self)
        local a = db.drawerAnchor
        -- Corners use the horizontal edge so the panel grows up or down.
        db.drawerDock = a:match("^TOP") or a:match("^BOTTOM") or (a~="CENTER" and a or nil)
        self:SetUserPlaced(false)
        layout()
    end)
    return bar
end


local function navigation(f,ui,opts,top)
    local m,c = ui.theme.metrics,ui.theme.colors
    local width,pad = m.sidebarWidth,m.padding
    local rail = ui.place(CreateFrame("Frame",nil,f.body),-width,top,width,m.settingsHeight-top)
    ui.fill(rail,width-1,0,1,m.settingsHeight-top,c.edge)
    local entries = {}
    local function pick(self) opts.sidebar(self.navKey) end
    function f:Navigation(items,active)
        self.listPage,self.listOrder=nil,nil
        local y = pad/2
        for i,item in ipairs(items) do
            local b = entries[i]
            if not b then
                b = ui.button(rail,0,0,width-1,m.navHeight,pick)
                b.plate = ui.fill(b,0,0,width-1,m.navHeight,c.field)
                b.mark = ui.fill(b,0,0,m.progress,m.navHeight,c.gold,"BORDER")
                b.title = ui.label(b,pad,0,width-2*pad,m.navHeight,"tab",c.white)
                b.divider = ui.fill(b,pad,-pad/2,width-2*pad,1,c.edge)
                entries[i] = b
            end
            if item.divider then y = y+pad end
            b.navKey = item.key
            local chosen = item.key==active
            if chosen then self.listPage,self.listOrder=active,i end
            b:SetPoint("TOPLEFT",0,-y)
            b.divider:SetShown(not not item.divider)
            b.mark:SetShown(chosen)
            b.plate:SetShown(chosen)
            b.title:SetText(opts.translate(item.name))
            b.title:SetTextColor(unpack(chosen and c.gold or c.white))
            b:Show()
            y = y+m.navHeight
        end
        for i=#items+1,#entries do entries[i]:Hide() end
    end
    -- Fade the independent dialog, not the anchored drawer behind it.
    local function stop()
        f.body:SetScript("OnUpdate",nil)
        f:SetAlpha(1)
    end
    f:HookScript("OnShow",function()
        local t = 0
        f:SetAlpha(0)
        f.body:SetScript("OnUpdate",function(_,dt)
            t = ramp(t+dt/.16)
            f:SetAlpha(1-(1-t)^2)
            if t==1 then stop() end
        end)
    end)
    f:HookScript("OnHide",stop)
end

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
    if not opts.sidebar and not slots[opts.id] then
        slots[opts.id] = nextSlot
        nextSlot = (nextSlot+1)%6
    end
    opts.slot = slots[opts.id] or 0
    db.enabled = db.enabled or {}
    db.scalePercent = UI.scalePercent(db.scalePercent)
    local theme = UI.resolveTheme(db.theme,opts)
    local m,c = theme.metrics,theme.colors
    local side = opts.sidebar and m.sidebarWidth or 0
    local W,H = m.width+side,opts.sidebar and m.settingsHeader or m.windowHeaderHeight
    local function outerWidth() return W + (theme.frame and theme.frame.rim*2 or 0) end
    local function scale()
        local n = db.scalePercent/100
        if opts.sidebar then
            n = math.min(n,(UIParent:GetWidth()-16)/outerWidth(),(UIParent:GetHeight()-16)/(m.settingsHeight+(theme.frame and theme.frame.cap*2 or 0)))
        end
        return n
    end
    local gold,mint,white,dim,edge,night = c.gold,c.mint,c.white,c.dim,c.edge,c.night
    local ui, L = UI.widgets(opts,theme), opts.translate
    local place,fill,button,label,symbol = ui.place,ui.fill,ui.button,ui.label,ui.symbol
    local f = CreateFrame("Frame", opts.id.."Panel", UIParent)
    f:Hide()
    -- Keep the entire Settings surface above the deepest working row.
    -- WoW groups a top-level window's descendants and raises it on focus
    -- within its own stratum, without manual frame-level bookkeeping.
    f:SetFrameStrata(opts.sidebar and "DIALOG" or "HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetRoundLayoutToNearestPixel(true)
    f:SetScale(scale())
    local slideDrawer
    local drawer = not opts.sidebar and db.enabled.drawer ~= false
    local closing
    local position
    local bar = drawerBar(f,ui,opts,db,function()
        position()
        if f:IsShown() and not closing and not f:IsDeparting() then opts.redraw() end
    end,function()
        if f.ClaimDrawer and f:ClaimDrawer() then return end
        if f:IsShown() and not f:IsDeparting() and not closing then
            slideDrawer(f:GetHeight(),0)
        else opts.open(1) end
    end)
    local function alignSide()
        if not drawer or not bar.side then return end
        local cy = bar:GetBottom()+bar:GetHeight()/2
        local half = f:GetHeight()/2
        local highest = UIParent:GetHeight()/db.scalePercent*100-half
        local y = math.max(half,math.min(cy,highest))
        f:SetPoint(bar.side,bar,bar.side=="LEFT" and "RIGHT" or "LEFT",0,y-cy)
    end
    local housing = UI.housing(f)
    local rim,cap,base = 0,0,0
    local caseRows = {}
    local function caseSize()
        alignSide()
        housing(theme.housing,cap,base,false,caseRows)
    end
    function f:SetHousingRows(rows)
        caseRows = rows
        caseSize()
    end
    f:SetScript("OnSizeChanged",caseSize)
    local function background(offset, color, layer)
        local tex = f:CreateTexture(nil, layer)
        tex:SetRoundLayoutToNearestPixel(true)
        tex:SetPoint("TOPLEFT", -offset, offset)
        tex:SetPoint("BOTTOMRIGHT", offset, -offset)
        tex:SetColorTexture(unpack(color))
        return tex
    end
    local shadow = background(m.shadow, c.shadow, "BACKGROUND")
    shadow:SetShown(not drawer)
    local border = background(m.frame, edge, "BORDER")
    local canvas = background(0, night, "ARTWORK")
    position = function()
        -- Saved offsets are UIParent units even when the panel is scaled.
        local anchor, scale = db.anchor or "LEFT", f:GetScale()
        f:ClearAllPoints()
        f:SetClampedToScreen(not drawer)
        local join
        if drawer then
            bar:Place()
            join = bar.side or (bar.growsUp and "BOTTOM" or "TOP")
            if bar.side then alignSide()
            else
                -- Follow both snapped corners; a second center can round a pixel away.
                local other = bar.growsUp and "TOP" or "BOTTOM"
                f:SetPoint(join.."LEFT",bar,other.."LEFT",0,0)
                f:SetPoint(join.."RIGHT",bar,other.."RIGHT",0,0)
            end
        else
            f:SetPoint(anchor, UIParent, anchor, (db.x or (42+opts.slot*40))/scale, (db.y or (32-opts.slot*40))/scale)
        end
        -- The panel draws above the bar. Keep the shared edge off its meter.
        border:SetPoint("TOPLEFT",join=="LEFT" and 0 or -m.frame,join=="TOP" and 0 or m.frame)
        border:SetPoint("BOTTOMRIGHT",join=="RIGHT" and 0 or m.frame,join=="BOTTOM" and 0 or -m.frame)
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
    local paintFrame = ui.bezel(f,"window")
    -- The border extends a pixel beyond the panel. Crop moving contents,
    -- not that outer pixel, so it stays visible all the way through a slide.
    local clip = CreateFrame("Frame",nil,f)
    clip:SetAllPoints(f)
    local body = CreateFrame("Frame", nil, clip)
    body:SetPoint("TOPLEFT",side,0)
    body:SetPoint("BOTTOMRIGHT",0,0)
    local top = place(CreateFrame("Frame", nil, body), -side,0,W,H)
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
    ui.backdrop(top,opts.sidebar and "drawer" or "window",0,0,W,H)
    ui.corners(top)
    local logo = place(CreateFrame("Frame",nil,top),0,0,W,H)
    ui.logo(logo,m.logoInset,math.floor((H-m.logo)/2)-1,m.logo)
    local title = label(top,m.titleInset,H/2-26,W-m.titleInset-96,26,"title",gold,"LEFT",opts.brand)
    local subtitle = label(top,m.titleInset,H/2+2,W-m.titleInset-94,20,"subtitle",white)
    if opts.progressClick then
        f.progressButton = button(top,0,0,1,20,opts.progressClick)
        f.progressButton:Hide()
    end
    local close = button(top,W-m.closeButton-6,5,m.closeButton,m.closeButton,function() f:Hide() end)
    ui.bezel(close,"button")
    symbol(close,"X",4,4,m.closeButton-8,m.closeButton-8,"close",white)
    local gear
    if opts.standalone then
        local spin
        gear = button(top,W-2*m.closeButton-12,5,m.closeButton,m.closeButton,function()
            spin()
            opts.open(opts.settings)
        end)
        ui.bezel(gear,"button")
        spin = turn(gear,symbol(gear,"G",0,0,m.closeButton,m.closeButton,"close",white),"Gopqrstu",.32)
    end
    local progressRail = fill(body,-side,H,W,m.progress,edge)
    local progress = fill(body,0,H,W,m.progress,mint,"OVERLAY")
    progress:Hide()

    -- The outer frame includes the entire case, so snapping, clipping and
    -- drag limits operate on the physical edge, not on the display glass.
    local function fitBody()
        body:ClearAllPoints()
        body:SetPoint("TOPLEFT",side+rim,-cap)
        body:SetPoint("BOTTOMRIGHT",-rim,base)
    end
    local function fitCase()
        local case = theme.housing
        local horizontal = drawer and not bar.side
        local frame = theme.frame
        local join = horizontal and theme.artistic and (bar.growsUp and 2 or 1) or nil
        if join ~= f.joinEdge then
            f.joinEdge = join
            paintFrame(theme)
        end
        rim = frame and frame.rim or 0
        cap = frame and (not horizontal or bar.growsUp) and frame.cap or 0
        base = frame and (not horizontal or not bar.growsUp) and frame.cap or 0
        -- Keep the canvas behind the uninterrupted inner lip. An exposed
        -- rectangular canvas would fill the spaces between leaves or blades.
        local cut = theme.artistic and rim-2 or 0
        canvas:SetPoint("TOPLEFT",cut,cap>0 and -cut or 0)
        canvas:SetPoint("BOTTOMRIGHT",-cut,base>0 and cut or 0)
        border:SetShown(not theme.artistic)
        shadow:SetShown(not drawer and not theme.artistic)
        f.caseHeight = cap+base
        f:SetWidth(outerWidth())
        fitBody()
        caseSize()
        logo:SetShown(not case)
        title:SetText(case and opts.brand:gsub(" ","") or opts.brand)
        for _,l in ipairs({title,subtitle}) do
            l:SetJustifyH(case and "CENTER" or "LEFT")
            local y = l==title and H/2-26 or H/2+2
            l:SetPoint("TOPLEFT",case and 72 or m.titleInset,-y)
            l:SetWidth(case and W-144 or W-m.titleInset-(l==title and 96 or 94))
        end
    end
    fitCase()
    local card, reveal
    function f:IsDeparting()
        return card and card:IsShown()
    end
    local function restore()
        local interrupted = reveal
        if closing and reveal and bar.side then
            interrupted = {from=0, t=0, width=f:GetWidth(), alpha=body:GetAlpha()}
        end
        if reveal then
            reveal = nil
            fitBody()
            body:SetAlpha(1)
        end
        closing = false
        f:SetWidth(outerWidth())
        f:SetScript("OnUpdate",nil)
        clip:SetClipsChildren(false)
        f:SetClipsChildren(false)
        if not f:IsDeparting() then return interrupted end
        card:Hide()
        f:SetAlpha(1)
        body:SetAlpha(1)
        body:SetClipsChildren(false)
        body:Show()
        position()
    end
    -- The frame changes height, but the incoming tabs, list and footer use
    -- their final geometry throughout. Never slide the footer across rows.
    local function showPage()
        local t = reveal.t
        local eased = t*t*(3-2*t)
        body:SetAlpha(eased)
        if bar.side and reveal.from==0 then
            local start = reveal.width or 0
            f:SetSize(math.max(1,start+(outerWidth()-start)*eased),reveal.to)
            if reveal.alpha then body:SetAlpha(reveal.alpha+(1-reveal.alpha)*eased) end
            body:SetPoint(bar.side=="LEFT" and "TOPRIGHT" or "TOPLEFT",bar.side=="LEFT" and -rim or rim,-cap)
        else
            f:SetSize(outerWidth(),math.max(1,reveal.from+(reveal.to-reveal.from)*eased))
            body:SetPoint("TOPLEFT",rim,-cap+(bar.growsUp and -1 or 1)*m.pageInset*(1-eased))
        end
    end
    function f:SetPageHeight(height)
        height = height + cap + base
        if closing then return end
        if reveal then
            -- A section can unfold while a new page is still appearing.
            reveal.to = height
            body:SetHeight(height-cap-base)
            showPage()
        else
            self:SetSize(outerWidth(),height)
        end
    end
    local function pageStep(_,elapsed)
        reveal.t = ramp(reveal.t+elapsed/.22)
        showPage()
        if reveal.t==1 then restore() end
    end
    function f:Reveal(from)
        if not drawer or closing or self:IsDeparting() then return end
        reveal = type(from)=="table" and from or {from=from,t=0}
        reveal.to = f:GetHeight()
        body:ClearAllPoints()
        body:SetSize(W,reveal.to-cap-base)
        clip:SetClipsChildren(true)
        showPage()
        self:SetScript("OnUpdate",pageStep)
    end
    slideDrawer = function(from,to,shifts)
        if bar.side and drawer and not shifts and from==0 and to>0 then
            f:Reveal(0)
            return
        end
        if reveal and to~=0 then restore() end
        closing = to == 0
        if closing then bar:PointChevron(false) end
        local lateral = closing and bar.side
        local width = f:GetWidth()
        if lateral then
            reveal = reveal or {from=0,to=from,t=1}
            body:ClearAllPoints()
            body:SetSize(W,math.max(1,from-cap-base))
            body:SetPoint(bar.side=="LEFT" and "TOPRIGHT" or "TOPLEFT",bar.side=="LEFT" and -rim or rim,-cap)
        end
        local t = 0
        local chrome = shifts and to-f.viewport:GetHeight()
        clip:SetClipsChildren(true)
        f:SetHeight(math.max(1,from))
        if shifts then f.viewport:SetHeight(from-chrome) end
        f:SetScript("OnUpdate",function(_,elapsed)
            t = ramp(t+elapsed/.2)
            -- Let outgoing text fade before the next row fills its space.
            local slide = shifts and to<from and ramp((t-.24)/.76) or t
            local left = (1-slide)^3
            if lateral then f:SetWidth(math.max(1,width*left))
            else f:SetHeight(math.max(1,to+(from-to)*left)) end
            if shifts then
                f.viewport:SetHeight(f:GetHeight()-chrome)
                for _,s in ipairs(shifts) do s.obj:SetPoint("TOPLEFT",0,-s.y-s.delta*left) end
                f:RefreshHousingRows()
            end
            if t == 1 then
                if closing then f:Hide() else restore() end
            end
        end)
    end
    function f:Animate(factory,title,duration)
        local rate = duration and duration > 0 and 2.08/duration or 1
        if f.ClaimDrawer then f:ClaimDrawer() end
        stopMoving()
        restore()
        card = card or factory(f)
        card:Start(drawer,bar.growsUp)
        ui.readout(subtitle,"small",title)
        progress:SetWidth(W)
        progress:SetShown(not drawer)
        body:SetClipsChildren(true)
        f:SetClipsChildren(drawer)
        local x,y = f:GetCenter()
        local height, t = f:GetHeight(), 0
        if not drawer then
            f:ClearAllPoints()
            f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
        elseif not bar.side and card:GetWidth()~=W then
            -- Allow a narrower departure card to fold toward the center.
            f:ClearAllPoints()
            f:SetPoint(bar.growsUp and "BOTTOM" or "TOP",bar,bar.growsUp and "TOP" or "BOTTOM",0,0)
        end
        f:SetScript("OnUpdate",function(_,elapsed)
            t = t+elapsed*rate
            if t >= 2.08 then f:Hide(); return end
            local k = ramp(t/.36)
            local fold = k*k*(3-2*k)
            body:SetAlpha(1-ramp(t/.19))
            if t >= .19 then body:Hide() end
            f:SetSize(outerWidth()+(card:GetWidth()-W)*fold,height+(card:GetHeight()+cap+base-height)*fold)
            card:Fly(t)
            local lift = ramp((t-1.8)/.28)
            if drawer and lift > 0 then
                if bar.side then f:SetWidth(math.max(1,card:GetWidth()*(1-lift*lift)))
                else f:SetHeight(math.max(1,card:GetHeight()*(1-lift*lift))) end
            elseif lift > 0 then
                f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y+66*lift*lift)
                f:SetAlpha(1-lift*lift)
            end
        end)
    end

    local tabs = {}
    local titles = (opts.sidebar or opts.standalone) and {} or opts.tabs
    local tabWidth,tabHeight,tabTop = W/math.max(1,#titles),m.tabHeight,H+m.progress
    for i, name in ipairs(titles) do
        local b = button(body, (i-1)*tabWidth,tabTop,tabWidth,tabHeight, function() opts.select(i) end)
        b.caption = label(b,0,0,tabWidth,tabHeight,"tab",white,"CENTER",L(name))
        b.line = fill(b,m.tabInset,tabHeight-m.progress,tabWidth-2*m.tabInset,m.progress,gold)
        tabs[i] = b
    end
    local divider = fill(body,0,tabTop+tabHeight,m.width,1,edge)

    local foot = CreateFrame("Frame", nil, body)
    foot:SetPoint("BOTTOMLEFT",0,0)
    foot:SetSize(m.width,m.footerHeight)
    fill(foot,0,0,m.width,1,edge)
    -- Preview the percentage on a stationary rail; resize only on release.
    local zoom = place(CreateFrame("Frame",nil,foot),0,1,m.width,m.footerHeight-1)
    local left = m.padding+m.zoomCaption
    local rail = m.slider-m.knob
    local caption = label(zoom,m.padding,0,m.zoomCaption,m.footerHeight-2,"caption",white)
    local percent = label(zoom,left+m.slider+6,0,m.width-m.padding-left-m.slider-6,m.footerHeight-2,"percent",gold,"RIGHT")
    local slider = place(CreateFrame("Frame",nil,zoom),left,2,m.slider,m.footerHeight-6)
    slider:EnableMouse(true)
    local center = math.floor((m.footerHeight-6-m.trackHeight)/2+.5)
    local knobY = math.floor((m.footerHeight-6-m.knobHeight)/2+.5)
    fill(slider,m.knob/2,center,rail,m.trackHeight,edge)
    local active = fill(slider,m.knob/2,center,1,m.trackHeight,gold,"BORDER")
    local knob = fill(slider,0,knobY,m.knob,m.knobHeight,gold,"ARTWORK")
    local preview
    local function showScale(n)
        local x = (n-65)*rail/60
        percent:SetText(n.."%")
        active:SetWidth(math.max(1,x))
        knob:SetPoint("TOPLEFT",x,-knobY)
    end
    local function resize()
        restore()
        f:SetScale(scale())
        bar:SetScale(db.scalePercent/100)
        position()
        ui.resize()
        bar:RefreshTheme()
        if f:IsShown() then opts.redraw() end
    end
    local function finishScale(save)
        slider:SetScript("OnUpdate",nil)
        local n = preview
        preview = nil
        if save and n and n ~= db.scalePercent then
            db.scalePercent = n
            resize()
            if opts.scaleChanged then opts.scaleChanged(n) end
        end
        showScale(db.scalePercent)
    end
    local function slide()
        if not IsMouseButtonDown("LeftButton") then finishScale(true); return end
        local x = GetCursorPosition()/slider:GetEffectiveScale() - slider:GetLeft()
        preview = UI.scalePercent(65 + (x-m.knob/2)*60/rail)
        showScale(preview)
    end
    slider:SetScript("OnMouseDown",function(_,key)
        if key == "RightButton" then preview = 75; finishScale(true)
        elseif key == "LeftButton" then slider:SetScript("OnUpdate",slide); slide() end
    end)
    slider:SetScript("OnMouseUp",function(_,key) if key == "LeftButton" then finishScale(true) end end)
    slider:SetScript("OnHide",function() finishScale(false) end)
    f.Resize = resize
    f:RegisterEvent("UI_SCALE_CHANGED")
    f:RegisterEvent("DISPLAY_SIZE_CHANGED")
    f:SetScript("OnEvent",resize)


    f.theme = theme
    -- Compatibility with hosts that still offer the experimental switch.
    -- A successful SVG load did not guarantee a correctly drawn border.
    function f:VectorStatus()
        local total = 0
        for part in pairs(ui.parts) do
            if part:IsVisible() then total=total+1 end
        end
        return 0,total
    end
    function f:SetVectorArtwork()
        return false
    end
    function f:SetTheme(id,temporary)
        if not UI.hasTheme(id) then return false end
        if not temporary then db.theme = id end
        if theme.id ~= id then
            local hadCase = theme.frame
            UI.resolveTheme(id,opts,theme)
            if hadCase or theme.frame then
                restore()
                f:SetScale(scale())
                position()
                fitCase()
            end
            shadow:SetColorTexture(unpack(c.shadow))
            border:SetColorTexture(unpack(edge))
            canvas:SetColorTexture(unpack(night))
            ui.restyle()
            self:RefreshListTheme()
            bar:RefreshTheme()
        end
        if self:IsShown() and not closing and not self:IsDeparting() then opts.redraw() end
        return true
    end

    f.body, f.foot, f.ui, f.options, f.bar = body, foot, ui, opts, bar
    function f:Layout(tab,compact,text)
        if not opts.sidebar then self.listPage,self.listOrder=tab,tab end
        self.checklist = opts.standalone and tab==1
        if theme.frame then fitCase() end
        close.tip = opts.closeTip and L(opts.closeTip)
        ui.readout(subtitle,"small",text or "")
        if self.progressButton then
            local b = self.progressButton
            b:ClearAllPoints()
            b:SetPoint(theme.housing and "CENTER" or "LEFT",subtitle)
            b:SetSize(math.min(subtitle:GetWidth(),subtitle:GetUnboundedStringWidth()+6),20)
        end
        local tabY = drawer and 0 or tabTop
        top:SetShown(not drawer)
        progressRail:SetShown(not drawer and not theme.housing)
        if gear then gear.tip = L("Settings") end
        divider:SetShown(not compact and #titles>0)
        divider:SetPoint("TOPLEFT",0,-tabY-tabHeight)
        foot:SetShown(not compact)
        for i, b in ipairs(tabs) do
            b:SetShown(not compact)
            b:SetPoint("TOPLEFT",(i-1)*tabWidth,-tabY)
            b.caption:SetText(L(titles[i]))
            b.caption:SetTextColor(unpack(i == tab and gold or dim))
            b.line:SetShown(i == tab)
        end
        zoom:SetShown(opts.sidebar~=nil or tab == opts.settings)
        caption:SetText(L("Scale"))
        showScale(preview or db.scalePercent)

        return compact and 0 or tabY+(#titles>0 and tabHeight+2 or 0)
    end
    function f:SetDrawer(enabled)
        restore()
        drawer = enabled
        updateEscape()
        shadow:SetShown(not drawer)
        db.enabled.drawer = enabled
        position()
        fitCase()
        bar:SetShown(enabled)
    end
    function f:SetProgress(state,expanded)
        bar:SetShown(drawer)
        if drawer then bar:Update(state,expanded) end
        if self.progressButton then
            self.progressButton.tip = state.progressTip
            self.progressButton:SetShown(not drawer and state.progressTip~=nil)
            subtitle:SetTextColor(unpack(state.progressTip and gold or white))
        end
        progress:SetShown(not state.hideProgress and not drawer and not theme.housing and state.total > state.missing)
        progress:SetWidth(math.max(1,W*(state.total-state.missing)/math.max(1,state.total)))
    end
    function f:IsClosing() return closing end
    f.Restore = restore
    f.Slide = function(_,from,to,shifts)
        local pageHeight = shifts and f.viewport:GetHeight()
        f.CancelListSlide = nil
        slideDrawer(from,to,shifts)
        if shifts then
            local step = f:GetScript("OnUpdate")
            local wrapper
            wrapper = function(self,elapsed)
                step(self,elapsed)
                if self:GetScript("OnUpdate")~=wrapper then self.CancelListSlide = nil end
            end
            f:SetScript("OnUpdate",wrapper)
            f.CancelListSlide = function()
                f.CancelListSlide = nil
                if f:GetScript("OnUpdate")~=wrapper then return end
                restore()
                f:SetHeight(to)
                f.viewport:SetHeight(pageHeight)
                for _,s in ipairs(shifts) do s.obj:SetPoint("TOPLEFT",0,-s.y) end
            end
        end
    end
    f:SetScript("OnHide",function()
        if f.ClaimDrawer then f:ClaimDrawer() end
        stopMoving()
        restore()
        f:ResetSearch()
        if opts.hidden then opts.hidden() end
    end)
    if opts.sidebar then navigation(f,ui,opts,tabTop) end
    UI.attachList(f,db)
    function f:ResetPosition()
        if opts.sidebar then db.anchor,db.x,db.y = "CENTER",0,0
        elseif drawer then db.drawerAnchor,db.drawerX,db.drawerY,db.drawerDock = nil,nil,nil,nil
        else db.x, db.y, db.anchor = nil, nil, nil end
        position()
    end
    return f
end
