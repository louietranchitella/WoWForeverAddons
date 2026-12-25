-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSLootDB = private.NewLib("RareScannerLootDB")
local RSUtils = private.ImportLib("RareScannerUtils")

---============================================================================
-- Item qualities and classes
---============================================================================

private.ITEM_QUALITY = {
	[Enum.ItemQuality.Poor] = ITEM_QUALITY0_DESC,
	[Enum.ItemQuality.Common] = ITEM_QUALITY1_DESC,
	[Enum.ItemQuality.Uncommon] = ITEM_QUALITY2_DESC,
	[Enum.ItemQuality.Rare] = ITEM_QUALITY3_DESC,
	[Enum.ItemQuality.Epic] = ITEM_QUALITY4_DESC,
	[Enum.ItemQuality.Legendary] = ITEM_QUALITY5_DESC,
	[Enum.ItemQuality.Artifact] = ITEM_QUALITY6_DESC,
	[Enum.ItemQuality.Heirloom] = ITEM_QUALITY7_DESC,
}

private.ITEM_CLASSES = {
	[0] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 13, 14, 15 }, --Consumable
	[1] = { 0, 1, 2, 3, 4, 6, 7, 9, 10, 11, 12 }, --Container
	[2] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20 }, --Weapon
	-- [3] = { 0 }, --Jewelry (obsolete)
	[4] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }, --Armor
	[5] = { 0 }, --Reagent
	[6] = { 2, 3 }, --Projectile
	[7] = { 1, 5, 6, 7, 8, 9, 10, 11, 12 }, --Trade Goods
	-- [8] = { 0 }, --Generic (obsolete)
	[9] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }, --Recipe
	-- [10] = { 0 }, --Money (obsolete)
	[11] = { 2, 3 }, --Quiver
	[12] = { 0 }, --Quest
	[13] = { 0, 1 }, --Key
	-- [14] = { 0 }, --Permanent (obsolete)
	[15] = { 0, 1, 2, 3, 4, 5 }, --Miscellaneous
	-- [18] = { }, --WoW Token (no subcategories)
}

---============================================================================
-- Collections
---============================================================================

function RSLootDB.SetItemAsToy(itemID)
	if (itemID) then
		if (not private.dbglobal.toys) then
			private.dbglobal.toys = {}
		end
		
		if (not RSUtils.Contains(private.dbglobal.toys, itemID)) then
			table.insert(private.dbglobal.toys, itemID)
		end
	end
end

function RSLootDB.IsToy(itemID)
	if (itemID and private.dbglobal.toys and RSUtils.Contains(private.dbglobal.toys, itemID)) then
		return true;
	end
	
	return false
end