local _, UI = ...

-- Original transparent artwork, shared by windows, bars, buttons and cards.
local art = {
    default=true, citadel=true, ember=true, parchment=true, WARRIOR=true,
    PALADIN=true, HUNTER=true, ROGUE=true, PRIEST=true, SHAMAN=true,
    MAGE=true, WARLOCK=true, DRUID=true, alliance=true, horde=true, winter=true,
}
local cornerSize = {window=32, bar=24, cell=21, button=12}
local thickness = {window=10, bar=10, cell=6, button=4}
local points = {"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}
local coords = {{0,1,0,1},{1,0,0,1},{0,1,1,0},{1,0,1,0}}

-- The painter owns and reuses its regions for the lifetime of the host frame.
function UI.ornaments(frame,kind)
    local rims, corners, segments = nil, nil, {}
    local active, definition
    local function resize()
        if not active then return end
        local w, h = frame:GetWidth(), frame:GetHeight()
        local size = math.max(.01,math.min(cornerSize[kind],w/2,h/2))
        local thick = math.max(.01,math.min(thickness[kind],w/2,h/2))
        for i,corner in ipairs(corners) do
            corner:SetSize(size,size)
            corner:SetShown(frame.joinEdge~=(i<=2 and 1 or 2))
        end
        for side=1,4 do
            local horizontal = side<=2
            local inset = size*.55
            local startInset = not horizontal and frame.joinEdge==1 and 0 or inset
            local endInset = not horizontal and frame.joinEdge==2 and 0 or inset
            local length = side==frame.joinEdge and 0 or math.max(0,(horizontal and w or h)-startInset-endInset)
            local count = math.min(24,math.ceil(length/32))
            local pool = segments[side]
            for i=1,count do
                local part = pool[i]
                if not part then
                    part = frame:CreateTexture(nil,"OVERLAY")
                    pool[i] = part
                end
                part:ClearAllPoints()
                local start = startInset + (i-1)*length/count
                if horizontal then
                    part:SetPoint(side==1 and "TOPLEFT" or "BOTTOMLEFT",frame,side==1 and "TOPLEFT" or "BOTTOMLEFT",start,0)
                    part:SetSize(length/count,thick)
                else
                    part:SetPoint(side==3 and "TOPLEFT" or "TOPRIGHT",frame,side==3 and "TOPLEFT" or "TOPRIGHT",0,-start)
                    part:SetSize(thick,length/count)
                end
                part:SetTexture(UI.media.."Ornaments\\"..definition..(horizontal and "_edge" or "_vertical"))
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
            corner:SetTexCoord(unpack(coords[i]))
            corners[i] = corner
        end
        frame:HookScript("OnSizeChanged",resize)
    end
    return function(def)
        local id = def and def.artistic
        active = not not (id and art[id])
        definition = id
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
                if active then corner:SetTexture(UI.media.."Ornaments\\"..id) end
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
