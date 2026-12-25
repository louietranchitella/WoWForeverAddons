-- Locales/enUS.lua
-- Basis-Spellnamen (enUS) und Fallback für alle anderen Sprachen.
-- Weitere Locale-Dateien überschreiben nur ihre Einträge in PT.SpellNames;
-- fehlende Keys fallen per Metatable auf den englischen Namen zurück.
-- Siehe docs/Lokalisierung_Konzept.md.

local ADDON_NAME, PT = ...

-- Feste Reihenfolge für /ptf spells und Hinweise auf fehlende Übersetzungen
PT.SPELL_KEYS = {
    "HOLY_STRIKE",
    "JUDGEMENT",
    "CONSECRATION",
    "EXORCISM",
    "SEAL_FURY",
    "SEAL_RIGHTEOUSNESS",
    "SEAL_COMMAND",
    "SEAL_CRUSADER",
    "SEAL_JUSTICE",
    "SEAL_LIGHT",
    "SEAL_WISDOM",
    "TALENT_IMPROVED_JUDGEMENT",
}

PT.SpellNamesEN = {
    HOLY_STRIKE               = "Holy Strike",
    JUDGEMENT                 = "Judgement",
    CONSECRATION              = "Consecration",
    EXORCISM                  = "Exorcism",
    SEAL_FURY                 = "Seal of Fury",
    SEAL_RIGHTEOUSNESS        = "Seal of Righteousness",
    SEAL_COMMAND              = "Seal of Command",
    SEAL_CRUSADER             = "Seal of the Crusader",
    SEAL_JUSTICE              = "Seal of Justice",
    SEAL_LIGHT                = "Seal of Light",
    SEAL_WISDOM               = "Seal of Wisdom",
    TALENT_IMPROVED_JUDGEMENT = "Improved Judgement",
}

PT.SpellNames = setmetatable({}, { __index = PT.SpellNamesEN })
