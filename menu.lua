------------------------------------------------------------
-- MENU MODULE
-- Dropdown context menu system
------------------------------------------------------------

local Addon = IncentiveProgram
local LibDD = LibStub("LibUIDropDownMenu-4.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

local menuManager = nil

------------------------------------------------------------
-- MENU MANAGER
------------------------------------------------------------
local MenuManager = {
    new = function(self, parentFrame)
        local obj = {}
        setmetatable(obj, self)
        self.__index = self

        obj.menuFrame = LibDD:Create_UIDropDownMenu("IncentiveProgramMenuFrame", parentFrame)

        return obj
    end
}

---Called when the dropdown menu needs to be populated
---@param menuFrame table
---@param level number
function MenuManager:MenuOnLoad(menuFrame, level)
    if MenuManager == menuFrame then
        return
    end

    local button = menuFrame.button

    if button == "LeftButton" then
        MenuManager:BuildLeftClickMenu(menuFrame, level)
    elseif button == "RightButton" then
        MenuManager:BuildRightClickMenu(menuFrame, level)
    end
end

---Builds the left-click menu (dungeon list)
---@param menuFrame table
---@param level number
function MenuManager:BuildLeftClickMenu(menuFrame, level)
    if level == 1 then
        -- Add title
        MenuManager:AddTitle()

        -- Get dungeon data
        local showAll = IsShiftKeyDown()
        local dungeonIDs = Addon:GetDungeon().dungeonIDs
        local dungeonNames = Addon:GetDungeon().dungeonNames
        local shortageTable = Addon:GetDungeon():GetShortage()

        -- Add each dungeon
        for index = 1, #dungeonIDs do
            local dungeonID = dungeonIDs[index]
            local dungeonName = dungeonNames[index]

            if dungeonID and dungeonName then
                local hasShortage = shortageTable[dungeonID]

                if hasShortage or showAll then
                    MenuManager:AddDungeonEntry(dungeonID, dungeonName, level, hasShortage, showAll)
                end
            end
        end

    elseif level == 2 then
        local dungeonID = L_UIDROPDOWNMENU_MENU_VALUE

        MenuManager:AddIgnoreButton(dungeonID, level)
        MenuManager:AddRoleButtons(dungeonID, level, IsShiftKeyDown())
        MenuManager:AddJoinButton(dungeonID, level)
    end
end

---Builds the right-click menu (settings)
---@param menuFrame table
---@param level number
function MenuManager:BuildRightClickMenu(menuFrame, level)
    if level == 1 then
        MenuManager:AddTitle()
        MenuManager:AddSettingsMenu(level)

    elseif level == 2 then
        local menuValue = L_UIDROPDOWNMENU_MENU_VALUE

        if menuValue == "ignore" then
            MenuManager:AddIgnoreList(level)
        else
            MenuManager:AddSettingsMenu(level, menuValue)
        end
    end
end

---Handles menu button clicks
---@param button table
---@param arg1 string
---@param arg2 string|number
function MenuManager:MenuOnClick(button, arg1, arg2)
    -- Role settings
    if arg1 == "roles" then
        Addon:SetUserSetting(arg2, button.checked)
        Addon:UpdateSatchelCount()

    -- Clear ignore
    elseif arg1 == "ignore" then
        Addon:SetDungeonSetting(arg2, Addon.Settings.Ignore, false)
        Addon:UpdateSatchelCount()

    -- General settings
    elseif arg1 == "settings" then
        Addon:SetSetting(arg2, button.checked)
        Addon:GetFrame():UpdateVisibility()

        -- Refresh if scan settings changed
        if arg2 == Addon.Settings.ScanDungeons
            or arg2 == Addon.Settings.ScanCelestial
            or arg2 == Addon.Settings.ScanScenarios then
            Addon:RefreshDungeons()
            Addon:UpdateSatchelCount()
        end

        -- Update minimap icon visibility
        if arg2 == Addon.Settings.HideMinimap then
            Addon:UpdateMinimapIcon()
        end

    -- Queue/role settings for specific dungeon
    elseif arg1 == "queue" then
        local dungeonID = L_UIDROPDOWNMENU_MENU_VALUE

        if arg2 == Addon.Settings.Ignore then
            local currentValue = Addon:GetDungeonSetting(dungeonID, arg2)
            Addon:SetDungeonSetting(dungeonID, arg2, not currentValue)

        elseif arg2 == Addon.Settings.QueueAsTank
            or arg2 == Addon.Settings.QueueAsHealer
            or arg2 == Addon.Settings.QueueAsDamage then
            Addon:SetDungeonSetting(dungeonID, arg2, button.checked)

        elseif arg2 == "join" then
            MenuManager:JoinDungeon(dungeonID, true)
        end

        Addon:UpdateSatchelCount()

    -- Open interface panel
    elseif arg1 == "interface" then
        if Addon.InterfacePanelCategory and Addon.InterfacePanelCategory.ID then
            Settings.OpenToCategory(Addon.InterfacePanelCategory.ID, "")
        else
            LibDD:CloseDropDownMenus()
            if AceConfigDialog.OpenFrames[Addon.name] then
                AceConfigDialog:Close(Addon.name)
            else
                AceConfigDialog:Open(Addon.name)
            end
        end
    end
end

------------------------------------------------------------
-- MENU ITEM BUILDERS
------------------------------------------------------------

function MenuManager:AddTitle()
    local info = LibDD:UIDropDownMenu_CreateInfo()
    info.text = Addon.addonDisplayName
    info.isTitle = true
    info.notCheckable = true

    LibDD:UIDropDownMenu_AddButton(info, 1)
end

function MenuManager:AddDungeonEntry(dungeonID, dungeonName, level, hasShortage, showAll)
    local isAvailable, isAvailableToPlayer = IsLFGDungeonJoinable(dungeonID)

    local info = LibDD:UIDropDownMenu_CreateInfo()

    -- Disable if not available
    if not (isAvailable and isAvailableToPlayer) then
        info.disabled = true
    else
        info.hasArrow = true
    end

    -- Check ignore status
    local isIgnored = Addon:GetDungeonSetting(dungeonID, Addon.Settings.Ignore)

    if isIgnored and showAll then
        info.colorCode = "|cFFC41F3B" -- Red
    end

    -- Check if queued
    if Addon:GetDungeon():IsQueued(dungeonID) then
        info.colorCode = "|cFF69CCF0" -- Blue
    end

    -- Set text with flair
    local flair = Addon.DungeonFlair[dungeonID] or ""
    info.text = flair .. (dungeonName or "Unknown")
    info.value = dungeonID
    info.notCheckable = true

    -- Show based on state
    if (not hasShortage and showAll)
        or (isIgnored and showAll)
        or (hasShortage and not isIgnored) then
        LibDD:UIDropDownMenu_AddButton(info, level)
    end
end

function MenuManager:AddIgnoreButton(dungeonID, level)
    local info = LibDD:UIDropDownMenu_CreateInfo()

    local isIgnored = Addon:GetDungeonSetting(dungeonID, Addon.Settings.Ignore)

    if isIgnored then
        info.text = Addon.Locales.Unignore
    else
        info.text = Addon.Locales.Ignore
    end

    info.value = dungeonID
    info.arg1 = "queue"
    info.arg2 = Addon.Settings.Ignore
    info.func = function(clickedButton)
        MenuManager:MenuOnClick(clickedButton, "queue", Addon.Settings.Ignore)
    end

    info.notCheckable = true

    LibDD:UIDropDownMenu_AddButton(info, level)
end

function MenuManager:AddRoleButtons(dungeonID, level, showAll)
    -- Get available roles from game
    local tankAvailable, healerAvailable, damageAvailable = C_LFGList.GetAvailableRoles()

    -- Get shortage roles for this dungeon
    local shortageTank, shortageHealer, shortageDamage = Addon:GetDungeon():GetShortageRoles(dungeonID)

    -- Tank role
    if tankAvailable and (shortageTank or showAll) then
        MenuManager:AddRoleButton(dungeonID, level, Addon.Settings.QueueAsTank, Addon.Locales.Tank, shortageTank)
    end

    -- Healer role
    if healerAvailable and (shortageHealer or showAll) then
        MenuManager:AddRoleButton(dungeonID, level, Addon.Settings.QueueAsHealer, Addon.Locales.Healer, shortageHealer)
    end

    -- Damage role
    if damageAvailable and (shortageDamage or showAll) then
        MenuManager:AddRoleButton(dungeonID, level, Addon.Settings.QueueAsDamage, Addon.Locales.Damage, shortageDamage)
    end
end

function MenuManager:AddRoleButton(dungeonID, level, settingKey, label, hasShortage)
    local info = LibDD:UIDropDownMenu_CreateInfo()

    info.text = label
    info.value = dungeonID
    info.arg1 = "queue"
    info.arg2 = settingKey
    info.checked = Addon:GetDungeonSetting(dungeonID, settingKey)
    info.isNotRadio = true
    info.func = function(clickedButton)
        MenuManager:MenuOnClick(clickedButton, "queue", settingKey)
    end
    info.keepShownOnClick = true

    -- Gray out if no shortage
    if not hasShortage then
        info.colorCode = "|CFF666666"
    end

    LibDD:UIDropDownMenu_AddButton(info, level)
end

function MenuManager:AddJoinButton(dungeonID, level)
    local info = LibDD:UIDropDownMenu_CreateInfo()

    info.text = Addon.Locales.JoinQueue
    info.value = dungeonID
    info.arg1 = "queue"
    info.arg2 = "join"
    info.func = function(clickedButton)
        MenuManager:MenuOnClick(clickedButton, "queue", "join")
    end

    info.notCheckable = true

    -- Disable if already queued or can't queue
    if Addon:GetDungeon():IsQueued(dungeonID) or not Addon:GetDungeon():CanQueue(dungeonID) then
        info.disabled = true
    end

    LibDD:UIDropDownMenu_AddButton(info, level)
end

function MenuManager:AddSettingsMenu(level, subMenu)
    local menuItems = {
        {
            text = Addon.Locales.ScanDungeons,
            settingKey = Addon.Settings.ScanDungeons,
            isChecked = Addon:GetSetting(Addon.Settings.ScanDungeons)
        },
        {
            text = Addon.Locales.ScanCelestial,
            settingKey = Addon.Settings.ScanCelestial,
            isChecked = Addon:GetSetting(Addon.Settings.ScanCelestial)
        },
        {
            text = Addon.Locales.ScanScenarios,
            settingKey = Addon.Settings.ScanScenarios,
            isChecked = Addon:GetSetting(Addon.Settings.ScanScenarios)
        },
        {
            text = Addon.Locales.IgnoreCompletedLFR,
            settingKey = Addon.Settings.IgnoreCompletedLFR,
            isChecked = Addon:GetSetting(Addon.Settings.IgnoreCompletedLFR)
        },
        {
            text = Addon.Locales.CountEvenIfNotSelected,
            settingKey = Addon.Settings.CountEvenIfNotSelected,
            isChecked = Addon:GetSetting(Addon.Settings.CountEvenIfNotSelected)
        },
        {
            text = Addon.Locales.CountEvenIfNotRoleEligible,
            settingKey = Addon.Settings.CountEvenIfNotRoleEligible,
            isChecked = Addon:GetSetting(Addon.Settings.CountEvenIfNotRoleEligible)
        },
        {
            text = Addon.Locales.HideInParty,
            settingKey = Addon.Settings.HideInParty,
            isChecked = Addon:GetSetting(Addon.Settings.HideInParty)
        },
        {
            text = Addon.Locales.HideAlways,
            settingKey = Addon.Settings.HideAlways,
            isChecked = Addon:GetSetting(Addon.Settings.HideAlways)
        },
        {
            text = Addon.Locales.HideMinimap,
            settingKey = Addon.Settings.HideMinimap,
            isChecked = Addon:GetSetting(Addon.Settings.HideMinimap)
        },
        {
            text = Addon.Locales.AlertWhenNew,
            settingKey = Addon.Settings.AlertEnabled,
            isChecked = Addon:GetSetting(Addon.Settings.AlertEnabled)
        },
        {
            text = Addon.Locales.AlertWithToast,
            settingKey = Addon.Settings.AlertToast,
            isChecked = Addon:GetSetting(Addon.Settings.AlertToast)
        },
        {
            text = "Interface Panel",
            isButton = true,
            settingKey = "interface"
        }
    }

    for _, item in ipairs(menuItems) do
        local info = LibDD:UIDropDownMenu_CreateInfo()

        if item.isButton then
            -- Button item (not a checkbox)
            info.text = item.text
            info.arg1 = item.settingKey
            info.notCheckable = true
            info.func = function(clickedButton)
                MenuManager:MenuOnClick(clickedButton, item.settingKey)
            end
        else
            -- Checkbox item
            info.text = item.text
            info.arg1 = "settings"
            info.arg2 = item.settingKey
            info.checked = item.isChecked
            info.isNotRadio = true
            info.keepShownOnClick = true
            info.func = function(clickedButton)
                MenuManager:MenuOnClick(clickedButton, "settings", item.settingKey)
            end
        end

        LibDD:UIDropDownMenu_AddButton(info, level)
    end
end

function MenuManager:AddIgnoreList(level)
    local ignoredCount = 0

    -- Iterate through dungeon settings
    for dungeonID in pairs(Addon:GetDatabase().profile.dungeonSettings) do
        if Addon:GetDungeonSetting(dungeonID, Addon.Settings.Ignore) then
            local dungeonName = Addon:GetDungeonSetting(dungeonID, Addon.Settings.DungeonName)

            local info = LibDD:UIDropDownMenu_CreateInfo()
            info.text = dungeonName or "Unknown"
            info.arg1 = "ignore"
            info.arg2 = dungeonID
            info.notCheckable = true
            info.func = function(clickedButton)
                MenuManager:MenuOnClick(clickedButton, "ignore", dungeonID)
            end

            info.icon = Addon.Icons.RedX
            info.padding = 8

            LibDD:UIDropDownMenu_AddButton(info, level)

            ignoredCount = ignoredCount + 1

            -- Limit display
            if ignoredCount >= 10 then
                break
            end
        end
    end

    -- Show "none" message if no ignored dungeons
    if ignoredCount == 0 then
        local info = LibDD:UIDropDownMenu_CreateInfo()
        info.text = Addon.Locales.NoIgnored
        info.disabled = true
        info.notCheckable = true

        LibDD:UIDropDownMenu_AddButton(info, level)
    end
end

---Joins a dungeon queue
---@param dungeonID number
---@param fromMenu boolean
function MenuManager:JoinDungeon(dungeonID, fromMenu)
    local dungeonType = Addon:GetDungeonSetting(dungeonID, Addon.Settings.DungeonType)
    local canQueue = Addon:GetDungeon():CanQueue(dungeonID)

    local _, currentTank, currentHealer, currentDamage = GetLFGRoles()

    -- Join via Raid Finder
    if dungeonType == Addon.LFGCategory.RaidFinder and canQueue then
        SetLFGRoles(_, currentTank, currentHealer, currentDamage)

        if type(RaidFinderQueueFrame_Join) == "function" then
            RaidFinderQueueFrame.raid = dungeonID
            RaidFinderQueueFrame_Join()
        end

    -- Join via Dungeon Finder
    elseif dungeonType == Addon.LFGCategory.DungeonFinder and canQueue then
        SetLFGRoles(_, currentTank, currentHealer, currentDamage)

        LFDQueueFrame.type = dungeonID
        LFDQueueFrame_Join()
    end

    -- Close menu if called from menu
    if fromMenu then
        LibDD:ToggleDropDownMenu(
            1,
            nil,
            Addon:GetFrame():GetMenuFrame(),
            Addon:GetFrame():GetAnchorFrame() or Addon:GetFrame():GetUIFrame(),
            0,
            0
        )
    end
end

------------------------------------------------------------
-- PUBLIC API
------------------------------------------------------------

---Creates the menu with a parent frame
---@param parentFrame table
---@return table
function Addon:CreateMenu(parentFrame)
    if not menuManager then
        menuManager = MenuManager:new(parentFrame)
    else
        menuManager.menuFrame:SetParent(parentFrame)
    end

    return menuManager
end

---Gets the menu manager
---@return table
function Addon:GetMenu()
    return menuManager
end

Addon.MenuManager = MenuManager
