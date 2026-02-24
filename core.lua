------------------------------------------------------------
-- CORE MODULE
-- Contains: Dungeon scanning, Frame, Toast, DataBroker, Events, Options
------------------------------------------------------------

local Addon = IncentiveProgram
local LibDD = LibStub("LibUIDropDownMenu-4.0")

------------------------------------------------------------
-- LOCAL VARIABLES
------------------------------------------------------------
local db = nil
local eventFrame = nil
local dungeonManager = nil
local frameManager = nil
local toastManager = nil
local menuManager = nil
local dataBrokerManager = nil
local optionsFrame = nil

------------------------------------------------------------
-- INITIALIZATION
------------------------------------------------------------

local savedRoles = {
    isUpdated = false,
    Leader = false,
    Tank = false,
    Healer = false,
    Damage = false
}

------------------------------------------------------------
-- DUNGEON MANAGER
-- Handles scanning and caching of LFG dungeon information
------------------------------------------------------------
local function BuildDungeonList()
    local dungeonIDs = {}
    local dungeonNames = {}
    local dungeonTypes = {}

    local function AddDungeon(id, name, dungeonType)
        if id and name and IsLFGDungeonJoinable(id) then
            table.insert(dungeonIDs, id)
            table.insert(dungeonNames, name)
            table.insert(dungeonTypes, dungeonType)
        end
    end

    -- Scan Dungeon Finder (LFD)
    if Addon:GetSetting(Addon.Settings.ScanDungeons) then
        for i = 1, GetNumRandomDungeons() do
            local dungeonID, dungeonName = GetLFGRandomDungeonInfo(i)
            Addon:SetDungeonSetting(dungeonID, Addon.Settings.DungeonName, dungeonName)
            Addon:SetDungeonSetting(dungeonID, Addon.Settings.DungeonType, Addon.LFGCategory.DungeonFinder)
            AddDungeon(dungeonID, dungeonName, Addon.LFGCategory.DungeonFinder)
        end
    end

    -- Scan Celestial (LFR)
    if Addon:GetSetting(Addon.Settings.ScanCelestial) and type(GetNumRFDungeons) == "function" then
        for i = 1, GetNumRFDungeons() do
            local dungeonID, dungeonName = GetRFDungeonInfo(i)
            if dungeonID and dungeonName then
                Addon:SetDungeonSetting(dungeonID, Addon.Settings.DungeonName, dungeonName)
                Addon:SetDungeonSetting(dungeonID, Addon.Settings.DungeonType, Addon.LFGCategory.RaidFinder)
                AddDungeon(dungeonID, dungeonName, Addon.LFGCategory.RaidFinder)
            end
        end
    end

    -- Scan Scenarios
    if Addon:GetSetting(Addon.Settings.ScanScenarios) and type(GetNumLFGDungeons) == "function" then
        for i = 1, GetNumLFGDungeons() do
            local dungeonID, dungeonName, categoryID = GetLFGDungeonInfo(i)
            if dungeonID and dungeonName and categoryID == Addon.LFGCategory.Scenarios then
                Addon:SetDungeonSetting(dungeonID, Addon.Settings.DungeonName, dungeonName)
                Addon:SetDungeonSetting(dungeonID, Addon.Settings.DungeonType, Addon.LFGCategory.Scenarios)
                AddDungeon(dungeonID, dungeonName, Addon.LFGCategory.Scenarios)
            end
        end
    end

    return dungeonIDs, dungeonNames, dungeonTypes
end

---Checks if player can queue for specific roles based on user settings
---@param tank boolean
---@param healer boolean
---@param damage boolean
---@return boolean, boolean, boolean
local function CanQueueForRoles(tank, healer, damage)
    local userTank = Addon:GetUserSetting(Addon.Settings.RoleTank)
    local userHealer = Addon:GetUserSetting(Addon.Settings.RoleHealer)
    local userDamage = Addon:GetUserSetting(Addon.Settings.RoleDamage)

    tank = tank and userTank
    healer = healer and userHealer
    damage = damage and userDamage

    return tank, healer, damage
end

---Generates role icon string for display
---@param shortageKey string
---@return string
local function GetRoleDisplayText(shortageKey)
    local displayText = ""

    if string.find(shortageKey, "T") then
        displayText = displayText .. "|TInterface\\LFGFRAME\\UI-LFG-ICON-PORTRAITROLES:20:20:0:0:64:64:0:19:22:41:20|t Tank"
    end

    if string.find(shortageKey, "H") then
        if displayText ~= "" then
            displayText = displayText .. " | "
        end
        displayText = displayText .. "|TInterface\\LFGFRAME\\UI-LFG-ICON-PORTRAITROLES:20:20:0:0:64:64:20:39:1:20:20|t Healer"
    end

    if string.find(shortageKey, "D") then
        if displayText ~= "" then
            displayText = displayText .. " | "
        end
        displayText = displayText .. "|TInterface\\LFGFRAME\\UI-LFG-ICON-PORTRAITROLES:20:20:0:0:64:64:20:39:22:41:20|t Damage"
    end

    return displayText
end

---Sends alert notification for a dungeon with satchel
---@param dungeonID number
---@param shortageKey string
local function SendSatchelAlert(dungeonID, shortageKey)
    local flair = Addon.DungeonFlair[dungeonID] or ""
    local dungeonName = Addon:GetDungeonSetting(dungeonID, Addon.Settings.DungeonName) or ""

    local texture = select(11, GetLFGDungeonInfo(dungeonID))

    if texture and texture ~= "" and type(texture) ~= "number" then
        texture = "Interface\\LFGFrame\\UI-LFG-BACKGROUND-" .. texture
    else
        texture = texture or Addon.Icons.Satchel
    end

    local isIgnored = Addon:GetDungeonSetting(dungeonID, Addon.Settings.Ignore)
    local ignoreCompletedLFR = Addon:GetSetting(Addon.Settings.IgnoreCompletedLFR)

    -- Check LFR completion status
    local encounterDone, encounterTotal = GetLFGDungeonNumEncounters(dungeonID)
    local isLFR = encounterTotal > 0
    local lfrCompleted = isLFR and encounterDone == encounterTotal

    local shouldAlert = not isIgnored

    if ignoreCompletedLFR and lfrCompleted and isLFR then
        shouldAlert = false
    end

    if shouldAlert then
        Addon:TriggerAlert(flair .. dungeonName, GetRoleDisplayText(shortageKey), texture, dungeonID)
    end
end

------------------------------------------------------------
-- DUNGEON MANAGER CLASS
------------------------------------------------------------
local DungeonManager = {
    new = function(self)
        local obj = {
            shortageCache = {},
            shortageCacheTemp = {},
            dungeonIDs = {},
            dungeonNames = {},
            dungeonTypes = {}
        }

        obj.dungeonIDs, obj.dungeonNames, obj.dungeonTypes = BuildDungeonList()
        setmetatable(obj, self)
        self.__index = self

        return obj
    end
}

---Refreshes the dungeon list from server
function DungeonManager:Refresh()
    self.dungeonIDs, self.dungeonNames, self.dungeonTypes = BuildDungeonList()
end

---Gets current shortage information from all dungeons
---@return table
function DungeonManager:GetShortage()
    table.wipe(self.shortageCacheTemp)

    for i = 1, #self.dungeonIDs do
        for shortageLevel = 1, LFG_ROLE_NUM_SHORTAGE_TYPES do
            local isEligible, forTank, forHealer, forDamage, itemCount, money, xp =
                GetLFGRoleShortageRewards(self.dungeonIDs[i], shortageLevel)

            -- Apply user role filter
            forTank, forHealer, forDamage = CanQueueForRoles(forTank, forHealer, forDamage)
            isEligible = isEligible and (forTank or forHealer or forDamage)

            -- Check if there's actually a reward
            if isEligible and (itemCount ~= 0 or money ~= 0 or xp ~= 0) then
                local tankFlag = forTank and "T" or "t"
                local healerFlag = forHealer and "H" or "h"
                local damageFlag = forDamage and "D" or "d"

                self.shortageCacheTemp[self.dungeonIDs[i]] =
                    shortageLevel .. tankFlag .. healerFlag .. damageFlag .. itemCount .. money .. xp
            end
        end
    end

    -- Check for changes
    local hasRemoved = false
    local hasAdded = false
    local hasDifference = false

    -- Dungeons removed from shortage list
    for dungeonID in pairs(self.shortageCache) do
        if not self.shortageCacheTemp[dungeonID] then
            hasRemoved = true
        end
    end

    -- Dungeons added or changed
    for dungeonID, shortageKey in pairs(self.shortageCacheTemp) do
        if not self.shortageCache[dungeonID] then
            hasAdded = true
            SendSatchelAlert(dungeonID, shortageKey)
        elseif shortageKey ~= self.shortageCache[dungeonID] then
            hasDifference = true
            SendSatchelAlert(dungeonID, shortageKey)
        end
    end

    -- Update cache
    table.wipe(self.shortageCache)
    for dungeonID, shortageKey in pairs(self.shortageCacheTemp) do
        self.shortageCache[dungeonID] = shortageKey
    end

    return self.shortageCache
end

---Gets count of available satchels
---@return number
function DungeonManager:GetSatchelCount()
    local shortageTable = self:GetShortage()
    local count = 0

    local ignoreCompletedLFR = Addon:GetSetting(Addon.Settings.IgnoreCompletedLFR)
    local countEvenIfNotSelected = Addon:GetSetting(Addon.Settings.CountEvenIfNotSelected)
    local countEvenIfNotRoleEligible = Addon:GetSetting(Addon.Settings.CountEvenIfNotRoleEligible)

    for dungeonID in pairs(shortageTable) do
        local isIgnored = Addon:GetDungeonSetting(dungeonID, Addon.Settings.Ignore)
        local canQueue = self:CanQueue(dungeonID)
        local isQueued = self:IsQueued(dungeonID)

        if not isIgnored then
            -- Check LFR completion status
            local encounterDone, encounterTotal = GetLFGDungeonNumEncounters(dungeonID)
            local isLFR = encounterTotal > 0
            local lfrCompleted = isLFR and encounterDone == encounterTotal

            if ignoreCompletedLFR and lfrCompleted then
                -- Skip completed LFRs
            elseif isQueued then
                -- Skip queued dungeons
            elseif not canQueue then
                if countEvenIfNotSelected then
                    count = count + 1
                end
            elseif countEvenIfNotRoleEligible then
                -- Count regardless of role eligibility
                count = count + 1
            else
                count = count + 1
            end
        end
    end

    return count
end

---Gets shortage roles for a specific dungeon
---@param dungeonID number
---@return boolean, boolean, boolean
function DungeonManager:GetShortageRoles(dungeonID)
    local hasTank = false
    local hasHealer = false
    local hasDamage = false

    for i = 1, LFG_ROLE_NUM_SHORTAGE_TYPES do
        local isEligible, forTank, forHealer, forDamage, itemCount, money, xp =
            GetLFGRoleShortageRewards(dungeonID, i)

        if isEligible and (itemCount ~= 0 or money ~= 0 or xp ~= 0) then
            hasTank = hasTank or forTank
            hasHealer = hasHealer or forHealer
            hasDamage = hasDamage or forDamage
        end
    end

    return CanQueueForRoles(hasTank, hasHealer, hasDamage)
end

---Checks if player can queue for a dungeon
---@param dungeonID number
---@return boolean
function DungeonManager:CanQueue(dungeonID)
    local shortageTank, shortageHealer, shortageDamage = self:GetShortageRoles(dungeonID)

    return (shortageTank and Addon:GetDungeonSetting(dungeonID, Addon.Settings.QueueAsTank))
        or (shortageHealer and Addon:GetDungeonSetting(dungeonID, Addon.Settings.QueueAsHealer))
        or (shortageDamage and Addon:GetDungeonSetting(dungeonID, Addon.Settings.QueueAsDamage))
end

---Checks if already queued for a dungeon
---@param dungeonID number
---@return boolean
function DungeonManager:IsQueued(dungeonID)
    for categoryIndex = 1, NUM_LE_LFG_CATEGORYS do
        local queuedList = GetLFGQueuedList(categoryIndex)

        if queuedList then
            for queuedID in pairs(queuedList) do
                if queuedID == dungeonID then
                    return true
                end
            end
        end
    end

    return false
end

Addon.DungeonManager = DungeonManager

------------------------------------------------------------
-- INITIALIZATION
------------------------------------------------------------
function Addon:InitializeEventFrame()
    db = self.db

    dungeonManager = Addon.DungeonManager:new()
    frameManager = Addon.FrameManager:new()
    toastManager = Addon.ToastManager:new()
    menuManager = Addon.MenuManager:new()
    dataBrokerManager = Addon.DataBrokerManager:new()

    eventFrame = CreateFrame("Frame")
    eventFrame:RegisterEvent("LFG_UPDATE_RANDOM_INFO")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:SetScript("OnEvent", function(self, event, ...)
        if event == "LFG_UPDATE_RANDOM_INFO" then
            Addon:RefreshDungeons()
            Addon:UpdateSatchelCount()
        elseif event == "PLAYER_ENTERING_WORLD" then
            Addon:RefreshDungeons()
            Addon:UpdateSatchelCount()
        end
    end)

    return eventFrame
end

------------------------------------------------------------
-- PUBLIC API FUNCTIONS
------------------------------------------------------------

---Gets the database instance
---@return table
function Addon:GetDatabase()
    return db
end

---Gets the frame manager instance
---@return table
function Addon:GetFrame()
    if frameManager and not frameManager.mainFrame then
        frameManager:Create()
    end
    return frameManager
end

---Gets the data broker manager instance
---@return table
function Addon:GetDataBroker()
    if dataBrokerManager and not dataBrokerManager.broker then
        dataBrokerManager:Create()
    end
    return dataBrokerManager
end

---Gets a setting value
---@param key string
---@return any
function Addon:GetSetting(key)
    return db and db.profile[key]
end

---Sets a setting value
---@param key string
---@param value any
function Addon:SetSetting(key, value)
    if db and value ~= nil then
        db.profile[key] = value
    end
end

---Gets a dungeon-specific setting
---@param dungeonID number
---@param key string
---@return any
function Addon:GetDungeonSetting(dungeonID, key)
    if not db or not dungeonID or not key then
        return
    end

    db.profile.dungeonSettings[dungeonID] = db.profile.dungeonSettings[dungeonID] or {}

    if db.profile.dungeonSettings[dungeonID][key] == nil then
        db.profile.dungeonSettings[dungeonID][key] = Addon.defaults.profile[key] or false
    end

    return db.profile.dungeonSettings[dungeonID][key]
end

---Sets a dungeon-specific setting
---@param dungeonID number
---@param key string
---@param value any
function Addon:SetDungeonSetting(dungeonID, key, value)
    if not db or value == nil or not dungeonID or not key then
        return
    end

    db.profile.dungeonSettings[dungeonID] = db.profile.dungeonSettings[dungeonID] or {}
    db.profile.dungeonSettings[dungeonID][key] = value
end

---Gets a user-specific setting (per character)
---@param key string
---@return any
function Addon:GetUserSetting(key)
    if not db or not key then
        return
    end

    local playerGUID = UnitGUID("player")

    if not playerGUID then
        return Addon.defaults.profile[key] or false
    end

    db.profile.userSettings[playerGUID] = db.profile.userSettings[playerGUID] or {}

    if db.profile.userSettings[playerGUID][key] == nil then
        db.profile.userSettings[playerGUID][key] = Addon.defaults.profile[key] or false
    end

    return db.profile.userSettings[playerGUID][key]
end

---Sets a user-specific setting (per character)
---@param key string
---@param value any
function Addon:SetUserSetting(key, value)
    if not db or value == nil or not key then
        return
    end

    local playerGUID = UnitGUID("player")

    if not playerGUID then
        return
    end

    db.profile.userSettings[playerGUID] = db.profile.userSettings[playerGUID] or {}
    db.profile.userSettings[playerGUID][key] = value
end

---Gets the dungeon manager instance
---@return table
function Addon:GetDungeon()
    return dungeonManager
end

---Refreshes the dungeon list
function Addon:RefreshDungeons()
    if dungeonManager then
        dungeonManager:Refresh()
    end
end

---Updates the satchel count display
function Addon:UpdateSatchelCount()
    self:SetCount(dungeonManager:GetSatchelCount())
end

---Sets the satchel count display
---@param count number
---@param texture? string|number
function Addon:SetCount(count, texture)
    if not count then
        count = 0
    end

    if count > 0 then
        Addon:GetFrame():ShowSatchelCount(count, texture or Addon.Icons.Rare)
        Addon:GetDataBroker():SetData(count, texture or Addon.Icons.Rare)
    else
        Addon:GetFrame():HideSatchelCount()
        Addon:GetDataBroker():SetData(count, Addon.Icons.None)
    end

    -- Update minimap icon
    Addon:UpdateMinimapIconData()
end

---Triggers alert notifications
---@param dungeonName string
---@param roles string
---@param texture string|number
---@param dungeonID number
function Addon:TriggerAlert(dungeonName, roles, texture, dungeonID)
    if Addon:GetSetting(Addon.Settings.AlertEnabled) then
        eventFrame.cycleCount = 3 * (tonumber(Addon:GetSetting(Addon.Settings.CycleCount)) or 2)
        self:PlayAlertSound()
    end

    if Addon:GetSetting(Addon.Settings.AlertToast) then
        self:GetToast():AddToast(dungeonName, roles, texture, dungeonID, nil, Addon:GetMenu() and Addon:GetMenu().JoinDungeon)
        self:PlayToastSound()
    end
end

---Plays alert sound
function Addon:PlayAlertSound()
    if Addon:GetSetting(Addon.Settings.AlertPing) then
        local soundID = Addon:GetSetting(Addon.Settings.AlertSound) or 8960
        local channel = Addon:GetSetting(Addon.Settings.SoundChannel) or "SFX"
        PlaySound(soundID, channel)
    end
end

---Plays toast sound
function Addon:PlayToastSound()
    if Addon:GetSetting(Addon.Settings.ToastPing) then
        local soundID = Addon:GetSetting(Addon.Settings.ToastSound) or 8960
        local channel = Addon:GetSetting(Addon.Settings.SoundChannel) or "SFX"
        PlaySound(soundID, channel)
    end
end
