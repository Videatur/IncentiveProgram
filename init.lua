-- Keybinding display name
BINDING_NAME_INCENTIVEPROGRAM_TOGGLE = "Open IncentiveProgram Settings"

---@type table|AceAddon
IncentiveProgram = LibStub("AceAddon-3.0"):NewAddon(
    "IncentiveProgram",
    "AceEvent-3.0",
    "AceConsole-3.0"
)

------------------------------------------------------------
-- LIBRARY REFERENCES
------------------------------------------------------------
local AceGUI = LibStub("AceGUI-3.0")
local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceDBOptions = LibStub("AceDBOptions-3.0")
local LibDBIcon = LibStub("LibDBIcon-1.0")
local LibDualSpec = LibStub("LibDualSpec-1.0", true)

------------------------------------------------------------
-- VERSION & METADATA
------------------------------------------------------------
IncentiveProgram.versionString = C_AddOns.GetAddOnMetadata("IncentiveProgram", "Version") or "2.0.0"
IncentiveProgram.addonDisplayName = "IncentiveProgram |cFF69CCF0v" .. IncentiveProgram.versionString .. "|r"

------------------------------------------------------------
-- ICONS
------------------------------------------------------------
---@type table
IncentiveProgram.Icons = {
    None = "Interface\\ICONS\\Ability_Malkorok_BlightofYshaarj_Red",
    Rare = "Interface\\Icons\\INV_Misc_Coin_17",
    Uncommon = "Interface\\Icons\\INV_Misc_Coin_18",
    Plentiful = "Interface\\Icons\\INV_Misc_Coin_19",
    Satchel = 348520,
    Divider = "Interface\\Common\\UI-TooltipDivider-Transparent",
    RedX = "Interface\\Common\\VOICECHAT-MUTED"
}

------------------------------------------------------------
-- LFG CATEGORIES
------------------------------------------------------------
---@type table
IncentiveProgram.LFGCategory = {
    DungeonFinder = LE_LFG_CATEGORY_LFD,
    RaidFinder = LE_LFG_CATEGORY_RF,
    Scenarios = LE_LFG_CATEGORY_SCENARIOS
}

------------------------------------------------------------
-- SETTINGS KEYS
------------------------------------------------------------
---@type table
IncentiveProgram.Settings = {
    QueueAsTank = "queueAsTank",
    QueueAsHealer = "queueAsHealer",
    QueueAsDamage = "queueAsDamage",
    Ignore = "ignore",
    DungeonName = "dungeonName",
    DungeonType = "dungeonType",
    HideInParty = "hideInParty",
    HideAlways = "hideAlways",
    HideEmpty = "hideEmpty",
    HideMinimap = "hideMinimap",
    AlertEnabled = "alertEnabled",
    AlertToast = "alertToast",
    RoleTank = "roleTank",
    RoleHealer = "roleHealer",
    RoleDamage = "roleDamage",
    FramePositionTop = "frameTop",
    FramePositionLeft = "frameLeft",
    ToastPositionTop = "toastTop",
    ToastPositionLeft = "toastLeft",
    AlertPing = "alertPing",
    AlertSound = "alertSound",
    AlertRepeats = "alertRepeats",
    ToastPing = "toastPing",
    ToastSound = "toastSound",
    ToastRepeats = "toastRepeats",
    CycleCount = "cycleCount",
    ContinuouslyCycle = "continuouslyCycle",
    SoundChannel = "channel",
    ScanDungeons = "scanDungeons",
    ScanCelestial = "scanCelestial",
    ScanScenarios = "scanScenarios",
    IgnoreCompletedLFR = "ignoreCompletedLFR",
    CountEvenIfNotSelected = "countEvenIfNotSelected",
    CountEvenIfNotRoleEligible = "countEvenIfNotRoleEligible"
}

------------------------------------------------------------
-- LOCALIZED STRINGS
------------------------------------------------------------
---@type table
IncentiveProgram.Locales = {
    Roles = "Roles",
    Tank = "Tank",
    Healer = "Healer",
    Damage = "Damage",
    Ignored = "Ignored",
    NoIgnored = "No Ignored Dungeons",
    Settings = "Settings",
    HideInParty = "Hide in Party",
    HideAlways = "Hide Always",
    HideEmpty = "Hide When Empty",
    HideMinimap = "Hide Minimap Icon",
    AlertWhenNew = "Alert When New",
    AlertWithToast = "Alert With Toast",
    Ignore = "Ignore",
    Unignore = "Unignore",
    JoinQueue = "Join Queue",
    ResetPosition = "Reset Position",
    TestToast = "Test",
    ScanDungeons = "Scan Dungeon Finder",
    ScanCelestial = "Scan Celestial",
    ScanScenarios = "Scan Scenarios",
    IgnoreCompletedLFR = "Ignore Completed LFRs",
    CountEvenIfNotSelected = "Count Even If Not Selected",
    CountEvenIfNotRoleEligible = "Count Even If Role Not Eligible",
    AlertSound = "Alert Sound",
    ToastSound = "Toast Sound",
    SoundChannel = "Sound Channel",
    SoundRepeats = "Repeats"
}

------------------------------------------------------------
-- DUNGEON FLAIR (Raid wings)
------------------------------------------------------------
---@type table
IncentiveProgram.DungeonFlair = {
    [849] = "HM1 - ",   [850] = "HM2 - ",   [851] = "HM3 - ",
    [847] = "BRF1 - ",  [846] = "BRF2 - ",  [848] = "BRF3 - ",  [823] = "BRF4 - ",
    [982] = "HC1 - ",   [983] = "HC2 - ",   [984] = "HC3 - ",   [985] = "HC4 - ",   [986] = "HC5 - ",
    [1287] = "EN1 - ",  [1288] = "EN2 - ",  [1289] = "EN3 - ",
    [1411] = "TV1 - ",  [1290] = "NH1 - ",  [1291] = "NH2 - ",  [1292] = "NH3 - ",  [1293] = "NH4 - ",
    [1494] = "TS1 - ",  [1495] = "TS2 - ",  [1496] = "TS3 - ",  [1497] = "TS4 - ",
    [1610] = "ANT1 - ", [1611] = "ANT2 - ", [1612] = "ANT3 - ", [1613] = "ANT4 - ",
    [1731] = "ULD1 - ", [1732] = "ULD2 - ", [1733] = "ULD3 - "
}

------------------------------------------------------------
-- DEFAULT SETTINGS
------------------------------------------------------------
---@type table
IncentiveProgram.defaults = {
    profile = {
        [IncentiveProgram.Settings.QueueAsTank] = true,
        [IncentiveProgram.Settings.QueueAsHealer] = true,
        [IncentiveProgram.Settings.QueueAsDamage] = true,
        [IncentiveProgram.Settings.Ignore] = false,
        [IncentiveProgram.Settings.HideInParty] = true,
        [IncentiveProgram.Settings.HideAlways] = false,
        [IncentiveProgram.Settings.HideEmpty] = false,
        [IncentiveProgram.Settings.HideMinimap] = true,
        [IncentiveProgram.Settings.AlertEnabled] = true,
        [IncentiveProgram.Settings.AlertToast] = true,
        [IncentiveProgram.Settings.RoleTank] = true,
        [IncentiveProgram.Settings.RoleHealer] = true,
        [IncentiveProgram.Settings.RoleDamage] = true,
        [IncentiveProgram.Settings.FramePositionTop] = -1,
        [IncentiveProgram.Settings.FramePositionLeft] = -1,
        [IncentiveProgram.Settings.ToastPositionTop] = -1,
        [IncentiveProgram.Settings.ToastPositionLeft] = -1,
        [IncentiveProgram.Settings.AlertPing] = true,
        [IncentiveProgram.Settings.AlertSound] = 8960,
        [IncentiveProgram.Settings.AlertRepeats] = 3,
        [IncentiveProgram.Settings.ToastPing] = true,
        [IncentiveProgram.Settings.ToastSound] = 17318,
        [IncentiveProgram.Settings.ToastRepeats] = 1,
        [IncentiveProgram.Settings.CycleCount] = 2,
        [IncentiveProgram.Settings.ContinuouslyCycle] = false,
        [IncentiveProgram.Settings.SoundChannel] = "SFX",
        [IncentiveProgram.Settings.ScanDungeons] = true,
        [IncentiveProgram.Settings.ScanCelestial] = true,
        [IncentiveProgram.Settings.ScanScenarios] = true,
        [IncentiveProgram.Settings.IgnoreCompletedLFR] = false,
        [IncentiveProgram.Settings.CountEvenIfNotSelected] = false,
        [IncentiveProgram.Settings.CountEvenIfNotRoleEligible] = false,
        minimap = {},
        dungeonSettings = {},
        userSettings = {}
    }
}

------------------------------------------------------------
-- SLASH COMMANDS
------------------------------------------------------------
SLASH_INCENTIVEPROGRAM1 = "/ip"
SLASH_INCENTIVEPROGRAM2 = "/incentiveprogram"

function SlashCmdList.INCENTIVEPROGRAM()
    IncentiveProgram:OpenOptions()
end

------------------------------------------------------------
-- INITIALIZE
------------------------------------------------------------
function IncentiveProgram:OnInitialize()
    ---@type AceDBObject-3.0
    self.db = LibStub("AceDB-3.0"):New("IncentiveProgramDB", self.defaults, "Default")

    -- Enhance options with LibDualSpec
    if LibDualSpec then
        LibDualSpec:EnhanceDatabase(self.db, "IncentiveProgram")
    end

    -- Get available roles from the game
    local tankAvailable, healerAvailable, damageAvailable = C_LFGList.GetAvailableRoles()

    if tankAvailable ~= nil then
        self.db.profile[IncentiveProgram.Settings.RoleTank] = tankAvailable
    end

    if healerAvailable ~= nil then
        self.db.profile[IncentiveProgram.Settings.RoleHealer] = healerAvailable
    end

    if damageAvailable ~= nil then
        self.db.profile[IncentiveProgram.Settings.RoleDamage] = damageAvailable
    end

    -- Register slash commands
    self:RegisterChatCommand("ip", "OpenOptions")
    self:RegisterChatCommand("incentiveprogram", "OpenOptions")

    -- Initialize options using AceConfig
    self:InitializeOptions()

    -- Initialize LibDBIcon
    self:InitializeMinimapIcon()
end

function IncentiveProgram:OnEnable()
    self:InitializeEventFrame()
    self:RefreshDungeons()
    self:UpdateSatchelCount()
end

function IncentiveProgram:PLAYER_ENTERING_WORLD(_, isInitialLogin, isReloadingUi)
    if isInitialLogin or isReloadingUi then
        self:RefreshDungeons()
        self:UpdateSatchelCount()
    end
end

IncentiveProgram:RegisterEvent("PLAYER_ENTERING_WORLD")
