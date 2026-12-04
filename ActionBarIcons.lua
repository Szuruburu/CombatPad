local _, CP = ...

local watcher = CreateFrame("Frame")
watcher:Hide()

local icons = {}
local cancelIcon

local function CreateSlotIcon(button)
	-- The native special action artwork draws at BACKGROUND sublevel 1.
	local texture = button:CreateTexture(nil, "BACKGROUND", nil, 2)
	texture:SetAlpha(0)
	texture:SetAllPoints(button.SlotArt)
	texture:AddMaskTexture(button.CircleMask)
	texture:AddMaskTexture(button.SquareMask)
	texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	texture:Show()
	return texture
end

local function IsBaseLayer()
	local main = GamepadMainActionBarFrame
	local page = main and main.PageUnit
	return page and page:GetActiveBar() == page.actionBars.topBar
		and not IsKeyDown("PADLTRIGGER") and not IsKeyDown("PADRTRIGGER")
		and not IsKeyDown("PADLSHOULDER") and not IsKeyDown("PADRSHOULDER")
		and not GamepadMode.IsTargetingModifierDown()
end

local function UpdateCancelIcon(show)
	if not cancelIcon then
		return
	end

	local texture = cancelIcon.texture
	local nativeArt = cancelIcon.button.SpecialActionIcon
	if show and cancelIcon.nativeAlpha == nil then
		cancelIcon.nativeAlpha = nativeArt:GetAlpha()
		nativeArt:SetAlpha(0)
		texture:SetAlpha(1)
	elseif not show and cancelIcon.nativeAlpha ~= nil then
		nativeArt:SetAlpha(cancelIcon.nativeAlpha)
		cancelIcon.nativeAlpha = nil
		texture:SetAlpha(0)
	end
end

local function UpdateIcons()
	local handler = CP.handler
	local inCombat = watcher:IsShown() and handler
		and handler:GetAttribute("state-combat") == "active"
	local show = inCombat and IsBaseLayer()
	for button, icon in pairs(icons) do
		local alpha = show and icon.assigned and handler:GetAttribute("enabled-" .. button) and 1 or 0
		if icon.texture:GetAlpha() ~= alpha then
			icon.texture:SetAlpha(alpha)
		end
	end

	UpdateCancelIcon(inCombat and handler:GetAttribute("enabled-cancel")
		and IsKeyDown("PADLSHOULDER") and IsKeyDown("PADRSHOULDER")
		and not IsKeyDown("PADLTRIGGER") and not IsKeyDown("PADRTRIGGER"))
end

function CP:PrintActionBarIconStatus()
	local state = self.handler and self.handler:GetAttribute("state-combat")
	local statuses = {}
	for _, button in ipairs(self.buttonOrder) do
		local icon = icons[button]
		local status = icon and (icon.texture:GetAlpha() > 0 and "spell" or "native") or "unavailable"
		statuses[#statuses + 1] = button .. "=" .. status
	end
	self:Log("Action bar icons: " .. tostring(state) .. ", base=" .. tostring(not not IsBaseLayer())
		.. ", " .. table.concat(statuses, ", "))
end

function CP:RefreshActionBarIcons()
	if InCombatLockdown() then
		return
	end

	local anyAssigned = false
	for button in pairs(self.buttonKeys) do
		local spell = self.db.spells[button]
		local native = self:GetNativeButton(button, "topBar")
		local icon = icons[button]
		if icon and icon.button ~= native then
			icon.texture:Hide()
			icons[button] = nil
			icon = nil
		end
		if spell and not icon and native and native.SlotArt and native.CircleMask and native.SquareMask then
			icon = {button = native, texture = CreateSlotIcon(native)}
			icons[button] = icon
		end
		if icon then
			icon.assigned = spell ~= nil
			if spell then
				local _, _, texture = self:DescribeSpell(spell)
				icon.texture:SetTexture(texture)
				anyAssigned = true
			end
		end
	end

	local main = GamepadMainActionBarFrame
	local page = main and main.PageUnit
	local shortcuts = page and page.actionBars.shortcutsBar
	local native = shortcuts and shortcuts.faceRightButton
	if cancelIcon and cancelIcon.button ~= native then
		UpdateCancelIcon(false)
		cancelIcon.texture:Hide()
		cancelIcon = nil
	end
	if not cancelIcon and native and native.SlotArt and native.CircleMask
		and native.SquareMask and native.SpecialActionIcon then
		local texture = CreateSlotIcon(native)
		texture:SetAtlas("128-redbutton-exit")
		cancelIcon = {button = native, texture = texture}
	end

	watcher:SetShown(anyAssigned or cancelIcon ~= nil)
	UpdateIcons()
end

watcher:SetScript("OnUpdate", UpdateIcons)
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:SetScript("OnEvent", function(_, event, name)
	if CP.db and (event == "PLAYER_REGEN_ENABLED" or name == "Blizzard_GamepadActionBars") then
		CP:RefreshActionBarIcons()
	end
end)
