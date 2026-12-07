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


func ready_sim():
	var sim = Sim.new()
	sim.chronicle.act = 4
	sim.next_raid_at = 10000
	sim.quests.clear()
	sim.chronicle.grant("aura:region-development", "test")
	sim.resources["wood"] = 5000
	sim.resources["stone"] = 5000
	sim.resources["gold"] = 5000
	sim.units.clear()
	sim.resources["food"] = 0.0
	sim.living.discoveries.assign(["stoneworking", "road_masonry"])
	for key: String in ["10,10", "11,10", "12,10", "13,10", "14,10"]:
		sim.living.cells[key] = {"wear": 1.0, "last": 0.0, "stone": true}
	for state: String in ["scouted", "contested", "secured"]:
		sim.chronicle.set_region("whisperwood", state)
	check(sim.develop_region("whisperwood"), "develop whisperwood")
	return sim


func _run() -> void:
	var sim = ready_sim()
	check(float(sim.threat.get("whisperwood", 0.0)) == 0.0, "held land starts calm")
	for step: int in 610:
		sim.tick(0.1)
	var pressure: float = float(sim.threat["whisperwood"])
	check(pressure > 1.9 and pressure < 2.2, "threat grows about +2 per active minute")
	sim.threat["whisperwood"] = 80.0
	var wood: float = float(sim.resources["wood"])
	var cycle: int = int(sim.elapsed / 60.0)
	for step: int in (cycle + 1) * 600 - int(sim.elapsed * 10.0) + 10:
		sim.tick(0.1)
	check(float(sim.resources["wood"]) == wood + 5, "high threat harasses supply and halves the trickle")
	var patrol = ready_sim()
	patrol.units.clear()
	patrol.resources["food"] = 100.0
	for index: int in 8:
		patrol._add_unit("warrior" if index % 2 == 0 else "archer")
	var crew: Array = []
	for unit: Dictionary in patrol.units:
		crew.append(int(unit["id"]))
	check(patrol.frontier.begin(patrol, "whisperwood", crew), "patrol launches on developed land")
	patrol.threat["whisperwood"] = 60.0
	for index in 3600:
		patrol.frontier.tick(0.05)
		if patrol.frontier.active["status"] != "running":
			break
	check(patrol.frontier.active["status"] == "won", "patrol fights the real battle")
	check(patrol.frontier.settle(patrol), "patrol settles")
	check(float(patrol.threat["whisperwood"]) == 0.0, "victory clears regional threat")
	check(patrol.chronicle.region_state("whisperwood") == "developed", "patrols hold developed land")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(patrol.export_state()))
	var copy = Sim.new()
	check(copy.restore_state(saved), "threat survives reload")
	check(float(copy.threat["whisperwood"]) == 0.0, "cleared threat persists")
	var bad: Dictionary = saved.duplicate(true)
	bad["threat"] = {"whisperwood": 999.0}
	check(not copy.restore_state(bad), "impossible threat is rejected")
	check(copy.export_state()["threat"] == saved["threat"], "corrupt threat cannot mutate live state")
	await test_map()
	finish()


func test_map() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	game.sim = ready_sim()
	game.sim.threat["whisperwood"] = 80.0
	game._open_panel("frontier")
	game._select_frontier_region("whisperwood")
	check(game.frontier_details.text.contains("Threat: 80"), "map reports live regional threat")
	game.free()
	await process_frame


func finish() -> void:
	print("FRONTIER_CONFLICT ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
