-- Options.lua
-- Registers "PaladinTrackerForever" in the Options menu (ESC -> Options -> AddOns)
-- via the modern Settings API (Settings.RegisterVerticalLayoutCategory).

local ADDON_NAME, PT = ...

local OPTION_DEFAULTS = {
    hideOutOfCombat = false,        -- hide icons while out of combat
    sealGlowWhenMissing = false,    -- glow around the seal icon when no seal is active in combat
    cooldownGlowWhenReady = false,  -- glow around cooldowns when they are ready in combat
    sealWarningSound = "none",      -- sound played once the active seal has <= 2 seconds left
    sealWarningSoundCombatOnly = false, -- only play that sound while in combat
}

-- Kept as an ordered list (not a plain map) so the dropdown shows a stable order.
-- Numeric sound-kit IDs (not SOUNDKIT.* constants) -- same proven set used by
-- the SealWatch addon, which plays reliably on this client.
PT.SEAL_WARNING_SOUNDS = {
    { key = "none", label = "None" },
    { key = "8959", label = "Raid Warning", soundKit = 8959 },
    { key = "8960", label = "Ready Check", soundKit = 8960 },
    { key = "12889", label = "Alarm", soundKit = 12889 },
    { key = "12867", label = "Alarm Bell", soundKit = 12867 },
    { key = "856", label = "Soft Click", soundKit = 856 },
    { key = "878", label = "Quest Complete", soundKit = 878 },
    { key = "3081", label = "Whisper", soundKit = 3081 },
    { key = "3175", label = "Map Ping", soundKit = 3175 },
    { key = "120", label = "Coins", soundKit = 120 },
    { key = "3407", label = "Fishing Reel", soundKit = 3407 },
    { key = "7994", label = "Repair", soundKit = 7994 },
    { key = "12197", label = "Boss Warning", soundKit = 12197 },
}

function PT.GetSealWarningSoundKit(key)
    for _, choice in ipairs(PT.SEAL_WARNING_SOUNDS) do
        if choice.key == key then
            return choice.soundKit
        end
    end
end

function PT.PlaySealWarningSoundPreview(key)
    local soundKit = PT.GetSealWarningSoundKit(key)
    if soundKit then
        PlaySound(soundKit, "SFX")
    end
end

local function RegisterCheckbox(category, variableKey, displayName, tooltip, defaultValue)
    local variable = "PaladinTrackerForever_" .. variableKey

    local setting = Settings.RegisterAddOnSetting(
        category,
        variable,
        variableKey,
        PT.options,
        type(defaultValue),
        displayName,
        defaultValue
    )

    Settings.CreateCheckbox(category, setting, tooltip)

    -- Callback signature differs slightly between patch levels, so we read
    -- it robustly from the argument list instead of a fixed position.
    Settings.SetOnValueChangedCallback(variable, function(...)
        local args = { ... }
        local value = args[#args]
        PT.options[variableKey] = value
        if PT.OnOptionsChanged then
            PT.OnOptionsChanged()
        end
    end)
end

local function RegisterSealWarningSoundDropdown(category)
    local variable = "PaladinTrackerForever_sealWarningSound"

    local function GetOptions()
        local container = Settings.CreateControlTextContainer()
        for _, choice in ipairs(PT.SEAL_WARNING_SOUNDS) do
            container:Add(choice.key, choice.label)
        end
        return container:GetData()
    end

    local setting = Settings.RegisterAddOnSetting(
        category,
        variable,
        "sealWarningSound",
        PT.options,
        "string",
        "Seal expiring warning sound",
        "none"
    )

    Settings.CreateDropdown(category, setting, GetOptions, "Plays a sound once the active seal has 2 seconds or less remaining. Selecting an entry here previews it immediately.")

    Settings.SetOnValueChangedCallback(variable, function(...)
        local args = { ... }
        local value = args[#args]
        PT.options.sealWarningSound = value
        PT.PlaySealWarningSoundPreview(value)
        if PT.OnOptionsChanged then
            PT.OnOptionsChanged()
        end
    end)
end

--------------------------------------------------------------------------
-- "Icons" block: show/hide each tracker and reorder them with up/down
-- arrows. Stored in PaladinTrackerForeverDB.hiddenTrackers / .iconOrder
-- (see Core.lua).
--------------------------------------------------------------------------

local ROW_HEIGHT = 30
local QUESTION_MARK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local function GetTrackerCfg(key)
    for _, cfg in ipairs(PT.trackedSpells) do
        if cfg.key == key then
            return cfg
        end
    end
end

-- Icons can only be looked up by name for spells in the spellbook, so
-- unlearned spells show a question mark here.
local function GetTrackerLabelAndIcon(cfg)
    local S = PT.SpellNames
    if cfg.type == "cooldown" then
        local name = S[cfg.spellKey]
        return name, PT.GetSpellIconByName(name)
    end
    for _, spellKey in pairs(cfg.spellKeys) do
        local iconID = PT.GetSpellIconByName(S[spellKey])
        if iconID then
            return "Seal", iconID
        end
    end
    return "Seal"
end

local function CreateArrowButton(parent, direction)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(24, 24)
    local base = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. direction .. "Button-"
    button:SetNormalTexture(base .. "Up")
    button:SetPushedTexture(base .. "Down")
    button:SetDisabledTexture(base .. "Disabled")
    button:SetHighlightTexture(base .. "Highlight", "ADD")
    return button
end

local ICONS_DESC_HEIGHT = 40   -- room for up to 3 lines of description
local ICONS_LEFT_INSET = 37    -- lines up with the controls of the vertical layout

-- Builds the "Icons" block (description, one row per tracker, reset button).
-- Returns the frame, its height, a refresh function and the reset function.
local function CreateIconsContent()
    local content = CreateFrame("Frame")
    content:Hide()

    local desc = content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", content, "TOPLEFT", ICONS_LEFT_INSET, -4)
    desc:SetWidth(520)
    desc:SetJustifyH("LEFT")
    desc:SetText("Untick a cooldown or buff to hide it completely. Use the arrows to change the order of the icons (top = leftmost). Spells you have not learned yet stay hidden in-game but keep their position.")

    local rows = {}

    local function Refresh()
        local order = PT.GetIconOrder()
        for i, row in ipairs(rows) do
            local key = order[i]
            local cfg = GetTrackerCfg(key)
            local label, iconID = GetTrackerLabelAndIcon(cfg)
            local enabled = PT.IsTrackerEnabled(key)
            row.key = key
            row.check:SetChecked(enabled)
            row.label:SetText(label)
            if enabled then
                row.label:SetFontObject("GameFontHighlight")
            else
                row.label:SetFontObject("GameFontDisable")
            end
            row.icon:SetTexture(iconID or QUESTION_MARK_ICON)
            row.icon:SetDesaturated(not enabled)
            row.up:SetEnabled(i > 1)
            row.down:SetEnabled(i < #order)
        end
    end

    local function Move(index, delta)
        local order = PT.GetIconOrder()
        local target = index + delta
        if target < 1 or target > #order then return end
        order[index], order[target] = order[target], order[index]
        PT.SetIconOrder(order)
        Refresh()
    end

    local function ResetToDefault()
        PT.SetIconOrder(nil)
        PT.ResetHiddenTrackers()
        Refresh()
    end

    for i = 1, #PT.trackedSpells do
        local row = CreateFrame("Frame", nil, content)
        row:SetSize(320, ROW_HEIGHT)
        row:SetPoint("TOPLEFT", content, "TOPLEFT", ICONS_LEFT_INSET, -(4 + ICONS_DESC_HEIGHT + 8) - (i - 1) * ROW_HEIGHT)

        local position = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        position:SetPoint("LEFT", row, "LEFT", 0, 0)
        position:SetText(i .. ".")

        row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.check:SetSize(26, 26)
        row.check:SetPoint("LEFT", row, "LEFT", 20, 0)
        row.check:SetScript("OnClick", function(self)
            PT.SetTrackerEnabled(row.key, self:GetChecked())
            Refresh()
        end)

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(24, 24)
        row.icon:SetPoint("LEFT", row.check, "RIGHT", 4, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)

        row.down = CreateArrowButton(row, "Down")
        row.down:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        row.down:SetScript("OnClick", function() Move(i, 1) end)

        row.up = CreateArrowButton(row, "Up")
        row.up:SetPoint("RIGHT", row.down, "LEFT", -2, 0)
        row.up:SetScript("OnClick", function() Move(i, -1) end)

        rows[i] = row
    end

    local resetButton = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    resetButton:SetSize(140, 22)
    resetButton:SetPoint("TOPLEFT", rows[#rows], "BOTTOMLEFT", 0, -12)
    resetButton:SetText("Reset to default")
    resetButton:SetScript("OnClick", ResetToDefault)

    content:SetScript("OnShow", Refresh)

    local height = 4 + ICONS_DESC_HEIGHT + 8 + #rows * ROW_HEIGHT + 12 + 22 + 10
    return content, height, Refresh, ResetToDefault
end

-- Preferred: embed the block directly in the main page's vertical layout,
-- below an "Icons" section header. The list element frame is pooled by the
-- settings scroll box, so the block is re-parented onto whichever frame is
-- handed out and detached again when that frame is released.
local function AddIconsToMainPage(category, content, height, refresh)
    if not (Settings.CreateElementInitializer and Settings.RegisterInitializer) then
        return false
    end

    local initializer = Settings.CreateElementInitializer("SettingsListElementTemplate", { name = "Icons" })

    function initializer:GetExtent()
        return height
    end

    function initializer:InitFrame(frame)
        if frame.Text then frame.Text:SetText("") end
        content:SetParent(frame)
        content:ClearAllPoints()
        content:SetAllPoints(frame)
        content:SetFrameLevel(frame:GetFrameLevel() + 10)
        content:Show()
        refresh()
    end

    function initializer:Resetter(frame)
        content:Hide()
        content:ClearAllPoints()
        content:SetParent(nil)
    end

    if CreateSettingsListSectionHeaderInitializer then
        Settings.RegisterInitializer(category, CreateSettingsListSectionHeaderInitializer("Icons"))
    end
    Settings.RegisterInitializer(category, initializer)
    return true
end

-- Fallback for clients without custom list elements: separate "Icons" subpage.
local function AddIconsSubcategory(category, content, refresh, resetToDefault)
    local panel = CreateFrame("Frame")

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Icons")

    content:SetParent(panel)
    content:SetPoint("TOPLEFT", panel, "TOPLEFT", 16 - ICONS_LEFT_INSET, -40)
    content:SetPoint("BOTTOMRIGHT")
    content:Show()

    panel:SetScript("OnShow", refresh)

    -- Hooks the Settings panel calls on canvas pages (Defaults button etc.)
    panel.OnCommit = function() end
    panel.OnDefault = resetToDefault
    panel.OnRefresh = refresh

    Settings.RegisterCanvasLayoutSubcategory(category, panel, "Icons")
end

local function AddIconsOptions(category)
    local content, height, refresh, resetToDefault = CreateIconsContent()
    if not AddIconsToMainPage(category, content, height, refresh) and Settings.RegisterCanvasLayoutSubcategory then
        AddIconsSubcategory(category, content, refresh, resetToDefault)
    end
end

local function CreateOptionsPanel()
    if not (Settings and Settings.RegisterVerticalLayoutCategory) then
        return -- Settings API not available on this client
    end

    local category = Settings.RegisterVerticalLayoutCategory("PaladinTrackerForever")

    RegisterCheckbox(
        category,
        "hideOutOfCombat",
        "Hide icons out of combat",
        "Hides all tracker icons while you are not in combat.",
        false
    )

    RegisterCheckbox(
        category,
        "sealGlowWhenMissing",
        "Glow: no seal active (in combat)",
        "Shows a glow effect around the seal icon while you are in combat and no seal is currently active.",
        false
    )

    RegisterCheckbox(
        category,
        "cooldownGlowWhenReady",
        "Glow: cooldown ready (in combat)",
        "Shows a glow effect around Consecration, Holy Strike, Judgement and Exorcism when they are ready to use in combat.",
        false
    )

    RegisterSealWarningSoundDropdown(category)

    RegisterCheckbox(
        category,
        "sealWarningSoundCombatOnly",
        "Only play seal warning sound in combat",
        "Suppresses the seal expiring warning sound while you are out of combat.",
        false
    )

    AddIconsOptions(category)

    Settings.RegisterAddOnCategory(category)

    -- Kept around so /ptf options can jump straight to this panel.
    PT.optionsCategory = category
end

--------------------------------------------------------------------------
-- IMPORTANT: SavedVariables (PaladinTrackerForeverDB) are only populated by
-- the client immediately BEFORE this addon's ADDON_LOADED event fires. An
-- initialization at plain file-load time (i.e. before that event) would
-- reference a fresh, empty table that then gets overwritten by the loaded
-- save data -- changes would never persist. That's why PT.options is only
-- initialized here, inside the ADDON_LOADED handler.
--------------------------------------------------------------------------

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, loadedAddonName)
    if loadedAddonName ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")

    PaladinTrackerForeverDB = PaladinTrackerForeverDB or {}
    PaladinTrackerForeverDB.options = PaladinTrackerForeverDB.options or {}
    for key, defaultValue in pairs(OPTION_DEFAULTS) do
        if PaladinTrackerForeverDB.options[key] == nil then
            PaladinTrackerForeverDB.options[key] = defaultValue
        end
    end
    PT.options = PaladinTrackerForeverDB.options

    CreateOptionsPanel()
end)
