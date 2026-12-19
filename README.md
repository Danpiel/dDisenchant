# dDisenchant

**English** · [Русский](#русский)

Hold **Alt** and click an item in your bags or bank to disenchant it. A clone of
[Molinari](https://github.com/p3lim-wow/Molinari) for **World of Warcraft: Forever** (1.60) that also
works in the bank and answers the game's question about epics.

| Item | What the click does | Who |
|---|---|---|
| Uncommon, rare or epic weapon or armour | Disenchant | enchanters |
| Locked box, in the bags or in the trade window | Pick Lock | rogues |
| Locked box in the bags | the weakest skeleton key that opens it, Scroll of Khadgar's Unlocking | whoever can use it |
| Ciphered scroll ("Scroll: KWYJIBO" and the like) | Comprehension | mages |
| Food your pet eats | Feed Pet | hunters |

- The item the click would take **glows**, with the spell's icon beating in its corner.
- **Epics:** the question the game asks is answered by itself. Only a question raised by this click is
  answered, never another window on screen. Questions about green and blue items stay.
- **Bank:** the spell is cast right there. If the game refuses, the item moves into your bags and the
  button stays in place: click once more.
- **Left alone:** gear of your equipment sets and items protected in EllesmereUI. The tooltip says so.
- An item that slides under the resting mouse cannot be clicked for half a second.
- Out of combat only: the game does not let addons do this in a fight.

Shared settings: `/daddons`. Options (Alt, Alt + Ctrl or Alt + Shift; answering for epics): `/dde` or the addon menu at the minimap.

## Русский

Зажмите **Alt** и кликните по предмету в сумках или банке — он распылится. Аналог
[Molinari](https://github.com/p3lim-wow/Molinari) для **World of Warcraft: Forever** (1.60), который
работает и в банке и сам отвечает на вопрос игры про эпики.

| Предмет | Что делает клик | Кому |
|---|---|---|
| Зелёное, синее или эпическое оружие и доспехи | Разрушение чар | зачаровывателям |
| Запертый сундучок в сумках или в окне обмена | Взлом замка | разбойникам |
| Запертый сундучок в сумках | самая слабая подходящая отмычка, «Свиток отмычки Кадгара» | кто может их использовать |
| Зашифрованный свиток («Свиток: ТАРАБАРА» и другие) | Перевести свиток | магам |
| Еда, которую ест питомец | Кормление питомца | охотникам |

- Предмет, который возьмёт клик, **светится**, в углу пульсирует иконка заклинания.
- **Эпики:** вопрос игры подтверждается сам. Аддон отвечает только на вопрос, вызванный этим кликом, и
  не трогает другие окна на экране. Вопросы про зелёные и синие предметы остаются.
- **Банк:** заклинание применяется прямо там. Если игра откажет, предмет переедет в сумку, а кнопка
  останется на месте: кликните ещё раз.
- **Не трогает** вещи из комплектов экипировки и предметы, защищённые в EllesmereUI. Об этом сказано в
  подсказке.
- Предмет, который сам подъехал под неподвижную мышь, полсекунды не кликается.
- Только вне боя: в бою игра такого аддонам не даёт.

Настройки (Alt, Alt + Ctrl или Alt + Shift; ответ про эпики): `/dde` или меню аддонов у миникарты.

## Licence

MIT. The item tables come from Molinari (MIT, Trond A Ekseth and Adrian L Lange), see [LICENSE](LICENSE).
