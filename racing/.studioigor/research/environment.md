# Environment — 2026-12-13
- github.com releases доступны (в этой сессии): Godot 4.7.2 + export templates оттуда.
- dl.google.com закрыт → Android SDK от Google не скачать; Ubuntu-пакеты apksigner/adb/zipalign дают /usr/lib/android-sdk с build-tools/debian — Godot подписывает APK этим apksigner (проверено, 18 с на сборку).
- Кадры: xvfb-run + opengl3 (llvmpipe), сама гонка с --shots.
- Вывод: локальная сборка APK без GitHub Actions; команды в ENV.md.
