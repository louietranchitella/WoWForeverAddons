-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSWantedPopup = private.NewLib("RareScannerWantedPopup")

-- Locales
local AL = LibStub("AceLocale-3.0"):GetLocale("RareScanner")

-- RareScanner database libraries
local RSNpcDB = private.ImportLib("RareScannerNpcDB")
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")
local RSLogger = private.ImportLib("RareScannerLogger")

local STATE_OFFER = 1
local STATE_REQUESTED = 2
local STATE_REJECTED = 3

-- Alerts alive, in the order they arrived: { npcID, mapID, x, y, host, isWanted, receivedAt, state, expiresAt, closed }
-- They are also entries of the navigation list of the main button, where the player chooses between them
local offers = {}
local ticker = nil
local eventFrame = nil
local pendingShow = false

local function GetButton()
	return _G[RSConstants.RS_BUTTON_NAME]
end

local function GetRSWanted()
	return private.ImportLib("RareScannerWanted")
end

local function GetNpcName(npcID)
	return RSNpcDB.GetNpcName(npcID) or tostring(npcID)
end

local function GetMapPinLink(mapID, x, y)
	local icon = C_Texture.GetAtlasInfo("Waypoint-MapPin-ChatIcon") and "|A:Waypoint-MapPin-ChatIcon:13:13:0:0|a" or ""
	return string.format("|cffffff00|Hworldmap:%d:%d:%d|h[%s%s]|h|r", mapID, math.floor(x * 10000 + 0.5), math.floor(y * 10000 + 0.5), icon, AL["WANTED_POPUP_MAP_PIN"])
end

local function GetRejectionText(reason)
	if (reason == RSConstants.WANTED_REJECTION_GROUP_FULL) then
		return AL["WANTED_POPUP_REJECTION_GROUP_FULL"]
	elseif (reason == RSConstants.WANTED_REJECTION_NOT_LEADER) then
		return AL["WANTED_POPUP_REJECTION_NOT_LEADER"]
	elseif (reason == RSConstants.WANTED_REJECTION_NO_MOVES) then
		return AL["WANTED_POPUP_REJECTION_NO_MOVES"]
	elseif (reason == RSConstants.WANTED_REJECTION_HOST_MOVED) then
		return AL["WANTED_POPUP_REJECTION_HOST_MOVED"]
	end

	return AL["WANTED_POPUP_REJECTION_UNKNOWN"]
end

function RSWantedPopup.GetText(offer)
	if (offer.state == STATE_REQUESTED) then
		return string.format(AL["WANTED_POPUP_WAITING"], math.max(0, math.ceil(offer.expiresAt - GetTime())))
	elseif (offer.state == STATE_REJECTED) then
		return AL["WANTED_POPUP_NOT_INVITED"]
	end

	return AL["WANTED_POPUP_CLICK"]
end

local function IsDisplayed(offer)
	local button = GetButton()
	return button ~= nil and button.wantedOffer == offer
end

local function RefreshText(offer)
	if (IsDisplayed(offer)) then
		GetButton():SetWantedText(RSWantedPopup.GetText(offer))
	end
end

-- Shows the entry selected in the navigation list (wanted or normal), or closes the button if there is none
local function ShowSelected()
	-- Not during combat (protected button)
	if (InCombatLockdown()) then
		pendingShow = true
		return
	end

	local button = GetButton()
	button:SetWantedMode(false)
	if (not button.NextButton:Navigate()) then
		button:HideButton()
	end
end

local function StopTicker()
	if (ticker) then
		ticker:Cancel()
		ticker = nil
	end
end

local function Remove(offer, isAlreadyHidden)
	-- Closed or expired without asking
	if (not offer.closed and offer.state == STATE_OFFER) then
		GetRSWanted().DeclineOffer(offer)
	end

	offer.closed = true
	for index, value in ipairs(offers) do
		if (value == offer) then
			table.remove(offers, index)
			break
		end
	end

	if (#offers == 0) then
		StopTicker()
	end

	local button = GetButton()
	button.NextButton:RemoveWanted(offer)
	if (isAlreadyHidden) then
		return
	end

	if (IsDisplayed(offer)) then
		ShowSelected()
	else
		button:UpdateNavigationArrows()
	end
end

local function UpdateOffers()
	local now = GetTime()
	for index = #offers, 1, -1 do
		local offer = offers[index]
		if (math.ceil(offer.expiresAt - now) <= 0) then
			if (offer.state == STATE_REQUESTED) then
				RSLogger:PrintMessage(AL["WANTED_POPUP_NO_REPLY"])
			end
			Remove(offer)
		elseif (offer.state == STATE_REQUESTED) then
			RefreshText(offer)
		end
	end
end

local function GetMessages(offer)
	local title = offer.isWanted and AL["WANTED_POPUP_TITLE"] or AL["WANTED_POPUP_TITLE_UNWANTED"]
	local name = GetNpcName(offer.npcID)
	-- Loaded after this file
	local link = private.ImportLib("RareScannerHyperlinks").GetNpcHyperLinkAt(offer.npcID, offer.mapID, offer.x, offer.y, name)
	local chatMessage = string.format("%s %s: %s", title, link,
		string.format(AL["WANTED_POPUP_DESC"], GetMapPinLink(offer.mapID, offer.x, offer.y)))
	if (not offer.isWanted) then
		chatMessage = chatMessage.." "..AL["WANTED_POPUP_UNWANTED_HINT"]
	end

	-- The button can't be shown in combat
	if (InCombatLockdown()) then
		chatMessage = chatMessage.." "..string.format(AL["WANTED_POPUP_COMBAT_HINT"], RSConstants.WANTED_POPUP_TTL_SECONDS)
	end

	return string.format("%s %s", title, name), chatMessage
end

local function Notify(offer)
	if (RSConfigDB.IsFlashingWindowsTaskbar()) then
		FlashClientIcon()
	end

	local message, chatMessage = GetMessages(offer)
	GetButton():DisplayMessages(offer.npcID, GetNpcName(offer.npcID), message, chatMessage)
	private.ImportLib("RareScannerAudioAlerts").PlaySoundAlert(RSConstants.NPC_VIGNETTE)
end

function RSWantedPopup.OnButtonClick()
	local button = GetButton()
	local offer = button.wantedOffer
	if (not offer or offer.closed or offer.state ~= STATE_OFFER) then
		return
	end

	local isSent, reason = GetRSWanted().RequestInvite(offer)
	if (isSent) then
		offer.state = STATE_REQUESTED
		offer.expiresAt = GetTime() + RSConstants.WANTED_POPUP_REQUEST_TTL_SECONDS
		RefreshText(offer)
		RSLogger:PrintMessage(AL["WANTED_POPUP_REQUEST_SENT"])

		-- The same rare from another host is not needed anymore
		for index = #offers, 1, -1 do
			if (offers[index] ~= offer and offers[index].npcID == offer.npcID) then
				Remove(offers[index])
			end
		end
	elseif (reason == "dead") then
		RSLogger:PrintMessage(AL["WANTED_POPUP_DEAD"])
		RefreshText(offer)
	elseif (reason == "moves") then
		button:SetWantedText(AL["WANTED_POPUP_NO_MOVES_SHORT"])
		RSLogger:PrintMessage(string.format(AL["WANTED_POPUP_NO_MOVES"], SecondsToTime(GetRSWanted().GetMovesWait())))
	else
		-- The alert keeps its time: the player can click again
		RSLogger:PrintMessage(AL["WANTED_POPUP_SEND_ERROR"])
		RefreshText(offer)
	end
end

local function ShowPending()
	local button = GetButton()
	if (#offers > 0 and not button:IsShown()) then
		button.NextButton:SelectWanted(offers[1])
		ShowSelected()
	end
end

-- The button was hidden: if the alert was displayed the player dismissed it, the rest of the alerts keep waiting
function RSWantedPopup.OnButtonHidden(offer)
	if (offer and not offer.closed) then
		Remove(offer, true)
	end

	if (#offers > 0) then
		C_Timer.After(0.5, ShowPending)
	end
end

local function IsKnownInviter(inviter)
	return type(inviter) == "string" and not issecretvalue(inviter)
end

local function IsFromHost(inviter, offer)
	if (not IsKnownInviter(inviter)) then
		return true
	end

	return (inviter:gsub(" ", "-")) == (offer.host:gsub(" ", "-"))
end

local function CreateEventFrame()
	if (eventFrame) then
		return
	end

	eventFrame = CreateFrame("Frame")
	eventFrame:SetScript("OnEvent", function(_, event, ...)
		if (event == "PARTY_INVITE_REQUEST") then
			local inviter = ...

			for index = #offers, 1, -1 do
				if (offers[index].state == STATE_REQUESTED and IsFromHost(inviter, offers[index])) then
					-- Never accept an invitation of somebody that can't be recognized
					if (IsKnownInviter(inviter)) then
						GetRSWanted().OnHostInvite(offers[index])
					end
					Remove(offers[index])
				end
			end
		elseif (event == "ADDON_ACTION_BLOCKED") then
			GetRSWanted().OnActionBlocked((...))
		elseif (event == "PLAYER_REGEN_ENABLED") then
			if (pendingShow) then
				pendingShow = false
				ShowSelected()
			end
		elseif (event == "GROUP_ROSTER_UPDATE") then
			-- In a group the alerts can't be accepted
			if (IsInGroup()) then
				for index = #offers, 1, -1 do
					Remove(offers[index])
				end
			end
		end
	end)
	eventFrame:RegisterEvent("PARTY_INVITE_REQUEST")
	eventFrame:RegisterEvent("ADDON_ACTION_BLOCKED")
	eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
	eventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
end

-- Returns false if there are too many alerts
function RSWantedPopup.Show(offer)
	if (not offer or #offers >= RSConstants.WANTED_POPUP_MAX_QUEUE) then
		return false
	end

	CreateEventFrame()
	offer.receivedAt = GetTime()
	offer.state = STATE_OFFER
	offer.expiresAt = offer.receivedAt + RSConstants.WANTED_POPUP_TTL_SECONDS
	table.insert(offers, offer)

	local button = GetButton()
	button.NextButton:AddWanted(offer)
	Notify(offer)

	if (not ticker) then
		ticker = C_Timer.NewTicker(1, UpdateOffers)
	end

	-- Same rules as a normal alert: with the navigation locked it doesn't take the button, the arrows show it
	if (not button:IsShown() or not RSConfigDB.IsDisplayingNavigationArrows() or not RSConfigDB.IsNavigationLockEnabled()) then
		button.NextButton:SelectWanted(offer)
		ShowSelected()
	else
		button:UpdateNavigationArrows()
	end

	return true
end

function RSWantedPopup.ShowRejected(npcID, host, reason)
	for _, offer in ipairs(offers) do
		if (offer.npcID == npcID and offer.state == STATE_REQUESTED and (offer.host == host or offer.host:gsub(" ", "-") == host:gsub(" ", "-"))) then
			-- The cause goes to the chat (little room in the button)
			offer.state = STATE_REJECTED
			offer.expiresAt = GetTime() + RSConstants.WANTED_POPUP_REJECTED_SECONDS
			RefreshText(offer)
			RSLogger:PrintMessage(GetRejectionText(reason))
			return
		end
	end
end

function RSWantedPopup.Reset()
	for index = #offers, 1, -1 do
		Remove(offers[index])
	end
end
