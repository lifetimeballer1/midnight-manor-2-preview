extends SceneTree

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


func _run() -> void:
	var sim = Sim.new()
	check(sim.get("territories") != null, "simulation exposes one persistent territory authority")
	if sim.get("territories") == null:
		finish()
		return
	var world = sim.territories
	check(world.current_playable_bounds() == Rect2i(0, 0, 20, 16), "starter Manor remains exactly 20x16")
	check(world.world_bounds == Rect2i(-16, -14, 52, 44), "macro world has an explicit legacy-local coordinate mapping")
	check(world.to_macro(Vector2i(9, 7)) == Vector2i(25, 21) and world.to_local(Vector2i(25, 21)) == Vector2i(9, 7), "coordinate conversion leaves original hall coordinates unchanged")
	check(world.is_tile_inside_world(Vector2i(-1, -1)) and not world.is_tile_inside_world(Vector2i(36, 0)), "world bounds permit north/west land but reject beyond the macro world")
	check(not world.is_tile_buildable(Vector2i(20, 0)) and not sim.build_reason("farm", 20, 0).is_empty(), "unclaimed land cannot receive buildings")
	check(not sim.build_reason("farm", 4294967296, 0).is_empty(), "oversized live placement coordinates cannot wrap into the Manor")
	check(world.territory_for_tile(Vector2i(9, 7)) == "manor", "original buildings belong to the starter Manor")
	check(world.region_data("pale-coast")["world_position"] == Vector2i(49, 40), "Pale Coast uses the existing Chronicle identity and macro position")
	sim.chronicle.act = 4
	for state: String in ["scouted", "contested", "secured"]:
		check(sim.chronicle.set_region("whisperwood", state).is_empty(), "existing Chronicle transitions remain valid")
	check(world.region_state("whisperwood") == "secured" and world.region_owner("whisperwood") == "manor", "Chronicle and territory ownership share one state")
	check(not world.can_unit_enter_tile(world.to_local(Vector2i(46, 10))), "a secured remote region does not become a home navigation domain")

	var original: Dictionary = sim.export_state().duplicate(true)
	check(original["version"] == 5 and original.has("territories"), "new exports use a versioned v5 territory section")
	for version: int in [1, 2, 3, 4]:
		var legacy: Dictionary = original.duplicate(true)
		legacy["version"] = version
		legacy.erase("territories")
		var restored = Sim.new()
		check(restored.restore_state(JSON.parse_string(JSON.stringify(legacy))), "legacy v%d migrates without losing the village" % version)
		check(preserved(restored, original), "v%d migration preserves coordinates, identities and resources" % version)
		check(restored.territories.current_playable_bounds() == Rect2i(0, 0, 20, 16), "v%d migration grants no free expansion" % version)
		check(restored.export_state()["version"] == 5, "v%d migration exports v5" % version)

	# A validated claim fixture exercises the architecture, not a player claim command.
	var expanded: Dictionary = original.duplicate(true)
	for id: String in expanded["territories"]["regions"]:
		expanded["territories"]["regions"][id] = "secured"
		expanded["chronicle"]["regions"][id] = "secured"
	expanded["territories"]["claims"].append("parcel:5,0")
	expanded["territories"]["claims"].append("parcel:-1,0")
	var cached = Sim.new()
	check(cached._cached_route(Vector2i(19, 0), Vector2i(21, 0)).is_empty(), "unclaimed destination caches as unreachable")
	var starter: Dictionary = cached.territories.state()
	cached.territories.restore(expanded["territories"])
	check(cached._cached_route(Vector2i(19, 0), Vector2i(21, 0)).size() == 3, "claim topology invalidates cached unreachable routes")
	cached.territories.restore(starter)
	check(cached._cached_route(Vector2i(19, 0), Vector2i(21, 0)).is_empty(), "removed topology invalidates cached traversable routes")
	check(sim.restore_state(expanded), "connected secured-territory claim fixtures validate")
	check(sim.territories.current_playable_bounds() == Rect2i(-4, 0, 28, 16), "playable envelope grows without authorizing its holes")
	check(sim.build_reason("farm", 20, 0).is_empty() and sim.build_reason("farm", -4, 0).is_empty(), "authorized expanded footprints work on both sides of the old rectangle")
	check(not sim.build_reason("farm", 20, 4).is_empty() and not sim.build_reason("farm", 23, 0).is_empty(), "unclaimed holes and straddling footprints are rejected")
	check(sim._cached_route(Vector2i(19, 0), Vector2i(21, 0), false) == [Vector2i(19, 0), Vector2i(20, 0), Vector2i(21, 0)], "local navigation uses connected claimed land")
	check(sim._cached_route(Vector2i(19, 5), Vector2i(21, 5), false).is_empty(), "navigation cannot cross unclaimed land inside the envelope")
	check(sim.order_unit(int(sim.units[0]["id"]), -3.5, 0.5) and not sim.order_unit(int(sim.units[0]["id"]), 20.5, 4.5), "unit orders accept claimed negative tiles but reject unclaimed tiles")
	check(sim.build("farm", -4, 0), "a real build command accepts an authorized expanded footprint")
	sim.living.discoveries.assign(["stoneworking", "road_masonry"])
	sim.resources["stone"] = 20
	sim.living.cells["21,0"] = {"wear": 1.0, "last": sim.elapsed, "stone": false}
	check(sim.living.pave(sim, Vector2i(21, 0)), "Living paving uses territory authority")
	sim.living.walked(Vector2(20, 4.5), Vector2(21, 4.5), sim.elapsed)
	check(not sim.living.cells.has("20,4"), "unclaimed land receives no trail wear")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.export_state()))
	var roundtrip = Sim.new()
	check(roundtrip.restore_state(saved), "v5 expanded buildings, orders and roads survive JSON")
	check(roundtrip.living.cells["21,0"]["stone"] and preserved(roundtrip, sim.export_state()), "expanded roads and original/new building positions persist")
	check(JSON.parse_string(JSON.stringify(roundtrip.export_state())) == saved, "v5 migration/restore is idempotent")
	var before: Dictionary = roundtrip.export_state().duplicate(true)
	for corrupt: String in ["map", "duplicate", "disconnected", "unknown", "ownership", "mismatch", "optional", "tally", "banner", "building overflow", "unit overflow", "order overflow", "territory array"]:
		var bad: Dictionary = before.duplicate(true)
		match corrupt:
			"map": bad["territories"]["map"] = "other-world"
			"duplicate": bad["territories"]["claims"].append("parcel:5,0")
			"disconnected": bad["territories"]["claims"].append("parcel:7,0")
			"unknown": bad["territories"]["claims"].append("parcel:999,0")
			"ownership":
				for id: String in bad["territories"]["regions"]: bad["territories"]["regions"][id] = "unseen"
				bad["chronicle"]["regions"] = bad["territories"]["regions"].duplicate()
			"mismatch": bad["chronicle"]["regions"]["whisperwood"] = "unseen"
			"optional": bad["optional_won"] = 2
			"tally": bad["raid_stats"]["kills_by"] = []
			"banner": bad["chronicle"]["banners"] = [7]
			"building overflow": bad["buildings"][0]["x"] += 4294967296.0
			"unit overflow": bad["units"][0]["x"] += 4294967296.0
			"order overflow": bad["units"][0]["order"] = [4294967305.5, 10.5]
			"territory array": bad["territories"] = []
		check(not roundtrip.restore_state(bad), "corrupt %s is rejected" % corrupt)
		check(roundtrip.export_state() == before, "corrupt %s cannot partially mutate live state" % corrupt)
		roundtrip.restore_state(before)
	var populated = Sim.new()
	populated.units.clear()
	for index: int in 400: populated._add_unit("farmer")
	var population_copy = Sim.new()
	check(population_copy.restore_state(JSON.parse_string(JSON.stringify(populated.export_state()))) and population_copy.units.size() == 400, "v5 preserves a bounded 400-villager population")
	var dense = Sim.new()
	var dense_world: Dictionary = expanded["territories"].duplicate(true)
	dense_world["claims"].append("parcel:5,1")
	dense.territories.restore(dense_world)
	dense.chronicle.regions = dense_world["regions"].duplicate()
	for y: int in 16:
		for x: int in range(-4, 24):
			if dense.territories.is_tile_buildable(Vector2i(x, y)) and dense.building_at(x, y).is_empty():
				dense.buildings.append(dense._new_building("wall", x, y, false))
	check(dense.buildings.size() > 320, "expanded dense fixture crosses the old building-count ceiling")
	var dense_copy = Sim.new()
	check(dense_copy.restore_state(JSON.parse_string(JSON.stringify(dense.export_state()))), "v5 validates expanded building capacity from territory rather than 320 tiles")
	finish()


func finish() -> void:
	print("TERRITORY_STATE ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)


func preserved(sim, expected: Dictionary) -> bool:
	for resource: String in expected["resources"]:
		if sim.resources.get(resource) != expected["resources"][resource]: return false
	for group: String in ["buildings", "units"]:
		for record: Dictionary in expected[group]:
			var actual: Dictionary = sim.get_building(int(record["id"])) if group == "buildings" else sim.get_unit(int(record["id"]))
			for field: Variant in record:
				if actual.get(field) != record[field]: return false
	return true
