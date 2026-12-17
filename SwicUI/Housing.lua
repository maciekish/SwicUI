local _, UI = ...

-- All measurements are relative to the glass, not to the monitor. The
-- retaining screws stay circular and the keycaps never grow with the list.
function UI.housing(frame)
    local pieces = {}
    local function slice(name,x,y,w,h,left,top,width,height)
        local t = pieces[name]
        if not t then
            t = frame:CreateTexture(nil,"OVERLAY")
            pieces[name] = t
            t:SetTexture(UI.instrumentTheme.housing.texture)
            t:SetTexCoord(x/256,(x+w)/256,y/256,(y+h)/256)
            t:SetRoundLayoutToNearestPixel(true)
        end
        t:SetPoint("TOPLEFT",left,-top)
        t:SetSize(width,height)
        t:Show()
    end
    return function(style,top,bottom,bar,keys,closed)
        for _,t in pairs(pieces) do t:Hide() end
        if not style then return end
        local width,height = frame:GetSize()
        local x = style.rim
        local span,screen = width-2*x,height-top-bottom
        if span<1 or screen<1 then return end
        if top>0 then slice("cap",164,0,28,52,x,0,span,top) end
        if bottom>0 then slice("base",164,132,28,52,x,height-bottom,span,bottom) end
        if bar and closed then
            local y = top>0 and height-3 or 0
            slice("barEnd",164,0,28,3,0,y,width,3)
        end
        for i=1,2 do
            local u,left = (i-1)*83,(i-1)*(width-x)
            if top>0 then slice("cap"..i,u,0,76,52,left,0,x,top) end
            if bottom>0 then slice("base"..i,u,132,76,52,left,height-bottom,x,bottom) end
            slice("rim"..i,u,58,76,12,left,top,x,screen)
            for k,y in ipairs(keys or {}) do
                if k>6 then break end
                if y>=top and y<=height-bottom and y-24>=0 and y+22<=height then
                    slice(10*i+k,u,80,76,46,left,y-24,x,46)
                end
            end
        end
    end
end
