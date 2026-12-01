local _, CP = ...

local frame = CreateFrame(
	"Frame",
	"CombatPadConfigFrame",
	UIParent,
	"BackdropTemplate"
)

frame:SetSize(360, 240)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:EnableMouse(true)

frame:SetBackdrop({
	bgFile = "Interface\\Buttons\\WHITE8X8",
	edgeFile = "Interface\\Buttons\\WHITE8X8",
	edgeSize = 1
})

frame:SetBackdropColor(0.06, 0.06, 0.08, 0.97)
frame:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
frame:Hide()

local navigationHandler = CreateFrame(
	"Frame",
	"CombatPadNavigationHandler",
	UIParent,
	"SecureHandlerStateTemplate"
)

navigationHandler:SetAttribute("_onstate-combat", [[
	if newstate == "active" then
		self:ClearBindings()
	end
]])

RegisterStateDriver(
	navigationHandler,
	"combat",
	"[combat] active; inactive"
)

local title = frame:CreateFontString(
	nil,
	"OVERLAY",
	"GameFontNormalLarge"
)

title:SetPoint("TOP", 0, -20)
title:SetText("CombatPad")

local selected = 1
local entries = {}

local function RefreshSelection()
	for index, entry in ipairs(entries) do
		if index == selected then
			entry:SetBackdropColor(0.3, 0.25, 0.1, 1)
			entry:SetBackdropBorderColor(1, 0.8, 0.2, 1)
		else
			entry:SetBackdropColor(0.12, 0.12, 0.15, 1)
			entry:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
		end
	end
end

for index, button in ipairs({"B", "Y"}) do
	local entry = CreateFrame(
		"Button",
		nil,
		frame,
		"BackdropTemplate"
	)

	entry:SetSize(300, 50)
	entry:SetPoint("TOP", 0, -55 - ((index - 1) * 60))

	entry:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Buttons\\WHITE8X8",
		edgeSize = 1
	})

	local label = entry:CreateFontString(
		nil,
		"OVERLAY",
		"GameFontNormal"
	)

	label:SetPoint("CENTER")
	label:SetText("Configure " .. button)

	entry:SetScript("OnClick", function()
		selected = index
		RefreshSelection()
		CP:Log("Selected " .. button)
	end)

	entries[index] = entry
end

local footer = frame:CreateFontString(
	nil,
	"OVERLAY",
	"GameFontNormalSmall"
)

footer:SetPoint("BOTTOM", 0, 20)
footer:SetText("D-Pad: Navigate    A: Select    B: Close")

local function Navigate(direction)
	selected = ((selected - 1 + direction) % #entries) + 1
	RefreshSelection()
end

local function Confirm()
	entries[selected]:Click()
end

local function CreateInputButton(name, callback)
	local button = CreateFrame("Button", name, frame)
	button:RegisterForClicks("AnyUp")
	button:SetScript("OnClick", callback)

	return button
end

CreateInputButton("CombatPadUIUp", function()
	Navigate(-1)
end)

CreateInputButton("CombatPadUIDown", function()
	Navigate(1)
end)

CreateInputButton("CombatPadUIConfirm", Confirm)

CreateInputButton("CombatPadUICancel", function()
	frame:Hide()
end)

frame:SetScript("OnShow", function(self)
	selected = 1
	RefreshSelection()

	SetOverrideBindingClick(
		navigationHandler, true, "PADDUP",
		"CombatPadUIUp"
	)

	SetOverrideBindingClick(
		navigationHandler, true, "PADDDOWN",
		"CombatPadUIDown"
	)

	SetOverrideBindingClick(
		navigationHandler, true, "PAD1",
		"CombatPadUIConfirm"
	)

	SetOverrideBindingClick(
		navigationHandler, true, "PAD2",
		"CombatPadUICancel"
	)
end)

frame:SetScript("OnHide", function(self)
	if not InCombatLockdown() then
		ClearOverrideBindings(navigationHandler)
	end
end)

local events = CreateFrame("Frame")

events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")

events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_REGEN_DISABLED" then
		if frame:IsShown() then
			frame:Hide()
			CP:Log("Configuration closed due to combat")
		end

	elseif event == "PLAYER_REGEN_ENABLED" then
		if not frame:IsShown() then
			ClearOverrideBindings(navigationHandler)
		end
	end
end)

function CP:ToggleConfig()
	self:Log("ToggleConfig called")
	self:Log("Lockdown: " .. tostring(InCombatLockdown()))
	self:Log("Window shown: " .. tostring(frame:IsShown()))
	self:Log(
		"Navigation state: " ..
		tostring(navigationHandler:GetAttribute("state-combat"))
	)

	if InCombatLockdown() then
		self:Log("Configuration unavailable during combat.")
		return
	end

	if frame:IsShown() then
		frame:Hide()
		self:Log("Window hidden")
	else
		frame:Show()
		self:Log("Window shown")
	end
end
