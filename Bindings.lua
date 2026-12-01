local _, CP = ...

CP.buttons = {}

CP.buttonOrder = {"B", "Y", "X"}
CP.buttonKeys = {
	B = "PAD2",
	Y = "PAD4",
	X = "PAD3"
}

local nativeIndices = {
	B = 3,
	Y = 2,
	X = 1
}

local nativeLayers = {
	LT = "leftBar",
	RT = "rightBar",
	LTRT = "bottomBar"
}

local ROUTER = [[
	if not down then
		local release = self:GetAttribute("cp-release")
		self:SetAttribute("cp-release", nil)

		if not release then
			return false
		end

		self:SetAttribute("useOnKeyDown", false)
		self:SetAttribute("type", "macro")
		self:SetAttribute("macrotext", release)
		return
	end

	self:SetAttribute("cp-release", nil)
	self:SetAttribute("useOnKeyDown", true)

	local state = GetGamePadState()
	local buttons = state and state.buttons

	if not buttons then
		return false
	end

	local lt = buttons[self:GetAttribute("cp-lt")]
	local rt = buttons[self:GetAttribute("cp-rt")]
	local lb = buttons[self:GetAttribute("cp-lb")]
	local rb = buttons[self:GetAttribute("cp-rb")]

	-- Shoulder targeting layers require separate handling.
	if lb or rb then
		return false
	end

	local layer = (lt and "LT" or "") ..
		(rt and "RT" or "")

	if layer == "" then
		self:SetAttribute("type", "spell")
		self:SetAttribute("macrotext", nil)
		return
	end

	local press = self:GetAttribute("cp-press-" .. layer)
	local release = self:GetAttribute("cp-up-" .. layer)

	if not press then
		return false
	end

	self:SetAttribute("type", "macro")
	self:SetAttribute("macrotext", press)
	self:SetAttribute("cp-release", release)
]]

function CP:InitializeBindings()
	local routerHeader = CreateFrame(
		"Frame",
		"CombatPadRouterHeader",
		UIParent,
		"SecureHandlerBaseTemplate"
	)

	for _, button in ipairs(self.buttonOrder) do
		local spellButton = CreateFrame(
			"Button",
			"CombatPadSpell" .. button,
			UIParent,
			"SecureActionButtonTemplate"
		)

		spellButton:RegisterForClicks("AnyUp", "AnyDown")
		spellButton:SetAttribute("type", "spell")
		spellButton:SetAttribute("useOnKeyDown", true)

		spellButton:SetAttribute(
			"cp-lt",
			C_GamePad.ButtonBindingToIndex("PADLTRIGGER") + 1
		)

		spellButton:SetAttribute(
			"cp-rt",
			C_GamePad.ButtonBindingToIndex("PADRTRIGGER") + 1
		)

		spellButton:SetAttribute(
			"cp-lb",
			C_GamePad.ButtonBindingToIndex("PADLSHOULDER") + 1
		)

		spellButton:SetAttribute(
			"cp-rb",
			C_GamePad.ButtonBindingToIndex("PADRSHOULDER") + 1
		)

		SecureHandlerWrapScript(
			spellButton,
			"OnClick",
			routerHeader,
			ROUTER
		)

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

			if self:GetAttribute("enabled-X") then
				self:SetBindingClick(
					true,
					"PAD3",
					"CombatPadSpellX",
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

	--self:Log("Secure combat router initialized")
end

function CP:GetNativeButton(button, barName)
	local main = GamepadMainActionBarFrame
	local page = main and main.PageUnit
	local bars = page and page.actionBars
	local bar = bars and bars[barName]
	local group = bar and bar.Right
	return group and group["ActionButton" .. nativeIndices[button]]
end

function CP:ResolveNativeButtons(button)
	local spellButton = self.buttons[button]
	local ready = true

	for layer, barName in pairs(nativeLayers) do
		local native = self:GetNativeButton(button, barName)
		local name = native and native:GetName()

		if name then
			spellButton:SetAttribute(
				"cp-press-" .. layer,
				"/click " .. name .. " LeftButton true"
			)

			spellButton:SetAttribute(
				"cp-up-" .. layer,
				"/click " .. name .. " LeftButton false"
			)
		else
			spellButton:SetAttribute("cp-press-" .. layer, nil)
			spellButton:SetAttribute("cp-up-" .. layer, nil)

			ready = false
		end
	end

	return ready
end

function CP:ApplyBindings()
	if InCombatLockdown() then
		self:Log("Cannot modify bindings during combat.")
		return false
	end

	for _, button in ipairs(self.buttonOrder) do
		local spell = self.db.spells[button]
		local ready = self:ResolveNativeButtons(button)

		self.buttons[button]:SetAttribute("spell", spell)

		self.handler:SetAttribute(
			"enabled-" .. button,
			spell ~= nil and ready
		)

		if spell and not ready then
			self:Log(
				button .. ": native action bars unavailable"
			)
		end
	end

	self:RefreshActionBarIcons()
	return true
end

-- Resolve native buttons again once the game world is loaded.
local events = CreateFrame("Frame")

events:RegisterEvent("PLAYER_ENTERING_WORLD")

events:SetScript("OnEvent", function()
	if CP.handler and not InCombatLockdown() then
		CP:ApplyBindings()
	end
end)
