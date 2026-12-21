local _, ns = ...

-- English is the key; a missing translation falls back to it.
local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local TEXTS = {}

TEXTS.ruRU = {
	["Click: %s"] = "Клик: %s",
	["In an equipment set: not disenchanted."] = "Входит в комплект экипировки: не распыляется.",
	["Protected in EllesmereUI: not disenchanted."] = "Защищён в EllesmereUI: не распыляется.",
	["The game does not allow this in the bank: %s is in your bags now, click once more."] = "В банке игра этого не даёт: %s теперь в сумке, кликните ещё раз.",
	["The game does not allow this in the bank, and your bags are full."] = "В банке игра этого не даёт, а в сумках нет места.",
	["Keys to hold"] = "Клавиша",
	["Hold this and click an item in your bags or bank."] = "Держите её и кликайте по предмету в сумках или банке.",
	["Answers the game's question when you disenchant an epic item. Without this the question stays on screen."] = "Сам отвечает на вопрос игры при распылении эпического предмета. Без галочки вопрос остаётся на экране.",
}

TEXTS.deDE = {
	["Click: %s"] = "Klick: %s",
	["In an equipment set: not disenchanted."] = "In einem Ausrüstungsset: wird nicht entzaubert.",
	["Protected in EllesmereUI: not disenchanted."] = "In EllesmereUI geschützt: wird nicht entzaubert.",
	["The game does not allow this in the bank: %s is in your bags now, click once more."] = "Das Spiel erlaubt das nicht in der Bank: %s ist jetzt in deinen Taschen, klick noch einmal.",
	["The game does not allow this in the bank, and your bags are full."] = "Das Spiel erlaubt das nicht in der Bank, und deine Taschen sind voll.",
	["Keys to hold"] = "Taste halten",
	["Hold this and click an item in your bags or bank."] = "Halte sie gedrückt und klick auf einen Gegenstand in Taschen oder Bank.",
	["Answers the game's question when you disenchant an epic item. Without this the question stays on screen."] = "Beantwortet die Frage des Spiels beim Entzaubern eines epischen Gegenstands. Ohne dies bleibt die Frage auf dem Bildschirm.",
}

TEXTS.frFR = {
	["Click: %s"] = "Clic : %s",
	["In an equipment set: not disenchanted."] = "Dans un ensemble d'équipement : pas désenchanté.",
	["Protected in EllesmereUI: not disenchanted."] = "Protégé dans EllesmereUI : pas désenchanté.",
	["The game does not allow this in the bank: %s is in your bags now, click once more."] = "Le jeu ne le permet pas à la banque : %s est maintenant dans vos sacs, cliquez encore.",
	["The game does not allow this in the bank, and your bags are full."] = "Le jeu ne le permet pas à la banque, et vos sacs sont pleins.",
	["Keys to hold"] = "Touche à tenir",
	["Hold this and click an item in your bags or bank."] = "Maintenez-la et cliquez sur un objet dans vos sacs ou à la banque.",
	["Answers the game's question when you disenchant an epic item. Without this the question stays on screen."] = "Répond à la question du jeu quand vous désenchantez un objet épique. Sinon, la question reste à l'écran.",
}

for key, value in pairs(TEXTS[GetLocale()] or {}) do
	L[key] = value
end
