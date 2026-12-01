
local _, CP = ...

local frame = CreateFrame("Frame")
local enabled = false
local elapsedTime = 0
local previousState = {}

local buttons = {
	"PADLTRIGGER",
	"PADRTRIGGER",
	"PADLSHOULDER",
	"PADRSHOULDER",
	"PAD1",
	"PAD2",
	"PAD3",
	"PAD4"
}

frame:SetScript("OnUpdate", function(self, elapsed)
	if not enabled then
		return
	end

	elapsedTime = elapsedTime + elapsed

	if elapsedTime < 0.05 then
		return
	end

	elapsedTime = 0

	for _, button in ipairs(buttons) do
		local index = C_GamePad.ButtonBindingToIndex(button)
		local state = C_GamePad.GetDeviceMappedState()

		if index and state and state.buttons then
			local pressed = state.buttons[index + 1]

			if previousState[button] ~= pressed then
				previousState[button] = pressed

				CP:Log(
					button .. ": " ..
					tostring(pressed)
				)
			end
		end
	end
end)

SLASH_COMBATPADDEBUG1 = "/cpdebug"

SlashCmdList["COMBATPADDEBUG"] = function()
	enabled = not enabled
	previousState = {}

	CP:Log("Debug mode: " .. (enabled and "ON" or "OFF"))
end


local probe = CreateFrame(
	"Button",
	"CombatPadSecureProbe",
	UIParent,
	"SecureHandlerClickTemplate,UIPanelButtonTemplate"
)

probe:SetSize(200, 40)
probe:SetPoint("CENTER", 0, 180)
probe:SetText("Test Secure Triggers")
probe:RegisterForClicks("AnyUp")
probe:Hide()

probe:SetAttribute(
	"lt-index",
	C_GamePad.ButtonBindingToIndex("PADLTRIGGER") + 1
)

probe:SetAttribute(
	"rt-index",
	C_GamePad.ButtonBindingToIndex("PADRTRIGGER") + 1
)

function probe:Report(message)
	CP:Log("Secure probe: " .. tostring(message))
end


probe:SetAttribute("_onclick", [[
	if not GetGamePadState then
		self:CallMethod(
			"Report",
			"GetGamePadState unavailable"
		)
		return
	end

	local state = GetGamePadState()
	local buttons = state and state.buttons

	if not buttons then
		self:CallMethod("Report", "No button state")
		return
	end

	local lt = buttons[self:GetAttribute("lt-index")]
	local rt = buttons[self:GetAttribute("rt-index")]

	self:CallMethod(
		"Report",
		"LT=" .. tostring(lt) ..
		" RT=" .. tostring(rt)
	)
]])


SLASH_COMBATPADPROBE1 = "/cpprobe"

SlashCmdList["COMBATPADPROBE"] = function()
	if InCombatLockdown() then
		CP:Log("Cannot toggle probe during combat")
		return
	end

	if probe:IsShown() then
		probe:Hide()
	else
		probe:Show()
	end
end
