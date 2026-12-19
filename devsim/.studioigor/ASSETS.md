# Assets — Симулятор программиста

<!-- Phase 5 (references/assets.md). -->

## Inventory
<!-- one line per asset card (references/assets.md): name · category · style · budget · source · status -->
| asset | category | style | budget | source | status |
|---|---|---|---|---|---|
| A001 · Room shell (walls, doorway, window wall) | environment | lavender walls, dark-indigo frames, trim | ≤40 dc room | Kenney Furniture 1.0 + primitives | in look-dev |
| A002 · Desk + chair | hero prop | old writing desk with drawers, indigo office chair | ≤6k tris each | Quaternius Furniture Pack (Mar 2019) | in look-dev (v0.3) |
| A003 · Monitor + live IDE | hero prop / UI | emissive screen, IDE on SubViewport | 1 dc + 1280×730 viewport | own (primitives + ui/ide) | in look-dev |
| A004 · Laptop "Hello, World!" | prop | lavender-grey, small screen | 3 dc | own primitives | in look-dev |
| A005 · Bed | furniture | blue blanket, warm frame, one atlas | 1 dc | KayKit Furniture Bits 1.0 | in look-dev |
| A006 · Bookcase with books, wall shelf, cacti | furniture | the landlord's old bookcase, books inside the model (nothing floats), KayKit cacti and decorated shelf | ≤14 dc | Quaternius Furniture Pack (Mar 2019) + KayKit Furniture Bits | in look-dev (v0.3) |
| A007 · Desk clutter (lamp, keyboard, mouse, mug, papers, notes) | props | KayKit table lamp with a glowing shade (kaykit_glow), notes with text | ≤12 dc | KayKit + Kenney + own | in look-dev (v0.3) |
| A008 · Rug, moving boxes, coat rack | props | terracotta/mustard, cardboard | ≤10 dc | Kenney Furniture 1.0 | in look-dev |
| A009 · Палыч (neighbour) | NPC | grey hair, brown shirt, idle clip | 1 skinned mesh, 11 clips | Quaternius Animated Men 2019 | in look-dev |
| A010 · Night city behind the window | environment | 8th-floor view: KayKit houses with per-window lights, procedural panel blocks and towers, TV tower, bridge with car lights, street lamps, sky with moon, stars, clouds | ≈8 dc, ≈37k tris | KayKit City Builder Bits + own shaders (tools/build_city.gd) | in look-dev (v0.3) |
| A011 · Mug steam | VFX | soft warm-white wisps | 14 particles | own GPUParticles3D | in look-dev |
| A012 · Fairy lights | VFX / light | warm twinkle | 13 bulbs + 2 omni | own shader | in look-dev |
| A013 · HUD room + code-session layer | UI | #141830 panels, Nunito, mint = tap | — | own (ui/hud_mock.gd) | mock |

## Strategy by category
| category | source (pack / Blender / procedural / generation / user) | why | status |
|---|---|---|---|
| Interiors (flat, office, café) | Kenney Furniture 1.0 + KayKit Furniture/Restaurant Bits | CC0, same chunky shape, recolor by material name/atlas on import | agreed |
| City and streets | KayKit City Builder + Quaternius Modular Street/Suburban/Buildings + our sky shader | reachable on GitHub, low-poly, one style | agreed (night view built, v0.3) |
| People | Quaternius Animated Men/Women 2019 + Posed Background Characters, recolored per NPC | built-in clips (idle/walk/run/sit-like), CC0 | agreed |
| Screens, IDE, phone, UI | own code (SubViewport UI, shaders) | the game's core look, nothing to buy | agreed |
| Sky, VFX, light | own shaders and particles | signature techniques of the art bible | agreed |
| Gaps (props no pack has) | Blender scripts (tools/blender, palette atlas) | exact fit to the palette | plan |
| SFX | procedural first (generated in Python), CC0 packs if a host is opened | audio hosts are blocked here | plan |
| Music | own procedural lo-fi (made in the project) | user chose: no licenses, no blocked hosts | agreed |

## Conventions
- Units meters, Y up, pivot at the bottom center, front −Z; done by the import script, so a placed
  instance has scale 1 unless it is a deliberate size variant.
- Paths: `assets/<pack>/` (kenney_furniture, kaykit_furniture, quaternius_people), ASCII names without
  spaces; sources that must not be imported in `art/` (`art/.gdignore`).
- Import: `importer_defaults/scene` → `tools/import/fit_pack_model.gd`; rules per pack and per file in
  `data/import_packs.json` (scale, material → palette key, `collide`, `no_shadow`, looping clips).
  After editing the rules: delete `.godot/imported/<file>-*` and run `godot --headless --import`.
- Materials: `assets/materials/<key>.tres` written by `tools/palette.py` from `data/palette.json`
  (toon diffuse, no specular, roughness 0.5); KayKit uses one recolored atlas material.
- Color variants of one model: copy the source file (`booksB.fbx`) with its own map.
- Budgets per room (TECH.md): ≤150 draw calls, ≤300k tris, ≤2 shadowed lights; furniture ≤1.5k tris.
- Collisions: box from the model's bounds for furniture (`collide`), hand-placed boxes for room shells.
- Fonts: Nunito 800/900 → fallback JetBrains Mono Bold; no ★ glyph (draw stars).

## Requests to the user
- none (music: own procedural lo-fi, decided 2026-12-19)

## License registry
| asset / pack | source (URL) | license | author | path | attribution |
|---|---|---|---|---|---|
| Furniture Pack 1.0 (walls, doorway, boxes, rug, coat rack, keyboard, mouse) | https://kenney.nl (mirror: github.com/beep2bleep/freeassetsbykenneynlandquaternius) | CC0 1.0 | Kenney | assets/kenney_furniture/ (License.txt) | not required (credit "Kenney" in titles) |
| KayKit Furniture Bits 1.0 (bed, table lamp, cacti, decorated wall shelf, atlas) | https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0 | CC0 1.0 | Kay Lousberg | assets/kaykit_furniture/ (License.txt); original atlas art/packs/ | not required |
| KayKit City Builder Bits 1.0 (houses A–H, road, street lamp, cars, atlas) | https://github.com/KayKit-Game-Assets/KayKit-City-Builder-Bits-1.0 | CC0 1.0 | Kay Lousberg | assets/kaykit_city/ (License.txt) | not required |
| Furniture Pack (March 2019): bookcase with books, writing desk, office chair | https://quaternius.com (mirror: github.com/beep2bleep/freeassetsbykenneynlandquaternius) | CC0 1.0 | Quaternius | assets/quaternius_furniture/ (License.txt) | not required |
| Animated Men Characters (Feb 2019) | https://quaternius.com (mirror: github.com/beep2bleep/freeassetsbykenneynlandquaternius) | CC0 1.0 | Quaternius | assets/quaternius_people/ (License.txt) | not required |
| Nunito 800/900 (UI font) | https://fonts.google.com/specimen/Nunito | OFL 1.1 | Vernon Adams et al. | assets/fonts/ (OFL-Nunito.txt) | keep OFL text in the build |
| JetBrains Mono Regular/Bold (code font) | https://github.com/JetBrains/JetBrainsMono | OFL 1.1 | JetBrains | assets/fonts/ (OFL-JetBrainsMono.txt) | keep OFL text in the build |
