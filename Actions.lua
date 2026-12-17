-- What an Alt-click on an item does: ns.ActionFor(bag, slot) and ns.TradeAction().
-- An action is { spell = id } or { item = id }, with a color for the glow and epic = true when
-- the game asks before it.
local _, ns = ...
local L, Data = ns.L, ns.Data

local DISENCHANT, PICK_LOCK, COMPREHEND, FEED_PET = 13262, 1804, 1296017, 6991
local LOCKPICKING, COMPREHENSION = 633, 3012 -- skill lines
local UNCOMMON, EPIC = 2, 4

-- Pink, not the purple of an epic's own border.
local COLOR_DISENCHANT = { 1, 0.36, 0.87 }
local COLOR_LOCK = { 0.55, 0.85, 1 }
local COLOR_SCROLL = { 1, 0.8, 0.5 }
local COLOR_FEED = { 0.5, 1, 0.5 }

local Known = C_SpellBook.IsSpellKnown

local function Skill(id)
	local info = C_SkillInfo.GetSkillLineInfoByID(id)
	return info and info.rank or 0
end

local function TooltipHas(bag, slot, text)
	local tip = C_TooltipInfo.GetBagItem(bag, slot)
	for _, line in ipairs(tip and tip.lines or {}) do
		if line.leftText == text then
			return true
		end
	end
	return false
end

local function Disenchant(bag, slot, info, equipLoc)
	local id, quality = info.itemID, info.quality
	if not Known(DISENCHANT) or not quality or quality < UNCOMMON or quality > EPIC
		or equipLoc == "INVTYPE_BODY" or equipLoc == "INVTYPE_TABARD"
		or Data.noDisenchant[id] or C_Item.IsCosmeticItem(id)
		or TooltipHas(bag, slot, ITEM_DISENCHANT_NOT_DISENCHANTABLE) then
		return nil
	end
	-- A click too many must not cost the gear somebody wears.
	if C_Container.GetContainerItemEquipmentSetInfo(bag, slot) then
		return nil, L["In an equipment set: not disenchanted."]
	end
	if EUI_Bags and EUI_Bags.IsItemProtected and EUI_Bags.IsItemProtected(id) then
		return nil, L["Protected in EllesmereUI: not disenchanted."]
	end
	return { spell = DISENCHANT, color = COLOR_DISENCHANT, epic = quality == EPIC }
end

-- Pick Lock opens it, if the rogue is good enough.
local function PickLock(need)
	if Known(PICK_LOCK) then
		local skill = Skill(LOCKPICKING)
		if skill == 0 then
			skill = UnitLevel("player") * 5
		end
		if skill >= need then
			return { spell = PICK_LOCK, color = COLOR_LOCK }
		end
	end
end

-- The weakest key in the bags that opens it.
local function Key(need)
	local best
	for id, key in pairs(Data.keys) do
		local opens, profession, rank, level = key[1], key[2], key[3], key[4]
		if opens >= need and (not best or opens < Data.keys[best][1])
			and (profession == 0 or Skill(profession) >= rank)
			and UnitLevel("player") >= level and C_Item.GetItemCount(id) > 0 then
			best = id
		end
	end
	return best and { item = best, color = COLOR_LOCK }
end

-- The action for the item, or nil and, when something holds it back, the reason to show.
function ns.ActionFor(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	local id = info and info.itemID
	if not id or info.isLocked then
		return nil
	end
	local _, _, _, equipLoc, _, class = C_Item.GetItemInfoInstant(id)
	if class == Enum.ItemClass.Weapon or class == Enum.ItemClass.Armor then
		return Disenchant(bag, slot, info, equipLoc)
	elseif Data.locked[id] then
		-- LOCKED goes from the tooltip once it has been opened.
		return TooltipHas(bag, slot, LOCKED) and (PickLock(Data.locked[id]) or Key(Data.locked[id])) or nil
	elseif Data.scrolls[id] then
		return Known(COMPREHEND) and Skill(COMPREHENSION) >= Data.scrolls[id]
			and { spell = COMPREHEND, color = COLOR_SCROLL } or nil
	elseif Known(FEED_PET) and UnitExists("pet") and C_PetInfo.CanPetEatItem(id) then
		return { spell = FEED_PET, color = COLOR_FEED }
	end
end

-- The lockbox the other side put into "will not be traded".
function ns.TradeAction()
	local link = GetTradeTargetItemLink(7)
	local id = link and C_Item.GetItemInfoInstant(link)
	return id and Data.locked[id] and PickLock(Data.locked[id]) or nil
end
