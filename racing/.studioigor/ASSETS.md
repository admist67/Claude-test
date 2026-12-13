# Assets — Гонки

<!-- Phase 5 (references/assets.md). -->

## Inventory
<!-- one line per asset card (references/assets.md): name · category · style · budget · source · status -->
| asset | category | style | budget | source | status |
|---|---|---|---|---|---|
| 9 машин (5 для игрока) | машины | low-poly Kenney | ~60 КБ | Car Kit | в игре |
| трибуны, боксы, ограждения, деревья, флаги, щиты | окружение | low-poly Kenney | MultiMesh | Racing Kit | в игре |
| дорога, бордюры, старт | трасса | процедурно | 1 меш | код (track.gd) | в игре |
| мотор, занос, удар | звук | — | 176 КБ | Starter Kit Racing | в игре |
| дым | эффекты | спрайт | 8 КБ | Starter Kit Racing | в игре |

## Strategy by category
| category | source (pack / Blender / procedural / generation / user) | why | status |
|---|---|---|---|
| машины, окружение | паки Kenney CC0 | пользователь: «всё возьми из интернета» | done |
| трасса | процедурно | плавные повороты для дрифта, линия для ботов | done |
| звук | Kenney + процедурно (нитро, музыка — позже) | | in progress |

## Conventions
1 ед. = 1 м; Y вверх; машины смотрят в +Z, масштаб ×1.6; реквизит Racing Kit ×8–13; glb с встроенными текстурами.

## Requests to the user
- none

## License registry
| asset / pack | source (URL) | license | author | path | attribution |
|---|---|---|---|---|---|
| Car Kit 3.1 | github.com/Arslan12216775/kenney_car-kit (зеркало kenney.nl) | CC0 | Kenney | assets/cars | Kenney (необязательно) |
| Racing Kit 2.0 | github.com/JiayuanZhu/SpeedRun (зеркало kenney.nl) | CC0 | Kenney | assets/props | Kenney (необязательно) |
| Starter Kit Racing: звуки, дым | github.com/KenneyNL/Starter-Kit-Racing | MIT / CC0 | Kenney | assets/sfx, assets/fx | лицензия в assets/sfx |
| Nunito | Google Fonts (из Шаурмичной) | OFL | Vernon Adams | assets/fonts | — |
