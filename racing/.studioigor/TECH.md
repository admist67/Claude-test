# Technology — Гонки

<!-- Phase 3 (references/stack.md). ENGINE — one of: godot, godot-mono, unity,
unreal, web, defold, bevy (read by studio.py and envcheck.py). DIMENSION — 2D or 3D
(2.5D with 3D models is 3D); envcheck.py recommends Blender for 3D. -->
ENGINE: godot
ENGINE VERSION: 4.7.2
DIMENSION: 3D
LANGUAGE: GDScript
PLATFORMS: Android (.apk, arm64-v8a + armeabi-v7a), горизонтальный экран

## Decision
- context: 3D-гонки на телефон, пользователь играет только с телефона, сборка в облачном Linux без экрана.
- options: Godot — headless-экспорт APK, Kenney сделал стартовый набор гонок под Godot / ничего; Unity — нужен логин, GUI и лицензия; Web — не .apk.
- choice and why: Godot 4.7.2 — цепочка Godot→apk проверена на Шаурмичной и Jump Square.
- consequences: рендер GL Compatibility (слабые телефоны); модели Kenney glb; физика машины своя аркадная (CharacterBody3D), без VehicleBody3D.

## Budgets
60 fps на среднем телефоне с 6 машинами в кадре; тени только от солнца (70 м); APK ≤ 70 МБ (сейчас 54).

## Project structure
- scripts/ — race (гонка), car (физика машины), ai_driver (боты), track (трасса из data/track.json), chase_cam, hud, touch_controls, skid_marks, game (автозагрузка: ввод, данные, настройки)
- data/ — tuning.json (ощущение машины), cars.json (машины), track.json (точки трассы)
- assets/ — cars, props (Kenney), sfx, fx, fonts
- tools/ — build_apk.sh, test_wall (проверка стен)
