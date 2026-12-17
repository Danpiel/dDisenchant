-- luacheck for dDisenchant (Lua 5.1). Run from the repository root: luacheck .
std = "lua51"
max_line_length = false
exclude_files = { "tests/", ".release/" }
globals = { "dDisenchantDB", "SLASH_DDISENCHANT1", "SLASH_DDISENCHANT2", "SlashCmdList", "dDisenchant_OnAddonCompartmentClick" }
-- The game's API the addon uses, all of it in the WoW Forever 1.60.1 client.
read_globals = {
	"ALT_KEY_TEXT", "CTRL_KEY_TEXT", "C_Container", "C_Item", "C_PetInfo", "C_SkillInfo", "C_Spell", "C_SpellBook",
	"C_Timer", "C_TooltipInfo", "ClearCursor", "ClickTargetTradeButton", "CreateFrame", "CursorHasItem", "EUI_Bags",
	"Enum", "GameTooltip", "GetCursorPosition", "GetLocale", "GetScreenWidth", "GetTime", "GetTradeTargetItemLink",
	"ITEM_DISENCHANT_NOT_DISENCHANTABLE", "InCombatLockdown", "IsAltKeyDown", "IsControlKeyDown", "IsShiftKeyDown",
	"ItemLocation", "LOCKED", "NUM_BAG_SLOTS", "SHIFT_KEY_TEXT", "Settings", "SpellIsTargeting", "StaticPopup_Visible",
	"TradeRecipientItem7ItemButton", "UIParent", "UnitCastingInfo", "UnitExists", "UnitLevel", "hooksecurefunc",
}
