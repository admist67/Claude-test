# Stack — 2026-12-22
- Движок, рендерер, физика заданы брифом. Проверены версия и ограничения.
- Godot 4.8 stable вышел 10.12.2026 (4.8.1 и 4.9 ещё нет): потоковая загрузка мип-уровней в Mobile, встроенный Trail3D. Jolt 5.6.0 — по сборке 4.8 dev 2. Trail3D — кандидат для следов и пыли.
- Terrain3D на Android его авторы называют экспериментальным → рельеф делаем сами: куски с LOD и карта высот.
- Рельеф не отбрасывает тени сам на себя вдали, если дорого: проверять на телефоне.
- Raycast-подвеска: луч обновлять принудительно каждый тик, иначе отстаёт на тик (форум Godot).
Sources: godotengine.org/article/dev-snapshot-godot-4-8-dev-2, alternativeto.net/news/2026/12/godot-4-8-adds-trail3d-streaming-and-xr-development, terrain3d.readthedocs.io/en/latest/docs/mobile_web.html, docs.godotengine.org/en/4.8/tutorials/performance/optimizing_3d_performance.html, forum.godotengine.org/t/raycast-car-suspension/38896
