local _, UI = ...

-- One overlay in the scrolling canvas. Never parent it to a pooled row:
-- refreshing the list temporarily hides rows, which would steal keyboard focus.
function UI.inlineEditor(f,content,rows)
    local u, opts = f.ui, f.options
    local c,m = f.theme.colors,f.theme.metrics
    local editor = CreateFrame("Frame",nil,content)
    editor:SetSize(m.editWidth,m.buttonHeight)
    editor:SetFrameLevel(content:GetFrameLevel()+6)
    editor:SetRoundLayoutToNearestPixel(true)
    editor:Hide()
    local box = u.input(editor,0,m.editWidth-29,true)
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT",0,-2)
    box:SetTextInsets(4,4,0,0)
    box:SetJustifyH("CENTER")
    u.fill(editor,0,m.editHeight+1,m.editWidth-29,1,c.mint,"ARTWORK")
    local active,group,target,widget,warning

    local function clearWarning()
        if warning then
            warning = false
            GameTooltip:Hide()
            box:SetTextColor(unpack(c.white))
        end
    end
    local function cancel()
        active,group,target = nil,nil,nil
        if widget then widget.modify:SetShown(widget.editable) end
        widget = nil
        editor:SetScript("OnUpdate",nil)
        box:ClearFocus()
        clearWarning()
        editor:Hide()
    end
    function editor:Sync()
        if not active then return end
        for _,r in ipairs(rows) do
            local row = r.data
            if r:IsShown() and r.editable and row.key==active and r.groupKey==group
                and (row.targetKey or row.key)==target then
                widget = r
                r.modify:Hide()
                self:ClearAllPoints()
                self:SetPoint("TOPLEFT",r,"TOPLEFT",m.width-m.padding-m.editButton-m.editWidth,-(m.rowHeight-m.buttonHeight)/2)
                return row
            end
        end
        cancel()
    end
    function editor:Begin(row,key)
        cancel()
        active,group,target = row.key,key,row.targetKey or row.key
        local current = self:Sync()
        if not current then return false end
        GameTooltip:Hide()
        box:SetText(tostring(current.goal))
        self:SetAlpha(.6)
        self:Show()
        local elapsed = 0
        self:SetScript("OnUpdate",function(_,dt)
            elapsed = UI.ramp(elapsed+dt/.09)
            self:SetAlpha(1-.4*(1-elapsed)^2)
            if elapsed==1 then self:SetScript("OnUpdate",nil) end
        end)
        box:SetFocus()
        box:HighlightText()
        return true
    end
    local function save()
        local row = editor:Sync()
        if not row then return end
        local text, max = box:GetText(), row.max or 99999
        local n = text:match("^%d+$") and tonumber(text)
        if not n or n<1 or n>max then
            warning = true
            box:SetTextColor(unpack(c.amber))
            GameTooltip:SetOwner(box,"ANCHOR_RIGHT")
            GameTooltip:SetText(row.targetLabel or row.label,unpack(UI.tooltip.title))
            GameTooltip:AddLine(opts.invalidAmount(max),unpack(UI.tooltip.warning))
            GameTooltip:Show()
            box:SetFocus()
            box:HighlightText()
            return
        end
        cancel()
        opts.commitAmount(row,n)
    end
    editor.box,editor.Cancel = box,cancel
    editor.save = u.button(editor,m.editWidth-29,0,29,m.buttonHeight,save)
    u.fill(editor.save,0,2,29,m.editHeight,c.field)
    u.symbol(editor.save,"C",0,0,29,m.buttonHeight,"confirm",c.mint)
    box:SetScript("OnEnterPressed",save)
    box:SetScript("OnEscapePressed",cancel)
    box:SetScript("OnTextChanged",clearWarning)
    f:HookScript("OnHide",cancel)
    return editor
end
