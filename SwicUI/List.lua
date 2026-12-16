local _, UI = ...
local W,H,HEADER,SUBHEADER = UI.width,UI.rowHeight,UI.headerHeight,UI.subheaderHeight
local c = UI.colors
local actionIcons = {sell="S", stash="T", buy="B", repair="M", confirm="K"}
local gold,mint,amber,white,dim,edge,field = c.gold,c.mint,c.amber,c.white,c.dim,c.edge,c.field

-- One viewport and a pool of reusable controls per window. Redraws never
-- allocate a second set of rows just because the search or language changed.
function UI.attachList(f,db)
    local opts, body, u = f.options, f.body, f.ui
    local L, draw = opts.translate, opts.redraw
    local place,fill,button,label,input,symbol = u.place,u.fill,u.button,u.label,u.input,u.symbol
    local rows, offset, limit = {}, 0, 0
    local viewport = CreateFrame("ScrollFrame", nil, body)
    viewport:SetClipsChildren(true)
    local content = CreateFrame("Frame", nil, viewport)
    content:SetSize(W-12,1)
    viewport:SetScrollChild(content)

    -- The whole strip is a hit target, not just the narrow painted thumb.
    local track = CreateFrame("Frame", nil, body)
    track:SetFrameLevel(viewport:GetFrameLevel()+8)
    track:EnableMouse(true)
    local rail = track:CreateTexture(nil,"BACKGROUND")
    rail:SetPoint("TOP",0,0)
    rail:SetPoint("BOTTOM",0,0)
    rail:SetWidth(3)
    rail:SetColorTexture(unpack(edge))
    local thumb = track:CreateTexture(nil,"ARTWORK")
    thumb:SetSize(6,32)
    thumb:SetColorTexture(unpack(gold))
    local travel, grab = 0, 0

    local function scrollTo(value,layout)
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
                row.separator:SetShown(row.bottom < content:GetHeight() and math.abs(row.bottom-bottom) > 2)
            end
        end
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP",0,limit > 0 and -travel*offset/limit or 0)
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
    local empty = label(content,15,8,W-30,42,14,mint,"CENTER")
    local searchBar = place(CreateFrame("Frame",nil,body),0,0,W,44)
    local search = input(searchBar,14,356,false)
    search:SetMaxLetters(80)
    search:SetTextInsets(9,34,0,0)
    local prompt = label(search,9,0,302,30,13,dim)
    local query, searchFolds = "", {}
    local function resetSearch()
        search:ClearFocus()
        query, searchFolds = "", {}
        search:SetText("")
    end
    local erase = button(searchBar,338,8,32,30,function()
        resetSearch()
        offset = 0
        draw()
        search:SetFocus()
    end)
    symbol(erase,"X",6,5,20,20,17,dim)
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
        return visible and y+44 or y, query
    end
    if opts.commitAmount then
        assert(opts.invalidAmount,"SwicUI: provide an invalidAmount message")
        f.inline = UI.inlineEditor(f,content,rows)
        search:SetScript("OnEditFocusGained",f.inline.Cancel)
    end
    local actionTint = {dim[1],dim[2],dim[3],.76}
    local function activate(self)
        local r = self:GetParent()
        local callback = opts[self.handler]
        if not callback or not r.data or not self.tip or self.disabled or not self:IsVisible() then return end
        -- The host may replace the action with a confirmation on this very row.
        if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        callback(r.data)
    end
    local function makeRow()
        local r = button(content,0,0,W-12,H,function(self)
            if opts.click then opts.click(self.data,self.groupKey) end
        end)
        r.separator = fill(r,16,H-1,W-32,1,{.13,.18,.26})
        r.icon = symbol(r,"C",12,9,24,24,22,white)
        r.name = label(r,46,3,218,20,14,white)
        r.detail = label(r,46,22,220,15,11,dim)
        r.value = label(r,253,0,114,H,12,white,"RIGHT")
        r.info = button(r,0,6,22,30)
        r.waypoint = button(r,0,6,22,30,activate)
        r.action = button(r,0,6,22,30,activate)
        r.waypoint.handler, r.action.handler = "waypoint", "action"
        symbol(r.info,"I",2,6,18,18,17,actionTint)
        r.waypoint.icon = symbol(r.waypoint,"W",2,6,18,18,17,actionTint)
        r.action.icon = symbol(r.action,"",2,6,18,18,17,dim)
        r:SetScript("OnHide",function(self)
            if not self.info.tip and not self.waypoint.tip and not self.action.tip then return end
            local owner = GameTooltip:GetOwner()
            if owner == self or owner == self.info or owner == self.waypoint or owner == self.action then
                GameTooltip:Hide()
            end
        end)
        r.modify = button(r,254,4,84,34,function()
            if f.inline then f.inline:Begin(r.data,r.groupKey)
            else opts.edit(r.data,r.groupKey) end
        end)
        fill(r.modify,0,2,84,30,field)
        r.amount = label(r.modify,2,0,54,34,13,gold,"CENTER")
        symbol(r.modify,"E",58,7,19,19,18,gold)
        r.remove = button(r,338,4,30,34,function() opts.remove(r.data) end)
        r.deleteIcon = symbol(r.remove,"X",4,6,22,22,18,dim)
        return r
    end

    -- Keep disabled controls hoverable, but never route a click to the row.
    local function configure(b,title,tip,disabled)
        if tip == "" or (b.handler and not disabled and not opts[b.handler]) then tip = nil end
        b.title, b.tip = title, tip or nil
        b.disabled = b.tip and disabled
        b:SetAlpha(b.disabled and .45 or 1)
        b:SetShown(b.tip ~= nil)
    end

    -- Allocate from the right: hiding one control leaves no empty hit area.
    local function position(b,x)
        if not b.tip then return x end
        x = x-b:GetWidth()
        b:SetPoint("TOPLEFT",x,-6)
        return x
    end

    local function actions(r,view,enabled)
        local icon = enabled and actionIcons[view.actionIcon]
        configure(r.info,r.title,enabled and view.infoTip)
        configure(r.waypoint,r.title,enabled and view.waypointTip,view.waypointDisabled)
        configure(r.action,r.title,icon and view.actionTip,view.actionDisabled)
        r.action.icon:SetText(r.action.tip and icon or "")
        r.action.icon:SetTextColor(unpack(icon == "K" and mint or dim))

        local active = r.info.tip or r.waypoint.tip or r.action.tip
        local width = 114
        if active then
            width = math.min(width,math.max(46,math.ceil(r.value:GetUnboundedStringWidth())+4))
        end
        local x = 367-width
        r.value:SetPoint("TOPLEFT",x,0)
        r.value:SetWidth(width)
        if not active then return end
        x = position(r.info,x-3)
        x = position(r.action,x)
        x = position(r.waypoint,x)
        return x-46-4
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
        r.value:SetText(view.value or L(row.on and "On" or "Off"))
        r.value:SetTextColor(unpack(color))
        local icon = view.icon or (row.on and "1" or "0")
        r.bottom = y+H
        r.icon:SetText(icon)
        r.icon:SetTextColor(unpack(color))
        local indent = nested and 12 or 0
        r.icon:ClearAllPoints()
        r.icon:SetPoint("TOPLEFT",9+indent,-6)
        r.detail:ClearAllPoints()
        r.detail:SetPoint("TOPLEFT",46+indent,-22)
        r.name:ClearAllPoints()
        r.name:SetPoint("TOPLEFT",46+indent,sub == "" and -11 or -3)
        r.name:SetText(view.name or row.label)
        r.name:SetTextColor(unpack(view.muted and dim or white))
        r.detail:SetText(sub)
        local room = actions(r,view,row.on ~= false and not edit and not remove)
        r.name:SetWidth((room or (view.wide and 244 or 204))-indent)
        r.detail:SetWidth(math.min(room or math.huge,view.detailWidth or room or 204)-indent)
        r.value:SetShown(not edit)
        r.editable = edit
        r.modify:SetShown(edit)
        r.remove:SetShown(not not remove)
    end
    local headers = {}
    local folds = {}
    local motion
    local function makeHeader(nested)
        local height = nested and SUBHEADER or HEADER
        local b = place(CreateFrame("Button", nil, content),0,0,W-12,height)
        b:SetScript("OnClick",function(self)
            local key = self.section
            folds[key] = not folds[key]
            if opts.cancel then opts.cancel() end
            motion:toggle(self,folds[key],offset)
        end)
        local inset = nested and 32 or 16
        local tint = nested and dim or gold
        local width = W - inset - 18
        fill(b,inset,height-1,width,1,edge)
        fill(b,inset,height-1,width,1,tint,"HIGHLIGHT")
        b.mark = symbol(b,"V",inset-2,0,14,height,13,tint)
        b.titleText = label(b,inset+17,0,width-17,height,12,tint)
        return b
    end

    function f:Render(groups,view)
        if not motion then
            motion = UI.foldMotion(f,content,rows,headers,makeRow,paint,makeHeader)
            f:HookScript("OnHide",motion.finish)
        end
        motion.finish()
        local compact, shrinking, start = view.compact, view.shrinking, view.start
        folds = query ~= "" and searchFolds or view.folds or folds
        if query ~= "" then groups = UI.search(groups,query,L) end
        local y, used = 0, 0
        local oldHeight = f:GetHeight()
        local previous, shifts
        if shrinking then
            previous,shifts = {},{}
            for _,r in ipairs(rows) do
                if r:IsShown() and r.data.key then previous[r.data.key] = -select(5,r:GetPoint()) end
            end
            for key,h in pairs(headers) do
                if h:IsShown() then previous[key] = -select(5,h:GetPoint()) end
            end
        end
        local function shift(obj,key)
            if not previous or not previous[key] or previous[key] <= y then return end
            shifts[#shifts+1] = {obj=obj,y=y,delta=previous[key]-y}
            obj:SetPoint("TOPLEFT",0,-previous[key])
        end
        for _, r in ipairs(rows) do r:Hide() end
        for _, h in pairs(headers) do h:Hide() end
        local function showGroup(group, nested)
            local key = group.key
            local expanded = view.flat or not folds[key]
            if not view.flat then
                headers[key] = headers[key] or makeHeader(nested)
                local b = headers[key]
                b.section = key
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",0,-y)
                shift(b,key)
                b.titleText:SetText(L(group.name))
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
                used = used+1
                rows[used] = rows[used] or makeRow()
                rows[used].groupKey = key
                if view.jump and view.jump == row.key and (not view.jumpGroup or key == view.jumpGroup) then
                    offset = y - (nested and SUBHEADER or HEADER)
                end
                paint(rows[used],row,y,nested)
                shift(rows[used],row.key)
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
        local bottom = compact and 0 or 38
        local room = db.enabled.drawer ~= false and f.bar.room or UIParent:GetHeight()/f:GetScale()-20
        local available = room-start-bottom-12
        viewport:ClearAllPoints()
        viewport:SetPoint("TOPLEFT",0,-start)
        viewport:SetRoundLayoutToNearestPixel(true)
        track:ClearAllPoints()
        track:SetPoint("TOPLEFT",W-15,-start-4)
        track:SetRoundLayoutToNearestPixel(true)
        motion.layout = function(total,scroll)
            local height = math.min(total, math.max(48,math.min(400,available)))
            f:SetSize(W,start+height+bottom)
            viewport:SetSize(W-12,height)
            content:SetHeight(total)
            limit = math.max(0,total-height)
            track:SetSize(15,height-8)
            track:SetShown(limit > 0)
            thumb:SetHeight(math.max(24,(height-8)*height/total))
            travel = height-8-thumb:GetHeight()
            scrollTo(scroll or offset,true)
        end
        motion.layout(y)
        if f.inline then f.inline:Sync() end
        if shrinking then f:Slide(oldHeight,f:GetHeight(),shifts) end
    end
end
