# Environment — Пустыня

VERIFIED: yes

## Installed
| tool | version | why |
|---|---|---|
| Godot | 4.8 stable, /usr/local/bin/godot | движок, экспорт |
| Export templates | 4.8, Android | APK |
| apksigner, zipalign, aapt, adb | Ubuntu, /opt/android-sdk | локальная проверка APK |
| Blender | bpy 5.3.1: /opt/blender-py/bin/python; запасной blender 4.0.2 | модели, рендеры |
| gdtoolkit | 4.8.0 | gdlint, gdformat |
| GUT | addons/gut (из devsim) | тесты чистой логики |
| Xvfb + lavapipe | образ облака | кадры без экрана |

Новый контейнер: `git show origin/ccr-4936d67b-j9p6ai:devsim/tools/setup_env.sh` + `apt-get install python3-numpy` + `python3 -m venv /opt/blender-py && /opt/blender-py/bin/pip install bpy==5.3.1`.

## Agent integrations
Без MCP редактора и LSP: облако без экрана. Godot и Blender — через командную строку.

## Commands
RUN: пользователь играет только на телефоне — push в main, APK из Releases
TEST: godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
BUILD: push в main → .github/workflows/desert-apk.yml → релиз desert-0.1.N
CAPTURE: mkdir -p .studioigor/captures/d && xvfb-run -a -s "-screen 0 1600x720x24" env -u VK_DRIVER_FILES VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json godot --audio-driver Dummy --path . --resolution 1200x540 --fixed-fps 30 --script res://tools/shot.gd -- "$PWD/.studioigor/captures/d/drive" 0 "0.1 gas; 3 right; 3.5 shot" 4
EDITOR: none (облако без экрана)

## Pitfalls
- versionCode = номер запуска workflow: не переименовывать desert-apk.yml, иначе счётчик начнётся с 1 и обновление не встанет.
- Ключ keystore/desert-debug.keystore лежит в публичном репозитории (пароль android). Для Google Play нужен другой, секретный.
- Датчики в Godot выключены по умолчанию: input_devices/sensors/enable_* в project.godot.
- Логи Actions из сессии не читаются, ошибки — в аннотациях check-run.
- FPS под xvfb ничего не значит: это программный рендер.
