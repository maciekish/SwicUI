-- Lua 5.1 stand-in for the WoW UI calls used by the test suite.
-- Models script dispatch, anchors, scale and visibility, not GPU rendering.
-- A second dofile in the same test process may inherit named mock frames.
local wow = {frames=UIParent and UIParent.mockFrames or {}}
local Frame = {}
Frame.__index = Frame
local focus, cursorX, cursorY, pressed

function wow.loadAddon(folder, name, skip)
    local private = {}
    for line in io.lines(folder.."/"..name..".toc") do
        local file = line:match("^%s*(.-)%s*$"):gsub("\\","/")
        if file ~= skip and file:sub(1,1) ~= "#" and file:match("%.lua$") then
            assert(loadfile(folder.."/"..file))(name, private)
        end
    end
    return private
end

function wow.find(predicate)
    for _, f in ipairs(wow.frames) do
        if f:IsVisible() and predicate(f) then return f end
    end
    error("No matching visible widget", 2)
end

function wow.mouse(x, y, down)
    cursorX, cursorY, pressed = x, y, down
end

function GetCursorPosition() return cursorX, cursorY end
function IsMouseButtonDown(button) return button == "LeftButton" and pressed end
function GetLocale() return "enUS" end
function GetCurrentKeyBoardFocus() return focus end

function CreateFrame(kind, name, parent)
    local f = setmetatable({
        kind=kind, globalName=name, parent=parent, points={}, scripts={},
        level=parent and parent.level+1 or 0, text="", shown=true, scale=1, alpha=1,
    }, Frame)
    if name then
        assert(_G[name] == nil, "Duplicate frame: "..name)
        _G[name] = f
    end
    table.insert(wow.frames, f)
    return f
end

function Frame:GetName() return self.globalName end
function Frame:GetObjectType() return self.kind end
function Frame:GetParent() return self.parent end
function Frame:SetParent(parent) self.parent = parent end
function Frame:SetFrameLevel(level) self.level = level end
function Frame:GetFrameLevel() return self.level end
function Frame:SetFrameStrata(name) self.strata=name end
function Frame:GetFrameStrata()
    return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM"
end
function Frame:SetToplevel(on) self.toplevel=on end
function Frame:IsToplevel() return self.toplevel==true end
function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:GetScript(name) return self.scripts[name] end
function Frame:Fire(name, ...)
    local fn = self:GetScript(name)
    if fn then return fn(self, ...) end
end
function Frame:Click(key) self:Fire("OnClick", key or "LeftButton") end
function Frame:HookScript(name, fn)
    local before = self:GetScript(name)
    self:SetScript(name, function(...)
        if before then before(...) end
        fn(...)
    end)
end

function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:SetShown(shown)
    shown = not not shown
    if self.shown == shown then return end
    self.shown = shown
    self:Fire(shown and "OnShow" or "OnHide")
end
function Frame:Show() self:SetShown(true) end
function Frame:Hide() self:SetShown(false) end
function Frame:SetClipsChildren(clip) self.clip = clip end
function Frame:SetAlpha(a) self.alpha = a end
function Frame:GetAlpha() return self.alpha end
function Frame:SetScale(scale) self.scale = scale end
function Frame:GetScale() return self.scale end
function Frame:GetEffectiveScale()
    return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1)
end

function Frame:SetSize(w,h)
    if self.w == w and self.h == h then return end
    self.w, self.h = w, h
    self:Fire("OnSizeChanged", w, h)
end
function Frame:SetWidth(w) self:SetSize(w,self.h) end
function Frame:SetHeight(h) self:SetSize(self.w,h) end
function Frame:SetPoint(point, relative, anchor, x, y)
    if type(relative) == "number" then
        x,y,relative,anchor = relative,anchor,nil,nil
    elseif type(anchor) == "number" then
        x,y,anchor = anchor,x,nil
    end
    local record = {point, relative or self.parent, anchor or point, x or 0, y or 0}
    for i,p in ipairs(self.points) do
        if p[1] == point then self.points[i] = record; return end
    end
    table.insert(self.points,record)
end
function Frame:ClearAllPoints() self.points = {} end
function Frame:SetAllPoints(other)
    self:ClearAllPoints()
    self:SetPoint("BOTTOMLEFT",other)
    self:SetPoint("TOPRIGHT",other)
end
function Frame:GetPoint(i)
    if self.points[i or 1] then return unpack(self.points[i or 1]) end
end
function Frame:GetNumPoints() return #self.points end

-- WoW reports screen coordinates in the receiver's own units, measured
-- from the bottom left. Two different anchors can determine its extent.
local function fraction(point, low, high)
    if point:find(low) then return 0 end
    if point:find(high) then return 1 end
    return .5
end
local function axis(f, low, high, offset)
    local origin, anchor
    local size = offset == 4 and (f.w or 0) or (f.h or 0)
    for _,p in ipairs(f.points) do
        local ref = p[2]
        local start, extent = axis(ref,low,high,offset)
        local ratio = ref:GetEffectiveScale()/f:GetEffectiveScale()
        local target = (start + extent*fraction(p[3],low,high))*ratio + p[offset]
        local at = fraction(p[1],low,high)
        if not origin then
            origin,anchor = target,at
        elseif at ~= anchor then
            size = (target-origin)/(at-anchor)
        end
    end
    return (origin or 0)-(anchor or 0)*size, size
end
function Frame:GetLeft() return (axis(self,"LEFT","RIGHT",4)) end
function Frame:GetBottom() return (axis(self,"BOTTOM","TOP",5)) end
function Frame:GetWidth() return select(2,axis(self,"LEFT","RIGHT",4)) end
function Frame:GetHeight() return select(2,axis(self,"BOTTOM","TOP",5)) end
function Frame:GetRight() return self:GetLeft()+self:GetWidth() end
function Frame:GetTop() return self:GetBottom()+self:GetHeight() end
function Frame:GetCenter() return self:GetLeft()+self:GetWidth()/2,self:GetBottom()+self:GetHeight()/2 end
function Frame:GetSize() return self:GetWidth(),self:GetHeight() end
function Frame:SetScrollChild(child)
    self.child = child
    child:SetPoint("TOPLEFT")
end
function Frame:SetVerticalScroll(offset)
    assert(offset >= 0 and offset <= math.max(0,self.child:GetHeight()-self:GetHeight())+.001, "Scroll out of range")
    self.offset = offset
    self.child:SetPoint("TOPLEFT",0,offset)
end
function Frame:GetVerticalScroll() return self.offset or 0 end

function Frame:CreateTexture(name,layer,_,order)
    local f = CreateFrame("Texture",name,self)
    f.layer,f.order = layer,order
    return f
end
function Frame:CreateFontString(name,layer)
    local f = CreateFrame("FontString",name,self)
    f.layer = layer
    return f
end
function Frame:CreateLine(name) return CreateFrame("Line",name,self) end
function Frame:SetTexCoord(...) self.uv = {...} end
function Frame:SetTexture(path) self.texture = path; return true end
function Frame:GetTexture() return self.texture end
function Frame:SetColorTexture(...) self.color = {...} end
function Frame:SetFont(path,size,flags)
    self.font,self.fs,self.flags = path,size,flags
    return true
end
function Frame:GetFont() return self.font,self.fs,self.flags end
function Frame:SetText(value)
    local text = tostring(value or "")
    if text == self.text then return end
    self.text = text
    self:Fire("OnTextChanged",false)
end
function Frame:GetText() return self.text end
function Frame:SetTextColor(r,g,b,a) self.textColor={r,g,b,a or 1} end
function Frame:GetTextColor() return unpack(self.textColor) end
-- Approximate advance for layout tests; this mock does not rasterize fonts.
function Frame:GetUnboundedStringWidth() return #self.text*(self.fs or 12)*.58 end
function Frame:EnableMouse(enabled) self.mouse = enabled end
function Frame:HasFocus() return focus == self end
function Frame:SetFocus()
    if focus then focus:ClearFocus() end
    focus = self
    self:Fire("OnEditFocusGained")
end
function Frame:ClearFocus()
    if focus ~= self then return end
    focus = nil
    self:Fire("OnEditFocusLost")
end

-- Renderer-only properties and client-managed actions not simulated here.
for method in ([[
    EnableMouseWheel HighlightText RegisterEvent RegisterForClicks RegisterForDrag
    SetAutoFocus SetClampedToScreen SetCursorPosition SetDrawLayer SetEndPoint
    SetHighlightTexture SetJustifyH SetJustifyV SetMaxLetters SetMovable SetNumeric
    SetRoundLayoutToNearestPixel SetStartPoint SetTextInsets
    SetThickness SetUserPlaced SetVertexColor SetWordWrap StartMoving StopMovingOrSizing
]]):gmatch("%S+") do Frame[method] = function() end end

PixelUtil = {}
function PixelUtil.GetPixelToUIUnitFactor() return .5 end
function PixelUtil.GetNearestPixelSize(size, scale, minimum)
    local pixel = PixelUtil.GetPixelToUIUnitFactor()/scale
    return math.max(minimum or 0, math.floor(size/pixel+.5))*pixel
end

function wow.reset()
    for _,f in ipairs(wow.frames) do
        if f.globalName and _G[f.globalName] == f then _G[f.globalName] = nil end
    end
    focus, UISpecialFrames, wow.frames = nil, {}, {}
    wow.mouse(0,0,false)
    UIParent = CreateFrame("Frame","UIParent")
    UIParent.mockFrames = wow.frames
    UIParent:SetSize(1600,900)
    Minimap = CreateFrame("Frame","Minimap",UIParent)
    Minimap:SetSize(150,150)
    Minimap:SetPoint("CENTER")
    GameTooltip = CreateFrame("GameTooltip","GameTooltip",UIParent)
    function GameTooltip:SetOwner(owner) self.owner = owner end
    function GameTooltip:GetOwner() return self.owner end
    function GameTooltip:AddLine(text) self.line = text end
    GameTooltip:Hide()
end

wow.reset()
return wow
