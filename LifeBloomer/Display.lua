local _, LB = ...

local POOL_SIZE = 5
local UPDATE_INTERVAL = 0.1  -- ~10 FPS
local PANDEMIC_THRESHOLD = 0.30
local LIFEBLOOM_ICON = 134206  -- Spell_Nature_HealingTouch (Lifebloom icon fileID)

local anchor
local iconPool = {}
local activeIcons = {}  -- [auraInstanceID] = iconFrame
local elapsed = 0

-- Create a single icon frame
local function CreateIconFrame(index)
    local f = CreateFrame("Frame", "LifeBloomerIcon" .. index, UIParent, "BackdropTemplate")
    f:SetSize(32, 32)
    f:Hide()

    -- Icon texture
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexture(LIFEBLOOM_ICON)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- Border
    f.border = f:CreateTexture(nil, "OVERLAY")
    f.border:SetAllPoints()
    f.border:SetAtlas("UI-HUD-ActionBar-IconFrame")

    -- Timer text
    f.timer = f:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    f.timer:SetPoint("BOTTOM", f, "BOTTOM", 0, -2)

    -- Unit name text
    f.nameText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.nameText:SetPoint("TOP", f, "BOTTOM", 0, -2)

    -- Glow state
    f.glowing = false

    return f
end

-- Layout active icons horizontally from anchor
local function LayoutIcons()
    local size = LB.db.iconSize or 32
    local i = 0
    for _, frame in pairs(activeIcons) do
        frame:SetSize(size, size)
        frame:ClearAllPoints()
        frame:SetPoint("LEFT", anchor, "RIGHT", i * (size + 4), 0)
        frame:Show()
        i = i + 1
    end
end

-- Acquire an icon frame from pool
local function AcquireIcon()
    for _, f in ipairs(iconPool) do
        if not f.inUse then
            f.inUse = true
            return f
        end
    end
    return nil  -- Pool exhausted
end

-- Release an icon frame back to pool
local function ReleaseIcon(f)
    f.inUse = false
    f:Hide()
    if f.glowing then
        ActionButton_HideOverlayGlow(f)
        f.glowing = false
    end
end

-- OnUpdate: refresh timers and pandemic glow
local function OnUpdate(self, dt)
    elapsed = elapsed + dt
    if elapsed < UPDATE_INTERVAL then return end
    elapsed = 0

    local now = GetTime()
    for instanceID, frame in pairs(activeIcons) do
        local entry = LB.trackedAuras[instanceID]
        if entry then
            local remaining = entry.expirationTime - now
            if remaining > 0 then
                frame.timer:SetText(string.format("%.1f", remaining))

                -- Pandemic glow
                local pandemicTime = entry.duration * PANDEMIC_THRESHOLD
                if remaining <= pandemicTime and not frame.glowing then
                    ActionButton_ShowOverlayGlow(frame)
                    frame.glowing = true
                elseif remaining > pandemicTime and frame.glowing then
                    ActionButton_HideOverlayGlow(frame)
                    frame.glowing = false
                end
            else
                frame.timer:SetText("0.0")
            end
        end
    end
end

-- Create anchor frame
local function CreateAnchor()
    anchor = CreateFrame("Frame", "LifeBloomerAnchor", UIParent, "BackdropTemplate")
    anchor:SetSize(8, 32)
    anchor:SetPoint("CENTER", UIParent, "CENTER", -200, 200)

    anchor.bg = anchor:CreateTexture(nil, "BACKGROUND")
    anchor.bg:SetAllPoints()
    anchor.bg:SetColorTexture(0, 0.8, 0.2, 0.4)

    -- Draggable
    anchor:SetMovable(true)
    anchor:EnableMouse(true)
    anchor:RegisterForDrag("LeftButton")
    anchor:SetScript("OnDragStart", function(self)
        if not LB.db.locked then self:StartMoving() end
    end)
    anchor:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)

    -- Hide background when locked
    if LB.db.locked then
        anchor.bg:Hide()
        anchor:EnableMouse(false)
    end

    return anchor
end

function LB:InitDisplay()
    anchor = CreateAnchor()

    -- Pre-allocate icon pool
    for i = 1, POOL_SIZE do
        iconPool[i] = CreateIconFrame(i)
    end

    -- OnUpdate driver
    anchor:SetScript("OnUpdate", OnUpdate)

    -- Wire up tracker callbacks (chain pattern: capture old, replace, call old at end)
    local oldAdded = self.onAuraAdded
    self.onAuraAdded = function(instanceID, entry)
        local frame = AcquireIcon()
        if frame then
            frame.nameText:SetText(UnitName(entry.unit) or entry.unit)
            activeIcons[instanceID] = frame
            LayoutIcons()
        end
        oldAdded(instanceID, entry)
    end

    local oldUpdated = self.onAuraUpdated
    self.onAuraUpdated = function(instanceID, entry)
        local frame = activeIcons[instanceID]
        if frame then
            frame.nameText:SetText(UnitName(entry.unit) or entry.unit)
        end
        oldUpdated(instanceID, entry)
    end

    local oldRemoved = self.onAuraRemoved
    self.onAuraRemoved = function(instanceID, entry)
        local frame = activeIcons[instanceID]
        if frame then
            ReleaseIcon(frame)
            activeIcons[instanceID] = nil
            LayoutIcons()
        end
        oldRemoved(instanceID, entry)
    end
end

-- Public: update lock state
function LB:SetLocked(locked)
    if not anchor then return end
    self.db.locked = locked
    if locked then
        anchor.bg:Hide()
        anchor:EnableMouse(false)
    else
        anchor.bg:Show()
        anchor:EnableMouse(true)
    end
end

-- Public: refresh icon sizes
function LB:RefreshIconSize()
    LayoutIcons()
end
