-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local LibStub = _G.LibStub
local ADDON_NAME, private = ...

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner");

-- RareScanner database libraries
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSGeneralDB = private.ImportLib("RareScannerGeneralDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner general libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")
local RSUtils = private.ImportLib("RareScannerUtils")

-- RareScanner services
local RSLootTooltip = private.ImportLib("RareScannerLootTooltip")
local RSButtonSkin = private.ImportLib("RareScannerButtonSkin")


RSLootMixin = { };

function RSLootMixin:OnLoad()
	self:SetScript("OnEvent", function(self, event, key, down)
		if (event ~= "MODIFIER_STATE_CHANGED") then
			return
		end

		self:UpdateClickThrough()
	
		if (down == 1) then
			local toolTip = self:GetParent().LootBarToolTip
			if (IsShiftKeyDown() and not IsAltKeyDown() and not IsControlKeyDown() and toolTip:IsShown()) then
				GameTooltip_ShowCompareItem(toolTip)
			end
		elseif (down == 0) then
			local toolTip = self:GetParent().LootBarToolTip
			GameTooltip_HideShoppingTooltips(toolTip)
		end
	end)
end

function RSLootMixin:UpdateClickThrough()
	RSButtonSkin.UpdateClickThrough(self, self:GetParent():GetParent())
end

function RSLootMixin:OnEnter()
	if (self:GetParent() and self:GetParent():GetParent()) then
		local itemLink, _, _, _, itemClassID, itemSubClassID = RSGeneralDB.GetItemInfo(self.itemID)

		local toolTip = self:GetParent().LootBarToolTip
		RSButtonSkin.SetTooltipOwner(toolTip, self:GetParent():GetParent())
		toolTip:SetHyperlink(self.itemLink)
		toolTip:SetParent(self)
	
		-- Adds extra information
		RSLootTooltip.AddRareScannerInformation(toolTip, itemLink, self.itemID, itemClassID, itemSubClassID, self.dropChance)

		toolTip:Show()
		self:RegisterEvent("MODIFIER_STATE_CHANGED")
		self:UpdateClickThrough()

		self.Icon.Anim:Play();
	end
end

function RSLootMixin:OnLeave()
	self:GetParent().LootBarToolTip:Hide()
	self.Icon.Anim:Stop();
	self:UnregisterEvent("MODIFIER_STATE_CHANGED")
end

function RSLootMixin:OnMouseDown(button)
	RSLootTooltip.HandleInputEvents(button, self.itemLink, self.itemClassID, self.itemSubClassID, self.itemID)
end

function RSLootMixin:AddItem(itemID, numActive, dropChance, isUpgrade)
	local itemLink, itemRarity, _, iconFileDataID, itemClassID, itemSubClassID = RSGeneralDB.GetItemInfo(itemID)

	-- Set item icon
	self.Icon:SetTexture(iconFileDataID)
	self.itemID = itemID
	self.itemLink = itemLink
	self.itemClassID = itemClassID
	self.itemSubClassID = itemSubClassID
	self.dropChance = dropChance
	self.quality = itemRarity
	self.Upgrade:SetShown(isUpgrade)
	self:Show()

	RSButtonSkin.LayoutLootItem(self, numActive)
	self:UpdateClickThrough()
end
