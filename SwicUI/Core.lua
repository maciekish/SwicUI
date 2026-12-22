local _, UI = ...
-- This is the only exported global. All UI state belongs to individual windows.
SwicUI = UI
UI.version = "1.11.0"

-- An explicit Automatic must survive a reload even if a previously
-- disabled add-on still has a private language from before synchronization.
local supported = {enUS=true,deDE=true,esES=true,frFR=true,plPL=true,ptBR=true,ruRU=true}
local languages = {}
local function pickLanguage(code)
    if code~=nil and not supported[code] then return end
    SwicUILanguage = code or "auto"
    for _,apply in pairs(languages) do
        local ok,err = pcall(apply,code,false)
        if not ok then geterrorhandler()(err) end
    end
end

function UI.bindLanguage(id,previous,apply)
    -- Adopt the first explicit legacy preference, never an automatic default.
    if SwicUILanguage~="auto" and not supported[SwicUILanguage] and supported[previous] then
        pickLanguage(previous)
    end
    languages[id] = apply
    apply(supported[SwicUILanguage] and SwicUILanguage or nil,true)
    return pickLanguage
end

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
