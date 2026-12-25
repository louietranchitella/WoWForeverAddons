-----------------------------------------------------------------------
-- AddOn namespace.
-----------------------------------------------------------------------
local ADDON_NAME, private = ...

local RSDataBaseFixes = private.NewLib("RareScannerDataBaseFixes")

-- RareScanner internal libraries
local RSLogger = private.ImportLib("RareScannerLogger")

---============================================================================
-- Sound volume migration (from 4 levels of 3 dB to 5 levels of 8 dB)
---============================================================================
local function FixSoundVolume()
	local oldVolume = private.db.sound.soundVolume
	if (oldVolume) then
		-- The old levels 1-3 (-9 to -3 dB) are closer to the new 4 (-8 dB)
		private.db.sound.soundVolumeLevel = oldVolume >= 4 and 5 or 4
		private.db.sound.soundVolume = nil
		RSLogger:PrintDebugMessage("RSDataBaseFixes: Volumen de sonido migrado.")
	end
end

---============================================================================
-- Main Database Fix Routine Chain Builder
---============================================================================
function RSDataBaseFixes.FixDataBase(routines, previousDbVersion)
	FixSoundVolume()
end
