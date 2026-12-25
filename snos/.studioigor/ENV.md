# Environment — Снос

VERIFIED: yes

## Installed
| tool | version | why |
|---|---|---|
| Godot + шаблоны Android | 4.8 stable, GitHub Releases, /usr/local/bin/godot | движок, экспорт |
| apksigner, zipalign, aapt, adb | apt Ubuntu, ссылки в /opt/android-sdk | локальная проверка APK |
| Blender | bpy 5.3.1 из PyPI, venv на Python 3.13 | модели, осколки, рендеры |
| gdtoolkit | 4.x (uv tool) | gdlint, gdformat |
| Xvfb + lavapipe | образ облака | кадры без экрана |

Новый контейнер: `git show origin/ccr-4936d67b-j9p6ai:devsim/tools/setup_env.sh` + `uv venv --python 3.13 <dir> && uv pip install bpy`.

## Agent integrations
Без MCP редактора и LSP: облако без экрана. Godot и Blender через командную строку.

## Commands
RUN: пользователь играет только на телефоне — push в main, APK из Releases
TEST: for t in support_graph collapse controls splinters; do godot --headless --audio-driver Dummy --fixed-fps 60 --path . -s res://tests/test_$t.gd; done
BUILD: push в main → .github/workflows/snos-apk.yml → релиз snos-0.1.N
CAPTURE: mkdir -p .studioigor/captures && xvfb-run -a -s "-screen 0 1207x540x24" env -u VK_DRIVER_FILES VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json godot --audio-driver Dummy --path . --resolution 1207x540 --disable-vsync --fixed-fps 15 --script res://tools/shot_ground.gd -- "$PWD/.studioigor/captures/ruin" ruin
EDITOR: none (облако без экрана)

## Pitfalls
- versionCode = номер запуска workflow: не переименовывать snos-apk.yml.
- APK собирается релизным шаблоном (GDScript быстрее), но подписан постоянным debug-ключом keystore/snos-debug.keystore (пароль android, репозиторий публичный). Для Google Play нужен другой, секретный.
- swappy_mode=0: иначе Android сам роняет игру до 30 FPS (урок «Пустыни»).
- Логи Actions из сессии не читаются, ошибки — в аннотациях check-run.
- FPS под xvfb ничего не значит.
