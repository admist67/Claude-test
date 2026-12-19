# Stack — research (2026-12-19)
Game: «Hello, World!» — 3D first-person programmer sim, stylized («Лоу-фай вечер»: toon, ink outline, glow, emissive screens).
Platform from the concept: Android, landscape (preliminary). The user already picked Godot over Unity in chat (Unity hosts are closed here, builds would be CI-only).

## Findings
- Godot 4.8-stable is out (2026-12-10). The tag `4.8-stable` is in github.com/godotengine/godot (checked with git ls-remote); news: texture streaming (less VRAM), Trail3D, Android export as AAR; C# needs .NET 10 (we use GDScript). Installed here: 4.7.2-stable (the shawarma pipeline used it for APKs).
- Renderers, checked locally on the look-dev scene (Godot 4.7.2, lavapipe/llvmpipe):
  - Forward+: everything works (SSAO, SDFGI, outline from depth + normals). Desktop-class, heavy for phones.
  - Mobile (Vulkan): glow, AgX, shadows, emissive screens OK; frame looks like Forward+. No SSAO (engine warning). `hint_normal_roughness_texture` → shader error (Forward+ only).
  - Compatibility (GLES3/GL): has SSAO in 4.7, but the frame came out darker and the depth-rebuilt normals were noisy → fallback only.
  - Outline on Mobile: a depth-only edge pass (silhouettes, no crease lines) works and looks clean (capture r3_mobile). Creases, if wanted: inverted hull with smoothed normals.
  - Reading the depth texture on Mobile costs sub-pass bandwidth (docs: "notable performance penalty") → one cheap full-screen pass, tested on a real phone in phase 5.
- Baked light (AO/bounce for phones): LightmapGI baking is editor-only, `bake()` is not exposed to scripts, needs a GPU; software Vulkan "very slow" (forum, 4.5.1). → In the cloud: try the editor under xvfb+lavapipe, or bake AO to vertex colors with our own tool / Blender. Decide in phase 5.
- Agent control: text scenes; headless import/export/tests from the CLI; frames via xvfb (Forward+ and Mobile through lavapipe Vulkan, Compatibility through opengl3 — all three checked today). No editor MCP needed (no GUI in the cloud). The user plays on the phone: BUILD → .apk into the chat (as in shawarma).
- Android export: the default (non-Gradle) export needs apksigner + JDK. JDK 21 is installed. Android SDK is not: dl.google.com is closed by this environment's network (proxy 403). Options for phase 4: apksigner from the Ubuntu archive (allowed); or ask the user to allow dl.google.com (the app's network card did not open from the phone before).
- Google Play: new apps and updates must target Android 16 (API 36) since 2026-08-31, existing apps API 35. Apps targeting API 35+ need 16 KB page support, and from 2027-02-01 updates without it are blocked. Godot 4.7 is said to default to target SDK 36 (forum, UNVERIFIED) → check the manifest of the built APK in phase 4 (aapt/apkanalyzer, zipalign -c -P 16).
- Google developer verification: installs on certified Android devices start requiring registered developers/package names in some regions from 2026-09-30 (RuStore blog). Region list and the hobbyist/ADB exceptions are UNVERIFIED → recheck before playtests by APK and in phase 10.
- RuStore: takes APK or AAB (up to 10 APK or 1 AAB + 8 APK per version), app ≤ 5 GB. Since 2026-02-01, payments need the status of a sole trader (ИП) or a company. targetSdk rule not found (UNVERIFIED).
- Other platforms from the same project: Windows/Linux export is free and works from Linux. Web is Compatibility only (no Mobile-style look, base ~40 MB wasm). iOS needs a Mac + Xcode + a paid Apple account (not possible from the cloud).
- Unity 6 (rejected earlier by the user): license/login by a human, Unity hosts closed here, YAML scenes; CI-only builds.

## What this changes
- Engine: Godot 4.8 (GDScript), Mobile renderer with automatic fallback to OpenGL on devices without Vulkan.
- Art bible holds: outline on phones = depth-only pass (or inverted hull); AO on phones = baked (lightmap or vertex colors), not SSAO.
- Phase 4: install Godot 4.8 + export templates from GitHub releases; Android signing via apksigner from apt; verify target SDK 36 and 16 KB alignment on the first APK.

## Sources
- https://github.com/godotengine/godot (tag 4.8-stable, git ls-remote 2026-12-19)
- https://www.gamingonlinux.com/2026/12/godot-4-8-is-out-with-built-in-3d-trails-and-texture-streaming-to-save-vram/ (2026-12)
- https://80.lv/articles/godot-4-8-is-officially-out (2026-12)
- https://docs.godotengine.org/en/4.7/engine_details/architecture/internal_rendering_architecture.html
- https://forum.godotengine.org/t/is-it-possible-to-bake-lightmapgi-node-using-headless-godot-editor/129607
- https://docs.godotengine.org/en/4.7/tutorials/3d/global_illumination/using_lightmap_gi.html
- https://developer.android.com/google/play/requirements/target-sdk
- https://support.google.com/googleplay/android-developer/answer/11926878
- https://developer.android.com/guide/practices/page-sizes
- https://forum.godotengine.org/t/how-to-target-latest-android-sdk/142631 (UNVERIFIED claim on 4.7 defaults)
- https://www.rustore.ru/developer/blog/google-menyaet-pravila-ustanovki-android-prilozhenij-chto-eto-znachit-dlya-razrabotchikov-rustore
- https://rustore.ru/help/en/developers/publishing-and-verifying-apps/app-publication
- Local captures: scratchpad r_cmp.png, r3_cmp.png (Mobile / Compatibility comparison)
