local _, LB = ...

local FADE_DURATION = 1.5
local LIFEBLOOM_ICON = 134206

local alertFrame
local alertAnchor

local function CreateAlertAnchor()
    alertAnchor = CreateFrame("Frame", "LifeBloomerAlertAnchor", UIParent)
    alertAnchor:SetSize(8, 64)
    alertAnchor:SetPoint("CENTER", UIParent, "CENTER", 0, 100)

    alertAnchor.bg = alertAnchor:CreateTexture(nil, "BACKGROUND")
    alertAnchor.bg:SetAllPoints()
    alertAnchor.bg:SetColorTexture(0.8, 0.2, 0, 0.4)

    alertAnchor:SetMovable(true)
    alertAnchor:EnableMouse(true)
    alertAnchor:RegisterForDrag("LeftButton")
    alertAnchor:SetScript("OnDragStart", function(self)
        if not LB.db.locked then self:StartMoving() end
    end)
    alertAnchor:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)

    if LB.db.locked then
        alertAnchor.bg:Hide()
        alertAnchor:EnableMouse(false)
    end

    return alertAnchor
end

local function CreateAlertFrame()
    local size = LB.db.alertSize or 64
    local f = CreateFrame("Frame", "LifeBloomerAlert", UIParent)
    f:SetSize(size, size + 20)
    f:SetPoint("CENTER", alertAnchor, "CENTER")
    f:SetFrameStrata("HIGH")
    f:Hide()

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(size, size)
    f.icon:SetPoint("TOP")
    f.icon:SetTexture(LIFEBLOOM_ICON)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.text:SetPoint("TOP", f.icon, "BOTTOM", 0, -4)
    f.text:SetTextColor(1, 0.4, 0.4)

    return f
end

local function PlayDropSound()
    if not LB.db.sound then return end
    local soundFile = LB.db.soundFile
    if soundFile == "default" or not soundFile or soundFile == "" then
        PlaySound(SOUNDKIT.RAID_WARNING)
    else
        PlaySoundFile(soundFile, "Master")
    end
end

local function ShowAlert(entry)
    if not alertFrame then return end

    local size = LB.db.alertSize or 64
    alertFrame.icon:SetSize(size, size)
    alertFrame:SetSize(size, size + 20)

    local name = UnitName(entry.unit) or entry.unit
    alertFrame.text:SetText(name)

    -- Reset alpha and show
    alertFrame:SetAlpha(1)
    alertFrame:Show()

    -- Cancel any existing fade
    UIFrameFadeRemoveFrame(alertFrame)

    -- Fade out
    local fadeInfo = {
        mode        = "OUT",
        timeToFade  = FADE_DURATION,
        startAlpha  = 1,
        endAlpha    = 0,
        finishedFunc = function()
            alertFrame:Hide()
        end,
        finishedArg1 = alertFrame,
    }
    UIFrameFade(alertFrame, fadeInfo)

    PlayDropSound()
end

function LB:InitAlert()
    alertAnchor = CreateAlertAnchor()
    alertFrame = CreateAlertFrame()

    -- Wire callback: on aura removed → show alert
    local oldRemoved = self.onAuraRemoved
    self.onAuraRemoved = function(instanceID, entry)
        if self.db.enabled then
            ShowAlert(entry)
        end
        oldRemoved(instanceID, entry)
    end
end

-- Public: update lock state for alert anchor
function LB:SetAlertLocked(locked)
    if not alertAnchor then return end
    if locked then
        alertAnchor.bg:Hide()
        alertAnchor:EnableMouse(false)
    else
        alertAnchor.bg:Show()
        alertAnchor:EnableMouse(true)
    end
end

-- Public: refresh alert size
function LB:RefreshAlertSize()
    if not alertFrame then return end
    local size = LB.db.alertSize or 64
    alertFrame.icon:SetSize(size, size)
    alertFrame:SetSize(size, size + 20)
end
