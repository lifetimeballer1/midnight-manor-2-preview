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
	sim.chronicle.act = 4
	sim.next_raid_at = 10000
	sim.quests.clear()
	sim.resources["wood"] = 5000
	sim.resources["gold"] = 5000
	for id: String in sim.territories.regions:
		for state: String in ["scouted", "contested", "secured"]:
			sim.chronicle.set_region(id, state)
	check(sim.claim_parcel("parcel:-1,0") and sim.claim_parcel("parcel:5,0"), "west and east parcels claim cleanly")
	check(sim.territories.current_playable_bounds() == Rect2i(-4, 0, 28, 16), "envelope spans both claims")
	var row: Array[Vector2i] = [Vector2i(18, 0), Vector2i(19, 0), Vector2i(20, 0), Vector2i(21, 0)]
	check(sim.build_row_reason("wall", row).is_empty(), "rows preview across the old boundary")
	check(sim.build_row("wall", row), "wall row builds across the old boundary")
	sim._spawn_raid()
	var bounds: Rect2i = sim.territories.current_playable_bounds()
	var inside: bool = not sim.enemies.is_empty()
	for enemy: Dictionary in sim.enemies:
		inside = inside and float(enemy["x"]) >= bounds.position.x and float(enemy["x"]) <= bounds.end.x and float(enemy["y"]) >= bounds.position.y and float(enemy["y"]) <= bounds.end.y
	check(inside, "raid ingress spawns from the live envelope, not fixed strips")
	sim.enemies.clear()
	sim.raid_active = false
	sim.raid_warning = false
	var unit: int = int(sim.units[0]["id"])
	check(sim.order_unit(unit, -3.5, 0.5), "expanded negative tiles accept orders")
	var arrived: bool = false
	for step: int in 400:
		sim.tick(0.1)
		if sim.get_unit(unit)["order"].is_empty():
			arrived = true
			break
	check(arrived, "villagers physically walk into claimed land")
	await test_scene()
	finish()


func test_scene() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	game.sim.chronicle.act = 4
	game.sim.resources["wood"] = 5000
	game.sim.resources["gold"] = 5000
	for id: String in game.sim.territories.regions:
		for state: String in ["scouted", "contested", "secured"]:
			game.sim.chronicle.set_region(id, state)
	var plates: int = game.ground_parts.size()
	game._claim_parcel("parcel:-1,0")
	check(game.grid_bounds == Rect2i(-4, 0, 24, 16), "claiming rebuilds the grid over the new envelope")
	check(game.ground_parts.size() > plates, "claiming extends terrain plates west")
	game._choose_build("wall")
	game.preview_tile = Vector2i(-1, 0)
	game._preview()
	check(not game.confirm_button.disabled, "negative-tile preview confirms instead of tripping the old sentinel")
	var wood: float = float(game.sim.resources["wood"])
	game._confirm_placement()
	check(game.sim.building_at(-1, 0).get("type") == "wall", "UI builds on negative tiles")
	check(float(game.sim.resources["wood"]) < wood, "expanded builds charge real costs")
	game._cancel_placement()
	check(game.preview_tile.x > 9000, "cancel parks the preview outside the world")
	var count: int = game.sim.buildings.size()
	game._confirm_placement()
	check(game.sim.buildings.size() == count, "confirming without a preview builds nothing")
	game.free()
	await process_frame


func finish() -> void:
	print("PHYSICAL_EXPANSION ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
