------------------------------------------------------------
-- TOAST MANAGER
-- Creates and manages popup notifications
------------------------------------------------------------

local Addon = IncentiveProgram

local toastManager = nil

local toastQueue = {}

local ToastManager = {
    new = function(self)
        local obj = {}
        setmetatable(obj, self)
        self.__index = self
        return obj
    end
}

function ToastManager:Create()
    local toastFrame = CreateFrame("Frame", "IncentiveProgramToastFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate")
    toastFrame:Hide()
    toastFrame:SetFrameStrata("LOW")
    toastFrame:SetSize(280, 60)
    toastFrame:SetMovable(true)
    toastFrame:SetClampedToScreen(true)

    -- Position
    local positionTop = Addon:GetSetting(Addon.Settings.ToastPositionTop)
    local positionLeft = Addon:GetSetting(Addon.Settings.ToastPositionLeft)

    if positionTop == -1 then
        toastFrame:SetPoint("CENTER", 0, 50)
    else
        toastFrame:SetPoint("BOTTOMLEFT", positionLeft, positionTop - 60)
    end

    -- Backdrop
    toastFrame:SetBackdrop({
        bgFile = "Interface\\FriendsFrame\\UI-Toast-Background",
        edgeFile = "Interface\\FriendsFrame\\UI-Toast-Border",
        tile = true,
        tileSize = 12,
        edgeSize = 12,
        insets = { left = 5, right = 5, top = 5, bottom = 5 }
    })

    -- Animation group
    local waitAndAnimOut = toastFrame:CreateAnimationGroup("WaitAndAnimOut")
    local fadeAnimation = waitAndAnimOut:CreateAnimation("Alpha")
    fadeAnimation:SetOrder(1)
    fadeAnimation:SetFromAlpha(1)
    fadeAnimation:SetToAlpha(0)
    fadeAnimation:SetDuration(1.5)
    fadeAnimation:SetStartDelay(4.05)
    fadeAnimation:SetScript("OnFinished", function()
        toastFrame:Hide()
    end)
    waitAndAnimOut.fadeOut = fadeAnimation

    -- Icon texture
    local iconTexture = toastFrame:CreateTexture(nil, "BORDER")
    iconTexture:SetSize(40, 40)
    iconTexture:SetPoint("LEFT", 8, 0)
    iconTexture:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    iconTexture:SetTexture(Addon.Icons.Satchel)

    -- Title text (Addon name)
    local titleText = toastFrame:CreateFontString(nil, "BORDER", "GameFontNormal")
    titleText:SetJustifyH("LEFT")
    titleText:SetPoint("TOPLEFT", 55, -8)
    titleText:SetPoint("RIGHT", -20, 0)
    titleText:SetTextColor(0.51, 0.773, 1)
    titleText:SetText("IncentiveProgram")

    -- Dungeon name text
    local dungeonText = toastFrame:CreateFontString(nil, "BORDER", "GameFontNormal")
    dungeonText:SetJustifyH("LEFT")
    dungeonText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -3)
    dungeonText:SetTextColor(1, 0.84, 0)

    -- Role text
    local roleText = toastFrame:CreateFontString(nil, "BORDER", "GameFontHighlightSmall")
    roleText:SetJustifyH("LEFT")
    roleText:SetPoint("TOPLEFT", dungeonText, "BOTTOMLEFT", 0, -3)
    roleText:SetTextColor(0.7, 0.7, 0.7)

    -- Click frame (for interactions)
    local clickFrame = CreateFrame("Button", nil, toastFrame)
    clickFrame:SetAllPoints(toastFrame)

    clickFrame:SetScript("OnEnter", function()
        waitAndAnimOut:Stop()
    end)

    clickFrame:SetScript("OnLeave", function()
        fadeAnimation:SetStartDelay(1)
        waitAndAnimOut:Play()
    end)

    clickFrame:EnableMouse(true)
    clickFrame:SetMovable(true)
    clickFrame:RegisterForDrag("LeftButton")
    clickFrame:RegisterForClicks("AnyUp")

    clickFrame:SetScript("OnDragStart", function(self)
        self:GetParent():StartMoving()
    end)

    clickFrame:SetScript("OnDragStop", function(self)
        self:GetParent():StopMovingOrSizing()
        Addon:SetSetting(Addon.Settings.ToastPositionTop, self:GetParent():GetTop())
        Addon:SetSetting(Addon.Settings.ToastPositionLeft, self:GetParent():GetLeft())
    end)

    -- Glow effect
    local glowFrame = CreateFrame("Frame")
    glowFrame:SetAllPoints(toastFrame)

    local glowTexture = glowFrame:CreateTexture(nil, "OVERLAY")
    glowTexture:SetSize(284, 64)
    glowTexture:SetTexture("Interface\\FriendsFrame\\UI-Toast-Flair")
    glowTexture:SetBlendMode("ADD")
    glowTexture:Hide()
    glowTexture:SetPoint("TOPLEFT", -2, 4)
    glowTexture:SetPoint("BOTTOMRIGHT", 2, -4)

    local glowAnimation = glowFrame:CreateAnimationGroup()

    local glowFadeIn = glowAnimation:CreateAnimation("Alpha")
    glowFadeIn:SetOrder(1)
    glowFadeIn:SetFromAlpha(0)
    glowFadeIn:SetToAlpha(1)
    glowFadeIn:SetDuration(0.2)

    local glowFadeOut = glowAnimation:CreateAnimation("Alpha")
    glowFadeOut:SetOrder(2)
    glowFadeOut:SetFromAlpha(1)
    glowFadeOut:SetToAlpha(0)
    glowFadeOut:SetDuration(0.5)

    glowAnimation:SetScript("OnPlay", function()
        glowTexture:Show()
    end)

    glowAnimation:SetScript("OnFinished", function()
        glowTexture:Hide()
    end)

    -- Close button
    local closeButton = CreateFrame("Button", nil, toastFrame)
    closeButton:SetSize(18, 18)
    closeButton:SetPoint("TOPRIGHT", -4, -3)
    closeButton:SetNormalTexture("Interface\\FriendsFrame\\UI-Toast-CloseButton-Up")
    closeButton:SetPushedTexture("Interface\\FriendsFrame\\UI-Toast-CloseButton-Down")
    closeButton:SetHighlightTexture("Interface\\FriendsFrame\\UI-Toast-CloseButton-Highlight")

    closeButton:SetScript("OnClick", function()
        for i = #toastQueue, 1, -1 do
            table.remove(toastQueue, i)
        end
        toastFrame:Hide()
    end)

    -- Hide handler (show next toast)
    toastFrame:SetScript("OnHide", function()
        if #toastQueue > 0 then
            self:ShowNextToast()
        end
    end)

    -- Store references
    self.mainFrame = toastFrame
    self.iconTexture = iconTexture
    self.dungeonText = dungeonText
    self.roleText = roleText
    self.clickFrame = clickFrame
    self.waitAndAnimOut = waitAndAnimOut
    self.glowAnimation = glowAnimation
end

function ToastManager:ShowNextToast()
    if not self.mainFrame then
        return
    end
    
    local toastData = toastQueue[1]
    if not toastData then
        return
    end

    table.remove(toastQueue, 1)

    self.dungeonText:SetText(toastData.dungeonName)
    self.roleText:SetText(toastData.roles)

    local texture = toastData.texture or Addon.Icons.Satchel
    self.iconTexture:SetTexture(texture)
    self.iconTexture:SetTexCoord(0.1, 0.9, 0.1, 0.9)

    self.clickFrame.arg1 = toastData.arg1
    self.clickFrame.arg2 = toastData.arg2

    if toastData.clickFunction then
        self.clickFrame:SetScript("OnClick", function(self, button)
            if button == "LeftButton" then
                toastData.clickFunction(Addon:GetMenu(), self.arg1, self.arg2)
            end
            self:GetParent():Hide()
        end)
    else
        self.clickFrame:SetScript("OnClick", function()
        end)
    end

    -- Position
    self.mainFrame:ClearAllPoints()
    local positionTop = Addon:GetSetting(Addon.Settings.ToastPositionTop)
    local positionLeft = Addon:GetSetting(Addon.Settings.ToastPositionLeft)

    if positionTop == -1 then
        self.mainFrame:SetPoint("CENTER", 0, 50)
    else
        self.mainFrame:SetPoint("BOTTOMLEFT", positionLeft, positionTop - 60)
    end

    -- Show with animations
    self.mainFrame:Show()
    self.glowAnimation:Play()
    self.waitAndAnimOut:Stop()

    if self.mainFrame:IsMouseOver() then
        self.waitAndAnimOut.fadeOut:SetStartDelay(1)
    else
        self.waitAndAnimOut.fadeOut:SetStartDelay(4.5)
        self.waitAndAnimOut:Play()
    end
end

function ToastManager:AddToast(dungeonName, roles, texture, arg1, arg2, clickFunction)
    local toast = {
        dungeonName = dungeonName or "",
        roles = roles or "",
        texture = texture or Addon.Icons.Satchel,
        arg1 = arg1,
        arg2 = arg2,
        clickFunction = clickFunction
    }

    table.insert(toastQueue, toast)

    if not self.mainFrame:IsShown() then
        self:ShowNextToast()
    end
end

function Addon:GetToast()
    if not toastManager then
        toastManager = Addon.ToastManager:new()
    end
    if not toastManager.mainFrame then
        toastManager:Create()
    end
    return toastManager
end

------------------------------------------------------------
-- DATA BROKER
-- LibDataBroker integration
------------------------------------------------------------
local DataBrokerManager = {
    new = function(self)
        local obj = {}
        setmetatable(obj, self)
        self.__index = self
        return obj
    end
}

function DataBrokerManager:Create()
    self.broker = LibStub("LibDataBroker-1.1"):NewDataObject("IncentiveProgram", {
        type = "data source",
        text = "0",
        value = "0",
        label = "Satchels",
        icon = Addon.Icons.Rare,
        OnClick = function(frame, button)
            Addon:GetFrame():OnClick(button, nil, frame)
        end,
        OnTooltipShow = function(tooltip)
            tooltip:SetText("IncentiveProgram")
            local count = dungeonManager and dungeonManager:GetSatchelCount() or 0
            if count > 0 then
                tooltip:AddLine(string.format("%d satchel(s) available", count), 1, 1, 1)
            else
                tooltip:AddLine("No satchels available", 0.7, 0.7, 0.7, true)
            end
            tooltip:AddLine("|cFFFFD700Left-click|r: View satchels")
            tooltip:AddLine("|cFFFFD700Right-click|r: Settings")
        end
    })
end

function DataBrokerManager:SetData(count, texture)
    if not self.broker then
        self:Create()
    end
    self.broker.text = count
    self.broker.value = count
    self.broker.icon = texture or Addon.Icons.None
end

-- Moved to core.lua

Addon.ToastManager = ToastManager
Addon.DataBrokerManager = DataBrokerManager

------------------------------------------------------------
-- MINIMAP ICON
------------------------------------------------------------
function Addon:InitializeMinimapIcon()
    local libDBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)

    if not libDBIcon then
        return
    end

    local minimapIconData = {
        icon = Addon.Icons.Rare,
        iconCoords = { 0.1, 0.9, 0.1, 0.9 },
        OnClick = function(frame, button)
            if button == "LeftButton" then
                Addon:GetFrame():OnClick(button, nil, frame)
            elseif button == "RightButton" then
                Addon:OpenOptions()
            end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:SetText("IncentiveProgram")
            local count = dungeonManager and dungeonManager:GetSatchelCount() or 0
            if count > 0 then
                tooltip:AddLine(string.format("%d satchel(s) available", count), 1, 1, 1)
            else
                tooltip:AddLine("No satchels available", 0.7, 0.7, 0.7, true)
            end
            tooltip:AddLine("|cFFFFD700Left-click|r: View satchels")
            tooltip:AddLine("|cFFFFD700Right-click|r: Settings")
        end
    }

    libDBIcon:Register("IncentiveProgram", minimapIconData, Addon.db.profile.minimap)

    -- Update icon visibility based on settings
    self:UpdateMinimapIcon()
end

function Addon:UpdateMinimapIcon()
    local libDBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)

    if not libDBIcon then
        return
    end

    local hideMinimap = Addon:GetSetting(Addon.Settings.HideMinimap)

    if hideMinimap then
        libDBIcon:Hide("IncentiveProgram")
    else
        libDBIcon:Show("IncentiveProgram")
    end
end

function Addon:UpdateMinimapIconData()
    local libDBIcon = LibStub:GetLibrary("LibDBIcon-1.0", true)

    if not libDBIcon then
        return
    end

    local count = dungeonManager and dungeonManager:GetSatchelCount() or 0

    if count > 0 then
        libDBIcon:GetMinimapButton("IncentiveProgram").icon:SetTexture(Addon.Icons.Rare)
    else
        libDBIcon:GetMinimapButton("IncentiveProgram").icon:SetTexture(Addon.Icons.None)
    end
end
