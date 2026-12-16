local _, UI = ...
-- This is the only exported global. All UI state belongs to individual windows.
SwicUI = UI
UI.version = "1.1.0"
UI.media = "Interface\\AddOns\\SwicUI\\Media\\"
local gold, mint, amber = {1,.82,.52}, {.49,.89,.77}, {1,.73,.41}
local white, dim, edge = {.94,.96,1}, {.65,.73,.84}, {.18,.24,.33}
local night, field = {.046,.072,.125}, {.105,.15,.226}
local W, H = 384, 42
local HEADER, SUBHEADER = 24, 22

UI.colors = {gold=gold, mint=mint, amber=amber, white=white, dim=dim, edge=edge, night=night, field=field}
UI.width, UI.rowHeight, UI.headerHeight, UI.subheaderHeight = W, H, HEADER, SUBHEADER

function UI.scalePercent(value)
    return math.max(65, math.min(125, 5*math.floor((tonumber(value) or 75)/5 + .5)))
end

function UI.ramp(t)
    return math.max(0,math.min(1,t))
end

function UI.line(parent,width,color)
    local l = parent:CreateLine(nil,"ARTWORK")
    l:SetThickness(width)
    l:SetColorTexture(unpack(color))
    return l
end

function UI.stroke(l,parent,x,y,u,v)
    l:SetStartPoint("TOPLEFT",parent,x,-y)
    l:SetEndPoint("TOPLEFT",parent,u,-v)
end

-- Frame coordinates use the frame's scale; store offsets in parent units.
-- Anchor snapped edges, so they stay put when the window changes size.
function UI.snap(frame)
    local scale = frame:GetScale()
    local px = PixelUtil.GetPixelToUIUnitFactor()/UIParent:GetEffectiveScale()
    local function axis(center,size,total,low,high)
        local pos,half = center*scale,size*scale/2
        if pos-half <= 5*px+.0001 then return low,0 end
        if total-pos-half <= 5*px+.0001 then return high,0 end
        local delta = pos-total/2
        return "",math.abs(delta) <= 12*px+.0001 and 0 or delta
    end
    local x,y = frame:GetCenter()
    local horizontal,dx = axis(x,frame:GetWidth(),UIParent:GetWidth(),"LEFT","RIGHT")
    local vertical,dy = axis(y,frame:GetHeight(),UIParent:GetHeight(),"BOTTOM","TOP")
    local anchor = vertical..horizontal
    return anchor ~= "" and anchor or "CENTER",dx,dy
end

-- Only send ASCII to Lua's byte-wise lower(). Other capital letters in our
-- locales are two-byte UTF-8 characters.
local capitals = "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝĄĆĘŁŃŚŹŻŒŸАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
local small    = "àáâãäåæçèéêëìíîïñòóôõöùúûüýąćęłńśźżœÿабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
local letters = {}
for i=1,#capitals,2 do letters[capitals:sub(i,i+1)] = small:sub(i,i+1) end
local function lower(text)
    return (text:gsub("[A-Z]",string.lower):gsub("[\194-\223][\128-\191]",letters))
end

-- Only filter temporary display groups; the underlying model, active checks
-- and saved fold states are untouched. Match literal words, not Lua patterns.
function UI.search(groups, text, translate)
    local words = {}
    for word in lower(text):gmatch("%S+") do words[#words+1] = word end
    local function filter(list, parent)
        local found = {}
        for _,g in ipairs(list) do
            local context = parent.." "..g.name.." "..(translate and translate(g.name) or g.name)
            if g.children then
                local children = filter(g.children,context)
                if #children > 0 then
                    found[#found+1] = {key=g.key,name=g.name,children=children}
                end
            else
                local matches = {}
                for _,row in ipairs(g.rows) do
                    local content = lower(table.concat({context,row.label,row.setting or "",row.tip or "",
                        row.id or "",row.code or "",row.search or ""}," "))
                    local ok = true
                    for _,word in ipairs(words) do
                        if not content:find(word,1,true) then ok = false; break end
                    end
                    if ok then matches[#matches+1] = row end
                end
                if #matches > 0 then
                    found[#found+1] = {key=g.key,name=g.name,rows=matches}
                end
            end
        end
        return found
    end
    return filter(groups,"")
end
