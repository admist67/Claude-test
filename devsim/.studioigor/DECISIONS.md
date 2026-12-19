# Decisions

One line = one decision. `by`: user — the user decided; agent — the agent decided on its own
(the user chose "you decide" or the question wasn't worth their time). A cancelled
decision is not deleted: a new line says "replaces #N".

| # | date | phase | decision | options | by | why |
|---|---|---|---|---|---|---|
| 1 | 2026-12-19 | 0 | project folder: devsim/ inside the Claude-test repo | — | agent | same layout as racing/ and shawarma/: the cloud container is ephemeral, the repo is the durable place |
| 2 | 2026-12-19 | 1 | concept: first-person programmer life sim 'Hello, World!' — freelance → own products → studio → corporation; coding = turn-based sessions with a snippet deck | approve / bolder (AI sidekick + boss clients) / change one thing | user | pitch card approved |
| 3 | 2026-12-19 | 1 | camera: first person for the whole game | grows with the business (FP → director view) / first person throughout / top-down tycoon | user | round 1 |
| 4 | 2026-12-19 | 1 | scale: big — prologue + 4 acts + epilogue, 8–12 h + free mode; one road, your own style → different endings; soft failures | 4 acts / 3 acts / 5 acts | user | rounds 1 and 3 |
| 5 | 2026-12-19 | 1 | setting: our time; custom hero (name, gender); light daily life with burnout; several locations + city map; no real coding knowledge needed; won't do: real-time timers, grind, micromanagement, romance | — | user | rounds 2 and 3 |
| 6 | 2026-12-19 | 1 | tone: warm drama with IT humor; coding mechanic: snippet deck in an 'autocomplete' IDE, tech debt and fatigue as junk cards; working title 'Hello, World!' | — | agent | the user said 'decide yourself'; shown on the pitch card under 'decided myself' |
| 7 | 2026-12-19 | 1 | hooks: Release Night (M10) and Your code lives in the world (M11) approved; 3 a.m. prod outage and pair programming deferred | — | user | signature hooks multiSelect |
| 8 | 2026-12-19 | 2 | assets: objects and map from free open packs (CC0: Kenney, KayKit, Quaternius; Poly Haven if the network opens); our own style comes from light, palette, outline and animations that unify the packs | — | user | user: take objects and map from open sources, own style, nice animations, neat and pretty |
| 9 | 2026-12-19 | 2 | style round 1: rendered 3 directions as frames of the hero's room from CC0 packs (lofi-evening, toy-office, clay-color); realistic clean-sim not rendered — free realistic models and people are weak and heavy for phones, Poly Haven/Steam hosts are closed here | — | agent | the board cannot open on the phone and reference sites are blocked, so own look-dev frames replace downloaded refs |
| 10 | 2026-12-19 | 2 | style R1: chose 'Лоу-фай вечер' (lofi-evening) — two lights: warm = life/people, cold = screens/work | — | user | picked option 1 (recommended) after seeing three frames of the hero's room |
| 11 | 2026-12-19 | 2 | style locked: 'Лоу-фай вечер' — two lights (warm = life/people, cold = screens/work, balance = hero's state), indigo ink outline, living screens, postcard window; mint #7be0b5 reserved for interactive | — | user | after R3 game frames (room at dusk with HUD, code session) the user chose 'Закрепить' |
| 12 | 2026-12-19 | 3 | platforms: Android only (landscape); store chosen later (RuStore / Google Play) | Android \| PC: Windows and Linux \| Browser \| iPhone (iOS) | user | picked 'Android (Рекомендую)' only; PC, browser and iOS not selected |
| 13 | 2026-12-19 | 3 | engine: Godot (GDScript), Mobile renderer with OpenGL fallback | Godot \| Unity 6 | user | chat: «давай всё таки Godot» after the Unity/Godot comparison (Unity hosts closed here, builds would be CI-only) |
| 14 | 2026-12-19 | 3 | engine version: Godot 4.8-stable (released 2026-12-10), move to 4.8.x patches; 4.7.2 stays for the look-dev scene | — | agent | latest stable; texture streaming helps phones; starting on the new minor avoids a migration mid-production |
| 15 | 2026-12-19 | 4 | no editor MCP: work through the Godot CLI, frames from tools/capture.gd under xvfb (lavapipe, Mobile renderer) | — | agent | cloud container without a screen, the user is on a phone; godot-ai needs an open editor and a click in its dock; an MCP added mid-session loads only in a new session and the container is reset |
| 16 | 2026-12-19 | 4 | plain git, no git-lfs | — | agent | each cloud session clones the repo again, LFS objects would be re-downloaded every time (bandwidth quota); LFS auth through the session's git proxy is unverified; CC0 packs are tens of MB |
| 17 | 2026-12-19 | 4 | debug APK: arm64-v8a only, signed by Ubuntu apksigner behind the SDK folder names Godot 4.8 checks; AAB for Google Play later needs the real SDK (dl.google.com) and the gradle build | — | agent | dl.google.com is closed; APK 28 MB instead of ~50 MB; the Play requires 64-bit anyway |
| 18 | 2026-12-19 | 4 | Blender 4.0.2 from Ubuntu for scripted model fixes and light baking | — | agent | download.blender.org is closed; PyPI bpy needs Python 3.11 and has no CLI |
| 19 | 2026-12-19 | 4 | hello APK runs on the user's phone: 60 FPS on the Mobile renderer, GPU Adreno 730 | — | user | answered '60fps, 730' after installing build/hello-world.apk |
| 20 | 2026-12-19 | 5 | assets: pack models are fitted and recolored on import (tools/import/fit_pack_model.gd + data/import_packs.json, palette materials from data/palette.json); the look-dev scene is generated by tools/build_lookdev.gd | — | agent | one rule file per pack keeps every model in meters, bottom-center pivot and the art-bible palette; a palette change needs no reimport |
