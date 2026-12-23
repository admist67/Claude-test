# Decisions

One line = one decision. `by`: user — the user decided; agent — the agent decided on its own
(the user chose "you decide" or the question wasn't worth their time). A cancelled
decision is not deleted: a new line says "replaces #N".

| # | date | phase | decision | options | by | why |
|---|---|---|---|---|---|---|
| 1 | 2026-12-23 | 0 | Android, Godot 4.8, GDScript, Mobile, Jolt; песочница без сюжета; порядок этапов из брифа важнее порядка фаз | — | user | бриф |
| 2 | 2026-12-23 | 0 | push в main после каждого этапа | — | user | бриф: явное разрешение |
| 3 | 2026-12-23 | 0 | com.admist67.snos, свой постоянный debug-ключ в репозитории, versionCode = номер запуска workflow | — | agent | как в Пустыне; обновления ставятся поверх |
| 4 | 2026-12-23 | 0 | APK релизным шаблоном, подпись debug-ключом | — | agent | в отладочном шаблоне GDScript медленнее, замеры были бы занижены |
| 5 | 2026-12-23 | 0 | в проверочную сцену добавлены замеры обломков и связей | — | agent | лимит тел и язык расчёта связей нужны до полигона |
