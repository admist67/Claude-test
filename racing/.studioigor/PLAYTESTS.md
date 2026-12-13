# Playtests

One session — one section. The user's feedback — verbatim. The first question is always "is it fun?".

<!--
## PT-01 — 2026-09-28 — M01 Drift (gym)
- build: <commit> · run: `<command>`
- what we tried: …
- is it fun? … · feedback (verbatim): …
- conclusions → actions: …
-->

## PT-01 — 2026-12-13 — v0.1 (телефон)
- Отзыв дословно: «Кнопок управления нету»
- Причина: слой кнопок под CanvasLayer имел размер 0 → кнопки за экраном; в кадрах автопилота кнопки были скрыты, поэтому не заметил.
- Исправлено в v0.1.1; добавлен --touchtest (поддельные касания ГАЗ и ▶, проверка разгона).
