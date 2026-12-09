extends SceneTree
## G4 evidence: migrate a REAL player save (v5 on disk) down to each legacy
## payload era and load it through the shipped game's own save/load paths.
## Never writes to the original save path; scratch files use user://.
##
## Run:
##   godot --headless --path . --script res://tests/g4_real_save_migration.gd -- --real-save=<absolute path>
## Prints G4_REAL_SAVE PASS/FAIL; exits non-zero on failure.

const Sim = preload("res://scripts/game/village_sim.gd")
var checks: int = 0
var failures: Array[String] = []
var source_path: String = ""


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--real-save="):
			source_path = argument.trim_prefix("--real-save=")
	_run.call_deferred()


func check(value: bool, text: String) -> void:
	checks += 1
	if not value:
		failures.append(text)
		printerr("FAIL ", text)


func _variant(original: Dictionary, version: int) -> Dictionary:
	var state: Dictionary = JSON.parse_string(JSON.stringify(original))
	state["version"] = version
	if version <= 4:
		for key in ["territories", "exploration", "outpost_paid", "threat"]:
			state.erase(key)
	if version <= 3:
		for key in ["needs", "frontier"]:
			state.erase(key)
	if version <= 2:
		for key in ["chronicle", "quest_progress", "optional_won", "raid_stats"]:
			state.erase(key)
		if state["resources"].has("stone"):
			state["resources"].erase("stone")
	if version <= 1:
		state.erase("living")
	return state


func _same_resources(a: Dictionary, b: Dictionary, ignore_stone: bool = false) -> bool:
	var keys: Dictionary = {}
	for key in a:
		if ignore_stone and key == "stone":
			continue
		keys[key] = true
	for key in b:
		if ignore_stone and key == "stone":
			continue
		keys[key] = true
	for key in keys:
		if float(a.get(key, 0.0)) != float(b.get(key, 0.0)):
			return false
	return true


func _run() -> void:
	if source_path.is_empty() or not FileAccess.file_exists(source_path):
		printerr("FAIL real save not found at ", source_path)
		print("G4_REAL_SAVE FAIL no source save")
		quit(1)
		return
	var source_text: String = FileAccess.get_file_as_string(source_path)
	var original: Variant = JSON.parse_string(source_text)
	check(original is Dictionary and int(original.get("version", 0)) >= 5,
		"source is a real v5+ player save")
	if not original is Dictionary:
		_finish()
		return
	var source_wood: float = float((original as Dictionary)["resources"].get("wood", 0.0))
	var source_buildings: int = (original as Dictionary)["buildings"].size()
	var source_units: int = (original as Dictionary)["units"].size()
	var source_quests: int = (original as Dictionary)["completed_quests"].size()
	var loaded_versions: Array[int] = []
	for version: int in [4, 3, 2, 1]:
		var legacy: Dictionary = _variant(original, version)
		var scratch: String = "user://g4-real-v%d.json" % version
		var temp := FileAccess.open(scratch, FileAccess.WRITE)
		if temp == null:
			check(false, "could not open scratch path for v%d" % version)
			continue
		temp.store_string(JSON.stringify(legacy))
		temp.close()
		var restored = Sim.new()
		var loaded: bool = restored.load_game(scratch)
		check(loaded, "real v%d payload loads through load_game()" % version)
		if not loaded:
			DirAccess.remove_absolute(scratch)
			continue
		var state: Dictionary = restored.export_state()
		check(int(state["version"]) == 5, "real v%d migrates to v5" % version)
		check(state["buildings"].size() == source_buildings, "real v%d preserves %d buildings" % [version, source_buildings])
		check(state["units"].size() == source_units, "real v%d preserves %d units" % [version, source_units])
		check(state["completed_quests"].size() == source_quests, "real v%d preserves %d completed quests" % [version, source_quests])
		var old_era: bool = version <= 2
		check(_same_resources(state["resources"], original["resources"], old_era),
			"real v%d preserves resources (stone excluded for old eras)" % version)
		if old_era:
			check(float(state["resources"].get("stone", -1.0)) == 0.0,
				"real v%d starts stone at zero as designed" % version)
		check(restored.save_game(scratch + ".roundtrip"), "real v%d can be saved back to disk" % version)
		var again = Sim.new()
		check(again.load_game(scratch + ".roundtrip"), "real v%d round-trips through disk" % version)
		loaded_versions.append(version)
		DirAccess.remove_absolute(scratch)
		DirAccess.remove_absolute(scratch + ".roundtrip")
	check(FileAccess.get_file_as_string(source_path) == source_text, "original real save bytes untouched")
	check(loaded_versions.size() == 4, "all four legacy eras migrated")
	print("G4_REAL_SAVE ", "PASS" if failures.is_empty() else "FAIL",
		" checks=", checks, " versions=", JSON.stringify(loaded_versions),
		" source_wood=%.0f" % source_wood)
	_finish()


func _finish() -> void:
	quit(0 if failures.is_empty() else 1)
