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

-- Sidebars and tabs provide their own order. A host with drill-down
-- navigation only needs to pass its stack depth to Render.
function UI.pageMotion(f,rows,headers,empty,snapshotRow,snapshotHeader,mouse)
    local v = f.viewport
    local page,order,depth,slide,blank
    local motion = {}

    local function restore(keepOutgoing)
        for i=#slide.parts,1,-1 do
            local part=slide.parts[i]
            if keepOutgoing and part.outgoing then break end
            local o=part.object
            if part.outgoing then o:Hide()
            elseif o~=empty then mouse(o,true) end
            o:SetAlpha(1)
            o:SetPoint("TOPLEFT",part.x,part.y)
            slide.parts[i]=nil
        end
    end

    function motion:finish(hidden)
        if hidden then page,order,depth=nil,nil,nil end
        if not slide then return end
        v:SetScript("OnUpdate",nil)
        restore(false)
        slide=nil
    end

    local function step(_,dt)
        slide.age = math.min(1,slide.age+dt/.2)
        if slide.age==1 then motion:finish(); return end
        local remaining = (1-slide.age)^3
        local travel = slide.direction*v:GetWidth()
        for _,part in ipairs(slide.parts) do
            local o = part.object
            local dx = travel*remaining
            if part.outgoing then
                dx = dx-travel
                o:SetAlpha(.45+.55*remaining)
            end
            o:SetPoint("TOPLEFT",part.x+dx,part.y)
        end
    end

    local function collect(outgoing,scroll)
        for _,pool in ipairs({rows,headers,{empty}}) do
            for _,o in pairs(pool) do
                if o:IsShown() then
                    local _,_,_,x,y=o:GetPoint()
                    local top = -y-scroll
                    if top<v:GetHeight() and top+o:GetHeight()>0 then
                        local part=o
                        if outgoing then
                            if pool==rows then
                                local h=headers[o.groupKey]
                                part=snapshotRow(o,top,h and h:GetHeight()==UI.subheaderHeight,{})
                            elseif pool==headers then
                                part=snapshotHeader(o,top)
                            else
                                blank=blank or f.ui.label(empty:GetParent(),x,0,empty:GetWidth(),
                                    empty:GetHeight(),"empty",f.theme.colors.mint,"CENTER")
                                blank:SetText(empty:GetText())
                                blank:Show()
                                part=blank
                            end
                            y=-top
                        elseif o~=empty then
                            mouse(o,false)
                        end
                        local items=slide.parts
                        items[#items+1]={object=part,x=x,y=y,outgoing=outgoing}
                    end
                end
            end
        end
    end

    function motion:before(view)
        local nextDepth = view.depth or 0
        if slide and page==f.listPage and depth==nextDepth and not view.shrinking and not view.compact then
            -- A new roll or clock tick can repaint the incoming list mid-slide.
            restore(true)
            return
        end
        self:finish()
        local direction
        if page and f.listPage then
            if page~=f.listPage then direction=f.listOrder>order and 1 or -1
            elseif nextDepth~=depth then direction=nextDepth>depth and 1 or -1 end
        end
        page,order,depth=f.listPage,f.listOrder,nextDepth
        if not direction or not f:IsVisible() or view.compact or view.shrinking then return end
        if C_CVar and C_CVar.GetCVarBool then
            local ok,reduced=pcall(C_CVar.GetCVarBool,"reducedMotion")
            if ok and reduced then return end
        end
        slide={direction=direction,parts={},age=0}
        collect(true,v:GetVerticalScroll())
    end

    function motion:after()
        if not slide then return end
        local scroll=v:GetVerticalScroll()
        local delta=(slide.scroll or 0)-scroll
        for _,part in ipairs(slide.parts) do part.y=part.y+delta end
        slide.scroll=scroll
        collect(false,scroll)
        step(v,0)
        v:SetScript("OnUpdate",step)
    end
    return motion
end
