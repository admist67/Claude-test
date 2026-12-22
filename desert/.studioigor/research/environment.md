# Environment — 2026-12-22
- Облачный Linux без экрана: Godot CLI, Blender скриптами, кадры через xvfb + lavapipe. MCP редактора не нужен.
- dl.google.com закрыт → официальный Android SDK есть только на раннере Actions; там и собираются все APK для пользователя.
- Экспорт без gradle, как в прошлых играх. Ключ и пути задаются в editor_settings; переменные GODOT_ANDROID_KEYSTORE_DEBUG_* тоже работают, но ломали release-экспорт (issue 109551).
Sources: docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html, github.com/godotengine/godot/issues/109551
