local _, CP = ...

local QUESTION_MARK = 134400

-- Read-only adapter between the spellbook and the configuration UI.
function CP:DescribeSpell(spell)
	if spell == nil then
		return "Unassigned", "Native binding retained", QUESTION_MARK
	end

	if C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(spell)
		if info then
			local rank = ""
			if type(spell) == "number" and C_Spell.GetSpellSubtext then
				rank = C_Spell.GetSpellSubtext(spell) or ""
			end
			if type(spell) == "number" and rank == "" then
				for _, entry in ipairs(self:GetLearnedSpells()) do
					if entry.id == spell then rank = entry.rank; break end
				end
			end
			return info.name, rank, info.iconID or QUESTION_MARK
		end
	end

	if GetSpellInfo then
		local name, rank, icon = GetSpellInfo(spell)
		if name then
			return name, rank or "", icon or QUESTION_MARK
		end
	end

	return tostring(spell), "Spell information unavailable", QUESTION_MARK
end

function CP:GetLearnedSpells()
	local spells, seen = {}, {}

	local function Add(id, name, rank, icon, category)
		if type(id) ~= "number" or id <= 0 or not name or name == "" or seen[id] then
			return
		end
		seen[id] = true
		spells[#spells + 1] = {
			id = id,
			name = name,
			rank = rank or "",
			icon = icon or QUESTION_MARK,
			category = category or ""
		}
	end

	if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
		and C_SpellBook.GetSpellBookSkillLineInfo
		and C_SpellBook.GetSpellBookItemInfo
		and Enum and Enum.SpellBookSpellBank and Enum.SpellBookItemType then
		local bank = Enum.SpellBookSpellBank.Player
		for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
			if line then
				for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
					local info = C_SpellBook.GetSpellBookItemInfo(slot, bank)
					if info and info.itemType == Enum.SpellBookItemType.Spell
						and not info.isPassive and not info.isOffSpec then
						local id = info.spellID or info.actionID
						local name, rank = info.name, info.subName
						if C_SpellBook.GetSpellBookItemName and (not name or name == "" or not rank or rank == "") then
							local bookName, bookRank = C_SpellBook.GetSpellBookItemName(slot, bank)
							name = bookName or name
							rank = bookRank or rank
						end
						Add(id, name, rank, info.iconID, line.name)
					end
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo and GetSpellBookItemName then
		local bank = BOOKTYPE_SPELL or "spell"
		for i = 1, GetNumSpellTabs() do
			local category, _, offset, count = GetSpellTabInfo(i)
			for slot = offset + 1, offset + count do
				local kind, id = GetSpellBookItemInfo(slot, bank)
				if kind == "SPELL" and (not IsPassiveSpell or not IsPassiveSpell(slot, bank)) then
					local name, rank, spellID = GetSpellBookItemName(slot, bank)
					local icon = GetSpellBookItemTexture and GetSpellBookItemTexture(slot, bank)
					Add(spellID or id, name, rank, icon, category)
				end
			end
		end
	else
		return spells, "No supported spellbook API found."
	end

	table.sort(spells, function(a, b)
		if a.name ~= b.name then return a.name < b.name end
		local ar = tonumber(a.rank:match("%d+")) or 0
		local br = tonumber(b.rank:match("%d+")) or 0
		if ar ~= br then return ar > br end
		return a.id > b.id
	end)

	return spells
end
