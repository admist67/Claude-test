# Environment — Гонки

<!-- Phase 4 (references/environment.md). Commands verified by a real run.
VERIFIED is switched only by `studio.py verify`. CAPTURE writes images to
.studioigor/captures/. -->
VERIFIED: yes

## Installed
| tool | version | why |
|---|---|---|
| Godot | 4.7.2 stable (/usr/local/bin/godot) | движок, headless-экспорт; с github.com/godotengine/godot/releases |
| Export templates | 4.7.2 (~/.local/share/godot/export_templates/4.7.2.stable) | сборка APK |
| apksigner, zipalign, adb | Ubuntu apt (/usr/lib/android-sdk) | подпись APK без Google SDK (dl.google.com закрыт) |
| Xvfb + Mesa llvmpipe | system | кадры без экрана |

## Agent integrations
Без MCP редактора: облако без экрана. Работа через Godot CLI; кадры — сама гонка с --shots (игрок на автопилоте).
Editor settings: export/android/android_sdk_path = "/usr/lib/android-sdk" в ~/.config/godot/editor_settings-4.7.tres.

## Commands
RUN: пользователь играет только на телефоне — BUILD, затем отправка .apk в чат
TEST: godot --headless --path . res://tools/test_wall.tscn
BUILD: ./tools/build_apk.sh
CAPTURE: xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 -- --shots=.studioigor/captures/race
EDITOR: нет (облако без экрана)

## Pitfalls
- Новый контейнер: заново поставить Godot + шаблоны (GitHub releases), `apt-get install apksigner adb zipalign`, путь SDK в editor settings (первый запуск `godot --headless --editor --quit` создаёт файл).
- В --headless кадры не снимаются — только xvfb + opengl3.
- data/*.json не ресурсы: include_filter="data/*.json" в export_presets.
- Ключ подписи keystore/racing.jks в репозитории — чтобы обновления ставились поверх.
- GDScript: в `for side in [-1.0, 1.0]` писать тип (`for side: float in`), иначе `:=` ниже не выводится.
- Частицы дыма: cast_shadow OFF, иначе чёрные пятна-тени на асфальте.
