extends SceneTree
## Workstream 0 baseline: times the per-frame village view costs headless.
## Measures building-view rebuild, actor updates, details updates and the
## supply cart at starter / dense-village scale, plus node counts.
## Rendering (draw calls, GPU frame time) needs a real window and is
## NOT ASSESSED here.
##
## Run:
##   godot --headless --path . --script res://tests/benchmark_village.gd -- --no-save
## Prints BENCH lines; exits 0.

const ROUNDS := 5

var game
var sim


func _initialize() -> void:
	_run.call_deferred()


func _stats(samples: Array[float]) -> Dictionary:
	samples.sort()
	var total: float = 0.0
	for value in samples:
		total += value
	return {
		"p50": samples[int(samples.size() * 0.5)],
		"p95": samples[mini(samples.size() - 1, int(samples.size() * 0.95))],
		"max": samples[samples.size() - 1],
		"avg": total / float(samples.size()),
	}


func _line(label: String, samples: Array[float], extra: String = "") -> void:
	var s: Dictionary = _stats(samples)
	print("BENCH %-28s p50=%6.2fms p95=%6.2fms max=%6.2fms avg=%6.2fms%s" % [
		label, s["p50"], s["p95"], s["max"], s["avg"], extra])


func _time(callable: Callable, samples: Array[float]) -> void:
	var start: int = Time.get_ticks_usec()
	callable.call()
	samples.append(float(Time.get_ticks_usec() - start) / 1000.0)


func _nodes() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


func _run() -> void:
	root.size = Vector2i(390, 844)
	game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)  # drive updates manually and time them
	sim = game.sim
	game._rebuild_buildings()
	await process_frame
	print("BENCH nodes starter=%d buildings=%d units=%d" % [_nodes(), sim.buildings.size(), sim.units.size()])

	# --- dense village: fill the 20x16 manor with cottages ---------------
	var taken: Dictionary = {}
	for b: Dictionary in sim.buildings:
		for y in range(int(b["y"]), int(b["y"]) + int(b["size"])):
			for x in range(int(b["x"]), int(b["x"]) + int(b["size"])):
				taken[Vector2i(x, y)] = true
	var placed: int = 0
	for y in range(0, 16):
		for x in range(0, 20):
			if placed >= 140:
				break
			if taken.has(Vector2i(x, y)):
				continue
			sim.buildings.append(sim._new_building("cottage", x, y, false))
			taken[Vector2i(x, y)] = true
			placed += 1
	print("BENCH dense village buildings=%d" % sim.buildings.size())

	# --- building view: cold, unchanged, one change ----------------------
	var cold_samples: Array[float] = []
	var cold_start: int = Time.get_ticks_usec()
	game._rebuild_buildings()
	cold_samples.append(float(Time.get_ticks_usec() - cold_start) / 1000.0)
	await process_frame
	_line("rebuild cold (dense)", cold_samples, " nodes=%d views=%d" % [_nodes(), game.building_views.size()])
	var same_samples: Array[float] = []
	for round_index in ROUNDS:
		_time(func() -> void: game._rebuild_buildings(), same_samples)
	_line("rebuild unchanged", same_samples, " nodes=%d" % _nodes())
	var one_samples: Array[float] = []
	for round_index in ROUNDS:
		var victim: Dictionary = sim.buildings[round_index + 1]
		victim["hp"] = maxf(1.0, float(victim["hp"]) - 5.0)
		sim.revision += 1
		_time(func() -> void: game._rebuild_buildings(), one_samples)
		await process_frame
	_line("rebuild one building hurt", one_samples)
	var wall_ids: Array = []
	for b: Dictionary in sim.buildings:
		if str(b["type"]) in ["wall", "stonewall", "gate"]:
			wall_ids.append(int(b["id"]))
	var wall_samples: Array[float] = []
	for round_index in ROUNDS:
		sim.buildings.append(sim._new_building("wall", 0, round_index, false))
		sim.revision += 1
		_time(func() -> void: game._rebuild_buildings(), wall_samples)
		await process_frame
	_line("rebuild after wall added", wall_samples, " walls=%d" % wall_ids.size())

	# --- actors: 100 villagers -------------------------------------------
	while sim.units.size() < 100:
		sim._add_unit("farmer")
	var actor_samples: Array[float] = []
	for round_index in ROUNDS:
		_time(func() -> void: game._update_actors(0.05), actor_samples)
	_line("update_actors (100 units)", actor_samples, " actors=%d" % game.actors.size())

	# --- details update --------------------------------------------------
	var detail_samples: Array[float] = []
	for round_index in ROUNDS:
		_time(func() -> void: game.details.update(game, 0.05), detail_samples)
	_line("details.update (dense)", detail_samples)

	# --- supply cart (no developed outpost) --------------------------------
	var cart_samples: Array[float] = []
	for round_index in ROUNDS:
		_time(func() -> void: game._update_supply_cart(0.016), cart_samples)
	_line("supply_cart (quiet)", cart_samples)

	# --- supply cart with one developed outpost ---------------------------
	sim.chronicle.set_region("whisperwood", "secured")
	sim.chronicle.set_region("whisperwood", "developed")
	var cart_dev_samples: Array[float] = []
	for round_index in ROUNDS:
		_time(func() -> void: game._update_supply_cart(0.016), cart_dev_samples)
	_line("supply_cart (developed)", cart_dev_samples, " supply=%s" % sim.supply_state("whisperwood"))

	# --- one sim tick at dense scale --------------------------------------
	var tick_samples: Array[float] = []
	for round_index in ROUNDS:
		_time(func() -> void: sim.tick(0.05), tick_samples)
	_line("sim.tick (dense)", tick_samples)

	print("BENCH draw_calls NOT ASSESSED (headless: no rendering)")
	game.free()
	await process_frame
	quit(0)
