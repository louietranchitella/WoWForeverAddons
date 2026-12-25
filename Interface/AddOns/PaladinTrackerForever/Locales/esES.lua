-- Locales/esES.lua (Quelle: Wowhead Classic)
-- Wird auch für esMX verwendet (Wowhead unterscheidet nicht).

local ADDON_NAME, PT = ...
local locale = GetLocale()
if locale ~= "esES" and locale ~= "esMX" then return end

local S = PT.SpellNames
S.HOLY_STRIKE               = "Golpe Sagrado"
S.JUDGEMENT                 = "Sentencia"
S.CONSECRATION              = "Consagración"
S.EXORCISM                  = "Exorcismo"
S.SEAL_FURY                 = "Sello de furia"
S.SEAL_RIGHTEOUSNESS        = "Sello de rectitud"
S.SEAL_COMMAND              = "Sello de orden"
S.SEAL_CRUSADER             = "Sello del Cruzado"
S.SEAL_JUSTICE              = "Sello de justicia"
S.SEAL_LIGHT                = "Sello de luz"
S.SEAL_WISDOM               = "Sello de sabiduría"
S.TALENT_IMPROVED_JUDGEMENT = "Sentencia mejorada"

-- esMX-Abweichungen (am Client verifiziert)
if locale == "esMX" then
    S.SEAL_CRUSADER         = "Sello del cruzado"
end
