# Environment — Симулятор программиста

<!-- Phase 4 (references/environment.md). Commands verified by a real run.
VERIFIED is switched only by `studio.py verify`. CAPTURE writes images to
.studioigor/captures/. -->
VERIFIED: yes

## Installed
| tool | version | why |
|---|---|---|
| Godot | 4.8 stable (/usr/local/bin/godot; 4.7.2 kept as godot-4.7.2 for lookdev/scene) | engine, headless export |
| Export templates | 4.8, Android only (~/.local/share/godot/export_templates/4.8.stable) | APK |
| Android tools | Ubuntu apksigner 31.0.2, adb 34, zipalign, aapt in /opt/android-sdk | APK signing (see pitfalls) |
| OpenJDK | 17 (java_sdk_path) and 21 | apksigner, keytool |
| GUT | 9.7.1 (addons/gut) | tests |
| gdtoolkit | 4.8.0 (gdlint, gdformat) | linter, formatter |
| Blender | 4.0.2 (apt) | model fixes and light baking by scripts |
| Xvfb + lavapipe | system | frames without a screen (Vulkan, Mobile renderer) |

Fresh container: `bash tools/setup_env.sh` from the project root installs all of the above (≈1 min).

## Agent integrations
No editor MCP and no LSP: cloud container without a screen, the user plays on a phone, an MCP entry does not survive the container (research/environment.md). The agent works through the Godot CLI; frames — tools/capture.gd under xvfb; code checks — `godot --headless --path . --import`, `gdlint`, TEST.

## Commands
RUN: the user plays only on the phone — BUILD, then send build/hello-world.apk to the chat
TEST: godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
BUILD: godot --headless --path . --export-debug "Android" build/hello-world.apk
CAPTURE: xvfb-run -a -s "-screen 0 1600x720x24" env -u VK_DRIVER_FILES VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json godot --path . --resolution 1600x720 --fixed-fps 60 --script res://tools/capture.gd -- --out .studioigor/captures/lookdev --duration 5 --every 1 --inputs tools/inputs/lookdev_tour.json
EDITOR: none (cloud without a screen)

## Pitfalls
- `--rendering-driver vulkan` without `--rendering-method` silently starts Forward+ and ignores project.godot: never pass the driver in CAPTURE.
- Godot 4.8 export demands SDK folders build-tools/36.1.0, platforms/android-36, cmdline-tools/latest. dl.google.com is closed: build-tools/36.1.0 holds links to Ubuntu's apksigner, the other two are empty. Fine for a debug APK; an AAB for Google Play needs the real SDK and the gradle build.
- GitHub archive URLs of other repos are blocked by the session's repo scope: `git clone --depth 1 --branch <tag>` works, release assets download normally.
- Label3D trims leading spaces (NBSP too): indent code on screens with "→".
- After editing .gd outside Godot: `gdformat <files>` (tabs) and `gdlint`; long doc comments break the 100-char limit.
- Look-dev views: add a game argument after `--`: `--view=door|npc|wide|desk|mug|shelf|window` (player start), with `--inputs tools/inputs/lookdev_sit.json` for the code session. 1600x720 = the phone's 20:9.
- Scene `scenes/lookdev/lookdev.tscn` is generated: edit `tools/build_lookdev.gd`, then `godot --headless --path . -s tools/build_lookdev.gd`.
- The night city `scenes/city/night_city.tscn` (+ its meshes `scenes/city/*.res`) is generated too: `data/city.json` + `tools/build_city.gd`, run `godot --headless --path . -s tools/build_city.gd` BEFORE build_lookdev (the room instances it).
- KayKit City atlas: one colour cell paints both window glass and blue walls; build_city treats only glass pieces up to 3.4 m as panes.
- New pack models: copy into `assets/<pack>/`, add rules to `data/import_packs.json`, run `godot --headless --import --path .`; windowed runs (CAPTURE) and GUT never import.
- Palette change: edit `data/palette.json`, run `python3 tools/palette.py` (materials + KayKit atlas).
- M01 gym capture: `--scene res://scenes/gyms/code_session_gym.tscn --inputs tools/inputs/M01.json --seed 7 --duration 56 --timeout 1400` (lavapipe runs ~8 fps: raise `--timeout` for long runs); add `--overlay` for the debug line. Clicks are window coordinates: at 1600x720 the session frame is 1:1 (cards at y 605, slot 0 of 5 at x 513, step 200; «Сборка» 1500,566; the offer's «Принять заказ» 800,618 for the 4-feature site, 800,598 for the 3-feature tutorial order). Add `--tutorial-done` to skip the tutorial, `--fresh` for a new profile. Tutorial capture: `--inputs tools/inputs/M01_tutorial.json --duration 74 --start 0.8 --every 0.8 --timeout 1600 -- --seed 7 --fresh` (run in the background: lavapipe needs ~13 min).
- Game arguments: `--seed N` (core/rng.gd), `--sit` (seated at once), `--overlay`, `--fresh` (new profile: balance 0, tutorial again), `--tutorial-done` (core/profile.gd). The profile lives in user://profile.json. Debug harness keys in any seated scene: R restart · 1/2 tuning presets · T ×0.25 · Tab panel · P dump · O overlay; on the phone — the ⚙ button. P on the phone copies the values to the clipboard.
- Balance bot for M01 (not in the repo, keep in the scratchpad): a SceneTree script that plays CodeSession with policies (tap-all left to right vs a thinking heuristic with keep); see research/mech-M01.md for the numbers it gave.
