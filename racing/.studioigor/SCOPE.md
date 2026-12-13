# Scope — the contract in numbers

What "the game is done" means for this project. The scale is agreed in phase 1,
the numbers are refined in phase 8. Lines are never deleted — they are ticked or marked
`BLOCKED: <why>`. Counted by `scope.py`.

Line syntax:

    - [ ] <name>: <N> <unit> — count: <command that prints a number>

## Reference inventory
Аркадные гонки на телефон обычно: 10–30 трасс, 10+ машин. Наш масштаб по решению пользователя — одна трасса.

## Contract
- [ ] трасса: 1 шт — count: ls scenes/tracks/*.tscn 2>/dev/null | wc -l
- [ ] машины: 5 шт — count: grep -c '"id"' data/cars.json 2>/dev/null || echo 0
- [ ] кубки: 3 шт — count: grep -c '"cup_' data/cups.json 2>/dev/null || echo 0
