local _, CP = ...

CP.buttons = {}

CP.buttonKeys = {
	B = "PAD2",
	Y = "PAD4"
}

function CP:InitializeBindings()
	for _, button in ipairs({"B", "Y"}) do
		local spellButton = CreateFrame(
			"Button",
			"CombatPadSpell" .. button,
			UIParent,
			"SecureActionButtonTemplate"
		)

		spellButton:RegisterForClicks("AnyUp", "AnyDown")
		spellButton:SetAttribute("type", "spell")

		self.buttons[button] = spellButton
	end

	self.handler = CreateFrame(
		"Frame",
		"CombatPadSecureHandler",
		UIParent,
		"SecureHandlerStateTemplate"
	)

	self.handler:SetAttribute("_onstate-combat", [[
		self:ClearBindings()

		if newstate == "active" then
			if self:GetAttribute("enabled-B") then
				self:SetBindingClick(
					true,
					"PAD2",
					"CombatPadSpellB",
					"LeftButton"
				)
			end

			if self:GetAttribute("enabled-Y") then
				self:SetBindingClick(
					true,
					"PAD4",
					"CombatPadSpellY",
					"LeftButton"
				)
			end
		end
	]])

	self:ApplyBindings()

	RegisterStateDriver(
		self.handler,
		"combat",
		"[combat] active; inactive"
	)

	self:Log("Secure combat bindings initialized")
end

function CP:ApplyBindings()
	if InCombatLockdown() then
		self:Log("Cannot modify bindings during combat.")
		return false
	end

	for _, button in ipairs({"B", "Y"}) do
		local spell = self.db.spells[button]

		self.buttons[button]:SetAttribute("spell", spell)

		self.handler:SetAttribute(
			"enabled-" .. button,
			spell ~= nil
		)
	end

	return true
end
