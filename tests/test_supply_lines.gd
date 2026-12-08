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
	sim.units.clear()
	sim.resources["food"] = 0.0
	return sim


func develop(sim, region: String) -> void:
	for state: String in ["scouted", "contested", "secured"]:
		sim.chronicle.set_region(region, state)
	check(sim.develop_region(region), "develop " + region)


func _run() -> void:
	var sim = ready_sim()
	check(sim.supply_state("whisperwood") == "CUT OFF", "undeveloped regions report no line")
	var undeveloped: Dictionary = sim.supply_readout("whisperwood")
	check(float(undeveloped["multiplier"]) == 0.0 and (undeveloped["yield_per_minute"] as Dictionary).is_empty(), "readout for undeveloped regions pays nothing")
	develop(sim, "whisperwood")
	check(sim.supply_state("whisperwood") == "STRAINED", "developed outposts start strained without roads")
	var strained: Dictionary = sim.supply_readout("whisperwood")
	check(float(strained["multiplier"]) == 0.5 and float(strained["yield_per_minute"]["wood"]) == 5.0, "strained readout shows the halved effective yield")
	check(int(strained["paved_roads"]) == 0, "strained readout counts zero paved roads")
	var wood: float = float(sim.resources["wood"])
	for step: int in 610:
		sim.tick(0.1)
	check(float(sim.resources["wood"]) == wood + 5, "strained lines pay half yield")
	sim.living.discoveries.assign(["stoneworking", "road_masonry"])
	for key: String in ["10,10", "11,10", "12,10", "13,10", "14,10"]:
		sim.living.cells[key] = {"wear": 1.0, "last": sim.elapsed, "stone": true}
	check(sim.supply_state("whisperwood") == "CONNECTED", "masonry plus paving connects the line")
	var connected: Dictionary = sim.supply_readout("whisperwood")
	check(float(connected["multiplier"]) == 1.0 and float(connected["yield_per_minute"]["wood"]) == 10.0, "connected readout shows the full effective yield")
	check(int(connected["paved_roads"]) == 5, "connected readout counts the five paved roads")
	sim.threat["whisperwood"] = 70.0
	var threatened: Dictionary = sim.supply_readout("whisperwood")
	check(float(threatened["multiplier"]) == 0.5 and float(threatened["yield_per_minute"]["wood"]) == 5.0, "readout halves yield at threat 70 before any payout tick")
	sim.threat["whisperwood"] = 0.0
	wood = float(sim.resources["wood"])
	for step: int in 600:
		sim.tick(0.1)
	check(float(sim.resources["wood"]) == wood + 10, "connected lines pay full yield")
	sim.raid_warning = true
	wood = float(sim.resources["wood"])
	for step: int in 610:
		sim.tick(0.1)
	check(sim.supply_state("whisperwood") == "CUT OFF", "alarms cut the line")
	var cut: Dictionary = sim.supply_readout("whisperwood")
	check(float(cut["multiplier"]) == 0.0 and float(cut["yield_per_minute"]["wood"]) == 0.0, "cut readout shows zero effective yield during alarms")
	check(float(sim.resources["wood"]) == wood, "cut lines pay nothing")
	sim.raid_warning = false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.export_state()))
	var copy = Sim.new()
	check(copy.restore_state(saved), "supply states survive reload")
	check(copy.supply_state("whisperwood") == "CONNECTED", "restored roads restore the line")
	await test_cart()
	finish()


func test_cart() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	check(not is_instance_valid(game.supply_cart) or not game.supply_cart.visible, "no cart without a connected outpost")
	game.sim.chronicle.act = 4
	game.sim.chronicle.grant("aura:region-development", "test")
	game.sim.resources["wood"] = 5000
	game.sim.resources["stone"] = 5000
	game.sim.living.discoveries.assign(["stoneworking", "road_masonry"])
	for key: String in ["10,10", "11,10", "12,10", "13,10", "14,10"]:
		game.sim.living.cells[key] = {"wear": 1.0, "last": game.sim.elapsed, "stone": true}
	for state: String in ["scouted", "contested", "secured"]:
		game.sim.chronicle.set_region("whisperwood", state)
	game.sim.develop_region("whisperwood")
	game._update_supply_cart(0.5)
	check(is_instance_valid(game.supply_cart) and game.supply_cart.visible, "a connected line rolls one capped cart")
	var at: Vector3 = game.supply_cart.position
	game._update_supply_cart(0.5)
	check(game.supply_cart.position != at, "the cart travels while the village runs")
	game.sim.raid_warning = true
	game._update_supply_cart(0.5)
	check(not game.supply_cart.visible, "alarms hide the cart with the line cut")
	game.free()
	await process_frame


func finish() -> void:
	print("SUPPLY_LINES ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
