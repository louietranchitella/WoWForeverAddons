-- SpellData.lua
-- Konfigurationstabelle aller getrackten Spells/Buffs.
-- Bewusst NUR Namen + statische Dauern, siehe Konzept Abschnitt 3:
-- kein C_Spell.GetSpellCooldown(), kein C_UnitAuras.
--
-- Spells werden über sprachneutrale Keys referenziert (spellKey/spellKeys,
-- talent.spellKey). PT.ResolveSpellNames() in Tracker.lua übersetzt sie beim
-- Init über PT.SpellNames (Locales/*.lua) in spellName/spellNames/talent.name.

local ADDON_NAME, PT = ...

PT.trackedSpells = {
    {
        key = "holystrike",
        type = "cooldown",             -- "cooldown" oder "buff"
        spellKey = "HOLY_STRIKE",
        duration = 10,                  -- Sekunden
        order = 1,
    },
    {
        key = "seal",
        type = "buff",
        spellKeys = {                   -- mehrere mögliche Seals, davon max. 1 aktiv
            fury = "SEAL_FURY",
            righteousness = "SEAL_RIGHTEOUSNESS",
            command = "SEAL_COMMAND",
            crusader = "SEAL_CRUSADER",
            justice = "SEAL_JUSTICE",
            light = "SEAL_LIGHT",
            wisdom = "SEAL_WISDOM",
        },
        -- Seal of Command löst bei jedem Autoattack-Prozess-Schaden einen
        -- eigenen UNIT_SPELLCAST_SUCCEEDED aus, der ebenfalls "Seal of Command"
        -- heißt (nur andere SpellID). Ohne diesen Ausschluss setzt jeder
        -- Treffer den Buff-Timer fälschlich zurück. ID mit PT.DEBUG_SEALS = true
        -- verifizieren, falls sich die Prozess-SpellID am aktuellen Client ändert.
        -- Justice/Light/Wisdom haben ebenfalls gleichnamige Proc-Spells; deren
        -- IDs sind die Classic-IDs und am Client noch nicht per Debug verifiziert.
        ignoreSpellIDs = {
            [20424] = true, -- Seal of Command (Prozess/Autoattack-Schaden)
            [20170] = true, -- Seal of Justice (Proc: Stun)
            [20167] = true, -- Seal of Light (Proc: Heilung)
            [20168] = true, -- Seal of Wisdom (Proc: Mana)
        },
        duration = 30,                  -- Sekunden, einheitlich für alle Seals
        order = 2,
    },
    {
        key = "judgement",
        type = "cooldown",
        spellKey = "JUDGEMENT",
        baseDuration = 10,               -- CD bei 0/2 Improved Judgement
        talent = {
            spellKey = "TALENT_IMPROVED_JUDGEMENT",
            reductionPerRank = 1,         -- -1s CD pro Rang (0/2=10s, 1/2=9s, 2/2=8s)
        },
        order = 3,
    },
    {
        key = "consecration",
        type = "cooldown",
        spellKey = "CONSECRATION",
        duration = 8,
        order = 4,
    },
    {
        key = "exorcism",
        type = "cooldown",
        spellKey = "EXORCISM",
        duration = 15,
        order = 5,
    },
}
