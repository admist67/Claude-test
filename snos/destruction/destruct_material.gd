class_name DestructMaterial
extends Resource
## How one material carries, breaks, looks and sounds. Values live in materials/destruct/*.tres.

@export var title := ""
@export var density := 1800.0
@export_group("Carrying, kPa")
@export var compression := 250.0
@export var shear := 45.0
@export var tension := 22.0
## How unwilling neighbours are to rest on it: glass fills a hole, it does not hold the wall.
@export var softness := 1.0
## Overloaded piers burst sideways instead of just cracking.
@export var bursts := false
@export_group("Breaking")
## Joules to break one square metre of bond.
@export var toughness := 2500.0
## Joules per cubic metre that turn a lone shard into crumbs.
@export var crumble := 60000.0
## Lone shards smaller than this are crumbs at once, cubic metres.
@export var crumb_volume := 0.0006
## Lone shards bigger than this never crumble.
@export var keep_volume := 0.02
## Seconds an overloaded bond creaks before it gives way.
@export var warning := Vector2(0.25, 1.1)
## How far a shard buckles or a crack opens, metres.
@export var give := 0.004
@export var friction := 0.8
@export var bounce := 0.05
@export_group("Look and sound")
@export var dust := Color(0.6, 0.45, 0.35)
@export var dust_amount := 1.0
@export var chip := &"crumb"
@export var chip_color := Color(0.6, 0.3, 0.2)
@export var hit_sound := &"brick_hit"
@export var break_sound := &"brick_fall"
@export var strain_sound := &"stone_creak"
