# Scope — the contract in numbers

What "the game is done" means for this project. The scale is agreed in phase 1,
the numbers are refined in phase 8. Lines are never deleted — they are ticked or marked
`BLOCKED: why`. Counted by `scope.py`.

Line syntax:

    - [ ] name: N unit — count: command that prints a number

## Reference inventory
- Game Dev Tycoon: путь от гаража до большого офиса, игры из тем и жанров, тренды по годам; прохождение ~10 ч
- Slay the Spire: стартовая колода 10 карт, 3 энергии и 5 карт за ход, ~75 карт на персонажа, 3 акта
- Shawarma Chef 3D (наша): 1-е лицо, тач-джойстик, ассеты Kenney — переиспользуем управление и ассеты

## Contract
- [ ] Акты: 4 шт (+ пролог и эпилог) — count: manual: after phase 4
- [ ] Локации от 1-го лица: 10 шт — count: manual: after phase 4
- [ ] Сниппеты (карты): 70 шт — count: manual: after phase 4
- [ ] Шаблоны заказов: 30 шт (+ 12 характеров клиентов) — count: manual: after phase 4
- [ ] Предметы для покупки: 30 шт — count: manual: after phase 4
- [ ] Типы продуктов: 5 шт (+ 10 ниш и трендов) — count: manual: after phase 4
- [ ] Катсцены final: 9 шт — count: grep -cE '^\| *CS[0-9]+ .*\| *final *\|' .studioigor/STORY.md || true
- [ ] Концовки: 5 шт — count: manual: after phase 4
- [ ] Длительность прохождения: 8 ч (до 12) — count: manual: playtest
