-- One button of our own lies over the item under the mouse while the key is held, and glows. A
-- click on it casts the spell at that item. The click and the answer to the game's question go
-- through Blizzard's own secure code, so nothing of the game's gets tainted. Out of combat only.
local ADDON, ns = ...
local L = ns.L

local CAST = ADDON .. "Cast"
local BANK_WAIT = 0.8 -- seconds a cast at a bank item has to start
local SLID_IN = 0.5 -- seconds an item that slid under the resting mouse cannot be clicked

-- The questions the game may ask when an item is used up. ("CONFIM" is Blizzard's spelling.)
local QUESTIONS = {
	CONFIM_BEFORE_USE = true, CONFIRM_BEFORE_USE = true, USE_BIND = true, USE_NO_REFUND_CONFIRM = true,
	END_BOUND_TRADEABLE = true, ACTION_WILL_BIND_ITEM = true,
}

-- Refusals that moving the item into the bags would not help.
local FINAL = {}
for _, name in ipairs({
	"ERR_CANT_BE_DISENCHANTED", "SPELL_FAILED_CANT_BE_DISENCHANTED", "SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL",
	"SPELL_FAILED_MOVING", "SPELL_FAILED_LOW_CASTLEVEL",
}) do
	if _G[name] then
		FINAL[_G[name]] = true
	end
end

local hovered = {} -- the last item tooltip: owner, bag, slot (bag nil: the trade window)
local last = {} -- the last click: x, y, guid
local expect = 0 -- until when a question is ours to answer
local watching, refused -- a bank click is being watched; the game said no for good
local events = CreateFrame("Frame")

local function Print(text)
	print("|cFFFF5CDDdDisenchant|r: " .. text)
end

local function KeysHeld()
	local key = ns.db.modifier
	return IsAltKeyDown() and IsControlKeyDown() == (key == "CTRL") and IsShiftKeyDown() == (key == "SHIFT")
end

-- What tells one item from another: its GUID, or the link in the trade window.
local function Identity(bag, slot)
	if not bag then
		return GetTradeTargetItemLink(7)
	end
	local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
	return C_Item.DoesItemExist(location) and C_Item.GetItemGUID(location) or nil
end

local function InBank(bag)
	return bag ~= nil and (bag < 0 or bag > Enum.BagIndex.ReagentBag)
end

-- Whether the frame is the button of this slot: Blizzard's bags, Blizzard's bank, other addons'.
local function IsSlotOf(owner, bag, slot)
	if not bag then
		return owner == TradeRecipientItem7ItemButton
	elseif owner.GetBankTabID then
		return owner:GetBankTabID() == bag and owner:GetContainerSlotID() == slot
	elseif owner:GetID() ~= slot then
		return false
	end
	local parent = owner:GetParent()
	return owner.GetBagID and owner:GetBagID() == bag or parent ~= nil and parent:GetID() == bag
end

-------------------------------------------------------------------------------
-- The buttons and the glow
-------------------------------------------------------------------------------

-- The second button is never seen: the macro of an epic or a bank item clicks it. It aims only
-- when the spell really waits for an item, so a failed cast never uses or moves the item.
local cast = CreateFrame("Button", CAST, UIParent, "InsecureActionButtonTemplate")
cast:SetAttribute("useOnKeyDown", false)
cast:Hide()

local button = CreateFrame("Button", ADDON .. "Button", UIParent, "InsecureActionButtonTemplate")
button:Hide()
button:SetFrameStrata("TOOLTIP")
button:RegisterForClicks("LeftButtonUp")
button:SetAttribute("useOnKeyDown", false)

local function Pulse(region, from, to)
	local group = region:CreateAnimationGroup()
	group:SetLooping("BOUNCE")
	local alpha = group:CreateAnimation("Alpha")
	alpha:SetFromAlpha(from)
	alpha:SetToAlpha(to)
	alpha:SetDuration(0.45)
	alpha:SetSmoothing("IN_OUT")
	return group
end

-- The item itself, for one fetched from the bank: its slot is empty by then.
local picture = button:CreateTexture(nil, "BACKGROUND")
picture:SetAllPoints()
picture:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local fill = button:CreateTexture(nil, "BORDER")
fill:SetAllPoints()
fill:SetBlendMode("ADD")

local edges = CreateFrame("Frame", nil, button, "BackdropTemplate")
edges:SetPoint("TOPLEFT", -2, 2)
edges:SetPoint("BOTTOMRIGHT", 2, -2)
edges:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })

-- The running light of a proc on the action bar.
local light = edges:CreateTexture(nil, "ARTWORK")
light:SetPoint("CENTER")
light:SetAtlas("UI-HUD-ActionBar-Proc-Loop-Flipbook")
light:SetDesaturated(true)
local run = light:CreateAnimationGroup()
run:SetLooping("REPEAT")
local flip = run:CreateAnimation("FlipBook")
flip:SetDuration(1)
flip:SetFlipBookRows(6)
flip:SetFlipBookColumns(5)
flip:SetFlipBookFrames(30)

-- The icon of what the click casts, beating in the corner.
local badge = edges:CreateTexture(nil, "OVERLAY")
badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
badge:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local beat = badge:CreateAnimationGroup()
beat:SetLooping("BOUNCE")
local grow = beat:CreateAnimation("Scale")
grow:SetScaleFrom(0.9, 0.9)
grow:SetScaleTo(1.2, 1.2)
grow:SetDuration(0.45)
grow:SetSmoothing("IN_OUT")

local animations = { Pulse(fill, 0.1, 0.45), Pulse(edges, 0.55, 1), run, beat }

local function Paint(target)
	local r, g, b = unpack(target.action.color)
	fill:SetColorTexture(r, g, b)
	edges:SetBackdropBorderColor(r, g, b)
	light:SetVertexColor(r, g, b)
	local width, height = button:GetSize()
	light:SetSize(width * 1.4, height * 1.4)
	light:SetShown(width < height * 1.5) -- not stretched over a row of a list
	badge:SetSize(height * 0.45, height * 0.45)
	badge:SetTexture(target.action.item and C_Item.GetItemIconByID(target.action.item)
		or C_Spell.GetSpellTexture(target.action.spell))
	picture:SetShown(target.fetched == true)
end

local function Tooltip()
	local target = button.target
	GameTooltip:SetOwner(button, button:GetRight() > GetScreenWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
	if target.bag then
		GameTooltip:SetBagItem(target.bag, target.slot)
	else
		GameTooltip:SetTradeTargetItem(7)
	end
	local action = target.action
	local name = action.item and C_Item.GetItemNameByID(action.item) or action.spell and C_Spell.GetSpellName(action.spell)
	GameTooltip:AddLine(L["Click: %s"]:format(name or "?"), unpack(action.color))
	GameTooltip:Show()
end

local function Show(owner, bag, slot, action)
	local left, bottom, width, height = owner:GetScaledRect()
	if not left then
		return
	end
	local guid = Identity(bag, slot)
	local x, y = GetCursorPosition()
	local slid = last.guid and last.guid ~= guid and x == last.x and y == last.y
	button.target = {
		owner = owner, bag = bag, slot = slot, action = action, guid = guid,
		ready = slid and GetTime() + SLID_IN or 0,
	}
	local scale = UIParent:GetEffectiveScale()
	button:ClearAllPoints()
	button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left / scale, bottom / scale)
	button:SetSize(width / scale, height / scale)
	Paint(button.target)
	button:Show()
end

-- The button goes over the item under the mouse when everything fits.
local function Try()
	local owner, bag, slot = hovered.owner, hovered.bag, hovered.slot
	if not owner or button:IsShown() or not KeysHeld() or InCombatLockdown() or CursorHasItem()
		or SpellIsTargeting() or not (owner:IsVisible() and owner:IsMouseOver()) or not IsSlotOf(owner, bag, slot) then
		return
	end
	local action, why
	if bag then
		action, why = ns.ActionFor(bag, slot)
	else
		action = ns.TradeAction()
	end
	if action then
		Show(owner, bag, slot, action)
	elseif why and not hovered.told and GameTooltip:IsOwned(owner) then
		hovered.told = true
		GameTooltip:AddLine(why, 1, 0.3, 0.3, true)
		GameTooltip:Show()
	end
end

-------------------------------------------------------------------------------
-- The click
-------------------------------------------------------------------------------

local function Aim(frame, target)
	local action = target.action
	frame:SetAttribute("type", action.item and "item" or "spell")
	frame:SetAttribute("spell", action.spell)
	frame:SetAttribute("item", action.item and "item:" .. action.item or nil)
	frame:SetAttribute("target-bag", target.bag)
	frame:SetAttribute("target-slot", target.slot)
end

-- The spell, then a click on the question it raised. Only windows that were closed before the
-- spell are clicked, so nothing else on screen is ever answered.
local function Macro(target, confirm)
	local lines = { "/click " .. CAST }
	if confirm then
		for i = 1, 4 do
			local popup = _G["StaticPopup" .. i]
			if popup and not popup:IsShown() and #lines < 3 then
				lines[#lines + 1] = "/click StaticPopup" .. i .. "Button1"
			end
		end
	end
	if InBank(target.bag) and (confirm or not target.action.epic) then
		lines[#lines + 1] = "/stopspelltarget" -- refused: no glove cursor left behind
	end
	return table.concat(lines, "\n")
end

button:SetScript("PreClick", function(self)
	local target = self.target
	self:SetAttribute("type", nil)
	self.armed = nil
	expect = 0
	if not target or InCombatLockdown() or watching or target.coming or GetTime() < target.ready
		or not target.guid or Identity(target.bag, target.slot) ~= target.guid or UnitCastingInfo("player") then
		return
	end
	self.armed = true
	local confirm = target.action.epic and ns.db.confirm
	if InBank(target.bag) then
		refused = nil
		events:RegisterEvent("UI_ERROR_MESSAGE") -- the client refuses during the click already
	end
	if confirm or InBank(target.bag) then
		Aim(cast, target)
		self:SetAttribute("type", "macro")
		self:SetAttribute("macrotext", Macro(target, confirm))
	else
		Aim(self, target)
	end
	if confirm then
		expect = GetTime() + 1.5
	end
end)

-- A question that came too late for the macro.
hooksecurefunc("StaticPopup_Show", function(which)
	if GetTime() > expect or not QUESTIONS[which] then
		return
	end
	C_Timer.After(0, function()
		local name = StaticPopup_Visible(which)
		local accept = name and _G[name .. "Button1"]
		if accept then
			accept:Click()
		end
	end)
end)

-------------------------------------------------------------------------------
-- The bank: what the game refuses there goes into the bags, and the next click does it
-------------------------------------------------------------------------------

local function FreeBagSlot()
	for bag = 0, NUM_BAG_SLOTS do
		local free, family = C_Container.GetContainerNumFreeSlots(bag)
		if free > 0 and (family or 0) == 0 then
			return bag, C_Container.GetContainerFreeSlots(bag)[1]
		end
	end
end

local function Fetch(target)
	local info = C_Container.GetContainerItemInfo(target.bag, target.slot)
	local bag, slot = FreeBagSlot()
	if not bag then
		Print(L["The game does not allow this in the bank, and your bags are full."])
		return
	end
	if not info or info.isLocked then
		return
	end
	C_Container.PickupContainerItem(target.bag, target.slot)
	if not CursorHasItem() then
		return
	end
	C_Container.PickupContainerItem(bag, slot)
	if CursorHasItem() then
		ClearCursor()
		return
	end
	target.coming = { bag = bag, slot = slot, icon = info.iconFileID }
	Print(L["The game does not allow this in the bank: %s is in your bags now, click once more."]:format(info.hyperlink))
end

local function Asking()
	for which in pairs(QUESTIONS) do
		if StaticPopup_Visible(which) then
			return true
		end
	end
	return false
end

local function Watch(target)
	watching = true
	C_Timer.After(BANK_WAIT, function()
		watching = nil
		events:UnregisterEvent("UI_ERROR_MESSAGE")
		if refused or UnitCastingInfo("player") or InCombatLockdown() or SpellIsTargeting() or CursorHasItem()
			or Asking() or Identity(target.bag, target.slot) ~= target.guid then
			return
		end
		Fetch(target)
	end)
end

button:SetScript("PostClick", function(self)
	local target = self.target
	if not self.armed or not target then
		return
	end
	last.x, last.y = GetCursorPosition()
	last.guid = target.guid
	if not target.bag then
		-- With a key held the trade slot itself takes a click for a chat link.
		if SpellIsTargeting() then
			ClickTargetTradeButton(7)
		end
	elseif InBank(target.bag) then
		Watch(target)
	end
end)

-------------------------------------------------------------------------------
-- When it shows and when it goes
-------------------------------------------------------------------------------

button:SetScript("OnShow", function()
	for _, group in ipairs(animations) do
		group:Play()
	end
end)

button:SetScript("OnHide", function(self)
	for _, group in ipairs(animations) do
		group:Stop()
	end
	if GameTooltip:IsOwned(self) then
		GameTooltip:Hide()
	end
	self.target = nil
end)

button:SetScript("OnEnter", Tooltip)
button:SetScript("OnLeave", button.Hide)

button:SetScript("OnUpdate", function(self)
	local target = self.target
	local moved = target.coming or target.fetched
	if not KeysHeld() or not target.owner:IsVisible()
		or not moved and not IsSlotOf(target.owner, target.bag, target.slot) then
		self:Hide()
	end
end)

local function Hover(tip, bag, slot)
	local owner = tip:GetOwner()
	if not owner or owner == button or not IsSlotOf(owner, bag, slot) then
		return
	end
	hovered.owner, hovered.bag, hovered.slot, hovered.told = owner, bag, slot, nil
	Try()
end

hooksecurefunc(GameTooltip, "SetBagItem", Hover)
hooksecurefunc(GameTooltip, "SetTradeTargetItem", function(tip, index)
	if index == 7 then
		Hover(tip)
	end
end)

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("MODIFIER_STATE_CHANGED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:SetScript("OnEvent", function(_, event, arg1, arg2)
	if event == "MODIFIER_STATE_CHANGED" then
		Try()
	elseif event == "PLAYER_REGEN_DISABLED" then
		button:Hide()
	elseif event == "UI_ERROR_MESSAGE" then
		refused = refused or FINAL[arg2]
	elseif event == "BAG_UPDATE_DELAYED" then
		local target = button.target
		if not target then
			return
		end
		local coming = target.coming
		if coming then
			if Identity(coming.bag, coming.slot) == target.guid then
				target.bag, target.slot, target.coming, target.fetched = coming.bag, coming.slot, nil, true
				picture:SetTexture(coming.icon)
				Paint(target)
				Tooltip()
			end
		elseif Identity(target.bag, target.slot) ~= target.guid then
			button:Hide()
		end
	elseif event == "ADDON_LOADED" and arg1 == ADDON then
		events:UnregisterEvent("ADDON_LOADED")
		dDisenchantDB = dDisenchantDB or {}
		ns.db = dDisenchantDB
		ns.db.modifier = ns.db.modifier or "ALT"
		if ns.db.confirm == nil then
			ns.db.confirm = true
		end
		ns.CreateOptions()
	end
end)
