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


func develop(sim, region: String) -> bool:
	for state: String in ["scouted", "contested", "secured"]:
		sim.chronicle.set_region(region, state)
	return sim.develop_region(region)


func _run() -> void:
	var sim = Sim.new()
	sim.chronicle.act = 4
	sim.next_raid_at = 10000
	sim.quests.clear()
	sim.chronicle.grant("aura:region-development", "test")
	sim.resources["wood"] = 5000
	sim.resources["stone"] = 5000
	sim.living.discoveries.assign(["stoneworking", "road_masonry"])
	for key: String in ["10,10", "11,10", "12,10", "13,10", "14,10"]:
		sim.living.cells[key] = {"wear": 1.0, "last": 0.0, "stone": true}
	check(sim.supply_state("whisperwood") == "CUT OFF", "undeveloped regions have no supply line")
	check(develop(sim, "whisperwood"), "existing development command works")
	check(sim.supply_state("whisperwood") == "CONNECTED", "masonry plus five paved roads connects the outpost")
	sim.units.clear()
	sim.resources["food"] = 0.0
	var wood: float = float(sim.resources["wood"])
	for step: int in 610:
		sim.tick(0.1)
	check(float(sim.resources["wood"]) == wood + 10, "developed Whisperwood pays one bounded wood trickle")
	check(sim.outpost_paid.get("whisperwood") == 1, "payout cycles persist against replays")
	var food: float = float(sim.resources["food"])
	for step: int in 600:
		sim.tick(0.1)
	check(float(sim.resources["food"]) == food, "unsecured regions pay nothing")
	check(develop(sim, "dawnfields"), "second region develops")
	for step: int in 600:
		sim.tick(0.1)
	check(float(sim.resources["food"]) == food + 12, "each developed region pays its own yield")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.export_state()))
	var copy = Sim.new()
	check(copy.restore_state(saved), "outpost ledger survives reload")
	var wood_copy: float = float(copy.resources["wood"])
	var food_copy: float = float(copy.resources["food"])
	for step: int in 50:
		sim.tick(0.1)
		copy.tick(0.1)
	check(float(copy.resources["wood"]) == wood_copy and float(copy.resources["food"]) == food_copy, "reload cannot replay settled payouts")
	check(float(sim.resources["wood"]) == float(copy.resources["wood"]), "original and restored ledgers stay in lockstep")
	var bad: Dictionary = saved.duplicate(true)
	bad["outpost_paid"] = {"whisperwood": 9999}
	check(not copy.restore_state(bad), "future-dated payout ledger is rejected")
	check(copy.export_state()["outpost_paid"] == saved["outpost_paid"], "corrupt ledger cannot mutate live state")
	await test_views()
	finish()


func test_views() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	game.sim.chronicle.act = 4
	game.sim.chronicle.grant("aura:region-development", "test")
	game.sim.resources["wood"] = 5000
	game.sim.resources["stone"] = 5000
	for state: String in ["scouted", "contested", "secured"]:
		game.sim.chronicle.set_region("whisperwood", state)
	game.sim.develop_region("whisperwood")
	check(game.world_view.sync(game.sim.territories, ["whisperwood"]), "developed region loads a view")
	var view: Node3D = game.world_view.loaded["whisperwood"]
	check(view.get_node_or_null("Outpost") != null, "developed view carries a visible outpost")
	check(view.find_children("*", "AnimationPlayer", true, false).is_empty(), "outposts add scenery, never population")
	game._open_panel("frontier")
	game._select_frontier_region("whisperwood")
	check(game.frontier_details.text.contains("Outpost"), "map advertises the outpost yield")
	game.free()
	await process_frame


func finish() -> void:
	print("REGION_OUTPOSTS ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
