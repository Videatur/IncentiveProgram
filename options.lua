------------------------------------------------------------
-- OPTIONS MODULE
-- Uses AceConfig, AceConfigDialog, AceDBOptions for settings UI
------------------------------------------------------------

local Addon = IncentiveProgram

local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceDBOptions = LibStub("AceDBOptions-3.0")
local AceGUI = LibStub("AceGUI-3.0")
local LibDD = LibStub("LibUIDropDownMenu-4.0")

------------------------------------------------------------
-- ACE CONFIG OPTIONS TABLE
------------------------------------------------------------
local function GetOptionsTable()
    return {
        type = "group",
        name = "IncentiveProgram",
        get = function(info)
            return Addon.db.profile[info[#info]]
        end,
        set = function(info, value)
            Addon.db.profile[info[#info]] = value

            -- Handle visibility changes
            if info[#info] == Addon.Settings.HideMinimap then
                Addon:UpdateMinimapIcon()
            elseif info[#info] == Addon.Settings.HideAlways
                or info[#info] == Addon.Settings.HideInParty
                or info[#info] == Addon.Settings.HideEmpty then
                Addon:GetFrame():UpdateVisibility()
            end

            -- Handle scan setting changes
            if info[#info] == Addon.Settings.ScanDungeons
                or info[#info] == Addon.Settings.ScanCelestial
                or info[#info] == Addon.Settings.ScanScenarios then
                Addon:RefreshDungeons()
                Addon:UpdateSatchelCount()
            end
        end,
        args = {
            general = {
                type = "group",
                name = "General",
                order = 1,
                args = {
                    headerScan = {
                        type = "header",
                        name = "Scan Options",
                        order = 10
                    },
                    scanDungeons = {
                        type = "toggle",
                        name = "Scan Dungeon Finder",
                        desc = "Enable scanning of Dungeon Finder",
                        order = 11,
                        width = "full"
                    },
                    scanCelestial = {
                        type = "toggle",
                        name = "Scan Celestial",
                        desc = "Enable Celestial/LFR Finder scanning",
                        order = 12,
                        width = "full"
                    },
                    scanScenarios = {
                        type = "toggle",
                        name = "Scan Scenarios",
                        desc = "Enable Scenario scanning",
                        order = 13,
                        width = "full"
                    },
                    ignoreCompletedLFR = {
                        type = "toggle",
                        name = "Ignore Completed LFRs",
                        desc = "LFRs with all encounters defeated no longer alert or show in count",
                        order = 14,
                        width = "full"
                    },

                    headerVisibility = {
                        type = "header",
                        name = "Visibility",
                        order = 20
                    },
                    hideInParty = {
                        type = "toggle",
                        name = "Hide in Party",
                        desc = "Hide when in a party",
                        order = 21,
                        width = "full"
                    },
                    hideAlways = {
                        type = "toggle",
                        name = "Hide Always",
                        desc = "Hide completely (for LDB use)",
                        order = 22,
                        width = "full"
                    },
                    hideEmpty = {
                        type = "toggle",
                        name = "Hide When Empty",
                        desc = "Hide when no satchels available",
                        order = 23,
                        width = "full"
                    },
                    hideMinimap = {
                        type = "toggle",
                        name = "Hide Minimap Icon",
                        desc = "Hide the minimap icon",
                        order = 24,
                        width = "full"
                    },

                    headerCount = {
                        type = "header",
                        name = "Count Options",
                        order = 30
                    },
                    countEvenIfNotSelected = {
                        type = "toggle",
                        name = "Count Even If Not Selected",
                        desc = "Count dungeons even if you haven't selected them in role settings",
                        order = 31,
                        width = "full"
                    },
                    countEvenIfNotRoleEligible = {
                        type = "toggle",
                        name = "Count Even If Role Not Eligible",
                        desc = "Count dungeons even if your role is not eligible for the reward",
                        order = 32,
                        width = "full"
                    },

                    headerAlerts = {
                        type = "header",
                        name = "Alerts",
                        order = 40
                    },
                    alertEnabled = {
                        type = "toggle",
                        name = "Enable Alert",
                        desc = "Alert on new satchel",
                        order = 41,
                        width = "full"
                    },
                    alertToast = {
                        type = "toggle",
                        name = "Show Toast",
                        desc = "Show toast popup",
                        order = 42,
                        width = "full"
                    },
                    alertPing = {
                        type = "toggle",
                        name = "Alert Sound",
                        desc = "Play sound on alert",
                        order = 43,
                        width = "full"
                    },
                    toastPing = {
                        type = "toggle",
                        name = "Toast Sound",
                        desc = "Play sound on toast",
                        order = 44,
                        width = "full"
                    },

                    headerSound = {
                        type = "header",
                        name = "Sound Settings",
                        order = 50
                    },
                    alertRepeats = {
                        type = "range",
                        name = "Alert Repeats",
                        desc = "Number of times to repeat alert sound",
                        min = 1,
                        max = 10,
                        step = 1,
                        order = 51,
                        width = "full"
                    },
                    toastRepeats = {
                        type = "range",
                        name = "Toast Repeats",
                        desc = "Number of times to repeat toast sound",
                        min = 1,
                        max = 10,
                        step = 1,
                        order = 52,
                        width = "full"
                    },
                    cycleCount = {
                        type = "range",
                        name = "Animation Cycles",
                        desc = "Number of times the coin images rotate when a new alert appears",
                        min = 1,
                        max = 5,
                        step = 1,
                        order = 53,
                        width = "full"
                    },
                    continuouslyCycle = {
                        type = "toggle",
                        name = "Continuously Cycle",
                        desc = "The frame will continuously cycle the coin images while an alert is active",
                        order = 54,
                        width = "full"
                    },

                    headerActions = {
                        type = "header",
                        name = "Actions",
                        order = 60
                    },
                    resetPosition = {
                        type = "execute",
                        name = "Reset Frame Position",
                        order = 61,
                        func = function()
                            Addon:GetFrame():ResetPosition()
                        end
                    },
                    testAlert = {
                        type = "execute",
                        name = "Test Alert Sound",
                        order = 62,
                        func = function()
                            PlaySound(Addon:GetSetting(Addon.Settings.AlertSound), Addon:GetSetting(Addon.Settings.SoundChannel))
                        end
                    },
                    testToast = {
                        type = "execute",
                        name = "Test Toast",
                        order = 63,
                        func = function()
                            Addon:GetToast():AddToast(
                                "Test Dungeon",
                                "|TInterface\\LFGFRAME\\UI-LFG-ICON-PORTRAITROLES:20:20:0:0:64:64:0:19:22:41:20|t Tank",
                                nil,
                                123,
                                nil,
                                Addon:GetMenu().JoinDungeon
                            )
                        end
                    }
                }
            },
            profiles = AceDBOptions:GetOptionsTable(Addon.db)
        }
    }
end

------------------------------------------------------------
-- INITIALIZE OPTIONS
------------------------------------------------------------
function Addon:InitializeOptions()
    -- Register options table with AceConfig
    AceConfig:RegisterOptionsTable("IncentiveProgram", GetOptionsTable())

    -- Create the Blizzard Options panel using AceConfigDialog
    AceConfigDialog:AddToBlizOptions("IncentiveProgram", "IncentiveProgram")

    -- Set default size
    AceConfigDialog:SetDefaultSize("IncentiveProgram", 700, 500)
end

------------------------------------------------------------
-- OPEN OPTIONS (Slash command handler)
------------------------------------------------------------
function Addon:OpenOptions()
    AceConfigDialog:Open("IncentiveProgram")
end

------------------------------------------------------------
-- FRAME MANAGER
-- Creates and manages the main indicator frame
------------------------------------------------------------
local FrameManager = {
    new = function(self)
        local obj = {}
        setmetatable(obj, self)
        self.__index = self
        return obj
    end
}

function FrameManager:Create()
    local frame = CreateFrame("Button", "IncentiveProgramFrame", UIParent)
    frame:SetSize(36, 36)

    -- Position
    local positionTop = Addon:GetSetting(Addon.Settings.FramePositionTop)
    local positionLeft = Addon:GetSetting(Addon.Settings.FramePositionLeft)

    if positionTop == -1 then
        frame:SetPoint("CENTER", 32, 0)
    else
        frame:SetPoint("BOTTOMLEFT", positionLeft, positionTop - 36)
    end

    -- Enable movement
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:RegisterForClicks("AnyUp")

    -- Drag scripts
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)

    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        Addon:SetSetting(Addon.Settings.FramePositionTop, self:GetTop())
        Addon:SetSetting(Addon.Settings.FramePositionLeft, self:GetLeft())
    end)

    frame:SetScript("OnClick", function(frame, button)
        local manager = frame.manager
        manager:OnClick(button)
    end)

    -- Background texture
    local backgroundTexture = frame:CreateTexture(nil, "BACKGROUND")
    backgroundTexture:SetAllPoints(frame)
    backgroundTexture:SetColorTexture(0.1, 0.1, 0.15, 0.9)

    -- Border texture
    local borderTexture = frame:CreateTexture(nil, "BORDER")
    borderTexture:SetAllPoints(frame)
    borderTexture:SetColorTexture(0.4, 0.6, 0.9, 0.8)
    borderTexture:SetBlendMode("ADD")
    borderTexture:SetPoint("TOPLEFT", -1, 1)
    borderTexture:SetPoint("BOTTOMRIGHT", 1, -1)

    -- Icon texture
    local iconTexture = frame:CreateTexture(nil, "ARTWORK")
    iconTexture:SetAllPoints(frame)
    iconTexture:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    iconTexture:SetTexture(Addon.Icons.None)

    -- Count text
    local countText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    countText:SetJustifyH("CENTER")
    countText:SetJustifyV("MIDDLE")
    countText:SetText("0")
    countText:SetWidth(40)
    countText:SetHeight(14)
    countText:SetPoint("CENTER")
    countText:SetTextColor(1, 0.84, 0, 1)
    countText:Hide()

    -- Store references
    self.mainFrame = frame
    self.iconTexture = iconTexture
    self.countText = countText

    -- Store manager reference on frame for callbacks
    frame.manager = self

    -- Create menu
    self.menu = Addon:CreateMenu(frame)

    -- Initial visibility update
    self:UpdateVisibility()
end

function FrameManager:OnClick(button, _, anchorFrame)
    self.menu.menuFrame.button = button
    anchorFrame = anchorFrame or self.mainFrame
    self.mainFrame.anchorFrame = anchorFrame

    LibDD:UIDropDownMenu_Initialize(self.menu.menuFrame, function(frame, level, ...)
        self.menu:MenuOnLoad(frame, level)
    end, "MENU")

    self:GetMenuFrame().point = "BOTTOMLEFT"
    self:GetMenuFrame().relativeTo = anchorFrame
    self:GetMenuFrame().relativePoint = "TOPRIGHT"

    LibDD:ToggleDropDownMenu(1, nil, self:GetMenuFrame(), anchorFrame, 0, 0)
end

function FrameManager:ShowSatchelCount(count, texture)
    if not self.mainFrame then
        return
    end
    self.iconTexture:SetTexture(texture or Addon.Icons.Rare)
    self.countText:Show()
    self.countText:SetText(count or 0)
    self:UpdateVisibility()
end

function FrameManager:HideSatchelCount()
    if not self.mainFrame then
        return
    end
    self.iconTexture:SetTexture(Addon.Icons.None)
    self.countText:Hide()
    self:UpdateVisibility()
end

function FrameManager:UpdateVisibility()
    local shouldHideAlways = Addon:GetSetting(Addon.Settings.HideAlways)
    local shouldHideInParty = Addon:GetSetting(Addon.Settings.HideInParty)
    local shouldHideEmpty = Addon:GetSetting(Addon.Settings.HideEmpty)

    if shouldHideAlways
        or (shouldHideInParty and IsInGroup())
        or (shouldHideEmpty and dungeonManager:GetSatchelCount() == 0) then
        self.mainFrame:Hide()
    else
        self.mainFrame:Show()
    end
end

function FrameManager:GetUIFrame()
    return self.mainFrame
end

function FrameManager:GetMenuFrame()
    return self.menu.menuFrame
end

function FrameManager:GetAnchorFrame()
    return self.mainFrame.anchorFrame
end

function FrameManager:ResetPosition()
    self.mainFrame:ClearAllPoints()
    self.mainFrame:SetPoint("CENTER", 32, 0)
    Addon:SetSetting(Addon.Settings.FramePositionTop, self.mainFrame:GetTop())
    Addon:SetSetting(Addon.Settings.FramePositionLeft, self.mainFrame:GetLeft())
end

-- Moved to core.lua

Addon.FrameManager = FrameManager
