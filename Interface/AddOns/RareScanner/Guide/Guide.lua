-------------------------------------------------------------------------------
-- AddOn namespace.
-------------------------------------------------------------------------------
local LibStub = _G.LibStub
local FOLDER_NAME, private = ...

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")

---============================================================================
-- NPC guide
---============================================================================

private.NPC_GUIDE = {
	["58221411"] = { [RSConstants.ENTRANCE] = { x = 0.5502, y = 0.0979 } }; --Felweaver Scornn
	["144261441"] = { [RSConstants.PATH_START] = { x = 0.3120, y = 0.3694 } }; --Harb Foulmountain
	["26091417"] = { 
		[RSConstants.ENTRANCE] = { x = 0.8264, y = 0.3611 },
		[RSConstants.PATH_START] = { x = 0.8037, y = 0.4029 }
	}; --Geomancer Flintdagger
	["20901437"] = { [RSConstants.PATH_START] = { x = 0.4935, y = 0.7914 } }; --Ma'ruk Wyrmscale <Dragonmaw Warlord>
	["2631412548"] = { [RSConstants.ENTRANCE] = { x = 0.3032, y = 0.6929 } }; --Scaldaron
	["82051446"] = { [RSConstants.ENTRANCE] = { x = 0.5575, y = 0.6900 } }; --Haarka the Ravenous
	["65851449"] = { [RSConstants.ENTRANCE] = { x = 0.6388, y = 0.1637 } }; --Uhk'loc
	["65821449"] = { [RSConstants.ENTRANCE] = { x = 0.4995, y = 0.8131 } }; --Clutchmother Zavas
	["82041446"] = { [RSConstants.ENTRANCE] = { x = 0.3458, y = 0.4227 } }; --Soriid the Devourer
	["71041448"] = { [RSConstants.ENTRANCE] = { x = 0.5571, y = 0.1742 } }; --Dessecus
}

---============================================================================
-- Container guide
---============================================================================

private.CONTAINER_GUIDE = {
	["4238951441"] = { [RSConstants.PATH_START] = { x = 0.3120, y = 0.3694 } }; --Scrolls
}

---============================================================================
-- Event guide
---============================================================================

private.EVENT_GUIDE = {
}