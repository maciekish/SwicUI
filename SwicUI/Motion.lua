local _, UI = ...

-- Fold state and hit targets change immediately. A clipped, non-interactive
-- copy of the outgoing section keeps its contents visible while it closes.
-- Only copy what fits in the viewport, and reuse the copies on later folds.
function UI.foldMotion(f,content,rows,headers,makeRow,paint,makeHeader)
    local viewport = f.viewport
    local clip = CreateFrame("Frame",nil,content)
    clip:SetWidth(content:GetWidth())
    clip:SetClipsChildren(true)
    clip:Hide()
    local motion, copies, labels = {}, {}, {}
    local active

    local function position(o)
        return -select(5,o:GetPoint())
    end

    local function snapshot(header,top)
        local nr,nh = 0,0
        local bottom = top+viewport:GetHeight()
        -- A sibling (or a parent-level heading) ends the outgoing section.
        for _,h in pairs(headers) do
            if h:IsShown() and h:GetHeight()>=header:GetHeight() then
                local y = position(h)
                if y>=top then bottom = math.min(bottom,y) end
            end
        end
        for _,r in ipairs(rows) do
            local y = r:IsShown() and position(r)
            if y and y>=top and y<bottom then
                nr = nr+1
                if not copies[nr] then
                    local copy = makeRow(true)
                    copy:SetParent(clip)
                    copy:EnableMouse(false)
                    copy.modify:EnableMouse(false)
                    copy.remove:EnableMouse(false)
                    copy.info:EnableMouse(false)
                    copy.waypoint:EnableMouse(false)
                    copy.action:EnableMouse(false)
                    copies[nr] = copy
                end
                local h = headers[r.groupKey]
                paint(copies[nr],r.data,y-top,h and h:GetHeight()==UI.subheaderHeight)
                copies[nr].data = nil
            end
        end
        for _,h in pairs(headers) do
            local y = h:IsShown() and position(h)
            if y and y>=top and y<bottom and h:GetHeight()==UI.subheaderHeight then
                nh = nh+1
                if not labels[nh] then
                    local copy = makeHeader(true)
                    copy:SetParent(clip)
                    copy:EnableMouse(false)
                    labels[nh] = copy
                end
                local copy = labels[nh]
                copy.titleText:SetText(h.titleText:GetText())
                copy.mark:SetText(h.mark:GetText())
                copy:SetPoint("TOPLEFT",0,top-y)
                copy:Show()
            end
        end
    end

    local function clearCopies()
        for _,r in ipairs(copies) do r:Hide() end
        for _,h in ipairs(labels) do h:Hide() end
        clip:Hide()
    end

    local function finish()
        if not active then return end
        viewport:SetScript("OnUpdate",nil)
        for _,p in ipairs(active.items) do
            if p.child then p.widget:SetParent(content) end
            p.widget:SetPoint("TOPLEFT",0,-p.y)
        end
        clearCopies()
        if not f:IsClosing() and not f:IsDeparting() then motion.layout(active.target) end
        active = nil
    end
    motion.finish = finish

    local function step(_,elapsed)
        if f:IsClosing() or f:IsDeparting() then finish(); return end
        local a = active
        a.t = math.min(1,a.t+elapsed/.18)
        if a.t==1 then finish(); return end
        local eased = a.t*a.t*(3-2*a.t)
        local size = a.from+(a.target-a.from)*eased
        local reveal = size-a.closed
        clip:SetHeight(math.max(.01,reveal))
        clip:SetAlpha(math.min(1,reveal/UI.rowHeight))
        for _,p in ipairs(a.items) do
            if not p.child then p.widget:SetPoint("TOPLEFT",0,-p.y+a.target-size) end
        end
        motion.layout(size,a.offset)
        a.offset = nil
    end

    function motion:toggle(header,closing,offset)
        -- Reversing the same fold starts at the current, not the final, height.
        local from = content:GetHeight()
        if active and active.header~=header then from = active.target end
        finish()
        local before = content:GetHeight()
        local top = position(header)+header:GetHeight()
        if closing then snapshot(header,top) end
        f.options.redraw()
        local target = content:GetHeight()
        local extent = math.abs(target-before)
        if extent==0 or from==target or not header:IsShown() then clearCopies(); return end
        local closed = math.min(before,target)
        local items = {}
        clip:ClearAllPoints()
        clip:SetPoint("TOPLEFT",0,-top)
        clip:Show()
        for _,pool in ipairs({headers,rows}) do
            for _,o in pairs(pool) do
                local y = o:IsShown() and position(o)
                if y and y>=top then
                    local child = not closing and y<top+extent
                    items[#items+1] = {widget=o,y=y,child=child}
                    if child then
                        o:SetParent(clip)
                        o:SetPoint("TOPLEFT",0,top-y)
                    end
                end
            end
        end
        active = {header=header,items=items,t=0,closed=closed,from=from,target=target,offset=offset}
        step(viewport,0)
        if active then viewport:SetScript("OnUpdate",step) end
    end
    return motion
end
