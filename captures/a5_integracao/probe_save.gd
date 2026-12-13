extends SceneTree
const WorldSave = preload("res://scripts/world_save.gd")
# A5 save-compat probe: old records (no chops/log_segments) + JSON round-trip
# + full WorldSave snapshot/restore with harvest state.
var failures := 0
func check(cond: bool, label: String) -> void:
	if cond: print("A5SAVE OK: ", label)
	else:
		failures += 1
		print("A5SAVE FAIL: ", label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene := load("res://Main.tscn") as PackedScene
	var world := scene.instantiate()
	root.add_child(world)
	await process_frame
	var forest = world.forest
	var t: Dictionary = {}
	for rec in forest.records:
		if rec.state == "alive" and forest.tree_height(rec) > 5.0:
			t = rec
			break
	check(not t.is_empty(), "found alive tree record")
	# 1. Old-save record: strip A5 keys, chop must work and create notch state.
	t.erase("chops"); t.erase("notch_side"); t.erase("log_segments")
	var pos := Vector3(float(t.x) + 1.0, 0.0, float(t.z))
	var r1: Dictionary = forest.chop(t, pos)
	check(int(r1.chops) == 1 and not bool(r1.felled), "old record chop -> chops=1")
	check(t.has("notch_side"), "notch_side recorded")
	# 2. Save-file round-trip (var_to_bytes, the real SaveFile mechanism).
	var parsed: Dictionary = bytes_to_var(var_to_bytes(t))
	var needed: int = forest.chops_needed(parsed)
	var felled := false
	for i in range(needed + 2):
		var r: Dictionary = forest.chop(parsed, pos)
		if bool(r.felled): felled = true; break
	check(felled, "parsed record fells after needed chops")
	check(int(parsed.get("log_segments", 0)) == 5, "log_segments=5 after fell")
	# 3. Fallen trunk yield contract: fresh trunk = 10, exactly once.
	parsed.state = "fallen"
	var wood: int = forest.take_log(parsed)
	check(wood == 10, "take_log fresh trunk == 10 (got %d)" % wood)
	check(String(parsed.state) == "processed", "state processed after take_log")
	check(forest.take_log(parsed) == 0, "take_log second time == 0")
	# 4. Full WorldSave snapshot -> JSON -> restore into a fresh world.
	t.chops = 2
	var snap: Dictionary = WorldSave.snapshot(world)
	var snap2: Dictionary = bytes_to_var(var_to_bytes(snap))
	check(WorldSave.valid(snap2), "snapshot valid after save-file round-trip")
	var world2 := scene.instantiate()
	root.add_child(world2)
	await process_frame
	WorldSave.restore(world2, snap2)
	await process_frame
	var found := false
	for rec in world2.forest.records:
		if int(rec.get("id", -1)) == int(t.id):
			found = int(rec.get("chops", -1)) == 2
	check(found, "chops=2 persisted through snapshot/restore")
	print("A5SAVE: %d failures" % failures)
	quit(1 if failures else 0)
