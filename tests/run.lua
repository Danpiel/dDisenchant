-- Tests for dDisenchant under plain Lua 5.1 with the game mocked: lua5.1 tests/run.lua
-- The mock runs the clicks the way Blizzard's SecureTemplates and slash commands do.
local ROOT = arg and arg[1] or "."
local passed, failed = 0, 0

local function Check(name, ok)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
		print("FAIL " .. name)
	end
end

local ENCHANTER = { [13262] = true }
local env, ns, W, button

-- A frame: what the addon relies on is real, every other method does nothing.
local function Frame(name, parent)
	local f = { scripts = {}, attributes = {}, shown = true, name = name, parent = parent, id = 0 }
	local methods = {
		SetScript = function(self, what, fn) self.scripts[what] = fn end,
		Run = function(self, what, ...) if self.scripts[what] then self.scripts[what](self, ...) end end,
		Show = function(self) if not self.shown then self.shown = true; self:Run("OnShow") end end,
		Hide = function(self) if self.shown then self.shown = false; self:Run("OnHide") end end,
		SetShown = function(self, on) if on then self:Show() else self:Hide() end end,
		IsShown = function(self) return self.shown end,
		IsVisible = function(self) return self.shown end,
		IsMouseOver = function(self) return W.mouse == self end,
		SetAttribute = function(self, key, value) self.attributes[key] = value end,
		GetID = function(self) return self.id end,
		GetParent = function(self) return self.parent end,
		GetName = function(self) return self.name end,
		GetScaledRect = function() return 100, 100, 40, 40 end,
		GetEffectiveScale = function() return 1 end,
		GetSize = function() return 40, 40 end,
		GetRight = function() return 140 end,
		RegisterEvent = function(self, event) W.events[event] = W.events[event] or {}; W.events[event][self] = true end,
		UnregisterEvent = function(self, event) if W.events[event] then W.events[event][self] = nil end end,
	}
	return setmetatable(f, { __index = function(_, key)
		if methods[key] then return methods[key] end
		if key:match("^Create") then return function() return Frame(nil, f) end end
		if key:match("^[A-Z]") and key:match("^Set") or key == "Play" or key == "Stop" or key == "ClearAllPoints"
			or key == "RegisterForClicks" then
			return function() end
		end
	end })
end

local function Fire(event, ...)
	local frames = {}
	for frame in pairs(W.events[event] or {}) do frames[#frames + 1] = frame end
	for _, frame in ipairs(frames) do frame:Run("OnEvent", event, ...) end
end

local function Advance(seconds)
	W.now = W.now + seconds
	local timers = W.timers
	W.timers = {}
	for _, timer in ipairs(timers) do
		if timer.at <= W.now then timer.fn() else W.timers[#W.timers + 1] = timer end
	end
end

local function Item(bag, slot, item)
	W.guid = W.guid + 1
	item.guid = "Item-" .. W.guid
	item.link = "[" .. item.id .. "]"
	W.bags[bag][slot] = item
	return item
end

-- The game casts at an item: refuses, asks or starts.
local function CastAt(bag, slot)
	local item = W.bags[bag][slot]
	if bag > 5 and not W.bankWorks then
		Fire("UI_ERROR_MESSAGE", 1, W.error or "Invalid target") -- the glove cursor stays
		return
	end
	if item.asks and not W.agreed then
		W.pending = { bag, slot }
		local function Ask()
			local popup = W.popups[1]:IsShown() and W.popups[2] or W.popups[1]
			popup.which = item.asks
			popup:Show()
			env.StaticPopup_Show(item.asks)
		end
		if W.late then W.timers[#W.timers + 1] = { at = W.now, fn = Ask } else Ask() end
		return
	end
	W.targeting, W.agreed = nil, nil
	W.casting = { item = item, bag = bag, slot = slot }
end

local function SecureClick(frame)
	local a = frame.attributes
	if a.type == "macro" then
		for line in a.macrotext:gmatch("[^\n]+") do
			local name = line:match("^/click (%S+)")
			if name then
				local target = env[name]
				if target.Click then target:Click() else SecureClick(target) end
			elseif line == "/stopspelltarget" then
				W.targeting = nil
			else
				error("unknown macro line " .. line)
			end
		end
		return
	end
	if a.type and not W.casting and not W.cannotCast then
		W.targeting = a.spell or a.item
	end
	if W.targeting and a["target-slot"] and a["target-bag"] then
		W.cast = W.targeting
		CastAt(a["target-bag"], a["target-slot"])
	end
end

local function Boot(options)
	W = { events = {}, timers = {}, popups = {}, bags = {}, guid = 0, now = 100, known = options.known or ENCHANTER,
		skills = options.skills or {}, alt = true, x = 5, y = 5, chat = {}, tooltip = {}, hooks = {} }
	for bag = 0, 7 do W.bags[bag] = {} end
	env = setmetatable({}, { __index = _G })
	env._G = env
	env.print = function(text) W.chat[#W.chat + 1] = text end
	env.CreateFrame = function(_, name, parent)
		local f = Frame(name, parent)
		if name then env[name] = f end
		return f
	end
	env.UIParent = Frame("UIParent")
	env.TradeRecipientItem7ItemButton = Frame("TradeRecipientItem7ItemButton")
	for i = 1, 4 do
		local popup = Frame("StaticPopup" .. i)
		popup.shown = false
		W.popups[i] = popup
		env["StaticPopup" .. i] = popup
		env["StaticPopup" .. i .. "Button1"] = { Click = function()
			if not popup:IsShown() then return end
			popup:Hide()
			W.answered = popup.which
			if W.pending then
				W.agreed = true
				CastAt(W.pending[1], W.pending[2])
				W.pending = nil
			end
		end }
	end
	env.StaticPopup_Show = function() end
	env.StaticPopup_Visible = function(which)
		for _, popup in ipairs(W.popups) do
			if popup:IsShown() and popup.which == which then return popup.name end
		end
	end
	env.hooksecurefunc = function(object, method, fn)
		if type(object) == "string" then object, method, fn = env, object, method end
		local old = object[method]
		rawset(object, method, function(...) local r = old(...); fn(...); return r end)
	end
	local tip = Frame("GameTooltip")
	rawset(tip, "SetOwner", function(self, owner) self.owner = owner; W.tooltip = {} end)
	rawset(tip, "GetOwner", function(self) return self.owner end)
	rawset(tip, "IsOwned", function(self, owner) return self.owner == owner end)
	rawset(tip, "AddLine", function(_, text) W.tooltip[#W.tooltip + 1] = text end)
	rawset(tip, "SetBagItem", function() end)
	rawset(tip, "SetTradeTargetItem", function() end)
	env.GameTooltip = tip
	env.GetLocale = function() return options.locale or "enUS" end
	env.GetTime = function() return W.now end
	env.GetScreenWidth = function() return 1000 end
	env.GetCursorPosition = function() return W.x, W.y end
	env.IsAltKeyDown = function() return W.alt end
	env.IsControlKeyDown = function() return W.ctrl == true end
	env.IsShiftKeyDown = function() return W.shift == true end
	env.InCombatLockdown = function() return W.combat == true end
	env.CursorHasItem = function() return W.cursor ~= nil end
	env.ClearCursor = function() W.cursor = nil end
	env.SpellIsTargeting = function() return W.targeting ~= nil end
	env.UnitCastingInfo = function() return W.casting and "Disenchant" or nil end
	env.UnitLevel = function() return options.level or 60 end
	env.UnitExists = function() return true end
	env.GetTradeTargetItemLink = function() return W.trade end
	env.ClickTargetTradeButton = function(index) W.tradeClicked = index; W.cast = W.targeting; W.targeting = nil end
	env.NUM_BAG_SLOTS = 4
	env.ITEM_DISENCHANT_NOT_DISENCHANTABLE, env.LOCKED = "Cannot be disenchanted", "Locked"
	env.SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL = "Skill too low"
	env.ALT_KEY_TEXT, env.CTRL_KEY_TEXT, env.SHIFT_KEY_TEXT = "ALT", "CTRL", "SHIFT"
	env.Enum = { ItemClass = { Weapon = 2, Armor = 4 }, BagIndex = { ReagentBag = 5 } }
	env.SlashCmdList = {}
	local function Get(bag, slot) return W.bags[bag] and W.bags[bag][slot] end
	env.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
	env.C_Timer = { After = function(wait, fn) W.timers[#W.timers + 1] = { at = W.now + wait, fn = fn } end }
	env.C_SpellBook = { IsSpellKnown = function(id) return W.known[id] == true end }
	env.C_Spell = { GetSpellName = function(id) return "spell" .. id end, GetSpellTexture = function() return 1 end }
	env.C_SkillInfo = { GetSkillLineInfoByID = function(id) return W.skills[id] and { rank = W.skills[id] } end }
	env.C_PetInfo = { CanPetEatItem = function(id) return id == 117 end }
	env.C_TooltipInfo = { GetBagItem = function(bag, slot)
		return { lines = { { leftText = "name" }, { leftText = Get(bag, slot).line } } }
	end }
	env.C_Item = {
		DoesItemExist = function(l) return Get(l.bag, l.slot) ~= nil end,
		GetItemGUID = function(l) return Get(l.bag, l.slot).guid end,
		GetItemInfoInstant = function(id)
			if type(id) == "string" then id = tonumber(id:match("%d+")) end
			local class = id < 100 and 4 or 15
			return id, nil, nil, id == 50 and "INVTYPE_BODY" or "INVTYPE_HEAD", nil, class
		end,
		GetItemCount = function(id) return (options.keys or {})[id] or 0 end,
		GetItemNameByID = function(id) return "item" .. id end,
		GetItemIconByID = function() return 1 end,
		IsCosmeticItem = function() return false end,
	}
	env.C_Container = {
		GetContainerItemInfo = function(bag, slot)
			local item = Get(bag, slot)
			return item and { itemID = item.id, quality = item.quality, hyperlink = item.link, iconFileID = 1, isLocked = item.locked }
		end,
		GetContainerItemEquipmentSetInfo = function(bag, slot) return Get(bag, slot).set == true end,
		GetContainerNumFreeSlots = function(bag) return W.full and 0 or bag == 0 and 3 or 0, 0 end,
		GetContainerFreeSlots = function() return { 14, 15, 16 } end,
		PickupContainerItem = function(bag, slot)
			W.cursor, W.bags[bag][slot] = W.bags[bag][slot], W.cursor
		end,
	}
	env.Settings = setmetatable({}, { __index = function() return function() return { GetID = function() return 1 end } end end })
	env.dDisenchantDB = options.db
	ns = {}
	for line in io.lines(ROOT .. "/dDisenchant.toc") do
		if line:match("%.lua$") then
			local chunk = assert(loadfile(ROOT .. "/" .. line))
			setfenv(chunk, env)
			chunk("dDisenchant", ns)
		end
	end
	Fire("ADDON_LOADED", "dDisenchant")
	button = env.dDisenchantButton
	button.shown = false
end

-- The mouse onto a slot, as the game's bag button does it.
local slots = {}
local function Hover(bag, slot, bank)
	local owner = Frame("slot")
	if bank then
		rawset(owner, "GetBankTabID", function() return bag end)
		rawset(owner, "GetContainerSlotID", function() return slot end)
	else
		owner.id, owner.parent = slot, Frame("bag")
		owner.parent.id = bag
	end
	W.mouse = owner
	W.x = W.x + 50
	env.GameTooltip:SetOwner(owner)
	env.GameTooltip:SetBagItem(bag, slot)
	if button:IsShown() then button:Run("OnEnter") end
	slots[1] = owner
	return owner
end

local function Click()
	if not button:IsShown() then return end
	button:Run("PreClick")
	SecureClick(button)
	button:Run("PostClick")
end

-------------------------------------------------------------------------------

Boot({})
Item(1, 3, { id = 10, quality = 2 })
W.alt = false
local owner = Hover(1, 3)
Check("no key, no button", not button:IsShown())
W.alt = true
Fire("MODIFIER_STATE_CHANGED")
Check("Alt over the item shows the button", button:IsShown())
Click()
Check("a green item is cast at directly", W.cast == 13262 and W.casting.bag == 1 and W.casting.slot == 3
	and button.attributes.type == "spell")
Check("only green, so no question is expected", W.answered == nil)
W.cast = nil
Click()
Check("a click during the cast does nothing", W.cast == nil)
W.casting, W.bags[1][3] = nil, nil
Fire("BAG_UPDATE_DELAYED")
Check("the button goes with the item", not button:IsShown())
-- The next item slides under the resting mouse.
Item(1, 3, { id = 11, quality = 4 })
env.GameTooltip:SetOwner(owner)
env.GameTooltip:SetBagItem(1, 3)
Check("the item that slid in glows", button:IsShown())
Click()
Check("but a click too many does not take it", W.casting == nil)
Advance(0.6)
Click()
Check("a later click does", W.casting ~= nil)
W.casting = nil
W.alt = false
button:Run("OnUpdate", 0)
Check("Alt released hides it", not button:IsShown())

for _, case in ipairs({
	{ "grey", { id = 10, quality = 0 } }, { "white", { id = 10, quality = 1 } }, { "legendary", { id = 10, quality = 5 } },
	{ "shirt", { id = 50, quality = 2 } }, { "flagged by the tooltip", { id = 10, quality = 3, line = "Cannot be disenchanted" } },
	{ "locked by the game", { id = 10, quality = 3, locked = true } },
}) do
	Boot({})
	Item(1, 1, case[2])
	Hover(1, 1)
	Check("not disenchanted: " .. case[1], not button:IsShown())
end

Boot({})
Item(1, 1, { id = 10, quality = 4, set = true })
Hover(1, 1)
Check("set gear is refused and says why", not button:IsShown() and #W.tooltip == 1)
Fire("MODIFIER_STATE_CHANGED")
Check("and says it once", #W.tooltip == 1)
env.EUI_Bags = { IsItemProtected = function() return true end }
Item(1, 2, { id = 10, quality = 3 })
Hover(1, 2)
Check("so are items protected in EllesmereUI", not button:IsShown() and #W.tooltip == 1)
Boot({ known = {} })
Item(1, 1, { id = 10, quality = 3 })
Hover(1, 1)
Check("nothing without Disenchant", not button:IsShown())
Boot({})
Item(1, 1, { id = 10, quality = 3 })
W.combat = true
Hover(1, 1)
Check("nothing in combat", not button:IsShown())
W.combat = nil
Hover(1, 1)
Fire("PLAYER_REGEN_DISABLED")
Check("combat hides the button", not button:IsShown())

-- Epics
for which in pairs({ CONFIM_BEFORE_USE = 1, END_BOUND_TRADEABLE = 1, USE_BIND = 1 }) do
	for _, late in ipairs({ false, true }) do
		Boot({})
		Item(1, 1, { id = 10, quality = 4, asks = which })
		W.late = late
		Hover(1, 1)
		Click()
		Advance(0.1)
		Advance(0.1)
		Check("epic, " .. which .. (late and " late" or ""), W.answered == which and W.casting ~= nil)
	end
end
Boot({})
Item(1, 1, { id = 10, quality = 4, asks = "CONFIM_BEFORE_USE" })
W.popups[1].which, W.popups[1].shown = "PARTY_INVITE", true
Hover(1, 1)
Click()
Check("another window on screen is left alone", W.popups[1]:IsShown() and W.answered == "CONFIM_BEFORE_USE" and W.casting ~= nil)
Boot({ db = { confirm = false } })
Item(1, 1, { id = 10, quality = 4, asks = "CONFIM_BEFORE_USE" })
Hover(1, 1)
Click()
Advance(0.1)
Check("switched off, the question stays", W.answered == nil and W.popups[1]:IsShown())
Boot({})
Item(1, 1, { id = 10, quality = 3, asks = "END_BOUND_TRADEABLE" })
Hover(1, 1)
Click()
Advance(0.1)
Check("a question about a rare item stays", W.answered == nil and W.popups[1]:IsShown())
Boot({})
Item(1, 1, { id = 10, quality = 4 })
Hover(1, 1)
Click()
W.popups[1].which = "DEATH"
W.popups[1]:Show()
env.StaticPopup_Show("DEATH")
Advance(0.1)
Check("a foreign window right after the click stays", W.popups[1]:IsShown())

-- The bank
Boot({})
W.bankWorks = true
Item(6, 2, { id = 10, quality = 4, asks = "CONFIM_BEFORE_USE" })
Hover(6, 2, true)
Click()
Advance(1)
Check("bank: cast there when the game allows it", W.casting and W.casting.bag == 6 and #W.chat == 0)
Boot({})
local epic = Item(6, 2, { id = 10, quality = 4, asks = "CONFIM_BEFORE_USE" })
Hover(6, 2, true)
Click()
Check("bank: no glove cursor after a refusal", W.targeting == nil)
Click()
Advance(1)
Check("bank: refused, so the item is in the bags", W.bags[0][14] == epic and W.bags[6][2] == nil and #W.chat == 1)
Fire("BAG_UPDATE_DELAYED")
button:Run("OnUpdate", 0)
Check("bank: the button stays and aims at the bags", button:IsShown() and button.target.bag == 0 and button.target.slot == 14)
Click()
Check("bank: the second click disenchants it", W.casting and W.casting.item == epic)
Boot({})
Item(6, 2, { id = 10, quality = 2 })
W.error = "Skill too low"
Hover(6, 2, true)
Click()
Advance(1)
Check("bank: a final refusal moves nothing", W.bags[6][2] ~= nil and #W.chat == 0)
Boot({})
Item(6, 2, { id = 10, quality = 2 })
W.full = true
Hover(6, 2, true)
Click()
Advance(1)
Check("bank: full bags are told", W.bags[6][2] ~= nil and #W.chat == 1)
Boot({})
Item(1, 1, { id = 10, quality = 2 })
W.cannotCast = true
Hover(1, 1)
Click()
Advance(1)
Check("a cast that did not start touches nothing", W.casting == nil and W.bags[1][1] ~= nil and W.cast == nil)

-- Locks, scrolls, pets
Boot({ known = { [1804] = true }, skills = { [633] = 100 } })
Item(1, 1, { id = 4634, quality = 2, line = "Locked" })
Item(1, 2, { id = 4637, quality = 2, line = "Locked" })
Item(1, 3, { id = 4634, quality = 2 })
Hover(1, 1)
Click()
Check("a rogue picks the lock", W.cast == 1804)
W.casting = nil
button:Hide()
Hover(1, 2)
Check("not one above the skill", not button:IsShown())
Hover(1, 3)
Check("not an open one", not button:IsShown())
button:Hide()
W.trade = "[4634]"
W.mouse = env.TradeRecipientItem7ItemButton
env.GameTooltip:SetOwner(W.mouse)
env.GameTooltip:SetTradeTargetItem(7)
Click()
Check("the lockbox in the trade window", W.tradeClicked == 7 and W.cast == 1804)
Boot({ known = {}, skills = { [164] = 200 }, keys = { [15870] = 1, [15871] = 1, [15872] = 1 } })
Item(1, 1, { id = 4634, quality = 2, line = "Locked" })
Hover(1, 1)
Click()
Check("a blacksmith takes the weakest key", W.cast == "item:15870")
Boot({ known = { [1296017] = true }, skills = { [3012] = 20 } })
Item(1, 1, { id = 211784, quality = 1 })
Item(1, 2, { id = 213543, quality = 1 })
Hover(1, 1)
Click()
Check("a mage reads a scroll", W.cast == 1296017)
W.casting = nil
button:Hide()
Hover(1, 2)
Check("not one above the skill", not button:IsShown())
Boot({ known = { [6991] = true } })
Item(1, 1, { id = 117, quality = 1 })
Hover(1, 1)
Click()
Check("a hunter feeds the pet", W.cast == 6991)

-- Keys and languages
Boot({ db = { modifier = "CTRL" }, locale = "ruRU" })
Item(1, 1, { id = 10, quality = 2 })
Hover(1, 1)
Check("Alt alone is not Alt + Ctrl", not button:IsShown())
W.ctrl = true
Hover(1, 1)
Check("Alt + Ctrl is", button:IsShown())
Check("the Russian hint", W.tooltip[1] == "Клик: spell13262")

print(("RESULT passed=%d failed=%d"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
