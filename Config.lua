local _, CP = ...

local function Trim(value)
	return value:match("^%s*(.-)%s*$")
end

local function ValidButton(button)
	return button == "B" or button == "Y"
end

-- Names remain supported for old assignments and slash commands.
-- Exact IDs from the picker preserve individual ranks.
function CP:SetSpell(button, spell)
	if InCombatLockdown() then
		self:Log("Cannot assign spells during combat.")
		return false
	end

	if not ValidButton(button) then
		self:Log("Invalid button. Use B or Y.")
		return false
	end

	if spell == nil or spell == "" then
		self:Log("Please specify a spell.")
		return false
	end

	local id = tonumber(spell)
	local value = id or spell
	local found
	if C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(value)
		found = info and info.name
	elseif GetSpellInfo then
		found = GetSpellInfo(value)
	end

	if not found then
		self:Log("Spell not found: " .. tostring(spell))
		return false
	end

	if id then
		-- Numeric IDs must correspond to an active learned spell.
		local known = false
		for _, entry in ipairs(self:GetLearnedSpells()) do
			if entry.id == id then
				known = true
				break
			end
		end
		if not known then
			self:Log("Spell ID is not in the active spellbook: " .. tostring(id))
			return false
		end
	end

	self.db.spells[button] = id or found
	self:ApplyBindings()

	local name, rank = self:DescribeSpell(self.db.spells[button])
	self:Log(button .. " assigned to " .. name .. (rank ~= "" and (" (" .. rank .. ")") or ""))
	if self.RefreshConfig then self:RefreshConfig() end
	return true
end

function CP:ClearSpell(button)
	if InCombatLockdown() then
		self:Log("Cannot clear spells during combat.")
		return false
	end

	if not ValidButton(button) then
		self:Log("Invalid button. Use B or Y.")
		return false
	end

	self.db.spells[button] = nil
	self:ApplyBindings()
	self:Log(button .. " assignment cleared.")
	if self.RefreshConfig then self:RefreshConfig() end
	return true
end

function CP:ListSpells()
	self:Log("Current spell assignments:")
	for _, button in ipairs({"B", "Y"}) do
		local spell = self.db.spells[button]
		if spell then
			local name, rank = self:DescribeSpell(spell)
			local suffix = rank ~= "" and (" (" .. rank .. ")") or ""
			if type(spell) == "number" then suffix = suffix .. " [" .. spell .. "]" end
			self:Log(button .. ": " .. name .. suffix)
		else
			self:Log(button .. ": Native binding")
		end
	end
end

function CP:PrintStatus()
	self:Log("Version " .. self.version)

	self:Log(
		"Combat state: " ..
		(InCombatLockdown() and "ACTIVE" or "INACTIVE")
	)

	for _, button in ipairs({
		"PAD1",
		"PAD2",
		"PAD3",
		"PAD4",
		"PADDUP",
		"PADDDOWN",
		"PADDLEFT",
		"PADDRIGHT"
	}) do
		local binding = GetBindingAction(button, true)

		self:Log(button .. ": " .. (
			binding ~= "" and binding or "Unbound"
		))
	end
end

function CP:PrintHelp()
	self:Log("Available commands:")

	print("/cpad set B <spell name or ID>")
	print("/cpad set Y <spell name or ID>")
	print("/cpad clear B")
	print("/cpad clear Y")
	print("/cpad list")
	print("/cpad status")
	print("/cpad help")
end

SLASH_COMBATPAD1 = "/combatpad"
SLASH_COMBATPAD2 = "/cpad"

SlashCmdList["COMBATPAD"] = function(message)
	message = Trim(message or "")

	local command, arguments = message:match("^(%S+)%s*(.*)$")

	command = (command or "config"):lower()
	arguments = arguments or ""

	if command == "config" then
		CP:ToggleConfig()

	elseif command == "set" then
		local button, spell = arguments:match("^(%S+)%s+(.+)$")

		if not button or not spell then
			CP:Log("Usage: /cpad set B <spell>")
			return
		end

		CP:SetSpell(button:upper(), Trim(spell))

	elseif command == "clear" then
		CP:ClearSpell(Trim(arguments):upper())

	elseif command == "list" then
		CP:ListSpells()

	elseif command == "status" then
		CP:PrintStatus()

	else
		CP:PrintHelp()
	end
end
