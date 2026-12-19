# Technology — Симулятор программиста

<!-- Phase 3 (references/stack.md). ENGINE — one of: godot, godot-mono, unity,
unreal, web, defold, bevy (read by studio.py and envcheck.py). DIMENSION — 2D or 3D
(2.5D with 3D models is 3D); envcheck.py recommends Blender for 3D. -->
ENGINE: godot
ENGINE VERSION: 4.8
DIMENSION: 3D
LANGUAGE: GDScript
PLATFORMS: android

## Decision
- context: stylized 3D first-person sim («Лоу-фай вечер»: toon, ink outline, glow, live screens), Android landscape only; the agent works in a cloud container without a GUI, the user plays APKs on the phone.
- options: Godot 4.8 — text scenes, CLI export and tests, frames via xvfb, free, the Mobile renderer keeps the style (checked) / no SSAO on Mobile, lightmaps bake only in the editor; Unity 6 — asset store, ads/IAP ecosystem / login and license by a human, Unity hosts closed here, YAML scenes, CI-only builds; Defold — small builds / weak 3D, Lua.
- choice and why: Godot 4.8 + GDScript — the user chose Godot in chat; 4.8-stable (2026-12-10) is the latest stable; the look-dev frame on the Mobile renderer matches the art bible.
- consequences: Mobile renderer with fallback to OpenGL; outline = one depth-only full-screen pass (creases, if needed, by inverted hull); AO and bounce light baked (lightmap or vertex colors), not SSAO; CC0 packs (glTF/FBX) recolored to the palette on import; debug APK into the chat for playtests, AAB for a store later; target SDK 36 and 16 KB alignment checked on the first APK.

## Budgets
- 60 fps on a mid-range Android phone in rooms, ≥ 30 fps at the worst moment (office full of staff, city at night).
- ≤ 150 draw calls in rooms, ≤ 250 in the city; ≤ 300k triangles on screen; ≤ 2 real-time shadowed lights, the rest baked or emissive.
- Textures: palette atlases 512–1024 px; screens through SubViewport ≤ 1600×912.
- Memory ≤ 1.2 GB; APK ≤ 150 MB; a location loads ≤ 5 s.
- Test device: the user's phone, Adreno 730 (flagship), 2414×1080 — hello room 60 fps; look-dev room APK 0.2: 60 fps, 99 draw calls, 35k tris in the bookcase view (2026-12-19). Budgets above stay for mid-range phones.

## Project structure
- `core/` — game time and day, saves, input actions, event bus
- `systems/` — one folder per mechanic: session/ (M01), orders/ (M02), deck/ (M03), life/ (M04), shop/ (M06), dialogue/ (M07)…; no rendering
- `view/` — 3D rooms, screens on SubViewport, outline pass, juice; reads state, decides nothing
- `ui/` — HUD, cards, phone, menus; sends intents
- `data/` — tuning and balance in JSON (snippets, orders, clients, prices, energy)
- `content/` — locations, dialogues, story beats
- `assets/` — packs by source (kenney/, kaykit/, quaternius/), fonts, audio
- `scenes/gyms/` — one test scene per mechanic; the game does not import from here
- `debug/`, `tests/` — debug arguments and only the tests code.md allows
