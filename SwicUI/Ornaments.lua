local _, UI = ...

-- Original transparent artwork, shared by windows, bars, buttons and cards.
local art = {
    default=true, citadel=true, ember=true, parchment=true, WARRIOR=true,
    PALADIN=true, HUNTER=true, ROGUE=true, PRIEST=true, SHAMAN=true,
    MAGE=true, WARLOCK=true, DRUID=true, alliance=true, horde=true, winter=true,
}
-- Corners use a 64-unit square, with each rail occupying exactly 32
-- units. Scale them as a pair: the lip must meet at every zoom level.
local compact = {cell=8, button=5}
local points = {"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}
local coords = {{0,1,0,1},{1,0,0,1},{0,1,1,0},{1,0,1,0}}

-- The painter owns and reuses its regions for the lifetime of the host frame.
-- Keep selection local to this host. Other addons opt in independently.
-- SetSVG returns success; absent APIs and unsupported files keep the TGA.
local function material(part,id,suffix,opts,parts)
    if parts then parts[part]=true end
    local vector = opts and opts.vectorArt or false
    if part.material==id and part.requestedSVG==vector then return end
    local path = UI.media.."Ornaments\\"..id..suffix
    part.material,part.requestedSVG = id,vector
    if part.hasVector then
        part:ClearSVG()
        part.hasVector = nil
    end
    if vector and part.SetSVG and part.ClearSVG then
        local ok,loaded = pcall(part.SetSVG,part,path..".svg")
        if ok and loaded then
            part.hasVector=true
            return
        end
    end
    part:SetTexture(path)
end

function UI.ornaments(frame,kind,opts,parts)
    local rims, corners, segments = nil, nil, {}
    local active, definition, depth, accent
    local function resize()
        if not active then return end
        local w, h = frame:GetWidth(), frame:GetHeight()
        local thick = math.max(.01,math.min(depth,w/4,h/(frame.joinEdge and 2 or 4)))
        local size = thick*2
        for i,corner in ipairs(corners) do
            corner:SetSize(size,size)
            material(corner,definition,"",opts,parts)
            corner:SetTexCoord(unpack(coords[i]))
            corner:SetShown(frame.joinEdge~=(i<=2 and 1 or 2))
        end
        for side=1,4 do
            local horizontal = side<=2
            local inset = size*.81
            local startInset = not horizontal and frame.joinEdge==1 and 0 or inset
            local endInset = not horizontal and frame.joinEdge==2 and 0 or inset
            local length = side==frame.joinEdge and 0 or math.max(0,(horizontal and w or h)-startInset-endInset)
            local count = math.min(24, math.floor(length/(depth*4.5)+.5))
            if length > 0 and count == 0 then count = 1 end
            -- A short button gets its four sculpted terminals and a simple
            -- connecting line, not an entire sword compressed to five pixels.
            local simple = kind=="button"
            if simple and length>0 then count = 1 end
            local pool = segments[side]
            for i=1,count do
                local part = pool[i]
                if not part then
                    part = frame:CreateTexture(nil,"OVERLAY")
                    pool[i] = part
                end
                part:ClearAllPoints()
                local start = startInset + (i-1)*length/count
                local rail = simple and math.min(1,thick) or thick
                local pad = simple and thick-rail or 0
                if horizontal then
                    part:SetPoint(side==1 and "TOPLEFT" or "BOTTOMLEFT",frame,side==1 and "TOPLEFT" or "BOTTOMLEFT",start,side==1 and -pad or pad)
                    part:SetSize(length/count,rail)
                else
                    part:SetPoint(side==3 and "TOPLEFT" or "TOPRIGHT",frame,side==3 and "TOPLEFT" or "TOPRIGHT",side==3 and pad or -pad,-start)
                    part:SetSize(rail,length/count)
                end
                if simple then
                    part:SetColorTexture(accent[1],accent[2],accent[3],.67)
                else
                    material(part,definition,horizontal and "_edge" or "_vertical",opts,parts)
                    -- Clip rather than squeeze a motif into a narrow rail.
                    -- Keep the opaque return on the glass side when mirroring.
                    local crop = count==1 and math.max(0,.5-length/(thick*6)) or 0
                    if horizontal then
                        part:SetTexCoord(crop,1-crop,side==2 and 1 or 0,side==2 and 0 or 1)
                    else
                        part:SetTexCoord(side==4 and 1 or 0,side==4 and 0 or 1,crop,1-crop)
                    end
                end
                part:Show()
            end
            for i=count+1,#pool do pool[i]:Hide() end
        end
    end
    local function makeRims()
        rims = {}
        for i=1,4 do
            local edge = frame:CreateTexture(nil,"OVERLAY")
            rims[i] = edge
            if i==1 then
                edge:SetPoint("TOPLEFT",frame,"TOPLEFT")
                edge:SetPoint("TOPRIGHT",frame,"TOPRIGHT")
            elseif i==2 then
                edge:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT")
                edge:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT")
            elseif i==3 then
                edge:SetPoint("TOPLEFT",frame,"TOPLEFT")
                edge:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT")
            else
                edge:SetPoint("TOPRIGHT",frame,"TOPRIGHT")
                edge:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT")
            end
            if i<=2 then edge:SetHeight(1) else edge:SetWidth(1) end
        end
    end
    local function makeArt()
        for i=1,4 do segments[i]={} end
        corners = {}
        for i,point in ipairs(points) do
            local corner = frame:CreateTexture(nil,"OVERLAY",nil,1)
            corner:SetPoint(point,frame,point)
            corners[i] = corner
        end
        frame:HookScript("OnSizeChanged",resize)
    end
    return function(def)
        local id = def and def.artistic
        active = not not (id and art[id])
        definition = id
        if active then
            depth = compact[kind] or UI.variants[id].frame.rim
            accent = def.colors.gold
        end
        local cleanRim = def and not active and kind=="cell"
        if cleanRim and not rims then makeRims() end
        if active and not corners then makeArt() end
        if rims then
            for _,edge in ipairs(rims) do
                if cleanRim then edge:SetColorTexture(unpack(def.colors.edge)) end
                edge:SetShown(not not cleanRim)
            end
        end
        if corners then
            for _,corner in ipairs(corners) do
                corner:SetShown(active)
            end
            if active then resize() else
                for _,pool in ipairs(segments) do
                    for _,part in ipairs(pool) do part:Hide() end
                end
            end
        end
    end
end
