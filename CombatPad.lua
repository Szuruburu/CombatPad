local addonName, addon = ...

local function Log(message)
	print("|cff69ccf0CombatPad|r: " .. tostring(message))
end


local function InitializeCombatBindings()
	-- Create our own secure spell button
	local spellButton = CreateFrame(
		"Button",
		"CombatPadSpellY",
		UIParent,
		"SecureActionButtonTemplate"
	)

	spellButton:RegisterForClicks("AnyUp", "AnyDown")
	spellButton:SetAttribute("type", "spell")
	spellButton:SetAttribute("spell", "Shadow Word: Pain")

	-- Create the secure combat state handler
	local handler = CreateFrame(
		"Frame",
		"CombatPadSecureHandler",
		UIParent,
		"SecureHandlerStateTemplate"
	)

	handler:SetAttribute("_onstate-combat", [[
		self:ClearBindings()

		if newstate == "active" then
			self:SetBindingClick(
				true,
				"PAD2",
				"CombatPadSpellY",
				"LeftButton"
			)
		end
	]])

	RegisterStateDriver(
		handler,
		"combat",
		"[combat] active; inactive"
	)

	Log("Secure combat bindings initialized")
	Log("Y combat spell: Shadow Word: Pain")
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
		InitializeCombatBindings()

		Log("Initialized successfully!")
		self:UnregisterEvent("ADDON_LOADED")

	elseif event == "PLAYER_REGEN_DISABLED" then
		Log("Entering combat")

	elseif event == "PLAYER_REGEN_ENABLED" then
		Log("Leaving combat")
	end
end)

SLASH_COMBATPAD1 = "/combatpad"
SLASH_COMBATPAD2 = "/cpad"

SlashCmdList["COMBATPAD"] = function(message)
	Log("Version 0.0.2")

	if InCombatLockdown() then
		Log("Combat state: ACTIVE")
	else
		Log("Combat state: INACTIVE")
	end

	for _, button in ipairs({"PAD1", "PAD2", "PAD3", "PAD4"}) do
		local binding = GetBindingAction(button, true)

		Log(button .. ": " .. (
			binding ~= "" and binding or "Unbound"
		))
	end
end
