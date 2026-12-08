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
	sim.chronicle.grant("aura:region-development", "test")
	sim.resources["wood"] = 5000.0
	sim.resources["gold"] = 5000.0
	sim.resources["stone"] = 5000.0
	for id: String in sim.territories.regions:
		for state: String in ["scouted", "contested", "secured"]:
			sim.chronicle.set_region(id, state)
	check(sim.claim_parcel("parcel:5,0") and sim.claim_parcel("parcel:-1,0"), "stress domain claims two parcels")
	check(sim.develop_region("whisperwood"), "stress domain develops whisperwood")
	sim.units.clear()
	for index: int in 400:
		sim._add_unit(["builder", "farmer", "lumberjack", "miner"][index % 4])
	sim._spawn_raid()
	check(sim.enemies.size() == 2, "stress raid fields its wave")
	for warm: int in 30:
		sim.tick(0.05)
	var samples: Array[float] = []
	for tick: int in 200:
		var start: int = Time.get_ticks_usec()
		sim.tick(0.05)
		samples.append(float(Time.get_ticks_usec() - start) / 1000.0)
	samples.sort()
	var worst_tick: float = samples.back()
	var p95: float = samples[mini(189, samples.size() - 1)]
	var route_start: int = Time.get_ticks_usec()
	for index: int in 300:
		sim._cached_route(Vector2i(19, 10), Vector2i(-3, 2), false)
	var route_ms: float = float(Time.get_ticks_usec() - route_start) / 1000.0 / 300.0
	check(p95 < 30.0, "200 mixed ticks stay within a 30ms p95 budget")
	check(worst_tick < 100.0, "no pathological single-tick stall under stress")
	check(route_ms < 5.0, "memoized cross-domain routes average under 5ms")
	check(sim.route_cache.size() <= 161, "route memo stays bounded under churn")
	check(sim.threat.get("whisperwood", 0.0) > 0.0, "stress advances regional threat")
	check(sim.territories.current_playable_bounds() == Rect2i(-4, 0, 28, 16), "stress keeps the claimed envelope")
	print("FRONTIER_STRESS p95_tick_ms=%.2f worst_tick_ms=%.2f avg_route_ms=%.3f cache=%d units=%d enemies=%d" % [p95, worst_tick, route_ms, sim.route_cache.size(), sim.units.size(), sim.enemies.size()])
	await test_nodes()
	finish()


func test_nodes() -> void:
	root.size = Vector2i(1280, 800)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	var baseline: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for id: String in game.sim.territories.regions:
		game.sim.territories.regions[id] = "developed"
	check(game.world_view.sync(game.sim.territories, ["manor", "whisperwood", "dawnfields", "ashfall-march"]), "stress loads the capped view set")
	await process_frame
	var peak: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	check(peak - baseline < 40, "three capped views add fewer than 40 nodes")
	check(not game.world_view.is_processing() and not game.world_view.is_physics_processing(), "view manager stays idle")
	for view: Node in game.world_view.loaded.values():
		check(not view.is_processing() and not view.is_physics_processing(), "region views stay idle")
	check(not game.frontier_map or not game.frontier_map.is_processing(), "map stays idle when open")
	check(game.actors.size() == 5, "remote development never instantiates villagers")
	print("FRONTIER_STRESS_NODES baseline=", baseline, " peak=", peak)
	game.free()
	await process_frame


func finish() -> void:
	print("FRONTIER_STRESS ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
