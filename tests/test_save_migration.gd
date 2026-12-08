extends SceneTree
## Save-migration suite: every payload era (v1-v5) must restore into the
## current game without losing the village, old content must be re-derived
## (act, unlocks, stone), v5-only fields must backfill, and corrupt saves
## must be rejected without mutating the live village. Also covers the
## on-disk save/load contract (backup rotation, corrupt primary falls back
## to .bak, saving over a corrupt file is refused with the original kept).
##
## Run:
##   godot --headless --path . --script res://tests/test_save_migration.gd -- --no-save

const Sim = preload("res://scripts/game/village_sim.gd")
var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, text: String) -> void:
	checks += 1
	if not value:
		failures.append(text)
		printerr("FAIL ", text)


func finish() -> void:
	if failures.is_empty():
		print("SAVE_MIGRATION PASS checks=%d failures=0" % checks)
		quit(0)
	else:
		print("SAVE_MIGRATION FAIL checks=%d failures=%d" % [checks, failures.size()])
		quit(1)


func _restored(payload: Dictionary):
	var sim = Sim.new()
	sim.restore_state(JSON.parse_string(JSON.stringify(payload)))
	return sim


func _same_resources(a: Dictionary, b: Dictionary) -> bool:
	# restore_state zero-fills any storageBase resource the payload lacks,
	# so compare values with missing keys read as 0 (and invented keys
	# must be exactly that zero-fill, never granted stock).
	var keys: Dictionary = {}
	for key in a:
		keys[key] = true
	for key in b:
		keys[key] = true
	for key in keys:
		if float(a.get(key, 0.0)) != float(b.get(key, 0.0)):
			return false
	return true


func _core_equal(a: Dictionary, b: Dictionary) -> bool:
	return _same_resources(a["resources"], b["resources"]) \
		and int(a["elapsed"]) == int(b["elapsed"]) \
		and a["buildings"].size() == b["buildings"].size() \
		and a["units"].size() == b["units"].size() \
		and a["completed_quests"] == b["completed_quests"]


func _act_one_quests(sim) -> Array:
	var ids: Array = []
	for quest: Dictionary in sim.quests:
		if int(quest["act"]) == 1:
			ids.append(str(quest["id"]))
	return ids


func _run() -> void:
	var base_sim = Sim.new()
	var base: Dictionary = base_sim.export_state()
	check(int(base["version"]) == 5, "fresh export is v5")

	# --- v5 round-trip -------------------------------------------------------
	var v5 = _restored(base)
	check(_core_equal(v5.export_state(), base), "v5 export restores core village state")

	# --- v4 era: territories/exploration/outpost_paid/threat backfilled -----
	var v4: Dictionary = base.duplicate(true)
	v4["version"] = 4
	v4.erase("territories")
	v4.erase("exploration")
	v4.erase("outpost_paid")
	v4.erase("threat")
	v4["chronicle"]["regions"]["whisperwood"] = "secured"
	var from_v4 = _restored(v4)
	var v4_out: Dictionary = from_v4.export_state()
	check(int(v4_out["version"]) == 5, "v4 payload migrates to v5")
	check(from_v4.territories.region_state("whisperwood") == "secured",
		"v4 chronicle regions carry into territories")
	check(v4_out["exploration"] is Dictionary, "v4 migration backfills exploration")
	check(v4_out["outpost_paid"].is_empty() and v4_out["threat"].is_empty(),
		"v4 migration backfills outpost_paid and threat as empty")
	check(_core_equal(v4_out, base), "v4 migration preserves the village")

	# --- v3 era: needs/frontier defaults added, chronicle kept ---------------
	var v3: Dictionary = base.duplicate(true)
	v3["version"] = 3
	v3.erase("territories")
	v3.erase("exploration")
	v3.erase("outpost_paid")
	v3.erase("threat")
	v3.erase("needs")
	v3.erase("frontier")
	var from_v3 = _restored(v3)
	var v3_out: Dictionary = from_v3.export_state()
	check(int(v3_out["version"]) == 5, "v3 payload migrates to v5")
	check(v3_out["needs"] is Dictionary and v3_out["frontier"] is Dictionary,
		"v3 migration adds needs and frontier defaults")
	check(_core_equal(v3_out, base), "v3 migration preserves the village")

	# --- v2 era: no Chronicle; act + unlocks derived from completed quests ---
	var act_one: Array = _act_one_quests(base_sim)
	check(not act_one.is_empty(), "fixture has Act I quests to derive from")
	var v2: Dictionary = base.duplicate(true)
	v2["version"] = 2
	v2.erase("chronicle")
	v2.erase("territories")
	v2.erase("exploration")
	v2.erase("outpost_paid")
	v2.erase("threat")
	v2.erase("needs")
	v2.erase("frontier")
	v2.erase("quest_progress")
	v2.erase("optional_won")
	v2.erase("raid_stats")
	v2["completed_quests"] = act_one.duplicate()
	v2["resources"].erase("stone")
	var from_v2 = _restored(v2)
	check(int(from_v2.chronicle.act) == 2, "v2 act derived from completed quests")
	check(from_v2.resources.get("stone", -1.0) == 0.0, "v2 migration starts stone at zero")
	check(from_v2.completed_quests.size() == act_one.size(), "v2 completed quests preserved")
	var granted: bool = false
	for quest: Dictionary in base_sim.quests:
		if act_one.has(str(quest["id"])):
			for key in ["introduces", "unlocks"]:
				for gid: Variant in quest.get(key, []):
					if from_v2.chronicle.unlocked.has(str(gid)):
						granted = true
	check(granted, "v2 migration re-derives unlocks from finished quests")
	check(int(from_v2.export_state()["version"]) == 5, "v2 migration exports v5")

	# --- v1 era: no Living section either -------------------------------------
	var v1: Dictionary = v2.duplicate(true)
	v1["version"] = 1
	v1.erase("living")
	var from_v1 = _restored(v1)
	check(int(from_v1.chronicle.act) == 2, "v1 act derived from completed quests")
	check(from_v1.export_state()["living"] is Dictionary, "v1 migration adds living defaults")
	check(_core_equal(from_v1.export_state(), from_v2.export_state()),
		"v1 and v2 migrations converge on the same village")

	# --- invalid versions rejected --------------------------------------------
	for bad_version: Variant in [0, 6, 2.5]:
		var bad: Dictionary = base.duplicate(true)
		bad["version"] = bad_version
		var probe = Sim.new()
		check(not probe.restore_state(JSON.parse_string(JSON.stringify(bad))),
			"version %s rejected" % str(bad_version))
	var no_version: Dictionary = base.duplicate(true)
	no_version.erase("version")
	var probe_nv = Sim.new()
	check(not probe_nv.restore_state(JSON.parse_string(JSON.stringify(no_version))),
		"missing version rejected instead of guessed")

	# --- v5 with a later field stripped backfills instead of rejecting --------
	var stripped: Dictionary = base.duplicate(true)
	stripped.erase("exploration")
	stripped.erase("outpost_paid")
	stripped.erase("threat")
	var from_stripped = _restored(stripped)
	check(from_stripped.export_state()["exploration"] is Dictionary,
		"v5 without exploration backfills a default instead of rejecting")

	# --- corrupt saves rejected atomically -------------------------------------
	var target = _restored(base)
	var snapshot: Dictionary = target.export_state()
	var corrupt_wood: Dictionary = base.duplicate(true)
	corrupt_wood["resources"]["wood"] = -5.0
	check(not target.restore_state(JSON.parse_string(JSON.stringify(corrupt_wood))),
		"negative resource payload rejected")
	check(_core_equal(target.export_state(), snapshot), "rejected payload leaves village untouched (resources)")
	var corrupt_building: Dictionary = base.duplicate(true)
	corrupt_building["buildings"][0]["type"] = "no_such_building"
	check(not target.restore_state(JSON.parse_string(JSON.stringify(corrupt_building))),
		"unknown building type rejected")
	check(_core_equal(target.export_state(), snapshot), "rejected payload leaves village untouched (buildings)")
	var corrupt_raid: Dictionary = base.duplicate(true)
	corrupt_raid["raid_active"] = true
	corrupt_raid["raid_warning"] = true
	check(not target.restore_state(JSON.parse_string(JSON.stringify(corrupt_raid))),
		"raid_active and raid_warning together rejected")
	var corrupt_quest: Dictionary = base.duplicate(true)
	corrupt_quest["completed_quests"].append("no_such_quest")
	check(not target.restore_state(JSON.parse_string(JSON.stringify(corrupt_quest))),
		"unknown completed quest rejected")
	check(_core_equal(target.export_state(), snapshot), "all rejections leave the live village untouched")

	# --- on-disk save / load contract -------------------------------------------
	var path := "user://test-save-migration.json"
	for leftover in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(leftover):
			DirAccess.remove_absolute(leftover)
	var writer = _restored(base)
	check(writer.save_game(path), "save_game writes a new save")
	var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(on_disk is Dictionary and int(on_disk["version"]) == 5, "saved file is a v5 payload")
	var reader = Sim.new()
	check(reader.load_game(path), "load_game restores the saved village")
	check(_same_resources(reader.resources, writer.resources), "disk round-trip preserves resources")

	var first_wood: float = float(writer.resources["wood"])
	writer.resources["wood"] = first_wood + 10.0
	check(writer.save_game(path), "second save_game succeeds")
	check(FileAccess.file_exists(path + ".bak"), "second save rotates a .bak backup")
	var bak: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".bak"))
	check(bak is Dictionary and float(bak["resources"]["wood"]) == first_wood,
		"backup holds the previous save")

	var garbage := FileAccess.open(path, FileAccess.WRITE)
	garbage.store_string("{not json")
	garbage.close()
	var rescued = Sim.new()
	check(rescued.load_game(path), "load_game falls back to .bak when primary is corrupt")
	check(float(rescued.resources["wood"]) == first_wood, "backup restore returns the previous village")

	var blocked_path := "user://test-save-migration-blocked.json"
	var blocked := FileAccess.open(blocked_path, FileAccess.WRITE)
	blocked.store_string("garbage-original")
	blocked.close()
	check(not writer.save_game(blocked_path), "save_game refuses to overwrite a corrupt existing save")
	check(FileAccess.get_file_as_string(blocked_path) == "garbage-original",
		"refused save leaves the original bytes untouched")
	for leftover in [path, path + ".bak", path + ".tmp", blocked_path]:
		if FileAccess.file_exists(leftover):
			DirAccess.remove_absolute(leftover)

	finish()
