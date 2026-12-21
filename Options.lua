local ADDON, ns = ...
local L = ns.L
local UI = ns.DanpielUI
local T = UI.Text
local nextKey = { ALT = "CTRL", CTRL = "SHIFT", SHIFT = "ALT" }
local function QuickSettings(host)
	local db = ns.db
	local keys = { ALT = "Alt", CTRL = "Alt + Ctrl", SHIFT = "Alt + Shift" }
	UI:Rows(host, {
		{ title = L["Keys to hold"], value = (keys[db.modifier] or "Alt") .. "  ›", run = function()
			db.modifier = nextKey[db.modifier] or "ALT"
			QuickSettings(host)
		end },
		{ title = T("Auto-confirm epics", "Автоподтверждение эпиков", "Episches automatisch bestätigen", "Confirmer les épiques automatiquement"), on = db.confirm, run = function()
			db.confirm = not db.confirm
			QuickSettings(host)
		end },
	}, L["Hold this and click an item in your bags or bank."] .. "\n\n" ..
		L["Answers the game's question when you disenchant an epic item. Without this the question stays on screen."])
end
UI:Register(ADDON, T("Disenchanting", "Распыление", "Entzaubern", "Désenchantement"), QuickSettings)

SLASH_DDISENCHANT1 = "/dde"
SLASH_DDISENCHANT2 = "/ddisenchant"
local function Open() UI:Menu(ADDON) end
SlashCmdList.DDISENCHANT = Open
dDisenchant_OnAddonCompartmentClick = Open
