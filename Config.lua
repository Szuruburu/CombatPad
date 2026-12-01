local _, CP = ...

local function Trim(value)
	return value:match("^%s*(.-)%s*$")
end

local function ValidButton(button)
	return button == "B" or button == "Y"
end

local function ResolveSpell(spell)
	if C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(spell)

		if info then
			return info.name
		end
	elseif GetSpellInfo then
		return GetSpellInfo(spell)
	end

	return nil
end

function CP:SetSpell(button, spell)
	if InCombatLockdown() then
		self:Log("Cannot assign spells during combat.")
		return
	end

	if not ValidButton(button) then
		self:Log("Invalid button. Use B or Y.")
		return
	end

	if spell == "" then
		self:Log("Please specify a spell.")
		return
	end

	local spellName = ResolveSpell(spell)

	if not spellName then
		self:Log("Spell not found: " .. spell)
		return
	end

	self.db.spells[button] = spellName
	self:ApplyBindings()

	self:Log(button .. " assigned to " .. spellName)
end

function CP:ClearSpell(button)
	if InCombatLockdown() then
		self:Log("Cannot clear spells during combat.")
		return
	end

	if not ValidButton(button) then
		self:Log("Invalid button. Use B or Y.")
		return
	end

	self.db.spells[button] = nil
	self:ApplyBindings()

	self:Log(button .. " assignment cleared.")
end

function CP:ListSpells()
	self:Log("Current spell assignments:")

	for _, button in ipairs({"B", "Y"}) do
		local spell = self.db.spells[button]

		self:Log(button .. ": " .. (spell or "Native binding"))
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

	print("/cpad set B <spell>")
	print("/cpad set Y <spell>")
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
