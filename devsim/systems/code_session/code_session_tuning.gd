class_name CodeSessionTuning
extends Resource
## M01 numbers. The session and its view read them on every use, so panel sliders act at once
## (need_scale and hand/focus at the next hour; need_scale only after R).

@export_group("rules")
@export_range(1, 6, 1) var focus_per_turn := 3
@export_range(2, 6, 1) var hand_size := 4
@export_range(0.5, 2.0, 0.05) var need_scale := 1.0
@export_range(0.0, 1.0, 0.05) var risk_bug_chance := 0.65
@export_range(0.0, 1.0, 0.05) var build_reveal_chance := 0.15
@export_range(0.0, 1.0, 0.05) var debt_bug_chance := 0.35
@export_group("score")
@export_range(0.0, 2.0, 0.25) var unfinished_feature_penalty := 1.0
@export_range(0.0, 2.0, 0.25) var hidden_bug_penalty := 1.0
@export_range(0.0, 2.0, 0.25) var known_bug_penalty := 0.5
@export_range(0.0, 1.0, 0.05) var pay_at_0_stars := 0.3
@export_range(0.5, 2.0, 0.05) var pay_at_5_stars := 1.15
@export_range(0.0, 0.3, 0.01) var early_bonus_per_hour := 0.05
@export_group("feel")
@export_range(10.0, 240.0, 5.0) var type_chars_per_sec := 60.0
@export_range(0.05, 0.6, 0.01) var card_fly_s := 0.18
@export_range(0.1, 1.0, 0.05) var bar_fill_s := 0.35
@export_range(0.0, 24.0, 1.0) var shake_px := 6.0
@export_range(0.0, 60.0, 1.0) var lift_px := 26.0
