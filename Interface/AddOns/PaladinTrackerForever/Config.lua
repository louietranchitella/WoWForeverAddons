-- Config.lua
-- Minimal slash command interface.

local ADDON_NAME, PT = ...

SLASH_PALADINTRACKERFOREVER1 = "/ptf"
SlashCmdList["PALADINTRACKERFOREVER"] = function(msg)
    msg = (msg or ""):lower():trim()

    if msg == "reset" then
        PaladinTrackerForeverDB.position = nil
        if PT.ApplyPosition then
            PT.ApplyPosition()
        end
        print("|cff40ff40PaladinTrackerForever:|r Position reset.")

    elseif msg == "options" then
        if Settings and Settings.OpenToCategory and PT.optionsCategory then
            Settings.OpenToCategory(PT.optionsCategory:GetID())
        else
            print("|cff40ff40PaladinTrackerForever:|r Options panel not available.")
        end

    elseif msg == "talent" then
        -- Diagnostic: checks directly whether the talent API works on this
        -- client and what rank it finds for Improved Judgement.
        local hasAPI = (C_ClassTalents ~= nil) and (C_Traits ~= nil)
        print("|cff40ff40PaladinTrackerForever:|r C_ClassTalents/C_Traits present: " .. tostring(hasAPI))
        if hasAPI then
            local talentName = PT.SpellNames.TALENT_IMPROVED_JUDGEMENT
            local rank, numNodes = PT.ScanTalentRank(talentName)
            print("|cff40ff40PaladinTrackerForever:|r Talent nodes scanned: " .. tostring(numNodes))
            print("|cff40ff40PaladinTrackerForever:|r " .. talentName .. " rank: " .. tostring(rank))
        end

    elseif msg == "spells" then
        -- Diagnostic: shows the spell name expected for each key on this
        -- client language and whether it was found in the spellbook.
        local missing = {}
        for _, spellKey in ipairs(PT.GetMissingTranslations()) do
            missing[spellKey] = true
        end
        print(string.format("|cff40ff40PaladinTrackerForever:|r Spell names for %s:", GetLocale()))
        for _, spellKey in ipairs(PT.SPELL_KEYS) do
            local name = PT.SpellNames[spellKey]
            local status
            if missing[spellKey] then
                status = "|cffff4040missing translation|r"
            elseif spellKey:find("^TALENT_") then
                status = "|cffffff00talent, check with /ptf talent|r"
            elseif PT.IsSpellKnownByName(name) then
                status = "|cff40ff40OK|r"
            else
                status = "|cffffff00not found (not learned yet or wrong name)|r"
            end
            print(string.format("  %s: \"%s\" - %s", spellKey, name, status))
        end

    else
        print("|cff40ff40PaladinTrackerForever:|r Commands:")
        print("  /ptf reset   - reset position to default")
        print("  /ptf options - open the options panel")
        print("  /ptf talent  - test Improved Judgement talent detection")
        print("  /ptf spells  - check spell names for your client language")
        print("  Shift + left-click drag to move")
    end
end
