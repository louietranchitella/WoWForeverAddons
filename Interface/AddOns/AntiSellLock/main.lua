local L = {
    enUS = {
        blocked = "THIS ITEM IS LOCKED AND WAS AUTOMATICALLY BOUGHT BACK!",
        locked = "was |cffff0000LOCKED|r against selling.",
        unlocked = "was |cff00ff00UNLOCKED|r.",
    },
    deDE = {
        blocked = "ITEM GESPERRT! AUTOMATISCHER RÜCKKAUF AKTIVIERT!",
        locked = "wurde gegen Verkauf |cffff0000GESPERRT|r.",
        unlocked = "wurde |cff00ff00ENTSPERRT|r.",
    }
}

local lang = GetLocale()
local TEXT = L[lang] or L["enUS"]

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("MERCHANT_UPDATE")

f:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "AntiSellLock" then
        if not AntiSellLockDB then
            AntiSellLockDB = {}
        end
    elseif event == "MERCHANT_UPDATE" then
        if MerchantFrame and MerchantFrame:IsShown() then
            local numBuyback = GetNumBuybackItems()
            if numBuyback and numBuyback > 0 then
                -- Alle vorhandenen Rückkauf-Slots scannen
                for slot = 1, numBuyback do
                    local itemLink = GetBuybackItemLink(slot)
                    if itemLink then
                        local itemID = tonumber(itemLink:match("item:(%d+)"))
                        if itemID and AntiSellLockDB and AntiSellLockDB[itemID] then
                            BuybackItem(slot)
                            UIErrorsFrame:AddMessage(TEXT.blocked, 1, 0, 0)
                        end
                    end
                end
            end
        end
    end
end)

-- Alt + Linksklick zum Sperren/Entsperren
hooksecurefunc("HandleModifiedItemClick", function(link)
    if IsAltKeyDown() and link then
        local itemID = tonumber(link:match("item:(%d+)"))
        if itemID and AntiSellLockDB then
            if AntiSellLockDB[itemID] then
                AntiSellLockDB[itemID] = nil
                print("|cffffcc00[AntiSell]|r " .. link .. " " .. TEXT.unlocked)
            else
                AntiSellLockDB[itemID] = true
                print("|cffffcc00[AntiSell]|r " .. link .. " " .. TEXT.locked)
            end
        end
    end
end)