-- Tracker.lua
-- Reine, clientseitige Zustandsberechnung auf Basis von UNIT_SPELLCAST_SUCCEEDED
-- + statischen Dauern aus SpellData.lua. Siehe Konzept Abschnitt 3/5.

local ADDON_NAME, PT = ...

PT.state = {}   -- state[key] = { startTime, duration }  ODER  { activeSealKey, activeSealName, expirationTime }
PT.frames = {}  -- frames[key] = Icon-Frame

--------------------------------------------------------------------------
-- Hilfsfunktionen
--------------------------------------------------------------------------

local function GetSpellNameByID(spellID)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellID)
    return info and info.name
end

local function GetSpellIconByName(spellName)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellName)
    return info and info.iconID
end
PT.GetSpellIconByName = GetSpellIconByName

-- Namensbasierte Abfragen liefern nur für Zauber im Zauberbuch ein Ergebnis,
-- d.h. nil == (noch) nicht gelernt.
local function IsSpellKnownByName(spellName)
    return GetSpellIconByName(spellName) ~= nil
end
PT.IsSpellKnownByName = IsSpellKnownByName

--------------------------------------------------------------------------
-- Lokalisierung: Keys aus SpellData.lua -> Spellnamen der Client-Sprache
--------------------------------------------------------------------------

-- nameToTracker[lokalisierter Name] = { cfg = <Tracker>, sealKey = <nil|Seal-Key> }
local nameToTracker = {}

-- Muss vor CreateAllTrackers() laufen: setzt spellName/spellNames/talent.name,
-- die der restliche Code (Icons, Sichtbarkeit, Talent-Scan) verwendet.
function PT.ResolveSpellNames()
    local S = PT.SpellNames
    wipe(nameToTracker)
    for _, cfg in ipairs(PT.trackedSpells) do
        if cfg.type == "cooldown" then
            cfg.spellName = S[cfg.spellKey]
            nameToTracker[cfg.spellName] = { cfg = cfg }
        else
            cfg.spellNames = {}
            for sealKey, spellKey in pairs(cfg.spellKeys) do
                local sealName = S[spellKey]
                cfg.spellNames[sealKey] = sealName
                nameToTracker[sealName] = { cfg = cfg, sealKey = sealKey }
            end
        end
        if cfg.talent then
            cfg.talent.name = S[cfg.talent.spellKey]
        end
    end
end

-- Keys ohne Übersetzung für die aktuelle Client-Sprache (enUS-Fallback greift)
function PT.GetMissingTranslations()
    local missing = {}
    local locale = GetLocale()
    if locale == "enUS" or locale == "enGB" then return missing end
    for _, spellKey in ipairs(PT.SPELL_KEYS) do
        if rawget(PT.SpellNames, spellKey) == nil then
            table.insert(missing, spellKey)
        end
    end
    return missing
end

-- Einmaliger Chat-Hinweis nach dem Login, falls Übersetzungen fehlen
function PT.ReportMissingTranslations()
    local missing = PT.GetMissingTranslations()
    if #missing == 0 then return end

    local prefix = "|cff40ff40PaladinTrackerForever:|r "
    if #missing == #PT.SPELL_KEYS then
        print(prefix .. string.format("Client language %s is not supported yet, tracking will not work. See /ptf spells", GetLocale()))
    else
        local names = {}
        for _, spellKey in ipairs(missing) do
            table.insert(names, PT.SpellNamesEN[spellKey])
        end
        print(prefix .. string.format("Missing translation (%s): %s. See /ptf spells", GetLocale(), table.concat(names, ", ")))
    end
end

-- Reihenfolge, in der ein bekanntes Seal als Platzhalter-Icon gewählt wird
local SEAL_PLACEHOLDER_ORDER = { "righteousness", "command", "fury", "crusader", "justice", "light", "wisdom" }

local function GetFirstKnownSealName(trackerCfg)
    for _, sealKey in ipairs(SEAL_PLACEHOLDER_ORDER) do
        local sealName = trackerCfg.spellNames[sealKey]
        if sealName and IsSpellKnownByName(sealName) then
            return sealName
        end
    end
    for _, sealName in pairs(trackerCfg.spellNames) do
        if IsSpellKnownByName(sealName) then
            return sealName
        end
    end
end

-- Tracker ist sichtbar, sobald der Spell (bzw. mind. ein Seal) gelernt ist
local function IsTrackerKnown(trackerCfg)
    if trackerCfg.type == "cooldown" then
        return IsSpellKnownByName(trackerCfg.spellName)
    end
    return GetFirstKnownSealName(trackerCfg) ~= nil
end
PT.IsTrackerKnown = IsTrackerKnown

-- Setzt die Icon-Textur neu (z.B. nachdem ein Spell frisch gelernt wurde).
-- Ein aktives Seal behält sein eigenes Icon.
local function RefreshTrackerIcon(trackerCfg, frame)
    local iconID
    if trackerCfg.type == "cooldown" then
        iconID = GetSpellIconByName(trackerCfg.spellName)
    else
        if frame.lastAppliedSealKey then return end
        -- Seal-Platzhalter, solange noch keines aktiv war (siehe Konzept 5.5 / 6.1)
        local sealName = GetFirstKnownSealName(trackerCfg)
        iconID = sealName and GetSpellIconByName(sealName)
    end
    frame.icon:SetTexture(iconID or "Interface\\Icons\\INV_Misc_QuestionMark")
end
PT.RefreshTrackerIcon = RefreshTrackerIcon

local FONT_PATH = "Fonts\\FRIZQT__.ttf"
local FONT_SIZE = 20

local SEAL_WARNING_THRESHOLD = 2 -- Sekunden Restdauer, ab der der Warnsound abgespielt wird

-- Liefert die aktuell gültige Cooldown-Dauer: entweder der statische Wert
-- (cfg.duration) oder, falls ein Talent hinterlegt ist, die um den
-- Talent-Rang reduzierte baseDuration (siehe Talents.lua).
local function GetEffectiveDuration(cfg)
    if cfg.talent then
        local rank = PT.GetTalentRank(cfg.talent.name)
        return cfg.baseDuration - (rank * cfg.talent.reductionPerRank)
    end
    return cfg.duration
end
PT.GetEffectiveDuration = GetEffectiveDuration

local function FormatRemaining(remain)
    if remain >= 60 then
        return string.format("%dm", math.ceil(remain / 60))
    elseif remain > 3 then
        return string.format("%d", math.ceil(remain))
    else
        return string.format("%.1f", remain)
    end
end

--------------------------------------------------------------------------
-- Frame-Erstellung (40x40 Icon + Cooldown-Swipe + Countdown-Text)
--------------------------------------------------------------------------

local function CreateTrackerFrame(parent, trackerCfg)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(40, 40)

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(f)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- Standard-Icon-Rand wegschneiden
    f.icon = icon

    local cooldown = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    cooldown:SetAllPoints(f)
    cooldown:SetDrawEdge(false)
    cooldown:SetHideCountdownNumbers(true) -- eigener Text statt Blizzard-Zahlen
    f.cooldown = cooldown

    local text = f:CreateFontString(nil, "OVERLAY")
    text:SetFont(FONT_PATH, FONT_SIZE, "OUTLINE")
    text:SetPoint("CENTER", f, "CENTER", 0, 1)
    f.text = text

    -- Initiale Icon-Textur
    RefreshTrackerIcon(trackerCfg, f)

    -- Startzustand: unbekannt/inaktiv, bis der erste passende Cast beobachtet wird
    icon:SetDesaturated(true)

    -- Eigener, einfacher Glow-Effekt (bewusst KEIN ActionButton_ShowOverlayGlow,
    -- da dieser Action-Bar-Taint verursachen kann). Pulsierende, additive
    -- Textur, unabhängig von Blizzards Action-Button-System.
    local glow = f:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Cooldown\\star4")
    glow:SetBlendMode("ADD")
    glow:SetPoint("CENTER", f, "CENTER", 0, 0)
    glow:SetSize(64, 64)
    glow:SetVertexColor(1, 0.85, 0.2, 1)
    glow:Hide()
    f.glow = glow

    local glowAnim = glow:CreateAnimationGroup()
    glowAnim:SetLooping("BOUNCE")
    local alphaAnim = glowAnim:CreateAnimation("Alpha")
    alphaAnim:SetFromAlpha(0.25)
    alphaAnim:SetToAlpha(1)
    alphaAnim:SetDuration(0.6)
    alphaAnim:SetSmoothing("IN_OUT")
    f.glowAnim = glowAnim

    function f:SetGlowShown(shown)
        if shown then
            if not self.glow:IsShown() then
                self.glow:Show()
                self.glowAnim:Play()
            end
        else
            if self.glow:IsShown() then
                self.glowAnim:Stop()
                self.glow:Hide()
            end
        end
    end

    return f
end
PT.CreateTrackerFrame = CreateTrackerFrame

--------------------------------------------------------------------------
-- Event-Handling: UNIT_SPELLCAST_SUCCEEDED (unit == "player")
--------------------------------------------------------------------------

-- Debug-Hilfe: /run PT.DEBUG_SEALS = true
-- Zeigt jeden UNIT_SPELLCAST_SUCCEEDED-Treffer eines Seal-Namens inkl. SpellID
-- im Chat an, um Prozess-Events (siehe ignoreSpellIDs) von echten Casts zu
-- unterscheiden.
PT.DEBUG_SEALS = false

function PT.OnPlayerSpellcastSucceeded(spellID)
    local castName = GetSpellNameByID(spellID)
    local hit = castName and nameToTracker[castName]
    if not hit then return end

    local cfg = hit.cfg
    if cfg.type == "cooldown" then
        PT.state[cfg.key] = {
            startTime = GetTime(),
            duration = GetEffectiveDuration(cfg),
        }
    elseif cfg.type == "buff" then
        local ignored = cfg.ignoreSpellIDs and cfg.ignoreSpellIDs[spellID] or false

        if PT.DEBUG_SEALS then
            print(string.format("|cff40c0ffPTF|r %s spellID=%d ignored=%s",
                castName, spellID, tostring(ignored)))
        end

        if not ignored then
            -- Jeder Treffer (auch derselbe Seal erneut) setzt die Restdauer
            -- neu -- deckt sowohl Wechsel als auch manuellen Refresh ab.
            PT.state[cfg.key] = {
                activeSealKey = hit.sealKey,
                activeSealName = castName,
                expirationTime = GetTime() + cfg.duration,
            }
        end
    end
end

--------------------------------------------------------------------------
-- Visuelles Update (wird per OnUpdate-Throttle aus Core.lua aufgerufen)
--------------------------------------------------------------------------

local function UpdateTrackerFrame(cfg, frame)
    local state = PT.state[cfg.key]

    if cfg.type == "cooldown" then
        local remain = state and state.startTime and (state.startTime + state.duration - GetTime())

        if remain and remain > 0 then
            frame.icon:SetDesaturated(true)
            frame.text:SetText(FormatRemaining(remain))
            frame.text:SetTextColor(1, 0, 0)

            if frame.lastAppliedStart ~= state.startTime then
                frame.cooldown:SetCooldown(state.startTime, state.duration)
                frame.lastAppliedStart = state.startTime
            end

            frame:SetGlowShown(false) -- auf Cooldown: kein "bereit"-Glow
        else
            frame.icon:SetDesaturated(false)
            frame.text:SetText("")
            if frame.lastAppliedStart then
                frame.cooldown:Clear()
                frame.lastAppliedStart = nil
            end

            local wantGlow = PT.options.cooldownGlowWhenReady and PT.inCombat
            frame:SetGlowShown(wantGlow)
        end

    elseif cfg.type == "buff" then
        if state and state.expirationTime and GetTime() < state.expirationTime then
            if frame.lastAppliedExpiration ~= state.expirationTime then
                frame.cooldown:SetCooldown(state.expirationTime - cfg.duration, cfg.duration)
                frame.lastAppliedExpiration = state.expirationTime
                frame.warningSoundPlayedFor = nil -- neuer/erneuerter Buff: Warnsound wieder scharf
            end
            if frame.lastAppliedSealKey ~= state.activeSealKey then
                local iconID = GetSpellIconByName(state.activeSealName)
                if iconID then frame.icon:SetTexture(iconID) end
                frame.lastAppliedSealKey = state.activeSealKey
            end

            local remain = state.expirationTime - GetTime()

            if remain <= SEAL_WARNING_THRESHOLD and frame.warningSoundPlayedFor ~= state.expirationTime then
                frame.warningSoundPlayedFor = state.expirationTime
                if PT.inCombat or not PT.options.sealWarningSoundCombatOnly then
                    PT.PlaySealWarningSoundPreview(PT.options.sealWarningSound)
                end
            end

            frame.icon:SetDesaturated(false)
            frame.text:SetText(FormatRemaining(remain))
            frame.text:SetTextColor(1, 1, 1)
            frame:SetGlowShown(false) -- Seal aktiv: kein "fehlt"-Glow
        else
            frame.icon:SetDesaturated(true)
            frame.text:SetText("")
            if frame.lastAppliedExpiration then
                frame.cooldown:Clear()
                frame.lastAppliedExpiration = nil
            end

            local wantGlow = PT.options.sealGlowWhenMissing and PT.inCombat
            frame:SetGlowShown(wantGlow)
        end
    end
end
PT.UpdateTrackerFrame = UpdateTrackerFrame
