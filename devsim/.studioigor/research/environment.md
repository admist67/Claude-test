# Environment research — 2026-12-19

Machine: cloud container (Ubuntu 24.04, no screen, no GPU). The user plays APKs sent to the chat on an Android phone.

## Findings
- **Godot 4.8-stable** (2026-12-10) = TECH.md. Linux x86_64 zip 67 MB, export templates .tpz 1.35 GB (Android part 432 MB) from GitHub releases; download took 8 s here.
- **Android template 4.8:** targetSdk 36, minSdk 24, compileSdk 36. `libgodot_android.so` LOAD segments aligned 0x4000 (16 KB); libs stored compressed in the APK. Ready for the Play rules (API 36, 16 KB).
- **4.8 export checks SDK folders** `build-tools/36.1.0`, `platforms/android-36`, `cmdline-tools/latest` and can install them via sdkmanager. dl.google.com is closed here → Ubuntu `apksigner` 31.0.2 + `adb` 34 behind those folder names; empty placeholders for the other two. A debug APK signs with v2+v3 and verifies. AAB for Google Play needs the gradle build → the real SDK (dl.google.com) + JDK 17.
- **Renderer pitfall:** `--rendering-driver vulkan` without `--rendering-method` starts **Forward+** and ignores `project.godot` (checked: "Forward+" vs "Forward Mobile" in the startup line). CAPTURE passes no driver flag.
- **Editor MCP:** godot-ai v4.6.2 (PyPI 2026-12-15, Python 3.11–3.14) — the best one, but it lives inside an open editor window and is configured by a click in its dock. Here: no screen for the human, the user is on a phone, an MCP added mid-session loads only in a new session, the container is reset between sessions. Coding-Solo/godot-mcp has no screenshots. → no MCP; CLI + `tools/capture.gd` under xvfb (lavapipe, Mobile renderer).
- **Claude Code plugin/skills for Godot:** no official one found (search 2026-12-19).
- **Tests:** GUT 9.7.1 (godot_4_7 branch; no 4.8 release yet). On 4.8: green → exit 0, red → exit 1 (checked). The archive URL is blocked by the session's repo scope; `git clone --depth 1 --branch v9.7.1` works.
- **Linter/formatter:** gdtoolkit 4.8.0 (2026-12-13), `uv tool install "gdtoolkit==4.*"`.
- **Blender:** download.blender.org is closed; apt has 4.0.2 (not LTS). PyPI `bpy` would need Python 3.11 and has no CLI → apt 4.0.2, used only by scripts (`blender -b -P`).
- **git-lfs:** every new cloud session clones the repo again, so LFS objects would be re-downloaded each time (bandwidth quota) and LFS auth through the session's git proxy is unverified. Assets are CC0 packs of tens of MB → plain git.
- **envcheck.py** looks for macOS paths (brew, `/usr/libexec/java_home`, `~/Library/...`): on Linux it reports brew/JDK/templates as missing although the Linux equivalents are installed.

## What this changes
- Install: Godot 4.8 (`/usr/local/bin/godot`), Android templates, Ubuntu apksigner/adb/zipalign/aapt, OpenJDK 17, GUT 9.7.1 in `addons/gut`, gdtoolkit 4.8.0, Blender 4.0.2. One script repeats it in a fresh container: `tools/setup_env.sh`.
- Human: nothing now. Later, for a Play release: allow dl.google.com (real SDK, gradle build, AAB) and a release keystore.
- No editor MCP, no LSP; checks = `godot --import`, gdlint, TEST, CAPTURE frames, the user's playtest.

## Sources
- https://github.com/godotengine/godot/releases/tag/4.8-stable
- https://raw.githubusercontent.com/bitwes/Gut/main/README.md
- https://pypi.org/project/godot-ai/ · https://github.com/hi-godot/godot-ai
- https://pypi.org/project/gdtoolkit/
- https://developer.android.com/guide/practices/page-sizes
- https://forum.godotengine.org/t/how-to-target-latest-android-sdk/142631
- https://code.claude.com/docs/en/changelog
