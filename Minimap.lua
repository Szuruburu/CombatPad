local _, CP = ...

local DEFAULT_ANGLE = 250

local function PositionButton(button, angle)
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER",
		cos(angle) * (Minimap:GetWidth() / 2 + 5),
		sin(angle) * (Minimap:GetHeight() / 2 + 5))
end

function CP:InitializeMinimapButton()
	self.db.minimap = self.db.minimap or {}
	local settings = self.db.minimap

	local button = CreateFrame("Button", "CombatPadMinimapButton", Minimap)
	button:SetSize(28, 28)
	button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
	button:RegisterForClicks("LeftButtonUp")
	button:RegisterForDrag("LeftButton")

	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetAtlas("ui-hud-minimap-button")

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(16, 16)
	icon:SetPoint("CENTER")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local function FollowCursor(self)
		local centerX, centerY = Minimap:GetCenter()
		if not centerX then return end

		local cursorX, cursorY = GetCursorPosition()
		local scale = Minimap:GetEffectiveScale()
		local x, y = cursorX / scale - centerX, cursorY / scale - centerY
		settings.angle = atan2(y, x)
		PositionButton(self, settings.angle)
	end

	local function StopDragging(self)
		self:SetScript("OnUpdate", nil)
	end

	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:SetScript("OnUpdate", FollowCursor)
	end)
	button:SetScript("OnDragStop", function(self)
		FollowCursor(self)
		StopDragging(self)
	end)
	button:SetScript("OnHide", StopDragging)
	button:SetScript("OnClick", function()
		CP:ToggleConfig()
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("CombatPad")
		GameTooltip:AddLine("Left-click to toggle settings. Drag to move.", 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	local function RestorePosition()
		PositionButton(button, settings.angle or DEFAULT_ANGLE)
	end

	Minimap:HookScript("OnSizeChanged", RestorePosition)
	RestorePosition()
end
