local _, UI = ...
UI.textHeightIcon = true
local actionIcons = {sell="S", stash="T", buy="B", repair="M", confirm="K"}

-- One viewport and a pool of reusable controls per window. Redraws never
-- allocate a second set of rows just because the search or language changed.
function UI.attachList(f,db)
    local opts, body, u = f.options, f.body, f.ui
    local m,c = f.theme.metrics,f.theme.colors
    local W,H,HEADER,SUBHEADER = m.width,m.rowHeight,m.headerHeight,m.subheaderHeight
    local gold,mint,amber,white,dim,edge,field = c.gold,c.mint,c.amber,c.white,c.dim,c.edge,c.field
    local editX = W-m.padding-m.editButton-m.editWidth
    local buttonY = (H-m.buttonHeight)/2
    local L, draw = opts.translate, opts.redraw
    local place,fill,button,label,input,symbol = u.place,u.fill,u.button,u.label,u.input,u.symbol
    local rows, offset, limit = {}, 0, 0
    local viewport = CreateFrame("ScrollFrame", nil, body)
    viewport:SetClipsChildren(true)
    local content = CreateFrame("Frame", nil, viewport)
    -- The track sits above the rows. Keep their highlights full width,
    -- even when the list is short enough to hide the scrollbar.
    content:SetSize(W,1)
    viewport:SetScrollChild(content)

    -- The whole strip is a hit target, not just the narrow painted thumb.
    local track = CreateFrame("Frame", nil, body)
    track:SetFrameLevel(viewport:GetFrameLevel()+8)
    track:EnableMouse(true)
    local rail = track:CreateTexture(nil,"BACKGROUND")
    rail:SetPoint("TOP",0,0)
    rail:SetPoint("BOTTOM",0,0)
    rail:SetWidth(m.rail)
    rail:SetColorTexture(unpack(edge))
    local thumb = track:CreateTexture(nil,"ARTWORK")
    thumb:SetSize(m.thumb,m.minThumb)
    thumb:SetColorTexture(unpack(gold))
    function f:RefreshListTheme()
        rail:SetColorTexture(unpack(edge))
        thumb:SetColorTexture(unpack(gold))
    end
    local travel, grab = 0, 0
    local cancelTransition

    function f:RefreshHousingRows()
        local keys = {}
        if f.theme.housing and f.checklist then
            -- During a fold, rows temporarily belong to a clipping frame.
            -- Compare screen coordinates, not offsets from different parents.
            local top, bottom, origin = viewport:GetTop(), viewport:GetBottom(), f:GetTop()
            if not (top and bottom and origin) then return f:SetHousingRows(keys) end
            for _,row in ipairs(rows) do
                if row:IsShown() then
                    local _,y = row:GetCenter()
                    local parent = row:GetParent()
                    if y and y<=top and y>=bottom
                        and (parent==content or y>=(parent:GetBottom() or top)) then
                        keys[#keys+1] = origin-y
                        if #keys==6 then break end
                    end
                end
            end
        end
        f:SetHousingRows(keys)
    end

    -- Only the live pool owns actions. A folded section or a completion may
    -- also be painting a non-interactive copy of exactly the same row.
    local function bindActions()
        if not opts.bindAction or not f:IsVisible() then return end
        local bottom = offset+viewport:GetHeight()
        for _,row in ipairs(rows) do
            local b = row.action
            if b.actionTexture and b.actionTexture:IsVisible() then
                local top = row.bottom-H+6
                if top>=offset and top+b:GetHeight()<=bottom then
                    opts.bindAction(b,row.data)
                end
            end
        end
    end
    f:HookScript("OnShow",bindActions)

    local function scrollTo(value,layout)
        if not layout and cancelTransition then cancelTransition() end
        local previous = offset
        offset = math.min(limit, math.max(0,value))
        viewport:SetVerticalScroll(offset)
        local bottom = offset+viewport:GetHeight()
        if not layout and f.inline and f.inline:IsShown() then
            local top = f.inline:GetTop()
            if top <= viewport:GetBottom() or f.inline:GetBottom() >= viewport:GetTop() then
                f.inline:Cancel()
            end
        end
        for _,row in ipairs(rows) do
            if row:IsShown() then
                row.separator:SetShown((not row.data or not row.data.theme) and row.bottom < content:GetHeight() and math.abs(row.bottom-bottom) > 2)
            end
        end
        f:RefreshHousingRows()
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP",0,limit > 0 and -travel*offset/limit or 0)
        if not layout and previous~=offset then bindActions() end
    end
    local function cursor()
        local top = track:GetTop()
        if top then return top - select(2,GetCursorPosition()) / track:GetEffectiveScale() end
    end
    local function release()
        track:SetScript("OnUpdate", nil)
        thumb:SetColorTexture(unpack(gold))
    end
    local function drag()
        if not IsMouseButtonDown("LeftButton") or travel <= 0 then release(); return end
        local y = cursor()
        if y then scrollTo((y-grab)*limit/travel) end
    end
    track:SetScript("OnMouseDown", function(_, key)
        if key ~= "LeftButton" or limit <= 0 or travel <= 0 then return end
        local y = cursor()
        if not y then return end
        grab = y - travel*offset/limit
        if grab < 0 or grab > thumb:GetHeight() then
            grab = thumb:GetHeight()/2
            scrollTo((y-grab)*limit/travel)
        end
        thumb:SetColorTexture(unpack(white))
        track:SetScript("OnUpdate",drag)
    end)
    track:SetScript("OnMouseUp",release)
    track:SetScript("OnHide",release)
    f:SetScript("OnMouseWheel", function(_,delta) scrollTo(offset - delta*H) end)


    f.viewport = viewport
    function f:ResetScroll() offset = 0 end
    local empty = label(content,m.padding-1,8,W-2*(m.padding-1),H,"empty",mint,"CENTER")
    local searchBar = place(CreateFrame("Frame",nil,body),0,0,W,m.searchHeight)
    local search = input(searchBar,m.formMargin,W-2*m.formMargin,false)
    search:SetMaxLetters(80)
    search:SetTextInsets(9,34,0,0)
    local prompt = label(search,9,0,W-82,m.editHeight,"input",dim)
    local query, searchFolds = "", {}
    local function resetSearch()
        search:ClearFocus()
        query, searchFolds = "", {}
        search:SetText("")
    end
    local erase = button(searchBar,W-m.formMargin-32,m.editInset,32,m.editHeight,function()
        resetSearch()
        offset = 0
        draw()
        search:SetFocus()
    end)
    symbol(erase,"X",6,5,20,20,"clear",dim)
    search:SetScript("OnTextChanged",function(self)
        local text = self:GetText():match("^%s*(.-)%s*$")
        if query == text then return end
        query, searchFolds, offset = text, {}, 0
        if opts.cancel then opts.cancel() end
        draw()
    end)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    search:SetScript("OnEscapePressed",function()
        resetSearch()
        offset = 0
        draw()
    end)

    f.ResetSearch = resetSearch
    function f:LayoutSearch(y,visible)
        searchBar:SetShown(visible)
        searchBar:SetPoint("TOPLEFT",0,-y)
        prompt:SetText(L("Search settings…"))
        prompt:SetShown(search:GetText() == "")
        erase:SetShown(query ~= "")
        return visible and y+m.searchHeight or y, query
    end
    if opts.commitAmount then
        assert(opts.invalidAmount,"SwicUI: provide an invalidAmount message")
        f.inline = UI.inlineEditor(f,content,rows)
        search:SetScript("OnEditFocusGained",f.inline.Cancel)
    end
    local function activate(self)
        local r = self:GetParent()
        local callback = opts[self.handler]
        if not callback or not r.data or not self.tip or self.disabled or not self:IsVisible() then return end
        -- The host may replace the action with a confirmation on this very row.
        if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        callback(r.data)
    end
    local function iconClick(self,key)
        local row = self:GetParent()
        if not row.data or not self:IsVisible() then return end
        if GameTooltip:GetOwner()==self then GameTooltip:Hide() end
        if key=="RightButton" then
            opts.iconClick(row.data,self)
        elseif key=="LeftButton" and opts.click then
            opts.click(row.data,row.groupKey)
        end
    end
    local function makeRow(passive)
        local r = button(content,0,0,W,H,function(self)
            if opts.click then opts.click(self.data,self.groupKey) end
        end)
        r.separator = fill(r,m.padding,H-1,W-2*m.padding,1,c.rule)
        r.icon = symbol(r,"C",m.rowIcon,9,m.rowIconSize,m.rowIconSize,"status",white)
        if opts.iconClick and (not passive or f.paintSnapshot) then
            r.iconButton = button(r,0,0,m.rowIconSize,m.rowIconSize,iconClick)
            r.iconButton:RegisterForClicks("LeftButtonUp","RightButtonUp")
        end
        r.name = label(r,m.rowText,3,218,20,"name",white)
        r.detail = label(r,m.rowText,22,220,15,"detail",dim)
        r.value = label(r,W-m.padding-m.valueWidth-1,0,m.valueWidth,H,"value",white,"RIGHT")
        r.info = button(r,0,6,m.actionWidth,m.editHeight)
        r.waypoint = button(r,0,6,m.actionWidth,m.editHeight,activate)
        r.action = button(r,0,6,m.actionWidth,m.editHeight,activate)
        r.waypoint.handler, r.action.handler = "waypoint", "action"
        r.info.icon = symbol(r.info,"I",2,6,18,18,"action",dim)
        r.info:HookScript("OnEnter",function(self) self.icon:SetAlpha(1) end)
        r.info:HookScript("OnLeave",function(self) self.icon:SetAlpha(f.theme.disabledAlpha) end)
        r.waypoint.icon = symbol(r.waypoint,"W",2,6,18,18,"action",dim)
        r.action.icon = symbol(r.action,"",2,6,18,18,"action",dim)
        r:SetScript("OnHide",function(self)
            if not self.iconButton and not self.info.tip and not self.waypoint.tip and not self.action.tip then return end
            local owner = GameTooltip:GetOwner()
            if owner == self or (self.iconButton and owner == self.iconButton) or owner == self.info or owner == self.waypoint or owner == self.action then
                GameTooltip:Hide()
            end
        end)
        r.modify = button(r,editX,buttonY,m.editWidth,m.buttonHeight,function()
            if f.inline then f.inline:Begin(r.data,r.groupKey)
            else opts.edit(r.data,r.groupKey) end
        end)
        fill(r.modify,0,2,m.editWidth,m.editHeight,field)
        r.amount = label(r.modify,2,0,m.editWidth-30,m.buttonHeight,"amount",gold,"CENTER")
        symbol(r.modify,"E",m.editWidth-26,7,19,19,"edit",gold)
        r.remove = button(r,editX+m.editWidth,buttonY,m.editButton,m.buttonHeight,function() opts.remove(r.data) end)
        r.deleteIcon = symbol(r.remove,"X",4,6,22,22,"edit",dim)
        return r
    end

    -- Keep disabled controls hoverable, but never route a click to the row.
    local function configure(b,title,tip,disabled)
        if tip == "" or (b.handler and not disabled and not opts[b.handler]) then tip = nil end
        b.title, b.tip = title, tip or nil
        b.disabled = b.tip and disabled
        b:SetAlpha(b.disabled and f.theme.disabledAlpha or 1)
        b:SetShown(b.tip ~= nil)
    end

    -- Allocate from the right: hiding one control leaves no empty hit area.
    local function position(b,x)
        if not b.tip then return x end
        x = x-b:GetWidth()
        b:SetPoint("TOPLEFT",x,-6)
        return x
    end

    local function idle(b)
        b.actionTexture:SetAlpha(b.disabled and 1 or (1+f.theme.disabledAlpha)/2)
    end
    local function actionPicture(b,texture)
        if texture and not b.actionTexture then
            b.actionTexture = place(b:CreateTexture(nil,"ARTWORK"),2,6,18,18)
            b:HookScript("OnEnter",function(self) self.actionTexture:SetAlpha(1) end)
            b:HookScript("OnLeave",idle)
        end
        local image = b.actionTexture
        if not image then return false end
        if texture and image:SetTexture(texture)~=false then
            local crop = m.imageCrop
            image:SetTexCoord(crop,1-crop,crop,1-crop)
            idle(b)
            image:Show()
            return true
        end
        image:Hide()
        image:SetTexture(nil)
        return false
    end
    local function actions(r,view,enabled)
        local icon = enabled and actionIcons[view.actionIcon]
        local texture = enabled and view.actionTexture
        configure(r.info,r.title,enabled and view.infoTip)
        r.info.icon:SetAlpha(f.theme.disabledAlpha)
        configure(r.waypoint,r.title,enabled and view.waypointTip,view.waypointDisabled)
        configure(r.action,r.title,(texture or icon) and view.actionTip,view.actionDisabled)
        local pictured = actionPicture(r.action,r.action.tip and texture)
        if r.action.tip and not pictured and not icon then configure(r.action,r.title,nil) end
        r.action.icon:SetShown(not pictured)
        r.action.icon:SetText(r.action.tip and icon or "")
        r.action.icon:SetTextColor(unpack(icon == "K" and mint or dim))

        local active = r.info.tip or r.waypoint.tip or r.action.tip
        local width = m.valueWidth
        -- The wider instrument face can use an empty action slot for a
        -- translated count on a completed task.
        if f.theme.housing and opts.standalone and not active and view.complete then
            width = width+r.action:GetWidth()
        end
        if active or opts.standalone then
            width = math.min(width,math.max(46,math.ceil(r.value:GetUnboundedStringWidth())+4))
        end
        local x = W-m.padding-1-width
        r.value:SetPoint("TOPLEFT",x,0)
        r.value:SetWidth(width)
        if not active and not opts.standalone then return end
        x = position(r.info,x-3)
        x = position(r.action,x)
        x = position(r.waypoint,x)
        return x-m.rowText-4
    end

    -- Allocate the game texture and completion badge only on rows that
    -- need them. Leave both the button hit area and tab switches untouched.
    local function picture(r,view,indent)
        local icon, side = view.texture,m.rowIconSize
        if f.theme.housing and opts.standalone then icon = nil end
        -- Opt-in two-line portraits line up with the title cap and detail
        -- baseline. Badges are overlaid and never affect these bounds.
        local extra = view.textHeightIcon and 2 or 0
        local x,y = m.rowIcon+indent-extra,(H-side)/2-extra-(view.textHeightIcon and .5 or 0)
        side = side+2*extra
        if r.iconButton then
            r.iconButton:SetSize(side,side)
            r.iconButton:SetPoint("TOPLEFT",x,-y)
            configure(r.iconButton,r.title,view.iconTip)
        end
        if icon and not r.picture then
            local border,crop = m.pictureBorder,m.imageCrop
            r.pictureBorder = fill(r,x,y,side,side,edge,"BORDER")
            r.picture = place(r:CreateTexture(nil,"ARTWORK"),x+border,y+border,side-2*border,side-2*border)
            r.picture:SetTexCoord(crop,1-crop,crop,1-crop)
            local function badge(glyph,size,color,layer)
                local box=f.theme.sizes[size]
                local mark=symbol(r,glyph,0,0,box,box,size,color,layer)
                mark:ClearAllPoints()
                mark:SetPoint("CENTER",r.picture,"CENTER",m.badgeOffset,-m.badgeOffset)
                return mark
            end
            r.rim = badge("\238\128\152","badgeRim",c.rim,1)
            r.disk = badge("\238\128\152","badgeDisk",c.badge,2)
            r.tick = badge("\238\128\153","badgeCheck",c.tick,3)
        end
        if r.picture then
            if icon then
                r.pictureBorder:SetSize(side,side)
                r.picture:SetSize(side-2*m.pictureBorder,side-2*m.pictureBorder)
                r.pictureBorder:SetPoint("TOPLEFT",x,-y)
                r.picture:SetPoint("TOPLEFT",x+m.pictureBorder,-y-m.pictureBorder)
                if r.picture:SetTexture(icon)==false then icon=nil end
            end
            r.pictureBorder:SetShown(not not icon)
            r.picture:SetShown(not not icon)
            local mark = icon and not view.complete and view.badgeTexture
            if mark and not r.pictureBadge then
                local badge = r:CreateTexture(nil,"OVERLAY")
                badge:SetSize(f.theme.sizes.badgeRim,f.theme.sizes.badgeRim)
                badge:SetPoint("CENTER",r.picture,"CENTER",m.badgeOffset+1,-m.badgeOffset-2)
                r.pictureBadge = badge
            end
            if r.pictureBadge then
                r.pictureBadge:SetShown(not not mark and r.pictureBadge:SetTexture(mark)~=false)
            end
            local done = icon and view.complete or false
            r.rim:SetShown(done)
            r.disk:SetShown(done)
            r.tick:SetTextColor(unpack(view.tickColor or c.tick))
            r.tick:SetShown(done)
        end
        r.icon:SetShown(not icon)
    end

    -- Restore the active theme when a pooled preview becomes a normal row.
    local function sample(r,def,variant)
        if not def and not r.sample then return end
        local width, height = W-m.gutter, H-6
        r:SetWidth(def and width or W)
        if def and not r.sample then
            r.sample = place(r:CreateTexture(nil,"BACKGROUND"),3,3,width-6,height)
            r.selection = fill(r,6,6,3,height-6,mint,"OVERLAY")
        end
        if variant and not r.clean then
            local half = (width-9)/2
            r.clean = button(r,3,3,half,height,function()
                if opts.click then opts.click(r.data,r.groupKey,false) end
            end)
            r.art = button(r,6+half,3,half,height,function()
                if opts.click then opts.click(r.data,r.groupKey,true) end
            end)
            r.art.sample = place(r.art:CreateTexture(nil,"BACKGROUND"),0,0,half,height)
            r.art.selection = fill(r.art,3,3,3,height-6,mint,"OVERLAY")
            r.art.name = label(r.art,0,0,half,height,"barTitle",gold,"CENTER")
            if UI.ornaments then
                r.clean.ornaments = UI.ornaments(r.clean,"cell")
                r.art.ornaments = UI.ornaments(r.art,"cell")
            end
        end
        if r.clean then
            r.clean:SetShown(variant~=nil)
            r.art:SetShown(variant~=nil)
            if r.clean.ornaments then r.clean.ornaments(variant and def or nil) end
            if r.art.ornaments then r.art.ornaments(variant) end
        end
        r.sample:SetShown(def~=nil)
        r.selection:SetShown(def~=nil and r.data.on and not r.data.variantOn)
        local style = def or f.theme
        local face = def and style.fonts.title or style.fonts.name or style.fonts.body
        local size = def and style.sizes.barTitle or style.sizes.name
        r.name:SetFont(face,PixelUtil.GetNearestPixelSize(size,r:GetEffectiveScale(),1),"")
        r.name:SetJustifyH(def and "CENTER" or "LEFT")
        r.detail:SetTextColor(unpack(style.colors.dim))
        r.detail:SetShown(not def)
        if not def then r.name:SetHeight(20); return end
        local half = variant and (width-9)/2 or width-6
        r.sample:SetWidth(half)
        r.name:ClearAllPoints()
        r.name:SetPoint("TOPLEFT",3,-3)
        r.name:SetSize(half,height)
        r.icon:Hide()
        local function background(texture,theme)
            local path = theme.drawerBackground or theme.background
            if theme.id=="default" then path = opts.drawerBackground or opts.background end
            if path then
                texture:SetTexture(path)
                texture:SetTexCoord(unpack(theme.coords.drawer))
            else
                texture:SetColorTexture(unpack(theme.colors.night))
            end
        end
        background(r.sample,def)
        r.selection:SetColorTexture(unpack(def.colors.mint))
        r.name:SetTextColor(unpack(def.colors.gold))
        if variant then
            background(r.art.sample,variant)
            r.art.selection:SetShown(not not r.data.variantOn)
            r.art.selection:SetColorTexture(unpack(variant.colors.mint))
            local text = r.name:GetText()
            local title = variant.fonts.title
            if text:find("[\208\209]") or (variant.artistic=="DRUID" and text:find("[\128-\255]")) then
                title = UI.variants.HUNTER.fonts.title
            end
            r.art.name:SetFont(title,PixelUtil.GetNearestPixelSize(variant.sizes.barTitle,r:GetEffectiveScale(),1),"")
            r.art.name:SetTextColor(unpack(variant.colors.gold))
            r.art.name:SetText(r.name:GetText())
        end
    end
    local function paint(r, row, y, nested)
        r.data, r.title, r.tip = row, row.label, row.tip
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT",0,-y)
        r:Show()
        local view = opts.describe and opts.describe(row) or row
        local color = view.color or (row.on and mint or dim)
        local sub = view.detail or ""
        local edit = view.amount ~= nil and (opts.edit ~= nil or (f.inline ~= nil and row.goal ~= nil))
        local remove = view.removable and opts.remove ~= nil
        r.modify.tip, r.remove.tip = view.editTip, view.removeTip
        r.amount:SetText(view.amount or "")
        r.deleteIcon:SetTextColor(unpack(view.confirm and amber or dim))
        local terminal = f.theme.housing and opts.standalone
        local value = view.value or L(row.on and "On" or "Off")
        if terminal and value~="" then value = value..">" end
        u.readout(r.value,"readout",value)
        r.value:SetTextColor(unpack(color))
        local icon = view.icon or (row.on and "1" or "0")
        r.bottom = y+H
        r.icon:SetText(icon)
        r.icon:SetTextColor(unpack(color))
        local indent = nested and m.indent or 0
        picture(r,view,indent)
        r.icon:ClearAllPoints()
        r.icon:SetPoint("TOPLEFT",m.rowIcon-3+indent,-6)
        r.detail:ClearAllPoints()
        r.detail:SetPoint("TOPLEFT",m.rowText+indent,-22)
        r.name:ClearAllPoints()
        r.name:SetPoint("TOPLEFT",m.rowText+indent,sub == "" and -11 or -3)
        r.name:SetText(view.name or row.label)
        r.name:SetTextColor(unpack(view.muted and dim or white))
        r.detail:SetText(sub)
        sample(r,view.preview,view.variant)
        if f.theme.housing and not view.preview then
            if terminal then
                r.icon:SetShown(view.complete==true)
                r.name:SetPoint("TOPLEFT",view.complete and m.rowText or m.padding,sub=="" and -11 or -3)
                r.detail:SetPoint("TOPLEFT",view.complete and m.rowText or m.padding+8,-22)
            end
            u.readout(r.name,"readout",(terminal and not view.complete and "<" or "")..(view.name or row.label))
            u.readout(r.detail,"small",sub)
        end
        local room = actions(r,view,row.on ~= false and not edit and not remove)
        local textRoom = W-(view.wide and 140 or 180)
        if not view.preview then r.name:SetWidth((room or textRoom)-indent) end
        r.detail:SetWidth(math.min(room or math.huge,view.detailWidth or room or W-180)-indent)
        if view.swatch and not r.chips then
            r.chips = {}
            for i=1,3 do
                r.chips[i] = fill(r,W-m.padding-(4-i)*17,(H-10)/2,14,10,edge)
            end
        end
        if r.chips then
            local swatch = view.swatch
            for i,role in ipairs({"edge","gold","mint"}) do
                if swatch then r.chips[i]:SetColorTexture(unpack(swatch[role])) end
                r.chips[i]:SetShown(swatch ~= nil)
            end
        end
        r.value:SetShown(not edit and not view.swatch)
        r.editable = edit
        r.modify:SetShown(edit)
        r.remove:SetShown(not not remove)
    end
    -- Completion snapshots are separate from the reusable live row pool. They
    -- never accept input and can overlap a subsequent, rapid completion.
    local ghosts, ghostPool, incoming = {}, {}, {}
    local function incomingMouse(o,enabled)
        o:EnableMouse(enabled)
        if o.modify then
            if o.iconButton then o.iconButton:EnableMouse(enabled) end
            if o.clean then o.clean:EnableMouse(enabled); o.art:EnableMouse(enabled) end
            o.modify:EnableMouse(enabled); o.remove:EnableMouse(enabled)
            o.info:EnableMouse(enabled); o.waypoint:EnableMouse(enabled); o.action:EnableMouse(enabled)
        end
    end
    local function clearGhosts()
        viewport:SetScript("OnUpdate",nil)
        for _,g in ipairs(ghosts) do g.row:Hide() end
        for _,o in ipairs(incoming) do o:SetAlpha(1); incomingMouse(o,true) end
        ghosts, incoming = {}, {}
    end
    local function ghostStep(_,elapsed)
        for i=#ghosts,1,-1 do
            local g = ghosts[i]
            g.t = math.min(1,g.t+elapsed/.2)
            local left = (1-g.t)^5
            g.row:SetAlpha(g.alpha*left)
            g.row:SetPoint("TOPLEFT",12*(1-left),-g.y)
            if g.t==1 then g.row:Hide(); table.remove(ghosts,i) end
        end
        for i=#incoming,1,-1 do
            local o = incoming[i]
            local t = math.min(1,math.sqrt(o:GetAlpha())+elapsed/.2)
            o:SetAlpha(t*t)
            if o:GetAlpha()==1 then incomingMouse(o,true); table.remove(incoming,i) end
        end
        if #ghosts==0 and #incoming==0 then viewport:SetScript("OnUpdate",nil) end
    end
    local pages
    cancelTransition = function(hidden)
        if pages then pages:finish(hidden) end
        clearGhosts()
        if f.CancelListSlide then f:CancelListSlide() end
    end
    f:HookScript("OnHide",cancelTransition)
    local function snapshotRow(r,y,nested,completed)
        local copy
        for _,candidate in ipairs(ghostPool) do
            if not candidate:IsShown() then copy=candidate; break end
        end
        if not copy then
            copy = makeRow(true)
            copy:SetFrameLevel(content:GetFrameLevel()+10)
            ghostPool[#ghostPool+1] = copy
        end
        paint(copy,r.data,y,nested)
        if f.paintSnapshot then f:paintSnapshot(copy) end
        incomingMouse(copy,false)
        copy.data = nil
        copy:SetAlpha(1)
        if completed and not completed[r.data.key] then return copy end
        local tint = completed and completed[r.data.key]
        if type(tint)~="table" then tint=nil end
        if copy.picture and copy.picture:IsShown() then
            if copy.pictureBadge then copy.pictureBadge:Hide() end
            copy.tick:SetTextColor(unpack(tint or c.tick))
            copy.rim:Show(); copy.disk:Show(); copy.tick:Show()
        else
            copy.icon:SetText("C")
            copy.icon:SetTextColor(unpack(tint or mint))
        end
        return copy
    end
    local headers = {}
    local folds = {}
    local motion
    local function makeHeader(nested)
        local height = nested and SUBHEADER or HEADER
        local b = place(CreateFrame("Button", nil, content),0,0,W-m.gutter,height)
        b:SetScript("OnClick",function(self)
            local key = self.section
            folds[key] = not folds[key]
            if opts.cancel then opts.cancel() end
            motion:toggle(self,folds[key],offset)
        end)
        local inset = nested and 2*m.padding or m.padding
        local tint = nested and dim or gold
        local width = W - inset - 18
        fill(b,inset,height-1,width,1,edge)
        fill(b,inset,height-1,width,1,tint,"HIGHLIGHT")
        b.mark = symbol(b,"V",inset-2,0,14,height,"groupMark",tint)
        b.titleText = label(b,inset+17,0,width-17,height,"group",tint)
        return b
    end

    local ghostHeaders = {}
    local function snapshotHeader(h,y)
        local copy
        for _,candidate in ipairs(ghostHeaders) do
            if not candidate:IsShown() and candidate:GetHeight()==h:GetHeight() then copy=candidate; break end
        end
        if not copy then
            copy = makeHeader(h:GetHeight()==SUBHEADER)
            copy:SetFrameLevel(content:GetFrameLevel()+10)
            copy:EnableMouse(false)
            ghostHeaders[#ghostHeaders+1] = copy
        end
        copy.titleText:SetText(h.titleText:GetText())
        copy.mark:SetText(h.mark:GetText())
        copy:SetPoint("TOPLEFT",0,-y)
        copy:SetAlpha(1)
        copy:Show()
        return copy
    end

    function f:Render(groups,view)
        if not motion then
            pages = UI.pageMotion(f,rows,headers,empty,snapshotRow,snapshotHeader,incomingMouse)
            motion = UI.foldMotion(f,content,rows,headers,makeRow,paint,makeHeader)
            f:HookScript("OnHide",motion.finish)
        end
        motion.finish()
        local fading = {}
        for _,o in ipairs(incoming) do fading[o] = o:GetAlpha(); o:SetAlpha(1); incomingMouse(o,true) end
        incoming = {}
        if not view.shrinking then clearGhosts() end
        pages:before(view)
        local compact, shrinking, start = view.compact, view.shrinking, view.start
        folds = query ~= "" and searchFolds or view.folds or folds
        if query ~= "" then groups = UI.search(groups,query,L) end
        local y, used = 0, 0
        local oldHeight = f:GetHeight()
        local previousRows, previousHeaders, shifts, snapshots
        if shrinking then
            previousRows,previousHeaders,shifts,snapshots = {},{},{},{}
            for _,r in ipairs(rows) do
                if r:IsShown() and r.data and r.data.key then
                    local ry = -select(5,r:GetPoint())
                    previousRows[r.data.key] = ry
                    if ry+H>offset and ry<offset+viewport:GetHeight() then
                        local h = headers[r.groupKey]
                        snapshots[#snapshots+1] = {row=snapshotRow(r,ry,h and h:GetHeight()==SUBHEADER,view.completed),
                            key=r.data.key, group=r.groupKey, y=ry, t=0, alpha=fading[r] or 1}
                    end
                end
            end
            for key,h in pairs(headers) do
                if h:IsShown() then
                    local hy = -select(5,h:GetPoint())
                    previousHeaders[key] = hy
                    if hy+h:GetHeight()>offset and hy<offset+viewport:GetHeight() then
                        snapshots[#snapshots+1] = {row=snapshotHeader(h,hy),group=key,y=hy,t=0,alpha=fading[h] or 1}
                    end
                end
            end
        end
        local function shift(obj,key,previous)
            if not previous or not previous[key] or previous[key] == y then return end
            shifts[#shifts+1] = {obj=obj,y=y,delta=previous[key]-y}
            obj:SetPoint("TOPLEFT",0,-previous[key])
        end
        for _, r in ipairs(rows) do r:Hide() end
        for _, h in pairs(headers) do h:Hide() end
        local present, presentHeaders = {}, {}
        local function appear(obj,key,previous,isHeader)
            if shrinking and key and not previous[key] then
                local alpha = 0
                for _,g in ipairs(ghosts) do
                    if (not isHeader and g.key and g.key==key) or (isHeader and not g.key and g.group==key) then
                        alpha = g.row:GetAlpha(); break
                    end
                end
                obj:SetAlpha(alpha)
                incomingMouse(obj,false)
                incoming[#incoming+1] = obj
            else
                obj:SetAlpha(1)
            end
        end
        local function showGroup(group, nested)
            local key = group.key
            presentHeaders[key] = true
            local expanded = view.flat or not folds[key]
            if not view.flat then
                headers[key] = headers[key] or makeHeader(nested)
                local b = headers[key]
                b.section = key
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",0,-y)
                shift(b,key,previousHeaders)
                appear(b,key,previousHeaders,true)
                u.readout(b.titleText,"small",L(group.name))
                b.mark:SetText(expanded and "D" or "V")
                b:Show()
                y = y + (nested and SUBHEADER or HEADER)
            end
            if not expanded then return end
            if group.children then
                for _,child in ipairs(group.children) do showGroup(child,true) end
                return
            end
            for _,row in ipairs(group.rows) do
                if row.key then present[row.key] = true end
                used = used+1
                rows[used] = rows[used] or makeRow()
                rows[used].groupKey = key
                if view.jump and view.jump == row.key and (not view.jumpGroup or key == view.jumpGroup) then
                    offset = y - (nested and SUBHEADER or HEADER)
                end
                paint(rows[used],row,y,nested)
                shift(rows[used],row.key,previousRows)
                appear(rows[used],row.key,previousRows,false)
                y = y+H
            end
        end
        for _,group in ipairs(groups) do showGroup(group,false) end
        empty:SetShown(y == 0)
        if y == 0 then
            empty:SetText(view.empty or "")
            y = 62
        end
        -- Keep the controls outside the moving region. Only the list scrolls.
        local bottom = compact and 0 or m.footerHeight
        local room = db.enabled.drawer ~= false and f.bar.room or UIParent:GetHeight()/f:GetScale()-20
        local available = room-start-bottom-12-(f.caseHeight or 0)
        local page = opts.sidebar and m.settingsHeight-start-bottom or math.max(48,math.min(m.viewport,available))
        -- Prefer a complete last row over a cut-off badge or a stranded
        -- header. Never take space that isn't available on screen.
        if view.wholeRows and y>page then
            local best = page
            for i=1,used do
                local edgeY = rows[i].bottom
                if edgeY>available or edgeY>page+H/2 then break end
                if edgeY>=48 and edgeY>=page-H-HEADER then best=edgeY end
            end
            page=best
        end
        viewport:ClearAllPoints()
        viewport:SetPoint("TOPLEFT",0,-start)
        viewport:SetRoundLayoutToNearestPixel(true)
        track:ClearAllPoints()
        track:SetPoint("TOPLEFT",W-m.track,-start-m.scrollInset)
        track:SetRoundLayoutToNearestPixel(true)
        motion.layout = function(total,scroll)
            local height = opts.sidebar and page or math.min(total,page)
            f:SetPageHeight(start+height+bottom)
            viewport:SetSize(W,height)
            content:SetHeight(total)
            limit = math.max(0,total-height)
            track:SetSize(m.track,height-2*m.scrollInset)
            track:SetShown(limit > 0)
            thumb:SetHeight(math.max(m.minThumb,(height-2*m.scrollInset)*height/math.max(height,total)))
            travel = height-2*m.scrollInset-thumb:GetHeight()
            scrollTo(scroll or offset,true)
        end
        motion.layout(y,view.scroll)
        if f.inline then f.inline:Sync() end
        if shrinking then
            for i=#ghosts,1,-1 do
                local g = ghosts[i]
                if (g.key and present[g.key]) or (not g.key and presentHeaders[g.group]) then
                    g.row:Hide(); table.remove(ghosts,i)
                end
            end
            for _,g in ipairs(snapshots) do
                local retained = g.key and present[g.key]
                    or not g.key and presentHeaders[g.group]
                if retained then g.row:Hide() else
                    g.row:SetAlpha(g.alpha)
                    ghosts[#ghosts+1] = g
                end
            end
            if #ghosts>0 or #incoming>0 then viewport:SetScript("OnUpdate",ghostStep)
            else viewport:SetScript("OnUpdate",nil) end
            f:Slide(oldHeight,f:GetHeight(),shifts)
        end
        pages:after()
        bindActions()
    end
end
