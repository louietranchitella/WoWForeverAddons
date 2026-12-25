-- Core.lua
-- Initialisierung, Layout, Event-Registrierung.

local ADDON_NAME, PT = ...

-- Hinweis: PaladinTrackerForeverDB wird zuverlässig in Options.lua initialisiert
-- (im ADDON_LOADED-Handler, siehe dortiger Kommentar zum Timing).

local ICON_SIZE = 40
local ICON_SPACING = 4
local UPDATE_INTERVAL = 0.1

--------------------------------------------------------------------------
-- Container-Frame (frei verschiebbar per Shift + Ziehen)
--------------------------------------------------------------------------

local container = CreateFrame("Frame", "PaladinTrackerForeverContainer", UIParent)
PT.container = container

container:SetMovable(true)
container:EnableMouse(true)
container:RegisterForDrag("LeftButton")

container:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() then
        self:StartMoving()
    end
end)

container:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    PaladinTrackerForeverDB.position = { point = point, relPoint = relPoint, x = x, y = y }
end)

local function ApplyPosition()
    local pos = PaladinTrackerForeverDB.position
    container:ClearAllPoints()
    if pos then
        container:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        container:SetPoint("TOP", PlayerFrame, "BOTTOM", 0, -6)
    end
end
PT.ApplyPosition = ApplyPosition

--------------------------------------------------------------------------
-- Kampf-Status (für "Icons out of combat ausblenden" + Glow-Bedingungen)
--------------------------------------------------------------------------

PT.inCombat = false

local function ApplyCombatVisibility()
    if not PT.initialized then return end
    if PT.options.hideOutOfCombat and not PT.inCombat then
        container:Hide()
    else
        container:Show()
    end
end
PT.ApplyCombatVisibility = ApplyCombatVisibility

-- Wird von Options.lua aufgerufen, sobald sich eine Einstellung ändert
function PT.OnOptionsChanged()
    ApplyCombatVisibility()
end

--------------------------------------------------------------------------
-- Tracker-Icons erzeugen und nebeneinander anordnen
--------------------------------------------------------------------------

local sortedTrackers = {}

-- Standard-Reihenfolge (cfg.order aus SpellData.lua) als Liste von Tracker-Keys
function PT.GetDefaultIconOrder()
    local list = {}
    for _, cfg in ipairs(PT.trackedSpells) do
        table.insert(list, cfg)
    end
    table.sort(list, function(a, b) return a.order < b.order end)

    local keys = {}
    for i, cfg in ipairs(list) do
        keys[i] = cfg.key
    end
    return keys
end

-- Vom Spieler gewählte Reihenfolge (PaladinTrackerForeverDB.iconOrder),
-- bereinigt: unbekannte/doppelte Keys fliegen raus, neue Tracker (z.B. nach
-- einem Addon-Update) werden in Standardreihenfolge hinten angehängt.
function PT.GetIconOrder()
    local valid = {}
    for _, cfg in ipairs(PT.trackedSpells) do
        valid[cfg.key] = true
    end

    local result, seen = {}, {}
    for _, key in ipairs(PaladinTrackerForeverDB.iconOrder or {}) do
        if valid[key] and not seen[key] then
            table.insert(result, key)
            seen[key] = true
        end
    end
    for _, key in ipairs(PT.GetDefaultIconOrder()) do
        if not seen[key] then
            table.insert(result, key)
            seen[key] = true
        end
    end
    return result
end

local function SortTrackers()
    local byKey = {}
    for _, cfg in ipairs(PT.trackedSpells) do
        byKey[cfg.key] = cfg
    end

    wipe(sortedTrackers)
    for _, key in ipairs(PT.GetIconOrder()) do
        table.insert(sortedTrackers, byKey[key])
    end
end

local function CreateAllTrackers()
    SortTrackers()
    for _, cfg in ipairs(sortedTrackers) do
        PT.frames[cfg.key] = PT.CreateTrackerFrame(container, cfg)
    end
end

-- Vom Spieler in den Optionen abgewählte Tracker
-- (PaladinTrackerForeverDB.hiddenTrackers[key] = true).
function PT.IsTrackerEnabled(key)
    local hidden = PaladinTrackerForeverDB.hiddenTrackers
    return not (hidden and hidden[key])
end

-- Blendet noch nicht gelernte und abgewählte Spells aus und ordnet die
-- übrigen lückenlos an. Wird bei Init, bei SPELLS_CHANGED (Level-Up,
-- Trainer) und bei Änderungen auf der Options-Seite "Icons" aufgerufen.
local function LayoutTrackers()
    local shown = 0
    local prevFrame
    for _, cfg in ipairs(sortedTrackers) do
        local frame = PT.frames[cfg.key]
        if PT.IsTrackerEnabled(cfg.key) and PT.IsTrackerKnown(cfg) then
            PT.RefreshTrackerIcon(cfg, frame)
            frame:ClearAllPoints()
            if prevFrame then
                frame:SetPoint("LEFT", prevFrame, "RIGHT", ICON_SPACING, 0)
            else
                frame:SetPoint("LEFT", container, "LEFT", 0, 0)
            end
            frame:Show()
            prevFrame = frame
            shown = shown + 1
        else
            frame:Hide()
        end
    end

    container:SetSize(math.max(1, shown * ICON_SIZE + math.max(0, shown - 1) * ICON_SPACING), ICON_SIZE)
end

-- Speichert eine neue Icon-Reihenfolge (nil = Standard) und ordnet sofort neu an.
-- Wird von der Options-Seite "Icons" aufgerufen.
function PT.SetIconOrder(keys)
    PaladinTrackerForeverDB.iconOrder = keys
    if PT.initialized then
        SortTrackers()
        LayoutTrackers()
    end
end

-- Blendet einen Tracker ein/aus. Der Zustand (laufende CDs, aktives Seal)
-- wird weiter verfolgt, damit das Icon beim Wiedereinblenden sofort stimmt.
function PT.SetTrackerEnabled(key, enabled)
    PaladinTrackerForeverDB.hiddenTrackers = PaladinTrackerForeverDB.hiddenTrackers or {}
    PaladinTrackerForeverDB.hiddenTrackers[key] = (not enabled) or nil
    if PT.initialized then
        LayoutTrackers()
    end
end

-- Alle Tracker wieder einblenden
function PT.ResetHiddenTrackers()
    PaladinTrackerForeverDB.hiddenTrackers = nil
    if PT.initialized then
        LayoutTrackers()
    end
end

--------------------------------------------------------------------------
-- Update-Loop (throttled) -- wird erst nach dem Klassen-Check aktiviert
--------------------------------------------------------------------------

local sinceLastUpdate = 0
local function StartUpdateLoop()
    container:SetScript("OnUpdate", function(self, elapsed)
        sinceLastUpdate = sinceLastUpdate + elapsed
        if sinceLastUpdate < UPDATE_INTERVAL then return end
        sinceLastUpdate = 0

        for _, cfg in ipairs(PT.trackedSpells) do
            local frame = PT.frames[cfg.key]
            if frame and frame:IsShown() then
                PT.UpdateTrackerFrame(cfg, frame)
            end
        end
    end)
end

--------------------------------------------------------------------------
-- Klassen-Check: Addon bleibt für alle anderen Klassen vollständig inaktiv
--------------------------------------------------------------------------

local function IsPaladin()
    local _, classToken = UnitClass("player")
    return classToken == "PALADIN"
end

--------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")

eventFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        if not PT.initialized then
            if not IsPaladin() then
                -- Andere Klasse: Addon bewusst inaktiv lassen, keine Icons,
                -- keine weiteren Events, keine Update-Loop.
                self:UnregisterEvent("PLAYER_ENTERING_WORLD")
                return
            end

            PT.ResolveSpellNames()
            CreateAllTrackers()
            LayoutTrackers()
            ApplyPosition()
            StartUpdateLoop()

            self:RegisterEvent("SPELLS_CHANGED")        -- neue Spells gelernt
            self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
            self:RegisterEvent("PLAYER_REGEN_DISABLED") -- Kampf betreten
            self:RegisterEvent("PLAYER_REGEN_ENABLED")  -- Kampf verlassen

            -- WICHTIG: erst hier auf true setzen, danach erst die erste
            -- ApplyCombatVisibility()-Anwendung -- sonst bricht deren eigener
            -- "PT.initialized"-Schutz beim allerersten Aufruf sofort ab.
            PT.initialized = true

            PT.inCombat = InCombatLockdown() and true or false
            ApplyCombatVisibility()

            PT.ReportMissingTranslations()
        end

    elseif event == "SPELLS_CHANGED" then
        LayoutTrackers()

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if unit == "player" then
            PT.OnPlayerSpellcastSucceeded(spellID)
        end

    elseif event == "PLAYER_REGEN_DISABLED" then
        PT.inCombat = true
        ApplyCombatVisibility()

    elseif event == "PLAYER_REGEN_ENABLED" then
        PT.inCombat = false
        ApplyCombatVisibility()
    end
end)
