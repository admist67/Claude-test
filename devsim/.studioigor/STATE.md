# studioigor — Симулятор программиста

PROJECT: Симулятор программиста
PHASE: 6 — Mechanics
UPDATED: 2026-12-19 21:33

## Now
user plays APK 0.6 (tutorial + pivot 1), then ask Весело? / Что не так / Дальше and write PT-02

## Open questions
- none

## Session log
| date | phase | done | next |
|---|---|---|---|
| 2026-12-19 11:34 | 1 — Idea | phase 1: concept 'Hello, World!' approved — CONCEPT, STORY (4 acts, 26 beats, 5 endings), DESIGN (15 mechanics, M01 code session), SCOPE | phase 2: visual style — directions and references on a board (the user said: don't start development until the concept is final) |
| 2026-12-19 12:47 | 3 — Platform and engine | phase 2: style locked — 'Лоу-фай вечер' (two lights: warm = life, cold = work); art bible; look-dev scene and 5 frames in .studioigor/lookdev/ | phase 3: platform and engine — Godot already chosen by the user; stack research for Android (renderer, outline, baked light), confirm platforms |
| 2026-12-19 12:55 | 4 — Environment | phase 3 closed: Android only (landscape), Godot 4.8 + GDScript, Mobile renderer with OpenGL fallback, depth-only outline checked on Mobile (lookdev frame 6), TECH.md filled (ADR, budgets, structure) | phase 4: environment — research/environment.md, envcheck, Godot 4.8 + export templates from GitHub releases, Android SDK pieces (dl.google.com closed: apt apksigner or ask to allow), hello project, verify, APK to the user |
| 2026-12-19 13:20 | 4 — Environment | phase 4: Godot 4.8 + Android templates, Ubuntu apksigner/adb behind the SDK folders 4.8 checks, GUT 9.7.1, gdtoolkit 4.8.0, Blender 4.0.2; hello room (first person, touch stick + look drag, ink outline, Mobile renderer) — TEST and CAPTURE verified, debug APK 28 MB (API 36, v2+v3); tools/setup_env.sh rebuilds the setup in a fresh container | user installs build/hello-world.apk and confirms it runs (FPS/GPU from the corner) → tick 'saw' → phase 5 |
| 2026-12-19 13:34 | 5 — Assets and look-dev | phase 4 closed: the user ran the hello APK — 60 FPS, Adreno 730; 4 pipeline proposals accepted | phase 5: assets and look-dev — research/assets.md, strategy by category (CC0 packs recolored to the palette), look-dev room in-engine from real models, APK + captures for approval |
| 2026-12-19 16:36 | 5 — Assets and look-dev | phase 5: look-dev room built in-engine from Kenney/KayKit/Quaternius packs recolored on import; live IDE, Палыч idle, steam, fairy lights, HUD + code-session mock, sit/stand camera; APK 0.2 + 5 views captured | user approves the look-dev and the strategy by category, picks music; then tick both user gates, commit --tag lookdev-v1 |
| 2026-12-19 16:42 | 6 — Mechanics | phase 5 closed: look-dev approved by the user (APK 0.2), strategy by category agreed, music = own procedural lo-fi | phase 6: mechanics — M01 Код-сессия first: research → spec → gym → the user plays |
| 2026-12-19 17:24 | 6 — Mechanics | look-dev v0.3 by the user's feedback: Quaternius bookcase with built-in books, writing desk, office chair, KayKit lamp/cacti/wall shelf (nothing floats); 3D night city behind the window (8th floor): KayKit houses with per-window lights, panel blocks, towers, TV tower, bridge traffic, sky; APK 0.3 | user plays APK 0.3 and sends FPS/dc from the window view; then M01 Код-сессия research |
| 2026-12-19 18:47 | 6 — Mechanics | M01 Код-сессия: гим собран (scenes/gyms/code_session_gym.tscn, в комнате — сесть за ПК); самопроверка OBSERVED captures/mech-M01/03 (0 ошибок, заказ до итога); APK 0.4 отправлен | пользователь играет APK 0.4 → фидбек «весело?» → PT-01 в PLAYTESTS.md → тюнинг или lock M01 |
| 2026-12-19 20:20 | 6 — Mechanics | M01 pivot 1 «острый выбор» built: hand 5, keep card −1, fatigue drain, Ашот's brief; bot tap-all 2.36★ / thinking 4.15★; APK 0.5 sent | wait for the user's playtest of APK 0.5, then ask Весело? / Что не так / Дальше and write PT-02 |
| 2026-12-19 21:33 | 6 — Mechanics | M01 tutorial: first order 'Визитка для шаурмичной' guided by Палыч — offer screen, 31 spotlight steps with pointer and typed bubble, scripted deck, keep/test/debug shown, 5★ pays 3 600 ₽ into the saved balance (core/profile.gd), tips card, then the real order; skippable, ⚙ 'Обучение заново'; capture mech-M01/07 0 errors; APK 0.6 sent | user plays APK 0.6 (tutorial + pivot 1), then ask Весело? / Что не так / Дальше and write PT-02 |
