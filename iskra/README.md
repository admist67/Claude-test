# Искра

Трекер привычек с мотивацией: стрики с заморозками, искры ✦ за выполнение, уровни,
медали и секретные достижения, ежедневные испытания, таймер фокуса, магазин аксессуаров
для маскота Искорки и тем оформления, профиль со статистикой, босс недели, настроение
Искорки, награды за круглые стрики, виджет для рабочего стола и звуки.

Kotlin + Jetpack Compose, minSdk 26. Логика игры — `app/src/main/java/app/iskra/data/Engine.kt`
(чистый Kotlin, покрыт тестами в `app/src/test`).

Сборка: GitHub Actions (`.github/workflows/iskra-apk.yml`) собирает подписанный APK и
выкладывает его в Releases как «Искра · сборка N».

Подпись: ключ `keystore/iskra.jks` (пароль `iskra-public`) лежит в репозитории, чтобы
обновления ставились поверх без удаления приложения. Чтобы подписывать своим секретным
ключом, задайте в CI переменные `ISKRA_KEYSTORE`, `ISKRA_KEYSTORE_PASSWORD`, `ISKRA_KEY_ALIAS`.

Звуки (`app/src/main/res/raw/sfx_*.wav`) синтезируются скриптом `tools/gen_sounds.py`
(Python + numpy), сторонних сэмплов нет.

Шрифт Manrope — SIL Open Font License 1.1 (`OFL-Manrope.txt`).
