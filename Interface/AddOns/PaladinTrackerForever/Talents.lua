-- Talents.lua
-- Ermittelt den aktuellen Rang eines Talents anhand seines Namens, um
-- Cooldown-Reduktionen wie "Improved Judgement" automatisch zu berücksichtigen.
--
-- Nutzt das moderne Trait/Talentbaum-System (C_Traits / C_ClassTalents).
-- Das alte klassische Talent-API (GetNumTalentTabs/GetTalentInfo) existiert
-- auf diesem Client nicht (per /pt talent bestätigt).
--
-- Bewusst OHNE Caching: der Scan läuft live bei jeder Abfrage. Das ist
-- unabhängig davon, wann genau die Talentdaten nach Login verfügbar werden,
-- und günstig genug (wenige Dutzend Nodes, nur alle paar Sekunden aufgerufen).

local ADDON_NAME, PT = ...

local function ResolveTalentName(definitionInfo)
    if not definitionInfo then return nil end

    if TalentUtil and TalentUtil.GetTalentName then
        local name = TalentUtil.GetTalentName(definitionInfo.overrideName, definitionInfo.spellID)
        if name then return name end
    end

    if definitionInfo.spellID and C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(definitionInfo.spellID)
        if info then return info.name end
    end

    return definitionInfo.overrideName
end

-- Durchsucht den aktiven Talent-Loadout nach einem Talent mit passendem Namen
-- und liefert dessen aktuell investierten Rang (0, falls nicht gefunden/gelernt).
local function ScanTalentRank(talentName)
    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits) then
        return 0, 0
    end

    local configID = C_ClassTalents.GetActiveConfigID()
    if not configID then return 0, 0 end

    local configInfo = C_Traits.GetConfigInfo(configID)
    if not configInfo or not configInfo.treeIDs then return 0, 0 end

    local scanned = 0
    for _, treeID in ipairs(configInfo.treeIDs) do
        local nodeIDs = C_Traits.GetTreeNodes(treeID) or {}
        for _, nodeID in ipairs(nodeIDs) do
            scanned = scanned + 1
            local nodeInfo = C_Traits.GetNodeInfo(configID, nodeID)
            if nodeInfo and nodeInfo.currentRank and nodeInfo.currentRank > 0 then
                local entryID = nodeInfo.activeEntry and nodeInfo.activeEntry.entryID
                local entryInfo = entryID and C_Traits.GetEntryInfo(configID, entryID)
                local definitionInfo = entryInfo and entryInfo.definitionID
                    and C_Traits.GetDefinitionInfo(entryInfo.definitionID)

                if ResolveTalentName(definitionInfo) == talentName then
                    return nodeInfo.currentRank, scanned
                end
            end
        end
    end

    return 0, scanned
end
PT.ScanTalentRank = ScanTalentRank

function PT.GetTalentRank(talentName)
    local rank = ScanTalentRank(talentName)
    return rank
end
