extends SceneTree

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
	root.size = Vector2i(390, 844)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.get("world_view") != null, "game owns a bounded territory view manager")
	if game.get("world_view") != null:
		var manager = game.world_view
		var world = game.sim.territories
		var baseline_nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var peak_nodes: int = baseline_nodes
		check(manager.loaded.keys() == ["manor"], "startup loads only the Manor, never the whole macro world")
		game.target = Vector3(200, 0, 200)
		game._camera_update()
		check(game.target == Vector3(20, 0, 16), "one camera clamp constrains all input to the useful starter domain")
		check(game.building_views.size() == 9 and game.actors.size() == 5, "starter visual population and buildings remain unchanged")
		check(not manager.is_processing() and not manager.is_physics_processing(), "idle manager has no continuous process callbacks")
		check(not manager.sync(world, ["whisperwood"]), "unknown territory cannot be instantiated through the view API")
		check(manager.loaded.keys() == ["manor"], "invalid requests leave the active view untouched")
		for id: String in world.regions: world.regions[id] = "developed"
		var original: Dictionary = world.state()
		var expanded: Dictionary = original.duplicate(true)
		expanded["claims"].append("parcel:5,0")
		world.restore(expanded)
		game.target = Vector3(200, 0, 200)
		game._camera_update()
		check(game.target == Vector3(28, 0, 16), "camera limits expand only with authorized home parcels")
		world.restore(original)
		game.target = Vector3.ZERO
		game._camera_update()
		var all: Array = ["manor"]
		all.append_array(world.regions.keys())
		check(manager.sync(world, all), "known-region requests use reusable active territory scenes")
		check(manager.loaded.size() == 3 and manager.get_child_count() == 3, "at most three requested territory roots stay active")
		await process_frame
		peak_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var actors: int = 0
		for view: Node in manager.loaded.values():
			actors += view.find_children("*", "AnimationPlayer", true, false).size()
			check(not view.is_processing() and not view.is_physics_processing(), "static region views have no AI or physics processing")
		check(actors == 0 and game.actors.size() == 5, "developing remote regions does not instantiate their population")
		var persistent: Dictionary = game.sim.export_state().duplicate(true)
		var maximum_nodes: int = 0
		for index: int in 20:
			var id: String = str(world.regions.keys()[index % world.regions.size()])
			manager.sync(world, [id])
			await process_frame
			peak_nodes = maxi(peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			maximum_nodes = maxi(maximum_nodes, manager.get_child_count())
			check(manager.get_child_count() == 1, "switching domains releases the previous view root")
		check(game.sim.export_state() == persistent, "view loading/unloading cannot alter or duplicate persistent rewards")
		manager.sync(world, [])
		await process_frame
		check(manager.get_child_count() == 0 and manager.loaded.is_empty(), "unloading releases every view-owned subtree")
		check(game.sim.export_state() == persistent, "world state survives complete view unloading")
		manager.sync(world, ["manor"])
		game.banner_label.text = "A long scouting report. ".repeat(30)
		game.banner_panel.show()
		game._layout_ui()
		await process_frame
		await process_frame
		check(game.banner_panel.size.y <= 72 and game.banner_panel.get_rect().end.x <= 390, "preview's phone-safe story banner remains bounded")
		print("WORLD_LIFECYCLE_METRICS baseline_nodes=", baseline_nodes, " peak_nodes=", peak_nodes, " max_swapped_roots=", maximum_nodes, " home_actors=", game.actors.size())
	game.free()
	await process_frame
	print("WORLD_LIFECYCLE ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
