# Decisions

One line = one decision. `by`: user — the user decided; agent — the agent decided on its own
(the user chose "you decide" or the question wasn't worth their time). A cancelled
decision is not deleted: a new line says "replaces #N".

| # | date | phase | decision | options | by | why |
|---|---|---|---|---|---|---|
| 1 | 2026-12-22 | 0 | Android, Godot 4.8, GDScript, Mobile, Jolt | — | user | бриф |
| 2 | 2026-12-22 | 0 | концепция: свободная езда без сюжета, таймеров и врагов; багги и квадроцикл; карта 2×2 км | — | user | бриф |
| 3 | 2026-12-22 | 0 | push в main после каждого этапа | — | user | бриф: явное разрешение; ветки main не было, создана от основной |
| 4 | 2026-12-22 | 0 | постоянный debug-ключ хранится в репозитории, versionCode = номер запуска workflow | — | agent | как в Искре и Гонках; версии ставятся поверх |
| 5 | 2026-12-22 | 0 | порядок брифа важнее порядка фаз: сборка → стиль → физика | — | user | бриф |
| 6 | 2026-12-22 | 1 | сборка 0.1.1 работает на телефоне: 60 FPS, 40 ящиков, экран 2414×1080 60 Гц, Adreno 730, датчик наклона в обе стороны | — | user | скриншоты с телефона, «вроде всё норм» |
| 7 | 2026-12-22 | 1 | варианты стиля показываем кадрами из Godot (Mobile), а не чужими референсами | — | agent | Steam, YouTube и Openverse закрыты сетью; кадр движка честнее показывает результат |
