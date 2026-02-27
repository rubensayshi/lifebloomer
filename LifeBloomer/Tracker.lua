local _, LB = ...

-- State: trackedAuras[auraInstanceID] = { unit, expirationTime, duration }
LB.trackedAuras = {}

-- Callbacks for Display/Alert modules
LB.onAuraAdded   = function() end
LB.onAuraUpdated = function() end
LB.onAuraRemoved = function() end

local function IsOurLifebloom(auraData)
    return auraData
        and auraData.spellId == LB.SPELL_ID
        and auraData.sourceUnit == "player"
end

-- Full scan a single unit for our Lifeblooms
local function ScanUnit(unit)
    local found = {}
    for i = 1, 255 do
        local auraData = C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL")
        if not auraData then break end
        if IsOurLifebloom(auraData) then
            found[auraData.auraInstanceID] = true
            if not LB.trackedAuras[auraData.auraInstanceID] then
                LB.trackedAuras[auraData.auraInstanceID] = {
                    unit           = unit,
                    expirationTime = auraData.expirationTime,
                    duration       = auraData.duration,
                }
                LB.onAuraAdded(auraData.auraInstanceID, LB.trackedAuras[auraData.auraInstanceID])
            else
                -- Update in case expiration changed
                local entry = LB.trackedAuras[auraData.auraInstanceID]
                entry.expirationTime = auraData.expirationTime
                entry.duration       = auraData.duration
                entry.unit           = unit
            end
        end
    end
    return found
end

-- Full scan all group units, removing stale entries
local function FullScanAll()
    local allFound = {}
    for _, unit in ipairs(LB:GroupUnits()) do
        local found = ScanUnit(unit)
        for id in pairs(found) do
            allFound[id] = true
        end
    end
    -- Remove any tracked auras not found in scan
    for id in pairs(LB.trackedAuras) do
        if not allFound[id] then
            local entry = LB.trackedAuras[id]
            LB.trackedAuras[id] = nil
            LB.onAuraRemoved(id, entry)
        end
    end
end

-- UNIT_AURA handler
local function OnUnitAura(self, unit, updateInfo)
    if not self.db.enabled then return end
    if not self:IsRestoDruid() then return end
    if not updateInfo then return end

    -- Full update: scan the unit completely
    if updateInfo.isFullUpdate then
        ScanUnit(unit)
        return
    end

    -- Added auras
    if updateInfo.addedAuras then
        for _, auraData in ipairs(updateInfo.addedAuras) do
            if IsOurLifebloom(auraData) then
                self.trackedAuras[auraData.auraInstanceID] = {
                    unit           = unit,
                    expirationTime = auraData.expirationTime,
                    duration       = auraData.duration,
                }
                self.onAuraAdded(auraData.auraInstanceID, self.trackedAuras[auraData.auraInstanceID])
            end
        end
    end

    -- Updated auras
    if updateInfo.updatedAuraInstanceIDs then
        for _, instanceID in ipairs(updateInfo.updatedAuraInstanceIDs) do
            if self.trackedAuras[instanceID] then
                local auraData = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, instanceID)
                if auraData and IsOurLifebloom(auraData) then
                    local entry = self.trackedAuras[instanceID]
                    entry.expirationTime = auraData.expirationTime
                    entry.duration       = auraData.duration
                    entry.unit           = unit
                    self.onAuraUpdated(instanceID, entry)
                end
            end
        end
    end

    -- Removed auras
    if updateInfo.removedAuraInstanceIDs then
        for _, instanceID in ipairs(updateInfo.removedAuraInstanceIDs) do
            local entry = self.trackedAuras[instanceID]
            if entry then
                self.trackedAuras[instanceID] = nil
                self.onAuraRemoved(instanceID, entry)
            end
        end
    end
end

function LB:InitTracker()
    self:RegisterEvent("UNIT_AURA", OnUnitAura)

    self:RegisterEvent("PLAYER_ENTERING_WORLD", function(self)
        if self.db.enabled and self:IsRestoDruid() then
            FullScanAll()
        end
    end)

    self:RegisterEvent("GROUP_ROSTER_UPDATE", function(self)
        if self.db.enabled and self:IsRestoDruid() then
            FullScanAll()
        end
    end)
end
