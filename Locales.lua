local _, ns = ...

-- English is the key; a missing translation falls back to it.
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

if GetLocale() == "ruRU" then
	L["Click: %s"] = "Клик: %s"
	L["In an equipment set: not disenchanted."] = "Входит в комплект экипировки: не распыляется."
	L["Protected in EllesmereUI: not disenchanted."] = "Защищён в EllesmereUI: не распыляется."
	L["The game does not allow this in the bank: %s is in your bags now, click once more."] = "В банке игра этого не даёт: %s теперь в сумке, кликните ещё раз."
	L["The game does not allow this in the bank, and your bags are full."] = "В банке игра этого не даёт, а в сумках нет места."
	L["Keys to hold"] = "Клавиша"
	L["Hold this and click an item in your bags or bank."] = "Держите её и кликайте по предмету в сумках или банке."
	L["Confirm epics by itself"] = "Подтверждать эпики автоматически"
	L["Answers the game's question when you disenchant an epic item. Without this the question stays on screen."] = "Сам отвечает на вопрос игры при распылении эпического предмета. Без галочки вопрос остаётся на экране."
end
