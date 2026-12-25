-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local LibStub = _G.LibStub
local ADDON_NAME, private = ...

local RSAudioAlerts = private.NewLib("RareScannerAudioAlerts")

-- RareScanner database libraries
local RSConfigDB = private.ImportLib("RareScannerConfigDB")

-- RareScanner internal libraries
local RSConstants = private.ImportLib("RareScannerConstants")

---============================================================================
-- Audio alerts options
---============================================================================

local lastPlayedSoundTimer

local function PlayFile(soundFile)
	local file
	if (RSConfigDB.GetCustomSound(soundFile)) then
		file = string.format(RSConstants.EXTERNAL_SOUND_FOLDER, RSConfigDB.GetCustomSoundsFolder(), RSConfigDB.GetCustomSound(soundFile))
	else
		file = string.gsub(RSConstants.DEFAULT_SOUNDS[soundFile], "-5", "-"..RSConfigDB.GetSoundVolume())
	end
	return PlaySoundFile(file, RSConfigDB.GetSoundChannel())
end

local function PlaySound(soundFile)
	-- Avoids overlaping audio alerts
	if (lastPlayedSoundTimer and debugprofilestop() <= (lastPlayedSoundTimer + 900)) then
		return
	end
	
	PlayFile(soundFile)
	lastPlayedSoundTimer = debugprofilestop()
end

local previewHandle
function RSAudioAlerts.PreviewSound(soundFile)
	if (previewHandle) then
		StopSound(previewHandle)
	end
	local isPlayed
	isPlayed, previewHandle = PlayFile(soundFile)
	return isPlayed == true
end

function RSAudioAlerts.GetSoundNames()
	local names, customNames = {}, {}
	for name, _ in pairs(RSConstants.DEFAULT_SOUNDS) do
		tinsert(names, name)
	end
	for name, _ in pairs(RSConfigDB.GetCustomSounds() or {}) do
		tinsert(customNames, name)
	end
	table.sort(names)
	table.sort(customNames)
	for _, name in ipairs(customNames) do
		tinsert(names, name)
	end
	return names
end

function RSAudioAlerts.PlaySoundAlert(atlasName)
	if (not RSConfigDB.IsPlayingObjectsSound() and (RSConstants.IsContainerAtlas(atlasName) or RSConstants.IsEventAtlas(atlasName))) then
		PlaySound(RSConfigDB.GetSoundPlayedWithObjects())
	elseif (not RSConfigDB.IsPlayingSound() and RSConstants.IsNpcAtlas(atlasName)) then
		PlaySound(RSConfigDB.GetSoundPlayedWithNpcs())
	end
end