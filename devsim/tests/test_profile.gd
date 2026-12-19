extends GutTest
## The save breaks silently: a lost balance or a tutorial shown again is only seen by the player.

const ProfileScript := preload("res://core/profile.gd")
const TMP := "user://test_profile.json"


func test_roundtrip_keeps_balance_and_tutorial() -> void:
	var p: Node = ProfileScript.new()
	p.money = 3600
	p.tutorial_done = true
	p.orders_done = 1
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(JSON.stringify(p.to_dict()))
	f.close()
	var q: Node = ProfileScript.new()
	q.from_dict(ProfileScript.read(TMP))
	assert_eq(q.money, 3600)
	assert_true(q.tutorial_done)
	assert_eq(q.orders_done, 1)
	p.free()
	q.free()


func test_broken_save_starts_a_new_player() -> void:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	var q: Node = ProfileScript.new()
	q.from_dict(ProfileScript.read(TMP))
	assert_eq(q.money, 0)
	assert_false(q.tutorial_done)
	q.free()


func after_all() -> void:
	DirAccess.remove_absolute(TMP)
