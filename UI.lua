local _, CP = ...

-- All visual widgets are ordinary, non-secure frames. Only the owner of
-- the temporary navigation bindings needs secure combat cleanup.
local ROW_COUNT = 7
local SLOT_NAMES = {"B", "Y"}
local SLOT_COLORS = {{0.72, 0.20, 0.23}, {0.72, 0.57, 0.17}}
local frame = CreateFrame("Frame", "CombatPadConfigFrame", UIParent, "ButtonFrameTemplate")
frame:Hide()
frame:SetSize(450, 510)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:EnableMouse(true)
ButtonFrameTemplate_HidePortrait(frame)
frame.TitleContainer.TitleText:SetText("CombatPad")
frame.CloseButton:SetScript("OnClick", function() frame:Hide() end)
frame.Inset:ClearAllPoints()
frame.Inset:SetPoint("TOPLEFT", 9, -32)
frame.Inset:SetPoint("BOTTOMRIGHT", -9, 68)

-- Preserve the previously tested secure cleanup mechanism.
local navigationHandler = CreateFrame("Frame", "CombatPadNavigationHandler", UIParent, "SecureHandlerStateTemplate")
navigationHandler:SetAttribute("_onstate-combat", [[
	if newstate == "active" then self:ClearBindings() end
]])
RegisterStateDriver(navigationHandler, "combat", "[combat] active; inactive")

local function Text(parent, font, point, relative, relativePoint, x, y)
	local label = parent:CreateFontString(nil, "OVERLAY", font)
	label:SetPoint(point, relative, relativePoint, x, y)
	label:SetJustifyH("LEFT")
	return label
end

local version = Text(frame.TitleContainer, "GameFontHighlightSmall", "RIGHT", frame.TitleContainer, "RIGHT", -32, 0)
version:SetText("v" .. CP.version)
local heading = Text(frame.Inset, "GameFontNormal", "TOPLEFT", frame.Inset, "TOPLEFT", 13, -13)
local detail = Text(frame.Inset, "GameFontHighlightSmall", "TOPRIGHT", frame.Inset, "TOPRIGHT", -13, -15)
local footer = Text(frame, "GameFontHighlightSmall", "BOTTOMLEFT", frame, "BOTTOMLEFT", 22, 23)
local hint = Text(frame, "GameFontHighlightSmall", "BOTTOMLEFT", frame, "BOTTOMLEFT", 22, 49)
hint:SetTextColor(0.64, 0.69, 0.76)
local empty = Text(frame.Inset, "GameFontHighlight", "CENTER", frame.Inset, "CENTER", 0, 0)
empty:Hide()

local mode = "slots"
local slotIndex = 1
local spellIndex = 1
local offset = 0
local spells = {}
local spellError
local slotRows, spellRows = {}, {}
local Refresh, OpenPicker, Confirm, Back, Clear, Navigate

local function MakeRow(height, y)
	local row = CreateFrame("Button", nil, frame.Inset)
	row:SetSize(406, height)
	row:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", 13, y)
	-- Keep the Blizzard list highlight visible for controller focus.
	row.selection = row:CreateTexture(nil, "BACKGROUND")
	row.selection:SetAllPoints()
	row.selection:SetTexture("Interface\\Buttons\\UI-Listbox-Highlight2")
	row.selection:SetBlendMode("ADD")
	row.selection:SetVertexColor(0.8, 0.6, 0.24, 0.55)
	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:Hide()
	return row
end

local function SpellIcon(row, size, x)
	-- Scale the spellbook's 40-unit slot and its 36-unit icon together.
	local slot = CreateFrame("Frame", nil, row)
	slot:SetSize(size, size)
	slot:SetPoint("LEFT", row, "LEFT", x, 0)
	local scale = size / 40
	local icon = slot:CreateTexture(nil, "ARTWORK")
	icon:SetSize(36 * scale, 36 * scale)
	icon:SetPoint("CENTER")

	local mask = slot:CreateMaskTexture()
	mask:SetTexture(nil, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAtlas("spellbook-item-spellicon-mask")
	mask:SetAllPoints(icon)
	icon:AddMaskTexture(mask)

	local border = slot:CreateTexture(nil, "OVERLAY")
	border:SetAtlas("spellbook-item-iconframe")
	border:SetPoint("TOPLEFT", slot, "TOPLEFT", -11 * scale, scale)
	border:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", scale, -7 * scale)
	return icon
end

for i = 1, #SLOT_NAMES do
	local index = i
	local row = MakeRow(76, -48 - (i - 1) * 90)
	local glyph = Text(row, "GameFontNormalLarge", "LEFT", row, "LEFT", 15, 0)
	glyph:SetText(SLOT_NAMES[i])
	glyph:SetTextColor(unpack(SLOT_COLORS[i]))
	row.icon = SpellIcon(row, 46, 52)
	row.label = Text(row, "GameFontHighlightLarge", "TOPLEFT", row, "TOPLEFT", 104, -14)
	row.label:SetWidth(280)
	row.label:SetWordWrap(false)
	row.sub = Text(row, "GameFontHighlightSmall", "BOTTOMLEFT", row, "BOTTOMLEFT", 104, 14)
	row.sub:SetTextColor(0.68, 0.72, 0.78)
	row:SetScript("OnClick", function(_, mouseButton)
		if InCombatLockdown() or mode ~= "slots" then return end
		slotIndex = index
		if mouseButton == "RightButton" then Clear() else OpenPicker() end
	end)
	slotRows[i] = row
end

for i = 1, ROW_COUNT do
	local index = i
	local row = MakeRow(46, -42 - (i - 1) * 50)
	row.icon = SpellIcon(row, 32, 13)
	row.label = Text(row, "GameFontHighlight", "TOPLEFT", row, "TOPLEFT", 51, -7)
	row.label:SetWidth(280)
	row.label:SetWordWrap(false)
	row.sub = Text(row, "GameFontHighlightSmall", "BOTTOMLEFT", row, "BOTTOMLEFT", 51, 7)
	row.sub:SetTextColor(0.64, 0.69, 0.76)
	row.mark = Text(row, "GameFontNormalSmall", "RIGHT", row, "RIGHT", -10, 0)
	row.mark:SetTextColor(0.50, 0.83, 0.54)
	row:SetScript("OnClick", function(_, mouseButton)
		if InCombatLockdown() or mode ~= "picker" or mouseButton ~= "LeftButton" then return end
		if spells[offset + index] then
			spellIndex = offset + index
			Confirm()
		end
	end)
	spellRows[i] = row
end

local function KeepSelectionVisible()
	if spellIndex <= offset then offset = spellIndex - 1 end
	if spellIndex > offset + ROW_COUNT then offset = spellIndex - ROW_COUNT end
	offset = math.max(0, math.min(offset, #spells - ROW_COUNT))
end

Refresh = function()
	if not frame:IsShown() then return end
	for _, row in ipairs(slotRows) do row:Hide() end
	for _, row in ipairs(spellRows) do row:Hide() end
	empty:Hide()

	if mode == "slots" then
		heading:SetText("COMBAT ASSIGNMENTS")
		detail:SetText("OUT OF COMBAT")
		footer:SetText("D-Pad: Navigate    |cff75ce87A|r: Select    |cff83b9ffX|r: Clear    |cffff8383B|r: Close")
		hint:SetText("Native trigger layers remain unchanged.")
		for i, row in ipairs(slotRows) do
			local name, rank, icon = CP:DescribeSpell(CP.db.spells[SLOT_NAMES[i]])
			row.label:SetText(name)
			row.sub:SetText(rank ~= "" and rank or "Combat spell")
			row.icon:SetTexture(icon)
			row.selection:SetShown(i == slotIndex)
			row:Show()
		end
	else
		heading:SetText("SELECT SPELL FOR " .. SLOT_NAMES[slotIndex])
		detail:SetText(#spells > 0 and (spellIndex .. " / " .. #spells) or "0 spells")
		footer:SetText("D-Pad: Navigate    |cff75ce87A|r: Assign    |cffff8383B|r: Back")
		hint:SetText("Choose a learned spell and rank.")
		if #spells == 0 then
			empty:SetText(spellError or "No active learned spells found.")
			empty:Show()
			return
		end
		KeepSelectionVisible()
		for i, row in ipairs(spellRows) do
			local entry = spells[offset + i]
			if entry then
				row.label:SetText(entry.name)
				row.sub:SetText(entry.rank ~= "" and (entry.rank .. (entry.category ~= "" and ("  /  " .. entry.category) or "")) or entry.category)
				row.icon:SetTexture(entry.icon)
				row.mark:SetText(CP.db.spells[SLOT_NAMES[slotIndex]] == entry.id and "Set" or "")
				row.selection:SetShown(offset + i == spellIndex)
				row:Show()
			end
		end
	end
end

OpenPicker = function()
	if InCombatLockdown() then return end
	spells, spellError = CP:GetLearnedSpells()
	mode, spellIndex, offset = "picker", 1, 0
	local assigned = CP.db.spells[SLOT_NAMES[slotIndex]]
	for i, entry in ipairs(spells) do
		if assigned == entry.id or assigned == entry.name then
			spellIndex = i
			break
		end
	end
	Refresh()
end

Confirm = function()
	if InCombatLockdown() or not frame:IsShown() then return end
	if mode == "slots" then
		OpenPicker()
	elseif spells[spellIndex] and CP:SetSpell(SLOT_NAMES[slotIndex], spells[spellIndex].id) then
		mode = "slots"
		Refresh()
	end
end

Back = function()
	if mode == "picker" then
		mode = "slots"
		Refresh()
	else
		frame:Hide()
	end
end

Clear = function()
	if mode == "slots" and not InCombatLockdown() and frame:IsShown() then
		CP:ClearSpell(SLOT_NAMES[slotIndex])
	end
end

Navigate = function(direction)
	if mode == "slots" then
		slotIndex = ((slotIndex - 1 + direction) % #SLOT_NAMES) + 1
	elseif #spells > 0 then
		spellIndex = math.max(1, math.min(#spells, spellIndex + direction))
	end
	Refresh()
end

local function Input(name, callback)
	local button = CreateFrame("Button", name, frame)
	button:RegisterForClicks("AnyUp")
	button:SetScript("OnClick", function()
		if frame:IsShown() and not InCombatLockdown() then callback() end
	end)
end

Input("CombatPadUIUp", function() Navigate(-1) end)
Input("CombatPadUIDown", function() Navigate(1) end)
Input("CombatPadUIConfirm", Confirm)
Input("CombatPadUICancel", Back)
Input("CombatPadUIClear", Clear)

frame:EnableMouseWheel(true)
frame:SetScript("OnMouseWheel", function(_, delta)
	if not InCombatLockdown() then Navigate(delta > 0 and -1 or 1) end
end)

frame:SetScript("OnShow", function()
	if InCombatLockdown() then frame:Hide(); return end
	mode, slotIndex, spellIndex, offset = "slots", 1, 1, 0
	Refresh()
	SetOverrideBindingClick(navigationHandler, true, "PADDUP", "CombatPadUIUp")
	SetOverrideBindingClick(navigationHandler, true, "PADDDOWN", "CombatPadUIDown")
	SetOverrideBindingClick(navigationHandler, true, "PAD1", "CombatPadUIConfirm")
	SetOverrideBindingClick(navigationHandler, true, "PAD2", "CombatPadUICancel")
	SetOverrideBindingClick(navigationHandler, true, "PAD3", "CombatPadUIClear")
end)

frame:SetScript("OnHide", function()
	if not InCombatLockdown() then ClearOverrideBindings(navigationHandler) end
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
	elseif event == "PLAYER_REGEN_ENABLED" and not frame:IsShown() then
		ClearOverrideBindings(navigationHandler)
	end
end)

function CP:RefreshConfig()
	Refresh()
end

function CP:ToggleConfig()
	if InCombatLockdown() then
		self:Log("Configuration unavailable during combat.")
		return
	end
	if frame:IsShown() then frame:Hide() else frame:Show() end
end
