local addonName, CP = ...

CP.version = "0.1.1"

function CP:Log(message)
	print("|cff69ccf0CombatPad|r: " .. tostring(message))
end

local frame = CreateFrame("Frame")

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")

frame:SetScript("OnEvent", function(self, event, ...)
	if event == "ADDON_LOADED" then
		local loadedAddon = ...

		if loadedAddon ~= addonName then
			return
		end

		CombatPadDB = CombatPadDB or {}
		CombatPadDB.spells = CombatPadDB.spells or {}

		CP.db = CombatPadDB

		CP:InitializeBindings()
		CP:InitializeMinimapButton()

		CP:Log("Version " .. CP.version .. " initialized")
		self:UnregisterEvent("ADDON_LOADED")

	elseif event == "PLAYER_REGEN_DISABLED" then
		CP:Log("Entering combat")

	elseif event == "PLAYER_REGEN_ENABLED" then
		CP:Log("Leaving combat")
	end
end)
