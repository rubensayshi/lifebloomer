local addonName, LB = ...

-- Merge saved variables with defaults (one level deep)
local function MergeDefaults(sv, defaults)
    for k, v in pairs(defaults) do
        if sv[k] == nil then
            sv[k] = v
        end
    end
end

-- Group unit iterator
function LB:GroupUnits()
    local units = {}
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            units[#units + 1] = "raid" .. i
        end
    elseif IsInGroup() then
        for i = 1, GetNumGroupMembers() - 1 do
            units[#units + 1] = "party" .. i
        end
    end
    units[#units + 1] = "player"
    return units
end

-- Spec check: only activate for Restoration Druid
function LB:IsRestoDruid()
    local specIndex = GetSpecialization()
    if not specIndex then return false end
    local specID = GetSpecializationInfo(specIndex)
    return specID == self.SPEC_RESTO_DRUID
end

-- Event frame
local frame = CreateFrame("Frame")
LB.eventFrame = frame

local handlers = {}

function LB:RegisterEvent(event, handler)
    handlers[event] = handler
    frame:RegisterEvent(event)
end

function LB:UnregisterEvent(event)
    handlers[event] = nil
    frame:UnregisterEvent(event)
end

frame:SetScript("OnEvent", function(_, event, ...)
    local fn = handlers[event]
    if fn then fn(LB, ...) end
end)

-- Bootstrap on ADDON_LOADED
LB:RegisterEvent("ADDON_LOADED", function(self, loadedAddon)
    if loadedAddon ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")

    -- SavedVariables
    LifeBloomerDB = LifeBloomerDB or {}
    MergeDefaults(LifeBloomerDB, self.defaults)
    self.db = LifeBloomerDB

    -- Secret check
    if C_Secrets and C_Secrets.ShouldSpellAuraBeSecret and C_Secrets.ShouldSpellAuraBeSecret(self.SPELL_ID) then
        print("|cffff6600[LifeBloomer]|r Lifebloom aura data is currently restricted by Blizzard. Tracking may not work.")
    end

    -- Initialize modules
    if self.InitTracker then self:InitTracker() end
    if self.InitDisplay then self:InitDisplay() end
    if self.InitAlert then self:InitAlert() end
    if self.InitOptions then self:InitOptions() end
end)
