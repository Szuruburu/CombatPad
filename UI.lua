local _, CP = ...

-- All visual widgets are ordinary, non-secure frames. Only the owner of
-- the temporary navigation bindings needs secure combat cleanup.
local ROW_COUNT = 7
local SPELL_COLUMNS = 2
local ROW_WIDTH = 406
local COLUMN_GAP = 8
local SLOT_NAMES = {"X", "Y", "B"}
local SLOT_COLORS = {
	B = {0.72, 0.20, 0.23},
	Y = {0.72, 0.57, 0.17},
	X = {0.36, 0.62, 0.95}
}
local frame = CreateFrame("Frame", "CombatPadConfigFrame", UIParent, "ButtonFrameTemplate")
frame:Hide()
frame:SetSize(450, 510)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:EnableMouse(true)
ButtonFrameTemplate_HidePortrait(frame)
frame.TitleContainer.TitleText:SetText("CombatPad")
local logo = frame.TitleContainer:CreateTexture(nil, "OVERLAY")
logo:SetSize(18, 18)
logo:SetPoint("LEFT", frame.TitleContainer, "LEFT", 10, 0)
logo:SetTexture("Interface\\AddOns\\CombatPad\\Media\\CombatPad_64")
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

local slotIndex = 1
local spellList, rankList
local slotRows = {}
local Refresh, OpenPicker, Confirm, Back, Clear, Navigate

local function MakeRow(height, y, width, x)
	local row = CreateFrame("Button", nil, frame.Inset)
	row:SetSize(width or ROW_WIDTH, height)
	row:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", 13 + (x or 0), y)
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

for i, button in ipairs(SLOT_NAMES) do
	local index = i
	local row = MakeRow(76, -48 - (i - 1) * 90)
	local glyph = Text(row, "GameFontNormalLarge", "LEFT", row, "LEFT", 15, 0)
	glyph:SetText(button)
	glyph:SetTextColor(unpack(SLOT_COLORS[button]))
	row.icon = SpellIcon(row, 46, 52)
	row.label = Text(row, "GameFontHighlightLarge", "TOPLEFT", row, "TOPLEFT", 104, -14)
	row.label:SetWidth(280)
	row.label:SetWordWrap(false)
	row.sub = Text(row, "GameFontHighlightSmall", "BOTTOMLEFT", row, "BOTTOMLEFT", 104, 14)
	row.sub:SetTextColor(0.68, 0.72, 0.78)
	row:SetScript("OnClick", function(_, mouseButton)
		if InCombatLockdown() or spellList then return end
		slotIndex = index
		if mouseButton == "RightButton" then Clear() else OpenPicker() end
	end)
	slotRows[i] = row
end

local function GridRow(index, columns)
	return math.floor((index - 1) / columns)
end

local function MakePickerRows(columns)
	local rows = {}
	local width = (ROW_WIDTH - (columns - 1) * COLUMN_GAP) / columns
	for i = 1, ROW_COUNT * columns do
		local index = i
		local column = (i - 1) % columns
		local row = MakeRow(46, -42 - GridRow(i, columns) * 50, width, column * (width + COLUMN_GAP))
		row.icon = SpellIcon(row, 32, 13)
		row.label = Text(row, "GameFontHighlight", "TOPLEFT", row, "TOPLEFT", 51, -7)
		row.label:SetWidth(width - 61)
		row.label:SetWordWrap(false)
		row.sub = Text(row, "GameFontHighlightSmall", "BOTTOMLEFT", row, "BOTTOMLEFT", 51, 7)
		row.sub:SetWordWrap(false)
		row.sub:SetTextColor(0.64, 0.69, 0.76)
		row.mark = Text(row, "GameFontNormalSmall", "BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 7)
		row.mark:SetTextColor(0.50, 0.83, 0.54)
		row:SetScript("OnClick", function(_, mouseButton)
			if InCombatLockdown() or mouseButton ~= "LeftButton" then return end
			local list = rankList or spellList
			if list and list.entries[list.offset + index] then
				list.index = list.offset + index
				Confirm()
			end
		end)
		rows[i] = row
	end
	return rows
end

local spellRows = MakePickerRows(SPELL_COLUMNS)
local rankRows = MakePickerRows(1)

local function KeepSelectionVisible(list, columns)
	local selectedRow = GridRow(list.index, columns)
	local firstRow = list.offset / columns
	if selectedRow < firstRow then firstRow = selectedRow end
	if selectedRow >= firstRow + ROW_COUNT then firstRow = selectedRow - ROW_COUNT + 1 end
	list.offset = firstRow * columns
end

local function FindRank(ranks, assigned)
	for index, spell in ipairs(ranks) do
		if spell.id == assigned then return index end
	end
end

Refresh = function()
	if not frame:IsShown() then return end
	for _, row in ipairs(slotRows) do row:Hide() end
	for _, row in ipairs(spellRows) do row:Hide() end
	for _, row in ipairs(rankRows) do row:Hide() end
	empty:Hide()

	local list = rankList or spellList
	if not list then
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
		local count = #list.entries
		local selected = list.entries[list.index]
		local chooseRank = not rankList and selected and #selected.ranks > 1
		local action = chooseRank and "Choose rank" or "Assign"
		heading:SetText((rankList and "SELECT RANK FOR " or "SELECT SPELL FOR ") .. SLOT_NAMES[slotIndex])
		detail:SetText(count > 0 and (list.index .. " / " .. count) or "0 spells")
		footer:SetText("D-Pad: Navigate    |cff75ce87A|r: " .. action .. "    |cffff8383B|r: Back")
		hint:SetText(rankList and rankList.name or "")
		if count == 0 then
			empty:SetText(list.error or "No active learned spells found.")
			empty:Show()
			return
		end
		KeepSelectionVisible(list, rankList and 1 or SPELL_COLUMNS)
		local assigned = CP.db.spells[SLOT_NAMES[slotIndex]]
		for i, row in ipairs(rankList and rankRows or spellRows) do
			local entry = list.entries[list.offset + i]
			if entry then
				local spell, label, subtitle, isAssigned, hasRanks
				if rankList then
					spell = entry
					label = spell.rank ~= "" and spell.rank or "Unranked"
					subtitle = spell.category
					isAssigned = assigned == spell.id
				else
					spell = entry.ranks[1]
					label = spell.name
					hasRanks = #entry.ranks > 1
					subtitle = hasRanks and (#entry.ranks .. " ranks") or spell.rank
					if spell.category ~= "" then
						subtitle = subtitle ~= "" and (subtitle .. "  /  " .. spell.category) or spell.category
					end
					isAssigned = assigned == spell.name or FindRank(entry.ranks, assigned) ~= nil
				end
				row.label:SetText(label)
				row.sub:SetText(subtitle)
				row.icon:SetTexture(spell.icon)
				local mark = isAssigned and "Set" or ""
				if hasRanks then mark = isAssigned and "Set  >" or ">" end
				row.mark:SetText(mark)
				local markWidth = mark == "" and 0 or row.mark:GetStringWidth() + 5
				row.sub:SetWidth(row:GetWidth() - 61 - markWidth)
				row.selection:SetShown(list.offset + i == list.index)
				row:Show()
			end
		end
	end
end

OpenPicker = function()
	if InCombatLockdown() then return end
	local spells, spellError = CP:GetLearnedSpells()
	local groups, byName = {}, {}
	spellList = {entries = groups, index = 1, offset = 0, error = spellError}
	local assigned = CP.db.spells[SLOT_NAMES[slotIndex]]
	-- The spellbook already orders each spell's ranks highest first.
	for _, spell in ipairs(spells) do
		local group = byName[spell.name]
		if not group then
			group = {ranks = {}, index = #groups + 1}
			groups[group.index] = group
			byName[spell.name] = group
		end
		local ranks = group.ranks
		ranks[#ranks + 1] = spell
		if assigned == spell.id or assigned == spell.name then
			spellList.index = group.index
		end
	end
	Refresh()
end

Confirm = function()
	if InCombatLockdown() or not frame:IsShown() then return end
	local list = rankList or spellList
	if not list then
		OpenPicker()
		return
	end
	local entry = list.entries[list.index]
	if not entry then return end

	if not rankList and #entry.ranks > 1 then
		local assigned = CP.db.spells[SLOT_NAMES[slotIndex]]
		rankList = {
			entries = entry.ranks,
			index = FindRank(entry.ranks, assigned) or 1,
			offset = 0,
			name = entry.ranks[1].name
		}
		Refresh()
		return
	end
	local spell = rankList and entry or entry.ranks[1]
	if CP:SetSpell(SLOT_NAMES[slotIndex], spell.id) then
		spellList, rankList = nil, nil
		Refresh()
	end
end

Back = function()
	if rankList then
		rankList = nil
	elseif spellList then
		spellList = nil
	else
		frame:Hide()
		return
	end
	Refresh()
end

Clear = function()
	if not spellList and not InCombatLockdown() and frame:IsShown() then
		CP:ClearSpell(SLOT_NAMES[slotIndex])
	end
end

Navigate = function(direction, wrap)
	local list = rankList or spellList
	if not list then
		slotIndex = ((slotIndex - 1 + direction) % #SLOT_NAMES) + 1
	elseif #list.entries > 0 then
		local count = #list.entries
		if wrap then
			local columns = rankList and 1 or SPELL_COLUMNS
			local column = (list.index - 1) % columns + 1
			local lastRow = GridRow(count - column + 1, columns)
			local nextRow = (GridRow(list.index, columns) + direction) % (lastRow + 1)
			list.index = nextRow * columns + column
		else
			list.index = math.max(1, math.min(count, list.index + direction))
		end
	end
	Refresh()
end

local function NavigateAcross()
	if not spellList or rankList then return end
	local index = spellList.index
	-- In two columns, left and right both select the other entry in the row.
	local neighbor = index + (index % SPELL_COLUMNS == 1 and 1 or -1)
	if not spellList.entries[neighbor] then return end
	spellList.index = neighbor
	Refresh()
end

local function Input(name, callback)
	local button = CreateFrame("Button", name, frame)
	button:RegisterForClicks("AnyUp")
	button:SetScript("OnClick", function()
		if frame:IsShown() and not InCombatLockdown() then callback() end
	end)
end

Input("CombatPadUIUp", function() Navigate(-1, true) end)
Input("CombatPadUIDown", function() Navigate(1, true) end)
Input("CombatPadUILeft", NavigateAcross)
Input("CombatPadUIRight", NavigateAcross)
Input("CombatPadUIConfirm", Confirm)
Input("CombatPadUICancel", Back)
Input("CombatPadUIClear", Clear)

frame:EnableMouseWheel(true)
frame:SetScript("OnMouseWheel", function(_, delta)
	if not InCombatLockdown() then Navigate(delta > 0 and -1 or 1) end
end)

frame:SetScript("OnShow", function()
	if InCombatLockdown() then frame:Hide(); return end
	slotIndex, spellList, rankList = 1, nil, nil
	Refresh()
	SetOverrideBindingClick(navigationHandler, true, "PADDUP", "CombatPadUIUp")
	SetOverrideBindingClick(navigationHandler, true, "PADDDOWN", "CombatPadUIDown")
	SetOverrideBindingClick(navigationHandler, true, "PADDLEFT", "CombatPadUILeft")
	SetOverrideBindingClick(navigationHandler, true, "PADDRIGHT", "CombatPadUIRight")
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
