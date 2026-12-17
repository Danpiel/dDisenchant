-- The page in the game's options: /dde or the addon menu at the minimap.
local ADDON, ns = ...
local L = ns.L

local category

function ns.CreateOptions()
	category = Settings.RegisterVerticalLayoutCategory(ADDON)

	local function Setting(key, name, default)
		return Settings.RegisterAddOnSetting(category, ADDON .. "_" .. key, key, ns.db, type(default), name, default)
	end

	Settings.CreateDropdown(category, Setting("modifier", L["Keys to hold"], "ALT"), function()
		local container = Settings.CreateControlTextContainer()
		container:Add("ALT", ALT_KEY_TEXT)
		container:Add("CTRL", ALT_KEY_TEXT .. " + " .. CTRL_KEY_TEXT)
		container:Add("SHIFT", ALT_KEY_TEXT .. " + " .. SHIFT_KEY_TEXT)
		return container:GetData()
	end, L["Hold this and click an item in your bags or bank."])

	Settings.CreateCheckbox(category, Setting("confirm", L["Confirm epics by itself"], true),
		L["Answers the game's question when you disenchant an epic item. Without this the question stays on screen."])

	Settings.RegisterAddOnCategory(category)
end

local function Open()
	Settings.OpenToCategory(category:GetID())
end

SLASH_DDISENCHANT1 = "/dde"
SLASH_DDISENCHANT2 = "/ddisenchant"
SlashCmdList.DDISENCHANT = Open
dDisenchant_OnAddonCompartmentClick = Open
