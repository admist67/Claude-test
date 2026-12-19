# Research — assets and pipeline (phase 5)

Date: 2026-12-19. Target: Godot 4.8, Mobile renderer, Android (Adreno 730 tested; budgets for mid-range).

## Sources checked
- Official KayKit repos on GitHub, all git-clonable from this cloud session:
  github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0, -Restaurant-Bits-1.0, -City-Builder-Bits-1.0,
  -Prototype-Bits-1.0, -Space-Base-Bits-1.0, -Character-Pack-Adventures-1.0. CC0, Kay Lousberg.
  Each ships gltf/fbx/obj plus one gradient atlas `*_texture.png` (1024², ~20 color cells).
- Kenney: kenney.nl is blocked here. Mirror github.com/beep2bleep/freeassetsbykenneynlandquaternius
  has "Kenny NL Assets/Furniture Pack (1.0)" (FBX, License.txt CC0), plus Castle, Dungeon, Platformer,
  Racing, Space kits, cars, RPGurbanPack, animalPackRedux. KenneyNL/Starter-Kit-City-Builder and
  Starter-Kit-FPS exist on GitHub too.
- Quaternius: quaternius.com blocked. Same mirror: "FreeModels by Quaternius[Patreon]" — Animated Men /
  Women Characters (Feb 2019, FBX with 11 clips: Idle, Walk, Run, …), Posed Background Characters,
  Furniture packs (2016–2019), Modular Street, Suburban 1–2, Buildings, Vehicles. License.txt: CC0.
- Blocked hosts (proxy): kenney.nl, poly.pizza, polyhaven (api/dl), ambientcg, openverse, quaternius.com,
  itch.io, opengameart, Google Drive. They would add newer Kenney kits and CC0 audio; not needed for the
  look-dev. Ask to open them only on a concrete need (music/SFX packs).
- Clone tip: the mirror is huge — `git clone --depth 1 --filter=blob:none --no-checkout`, then
  `git show HEAD:<path>` per file; a full blobless clone hangs. GitHub archive/codeload URLs of
  non-scoped repos are refused: always `git clone`.

## Findings
- Shape fit (the art bible's "soft low-poly, chunky"): Kenney Furniture + KayKit Furniture + Quaternius
  people sit together without fixes once recolored; detail density is close.
- Kenney FBX color by material name (wood, woodDark, metal, metalDark, metalMedium, carpet*, plant, lamp,
  glass, _defaultMat). Quaternius FBX: Skin, Eyes, Hair, Shirt, Pants. KayKit: one material + atlas.
- Godot 4.8 imports FBX via ufbx without Blender; units come out in "pack units": Kenney ×0.2,
  KayKit furniture ×0.72, Quaternius people ×0.355 give real meters (desk 0.77 m, man 1.72 m).
- Recolor on import works: an EditorScenePostImport script set as `importer_defaults/scene` in
  project.godot fits every model (meters, bottom-center pivot, palette materials, box collider, looping
  clips). Materials stay external `.tres`, so a palette change needs no reimport.
- KayKit atlas recolor: per-cell fill with the palette color keeping 55% of the original gradient
  (numpy, tools/palette.py) — one material for the whole pack.
- Variants of one model (two book colorings) = a copy of the source file with its own material map.
- Glyphs: Nunito lacks ★ ☆ ▶ → ● ○ ✓; JetBrains Mono has all but ★ ☆. Fallback chain Nunito →
  JetBrains Mono Bold; stars are drawn as polygons. Do not rely on the container's DejaVu fallback:
  the phone has none of it.
- Mobile renderer: no SSAO/SDFGI; omni shadows in dual paraboloid; a thin wall joint leaks a shadowed
  omni onto the next room's ceiling — fixed with `light_cull_mask` + a visual layer for the ceiling.
- Look-dev cost: 150 draw calls, 39k triangles in the widest room view (budget ≤150 dc). Next lever if
  mid-range phones struggle: merge static props per room into one mesh, or move furniture to the
  KayKit-style single atlas material.

## What it changes
- Strategy: packs first (Kenney/KayKit/Quaternius from GitHub), recolored on import; our own code for
  screens, UI, sky, VFX; Blender only for gaps (props no pack has).
- Conventions and the import rules live in data/import_packs.json and data/palette.json.
- Music/SFX: no reachable CC0 audio host right now — decision for the user (see ASSETS.md requests).
