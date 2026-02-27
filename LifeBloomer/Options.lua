local _, LB = ...

function LB:InitOptions()
    -- Register settings category
    local category = Settings.RegisterVerticalLayoutCategory("LifeBloomer")

    -- Enabled
    do
        local variable = "LifeBloomer_Enabled"
        local name = "Enabled"
        local tooltip = "Enable or disable LifeBloomer tracking."
        local defaultValue = LB.defaults.enabled

        local setting = Settings.RegisterProxySetting(category, variable,
            Settings.DefaultVarLocation, Settings.VarType.Boolean,
            name, defaultValue,
            function() return LB.db.enabled end,
            function(val) LB.db.enabled = val end
        )
        Settings.CreateCheckbox(category, setting, tooltip)
    end

    -- Sound enabled
    do
        local variable = "LifeBloomer_Sound"
        local name = "Sound Alert"
        local tooltip = "Play a sound when Lifebloom drops off."
        local defaultValue = LB.defaults.sound

        local setting = Settings.RegisterProxySetting(category, variable,
            Settings.DefaultVarLocation, Settings.VarType.Boolean,
            name, defaultValue,
            function() return LB.db.sound end,
            function(val) LB.db.sound = val end
        )
        Settings.CreateCheckbox(category, setting, tooltip)
    end

    -- Sound file dropdown
    do
        local variable = "LifeBloomer_SoundFile"
        local name = "Sound File"
        local tooltip = "Which sound to play on drop-off."
        local defaultValue = 1

        local function GetValue()
            return LB.db.soundFile == "default" and 1 or 2
        end
        local function SetValue(val)
            LB.db.soundFile = val == 1 and "default" or "Interface\\AddOns\\LifeBloomer\\custom.ogg"
        end

        local setting = Settings.RegisterProxySetting(category, variable,
            Settings.DefaultVarLocation, Settings.VarType.Number,
            name, defaultValue, GetValue, SetValue
        )

        local options = Settings.CreateControlTextContainer()
        options:Add(1, "Raid Warning (Default)")
        options:Add(2, "Custom Sound File")

        Settings.CreateDropdown(category, setting, options:GetData(), tooltip)
    end

    -- Icon size slider
    do
        local variable = "LifeBloomer_IconSize"
        local name = "Tracker Icon Size"
        local tooltip = "Size of the Lifebloom tracker icons."
        local defaultValue = LB.defaults.iconSize
        local minValue = 24
        local maxValue = 64
        local step = 2

        local setting = Settings.RegisterProxySetting(category, variable,
            Settings.DefaultVarLocation, Settings.VarType.Number,
            name, defaultValue,
            function() return LB.db.iconSize end,
            function(val)
                LB.db.iconSize = val
                LB:RefreshIconSize()
            end
        )

        local options = Settings.CreateSliderOptions(minValue, maxValue, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        Settings.CreateSlider(category, setting, options, tooltip)
    end

    -- Alert size slider
    do
        local variable = "LifeBloomer_AlertSize"
        local name = "Alert Icon Size"
        local tooltip = "Size of the drop-off alert icon."
        local defaultValue = LB.defaults.alertSize
        local minValue = 48
        local maxValue = 128
        local step = 4

        local setting = Settings.RegisterProxySetting(category, variable,
            Settings.DefaultVarLocation, Settings.VarType.Number,
            name, defaultValue,
            function() return LB.db.alertSize end,
            function(val)
                LB.db.alertSize = val
                LB:RefreshAlertSize()
            end
        )

        local options = Settings.CreateSliderOptions(minValue, maxValue, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        Settings.CreateSlider(category, setting, options, tooltip)
    end

    -- Lock positions
    do
        local variable = "LifeBloomer_Locked"
        local name = "Lock Frame Positions"
        local tooltip = "Lock the tracker and alert frames in place."
        local defaultValue = LB.defaults.locked

        local setting = Settings.RegisterProxySetting(category, variable,
            Settings.DefaultVarLocation, Settings.VarType.Boolean,
            name, defaultValue,
            function() return LB.db.locked end,
            function(val)
                LB.db.locked = val
                LB:SetLocked(val)
                LB:SetAlertLocked(val)
            end
        )
        Settings.CreateCheckbox(category, setting, tooltip)
    end

    Settings.RegisterAddOnCategory(category)

    -- Slash commands
    SLASH_LIFEBLOOMER1 = "/lb"
    SLASH_LIFEBLOOMER2 = "/lifebloomer"
    SlashCmdList["LIFEBLOOMER"] = function(msg)
        msg = strtrim(msg):lower()
        if msg == "lock" then
            local newState = not LB.db.locked
            LB.db.locked = newState
            LB:SetLocked(newState)
            LB:SetAlertLocked(newState)
            print("|cff00cc66[LifeBloomer]|r Frames " .. (newState and "locked" or "unlocked") .. ".")
        else
            Settings.OpenToCategory(category:GetID())
        end
    end
end
