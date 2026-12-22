# Scope — the contract in numbers

What "the game is done" means for this project. The scale is agreed in phase 1,
the numbers are refined in phase 8. Lines are never deleted — they are ticked or marked
`BLOCKED: <why>`. Counted by `scope.py`.

Line syntax:

    - [ ] <name>: <N> <unit> — count: <command that prints a number>

## Reference inventory
Эталон — не конкретная игра, а бриф (BRIEF.md): одна карта, две машины, один персонаж.

## Contract
- [ ] машины: 2 шт — count: ls vehicles/*/tuning.tres 2>/dev/null | wc -l
- [ ] локации: 1 шт — count: ls locations/*/location.tres 2>/dev/null | wc -l
- [ ] поверхности: 3 шт — count: ls surfaces/*.tres 2>/dev/null | wc -l
