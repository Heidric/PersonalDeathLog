local PDL = PersonalDeathLog

if not PDL then
    return
end

PDL.rowCount = 8
PDL.listPage = 1
PDL.selectedDeathIndex = 1

PDL.backdrop = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 16,
    insets = {
        left = 4,
        right = 4,
        top = 4,
        bottom = 4,
    },
}

local function CreateSectionFrame(parent, width, height, point, relativeTo, relativePoint, offsetX, offsetY)
    local frame = CreateFrame("Frame", nil, parent)

    frame:SetWidth(width)
    frame:SetHeight(height)
    frame:SetPoint(point, relativeTo, relativePoint, offsetX, offsetY)
    frame:SetBackdrop(PDL.backdrop)
    frame:SetBackdropColor(0, 0, 0, 0.65)

    return frame
end

local function CreateLabel(parent, text, point, relativeTo, relativePoint, offsetX, offsetY, fontObject)
    local label = parent:CreateFontString(nil, "ARTWORK", fontObject or "GameFontNormal")

    label:SetPoint(point, relativeTo, relativePoint, offsetX, offsetY)
    label:SetJustifyH("LEFT")
    label:SetText(text)

    return label
end

local function CreateValueLabel(parent, point, relativeTo, relativePoint, offsetX, offsetY)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")

    label:SetPoint(point, relativeTo, relativePoint, offsetX, offsetY)
    label:SetJustifyH("RIGHT")
    label:SetWidth(48)

    return label
end

local function CreateSlider(name, parent, labelText, lowText, highText, minValue, maxValue, step, point, relativeTo, relativePoint, offsetX, offsetY)
    local slider = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")

    slider:SetPoint(point, relativeTo, relativePoint, offsetX, offsetY)
    slider:SetWidth(136)
    slider:SetHeight(16)
    slider:SetMinMaxValues(minValue, maxValue)
    slider:SetValueStep(step)

    _G[name .. "Text"]:SetText(labelText)
    _G[name .. "Low"]:SetText(lowText)
    _G[name .. "High"]:SetText(highText)

    slider.valueLabel = CreateValueLabel(parent, "LEFT", slider, "RIGHT", 6, 0)
    slider.valueLabel:SetWidth(42)

    return slider
end

local function CreateCheckbox(name, parent, labelText, point, relativeTo, relativePoint, offsetX, offsetY)
    local check = CreateFrame("CheckButton", name, parent, "UICheckButtonTemplate")

    check:SetPoint(point, relativeTo, relativePoint, offsetX, offsetY)
    _G[name .. "Text"]:SetText(labelText)

    return check
end

local function CreateScrollButtons(parent, targetFrame, anchorPoint, relativeTo, relativePoint, offsetX, offsetY)
    local up = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    local down = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

    up:SetWidth(22)
    up:SetHeight(18)
    up:SetPoint(anchorPoint, relativeTo, relativePoint, offsetX, offsetY)
    up:SetText("^")
    up:SetScript("OnClick", function()
        targetFrame:ScrollUp()
    end)

    down:SetWidth(22)
    down:SetHeight(18)
    down:SetPoint("TOP", up, "BOTTOM", 0, -2)
    down:SetText("v")
    down:SetScript("OnClick", function()
        targetFrame:ScrollDown()
    end)

    return up, down
end

function PDL:EnsureFonts()
    if not self.popupFont then
        self.popupFont = CreateFont("PDLPopupFont")
    end

    if not self.previewFont then
        self.previewFont = CreateFont("PDLPreviewFont")
    end

    self.popupFont:SetFont(STANDARD_TEXT_FONT, self.db.popup.fontSize, "")
    self.previewFont:SetFont(STANDARD_TEXT_FONT, self.db.popup.fontSize, "")
end

function PDL:RenderLog(frame, entry)
    local index
    local lineCount
    local lineText

    frame:Clear()

    if not entry then
        frame:AddMessage("No death log selected.")
        return
    end

    lineCount = table.getn(entry.lines or {})

    if lineCount == 0 then
        frame:AddMessage("No matching combat lines were captured.")
        return
    end

    for index = 1, lineCount do
        lineText = self:FormatLogLine(entry.lines[index])
        frame:AddMessage(lineText, 1, 1, 1)
    end
end

function PDL:ApplyPopupStyle()
    local popup = self.popupFrame
    local preview = self.previewFrame
    local alpha = self.db.popup.bgAlpha

    self:EnsureFonts()

    if popup then
        popup:SetScale(self.db.popup.scale)
        popup:SetWidth(self.db.popup.width)
        popup:SetHeight(self.db.popup.height)
        popup:SetBackdropColor(0, 0, 0, alpha)
        popup.logFrame:SetFontObject(self.popupFont)
        popup.logFrame:SetWidth(self.db.popup.width - 52)
        popup.logFrame:SetHeight(self.db.popup.height - 72)
        popup.closeButton:SetPoint("TOPRIGHT", popup, "TOPRIGHT", -6, -6)
        popup.title:SetPoint("TOPLEFT", popup, "TOPLEFT", 14, -14)
        popup.meta:SetPoint("TOPLEFT", popup.title, "BOTTOMLEFT", 0, -6)
        popup.logFrame:SetPoint("TOPLEFT", popup, "TOPLEFT", 16, -50)
        popup.scrollUp:SetPoint("TOPLEFT", popup.logFrame, "TOPRIGHT", 6, 0)
    end

    if preview then
        preview:SetBackdropColor(0, 0, 0, alpha)
        preview.logFrame:SetFontObject(self.previewFont)
        preview.scrollUp:SetPoint("TOPLEFT", preview.logFrame, "TOPRIGHT", 6, 0)
    end
end

function PDL:CreatePopupFrame()
    local frame = CreateFrame("Frame", "PDLPopupFrame", UIParent)
    local closeButton
    local title
    local meta
    local logFrame
    local scrollUp
    local scrollDown

    frame:SetWidth(self.db.popup.width)
    frame:SetHeight(self.db.popup.height)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop(self.backdrop)
    frame:SetBackdropColor(0, 0, 0, self.db.popup.bgAlpha)
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    frame:Hide()

    title = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -14)
    title:SetText("Personal Death Log")

    meta = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    meta:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    meta:SetText("")

    closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)

    logFrame = CreateFrame("ScrollingMessageFrame", nil, frame)
    logFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -50)
    logFrame:SetWidth(self.db.popup.width - 52)
    logFrame:SetHeight(self.db.popup.height - 72)
    logFrame:SetJustifyH("LEFT")
    logFrame:SetFading(false)
    logFrame:SetMaxLines(500)

    scrollUp, scrollDown = CreateScrollButtons(frame, logFrame, "TOPLEFT", logFrame, "TOPRIGHT", 6, 0)

    frame.closeButton = closeButton
    frame.title = title
    frame.meta = meta
    frame.logFrame = logFrame
    frame.scrollUp = scrollUp
    frame.scrollDown = scrollDown

    self.popupFrame = frame
end

function PDL:CreateSettingsFrame()
    local frame = CreateFrame("Frame", "PDLSettingsFrame", UIParent)
    local closeButton
    local settingsPanel
    local listPanel
    local previewPanel
    local title
    local subtitle
    local prevButton
    local nextButton
    local openButton
    local rowIndex
    local previewScrollUp
    local previewScrollDown

    frame:SetWidth(820)
    frame:SetHeight(540)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop(self.backdrop)
    frame:SetBackdropColor(0, 0, 0, 0.92)
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    frame:Hide()

    title = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -14)
    title:SetText("Personal Death Log")

    subtitle = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    subtitle:SetText("/pdl toggles this window. /pdl show opens the latest saved death.")

    closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    closeButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)

    settingsPanel = CreateSectionFrame(frame, 286, 480, "TOPLEFT", frame, "TOPLEFT", 12, -46)
    CreateLabel(settingsPanel, "Popup and retention settings", "TOPLEFT", settingsPanel, "TOPLEFT", 12, -12, "GameFontHighlight")

    self.secondsSlider = CreateSlider("PDLSecondsSlider", settingsPanel, "Logged seconds", "1", "30", 1, 30, 1, "TOPLEFT", settingsPanel, "TOPLEFT", 16, -42)
    self.secondsSlider:SetScript("OnValueChanged", function()
        local value = math.floor(self.secondsSlider:GetValue() + 0.5)

        self.db.recordSeconds = value
        self.secondsSlider.valueLabel:SetText(value .. "s")
    end)

    self.maxDeathsSlider = CreateSlider("PDLMaxDeathsSlider", settingsPanel, "Saved deaths", "1", "100", 1, 100, 1, "TOPLEFT", self.secondsSlider, "BOTTOMLEFT", 0, -34)
    self.maxDeathsSlider:SetScript("OnValueChanged", function()
        local value = math.floor(self.maxDeathsSlider:GetValue() + 0.5)

        self.db.maxDeaths = value
        self.maxDeathsSlider.valueLabel:SetText(tostring(value))
        self:TrimSavedDeaths()
        self:RefreshDeathList()
        self:RefreshSelectedDeath()
    end)

    self.scaleSlider = CreateSlider("PDLScaleSlider", settingsPanel, "Popup scale", "0.7", "1.5", 0.70, 1.50, 0.05, "TOPLEFT", self.maxDeathsSlider, "BOTTOMLEFT", 0, -34)
    self.scaleSlider:SetScript("OnValueChanged", function()
        local value = math.floor((self.scaleSlider:GetValue() * 100) + 0.5) / 100

        self.db.popup.scale = value
        self.scaleSlider.valueLabel:SetText(string.format("%.2f", value))
        self:ApplyPopupStyle()
    end)

    self.widthSlider = CreateSlider("PDLWidthSlider", settingsPanel, "Popup width", "320", "760", 320, 760, 10, "TOPLEFT", self.scaleSlider, "BOTTOMLEFT", 0, -34)
    self.widthSlider:SetScript("OnValueChanged", function()
        local value = math.floor(self.widthSlider:GetValue() + 0.5)

        self.db.popup.width = value
        self.widthSlider.valueLabel:SetText(tostring(value))
        self:ApplyPopupStyle()
    end)

    self.heightSlider = CreateSlider("PDLHeightSlider", settingsPanel, "Popup height", "180", "520", 180, 520, 10, "TOPLEFT", self.widthSlider, "BOTTOMLEFT", 0, -34)
    self.heightSlider:SetScript("OnValueChanged", function()
        local value = math.floor(self.heightSlider:GetValue() + 0.5)

        self.db.popup.height = value
        self.heightSlider.valueLabel:SetText(tostring(value))
        self:ApplyPopupStyle()
    end)

    self.fontSlider = CreateSlider("PDLFontSlider", settingsPanel, "Font size", "8", "18", 8, 18, 1, "TOPLEFT", self.heightSlider, "BOTTOMLEFT", 0, -34)
    self.fontSlider:SetScript("OnValueChanged", function()
        local value = math.floor(self.fontSlider:GetValue() + 0.5)

        self.db.popup.fontSize = value
        self.fontSlider.valueLabel:SetText(tostring(value))
        self:ApplyPopupStyle()
        self:RefreshSelectedDeath()
    end)

    self.alphaSlider = CreateSlider("PDLAlphaSlider", settingsPanel, "Background alpha", "10%", "100%", 0.10, 1.00, 0.05, "TOPLEFT", self.fontSlider, "BOTTOMLEFT", 0, -34)
    self.alphaSlider:SetScript("OnValueChanged", function()
        local value = math.floor((self.alphaSlider:GetValue() * 100) + 0.5) / 100

        self.db.popup.bgAlpha = value
        self.alphaSlider.valueLabel:SetText(string.format("%d%%", value * 100))
        self:ApplyPopupStyle()
    end)

    self.showTimestampsCheck = CreateCheckbox("PDLShowTimestampsCheck", settingsPanel, "Show relative timestamps", "TOPLEFT", self.alphaSlider, "BOTTOMLEFT", -4, -18)
    self.showTimestampsCheck:SetScript("OnClick", function()
        if self.showTimestampsCheck:GetChecked() then
            self.db.popup.showTimestamps = 1
        else
            self.db.popup.showTimestamps = 0
        end

        self:RefreshSelectedDeath()

        if self.popupFrame and self.popupFrame:IsShown() and self.lastShownDeath then
            self:ShowDeathPopup(self.lastShownDeath)
        end
    end)

    self.autoShowCheck = CreateCheckbox("PDLAutoShowCheck", settingsPanel, "Show popup automatically on death", "TOPLEFT", self.showTimestampsCheck, "BOTTOMLEFT", 0, -8)
    self.autoShowCheck:SetScript("OnClick", function()
        if self.autoShowCheck:GetChecked() then
            self.db.popup.autoShow = 1
        else
            self.db.popup.autoShow = 0
        end
    end)

    CreateLabel(settingsPanel, "Use Shift + drag on the minimap icon to move it.", "TOPLEFT", self.autoShowCheck, "BOTTOMLEFT", 4, -20, "GameFontDisableSmall")

    listPanel = CreateSectionFrame(frame, 484, 190, "TOPLEFT", settingsPanel, "TOPRIGHT", 16, 0)
    CreateLabel(listPanel, "Saved deaths", "TOPLEFT", listPanel, "TOPLEFT", 12, -12, "GameFontHighlight")

    self.deathRows = {}

    for rowIndex = 1, self.rowCount do
        local row = CreateFrame("Button", nil, listPanel)
        local topOffset = -34 - ((rowIndex - 1) * 18)
        local rowButton = row

        row:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 12, topOffset)
        row:SetWidth(460)
        row:SetHeight(16)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")

        row.text = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        row.text:SetPoint("LEFT", row, "LEFT", 4, 0)
        row.text:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row.text:SetJustifyH("LEFT")
        row.text:SetText("")

        row:SetScript("OnClick", function()
            self.selectedDeathIndex = rowButton.index
            self:RefreshDeathList()
            self:RefreshSelectedDeath()
        end)

        self.deathRows[rowIndex] = row
    end

    prevButton = CreateFrame("Button", nil, listPanel, "UIPanelButtonTemplate")
    prevButton:SetWidth(70)
    prevButton:SetHeight(20)
    prevButton:SetPoint("BOTTOMLEFT", listPanel, "BOTTOMLEFT", 12, 12)
    prevButton:SetText("Prev")
    prevButton:SetScript("OnClick", function()
        if self.listPage > 1 then
            self.listPage = self.listPage - 1
            self:RefreshDeathList()
        end
    end)

    nextButton = CreateFrame("Button", nil, listPanel, "UIPanelButtonTemplate")
    nextButton:SetWidth(70)
    nextButton:SetHeight(20)
    nextButton:SetPoint("LEFT", prevButton, "RIGHT", 8, 0)
    nextButton:SetText("Next")
    nextButton:SetScript("OnClick", function()
        self.listPage = self.listPage + 1
        self:RefreshDeathList()
    end)

    openButton = CreateFrame("Button", nil, listPanel, "UIPanelButtonTemplate")
    openButton:SetWidth(120)
    openButton:SetHeight(20)
    openButton:SetPoint("RIGHT", listPanel, "RIGHT", -12, 0)
    openButton:SetPoint("BOTTOM", listPanel, "BOTTOM", 0, 12)
    openButton:SetText("Open selected")
    openButton:SetScript("OnClick", function()
        local entry = self.db.deaths[self.selectedDeathIndex]

        if entry then
            self:ShowDeathPopup(entry)
        end
    end)

    self.prevPageButton = prevButton
    self.nextPageButton = nextButton

    previewPanel = CreateSectionFrame(frame, 484, 274, "TOPLEFT", listPanel, "BOTTOMLEFT", 0, -16)
    CreateLabel(previewPanel, "Preview", "TOPLEFT", previewPanel, "TOPLEFT", 12, -12, "GameFontHighlight")

    previewPanel.meta = previewPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    previewPanel.meta:SetPoint("TOPLEFT", previewPanel, "TOPLEFT", 12, -30)
    previewPanel.meta:SetJustifyH("LEFT")
    previewPanel.meta:SetText("")

    previewPanel.logFrame = CreateFrame("ScrollingMessageFrame", nil, previewPanel)
    previewPanel.logFrame:SetPoint("TOPLEFT", previewPanel, "TOPLEFT", 12, -48)
    previewPanel.logFrame:SetWidth(444)
    previewPanel.logFrame:SetHeight(212)
    previewPanel.logFrame:SetJustifyH("LEFT")
    previewPanel.logFrame:SetFading(false)
    previewPanel.logFrame:SetMaxLines(500)

    previewScrollUp, previewScrollDown = CreateScrollButtons(previewPanel, previewPanel.logFrame, "TOPLEFT", previewPanel.logFrame, "TOPRIGHT", 6, 0)
    previewPanel.scrollUp = previewScrollUp
    previewPanel.scrollDown = previewScrollDown

    if UISpecialFrames then
        table.insert(UISpecialFrames, "PDLSettingsFrame")
    end

    self.settingsFrame = frame
    self.previewFrame = previewPanel
end

function PDL:CreateMinimapButton()
    local button = CreateFrame("Button", "PDLMinimapButton", Minimap)
    local highlight

    button:SetWidth(31)
    button:SetHeight(31)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    button.background:SetAllPoints(button)
    button.background:SetVertexColor(0, 0, 0, 1)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetDrawLayer("ARTWORK", 1)
    button.icon:SetTexture("Interface\\Icons\\INV_Misc_Bone_HumanSkull_01")
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.icon:SetWidth(18)
    button.icon:SetHeight(18)
    button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)

    button.border = button:CreateTexture(nil, "OVERLAY")
    button.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button.border:SetWidth(54)
    button.border:SetHeight(54)
    button.border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)

    highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetWidth(40)
    highlight:SetHeight(40)
    highlight:SetPoint("CENTER", button, "CENTER", 0, 0)
    highlight:SetBlendMode("ADD")
    highlight:SetVertexColor(1, 1, 1, 0.75)
    button.highlight = highlight

    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", function()
        if arg1 == "LeftButton" and not IsShiftKeyDown() then
            self:ToggleSettings()
        elseif arg1 == "RightButton" then
            if self.lastDeath then
                self:ShowDeathPopup(self.lastDeath)
            else
                self:ToggleSettings()
            end
        end
    end)

    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_LEFT")
        GameTooltip:AddLine("Personal Death Log")
        GameTooltip:AddLine("Left-click: Open settings", 1, 1, 1)
        GameTooltip:AddLine("Right-click: Open latest death", 1, 1, 1)
        GameTooltip:AddLine("Shift + drag: Move button", 0.75, 0.75, 0.75)
        GameTooltip:Show()
    end)

    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    button:SetScript("OnDragStart", function()
        if IsShiftKeyDown() then
            button:SetScript("OnUpdate", function()
                self:UpdateMinimapButtonFromCursor()
            end)
        end
    end)

    button:SetScript("OnDragStop", function()
        button:SetScript("OnUpdate", nil)
    end)

    self.minimapButton = button
end

function PDL:ComputeAngleFromOffsets(offsetX, offsetY)
    local angle

    if offsetX == 0 then
        if offsetY >= 0 then
            return 90
        end

        return 270
    end

    angle = math.deg(math.atan(offsetY / offsetX))

    if offsetX < 0 then
        angle = angle + 180
    elseif offsetY < 0 then
        angle = angle + 360
    end

    return angle
end

function PDL:UpdateMinimapButtonFromCursor()
    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetScale()
    local centerX, centerY = Minimap:GetCenter()
    local offsetX
    local offsetY

    cursorX = cursorX / scale
    cursorY = cursorY / scale

    offsetX = cursorX - centerX
    offsetY = cursorY - centerY

    self.db.minimap.angle = self:ComputeAngleFromOffsets(offsetX, offsetY)
    self:UpdateMinimapButtonPosition()
end

function PDL:UpdateMinimapButtonPosition()
    local button = self.minimapButton
    local angle = self.db.minimap.angle or 220
    local radians = math.rad(angle)
    local radius = 80
    local offsetX = math.cos(radians) * radius
    local offsetY = math.sin(radians) * radius

    if not button then
        return
    end

    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", offsetX, offsetY)
end

function PDL:ShowDeathPopup(entry)
    if not self.popupFrame then
        return
    end

    self.lastShownDeath = entry

    self.popupFrame.meta:SetText(self:BuildDeathTitle(entry))
    self:RenderLog(self.popupFrame.logFrame, entry)
    self.popupFrame:Show()
end

function PDL:ToggleSettings()
    if not self.settingsFrame then
        return
    end

    if self.settingsFrame:IsShown() then
        self.settingsFrame:Hide()
    else
        self.settingsFrame:Show()
        self:RefreshSettingsValues()
        self:RefreshDeathList()
        self:RefreshSelectedDeath()
    end
end

function PDL:RefreshSettingsValues()
    if not self.settingsFrame then
        return
    end

    self.secondsSlider:SetValue(self.db.recordSeconds)
    self.secondsSlider.valueLabel:SetText(self.db.recordSeconds .. "s")

    self.maxDeathsSlider:SetValue(self.db.maxDeaths)
    self.maxDeathsSlider.valueLabel:SetText(tostring(self.db.maxDeaths))

    self.scaleSlider:SetValue(self.db.popup.scale)
    self.scaleSlider.valueLabel:SetText(string.format("%.2f", self.db.popup.scale))

    self.widthSlider:SetValue(self.db.popup.width)
    self.widthSlider.valueLabel:SetText(tostring(self.db.popup.width))

    self.heightSlider:SetValue(self.db.popup.height)
    self.heightSlider.valueLabel:SetText(tostring(self.db.popup.height))

    self.fontSlider:SetValue(self.db.popup.fontSize)
    self.fontSlider.valueLabel:SetText(tostring(self.db.popup.fontSize))

    self.alphaSlider:SetValue(self.db.popup.bgAlpha)
    self.alphaSlider.valueLabel:SetText(string.format("%d%%", self.db.popup.bgAlpha * 100))

    self.showTimestampsCheck:SetChecked(self.db.popup.showTimestamps == 1)
    self.autoShowCheck:SetChecked(self.db.popup.autoShow == 1)
end

function PDL:RefreshDeathList()
    local deaths = self.db.deaths or {}
    local total = table.getn(deaths)
    local maxPage = math.max(1, math.ceil(total / self.rowCount))
    local firstIndex
    local rowIndex
    local globalIndex
    local row
    local entry

    if self.listPage > maxPage then
        self.listPage = maxPage
    end

    if self.listPage < 1 then
        self.listPage = 1
    end

    if total == 0 then
        self.selectedDeathIndex = nil
    elseif not self.selectedDeathIndex or not deaths[self.selectedDeathIndex] then
        self.selectedDeathIndex = 1
    end

    firstIndex = ((self.listPage - 1) * self.rowCount) + 1

    for rowIndex = 1, self.rowCount do
        globalIndex = firstIndex + rowIndex - 1
        row = self.deathRows[rowIndex]
        entry = deaths[globalIndex]

        if entry then
            row.index = globalIndex
            row.text:SetText(entry.title or self:BuildDeathTitle(entry))

            if self.selectedDeathIndex == globalIndex then
                row.text:SetTextColor(1.0, 0.82, 0.0)
            else
                row.text:SetTextColor(1.0, 1.0, 1.0)
            end

            row:Show()
        else
            row.index = nil
            row.text:SetText("")
            row:Hide()
        end
    end

    if self.prevPageButton then
        if self.listPage > 1 then
            self.prevPageButton:Enable()
        else
            self.prevPageButton:Disable()
        end
    end

    if self.nextPageButton then
        if self.listPage < maxPage then
            self.nextPageButton:Enable()
        else
            self.nextPageButton:Disable()
        end
    end
end

function PDL:RefreshSelectedDeath()
    local entry

    if not self.previewFrame then
        return
    end

    entry = self.selectedDeathIndex and self.db.deaths[self.selectedDeathIndex] or nil

    if entry then
        self.previewFrame.meta:SetText(self:BuildDeathTitle(entry))
    else
        self.previewFrame.meta:SetText("No saved death logs.")
    end

    self:RenderLog(self.previewFrame.logFrame, entry)
end

function PDL:CreateUI()
    self:CreatePopupFrame()
    self:CreateSettingsFrame()
    self:CreateMinimapButton()
end
