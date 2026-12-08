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
	game._enter_village()
	game.set_process(false)
	var before: Dictionary = game.sim.export_state().duplicate(true)
	game._open_panel("frontier")
	await process_frame
	check(game.get("frontier_map") is Control, "Frontier opens a Godot spatial map")
	if game.get("frontier_map") is Control:
		var chart = game.frontier_map
		check(chart.markers.size() == 8, "map represents the Manor and all seven region locations")
		check(not chart.is_processing() and not chart.is_physics_processing(), "the map has no continuous AI or physics processing")
		check(game.more_frontier_button.visible, "the map can be inspected before Act IV without unlocking expeditions")
		for id: String in game.sim.territories.regions:
			var marker: Button = chart.markers[id]
			check(marker.text == "?" and not marker.tooltip_text.contains(game.sim.chronicle.region_data(id)["name"]), "unseen markers conceal names and biome/faction information")
		chart.markers["whisperwood"].pressed.emit()
		check(game.frontier_name.text == "Uncharted Land" and not game.frontier_details.text.contains("Heartwood"), "unknown selection does not expose region rewards or identity")
		check(game.frontier_action.disabled, "map inspection does not bypass Act IV expedition gating")
		check(game.sim.export_state() == before, "opening and selecting the map spends nothing and changes no progression")
		chart.zoom_by(2.0)
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.pressed = true
		down.position = chart.size * 0.5
		chart._gui_input(down)
		var drag := InputEventMouseMotion.new()
		drag.position = down.position + Vector2(60, 30)
		drag.relative = Vector2(60, 30)
		chart._gui_input(drag)
		check(chart.pan.length() > 0.0 and game.target == Vector3.ZERO, "map dragging pans the chart rather than the 3D camera")
		chart.fit()
		check(chart.zoom == 1.0 and chart.pan == Vector2.ZERO, "Fit restores the full-world overview")
		game.sim.chronicle.act = 4
		game._refresh_hud()
		check(not game.frontier_action.disabled, "existing expedition preparation becomes available at Act IV")
		before = game.sim.export_state().duplicate(true)
		game.frontier_action.pressed.emit()
		check(game.panel == "expedition" and game.expedition_region == "whisperwood", "map dispatch uses the existing crew preparation flow")
		check(game.sim.export_state() == before, "preparing an expedition does not charge its launch cost")
		game._open_panel("frontier")
		game.sim.chronicle.set_region("whisperwood", "scouted")
		game._refresh_hud()
		check(game.frontier_map.markers["whisperwood"].text == "S" and game.frontier_name.text == "Whisperwood", "scouting reveals the region without rebuilding a 3D world")
		check(game.frontier_details.text.to_lower().contains("forest") and game.frontier_details.text.to_lower().contains("thorn"), "scouted details reveal biome and faction")
		game.sim.chronicle.set_region("whisperwood", "contested")
		game._refresh_hud()
		check(game.frontier_map.markers["whisperwood"].text == "!", "contested state is distinct on the chart")
		game.sim.chronicle.set_region("whisperwood", "secured")
		game._refresh_hud()
		check(game.frontier_map.markers["whisperwood"].text == "+" and game.frontier_develop.visible, "secured ownership and existing development action are represented")
		game.sim.chronicle.grant("aura:region-development", "test")
		game.sim.resources["stone"] = 40
		game._refresh_hud()
		check(not game.frontier_develop.disabled, "the existing Regional Outposts research enables its map action")
		check(game.world_view.loaded.keys() == ["manor"] and game.actors.size() == 5, "the world map instantiates no remote terrain or NPCs")
		check(JSON.parse_string(JSON.stringify(game.sim.export_state())).get("frontier_map") == null, "chart pan, markers and Node references are not serialized")
		await capture(game)
		var wood: float = float(game.sim.resources["wood"])
		game.frontier_develop.pressed.emit()
		check(game.sim.territories.region_state("whisperwood") == "developed" and game.frontier_map.markers["whisperwood"].text == "D", "the map invokes existing development and updates its stamp")
		check(game.sim.resources["wood"] == wood - 120 and game.sim.resources["stone"] == 0, "explicit development charges its existing cost once")
		game.frontier_map.zoom_by(2.0)
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = true
		touch.position = game.frontier_map.size * 0.5
		game.frontier_map._gui_input(touch)
		var motion := InputEventScreenDrag.new()
		motion.index = 0
		motion.position = touch.position - Vector2(80, 40)
		game.frontier_map._gui_input(motion)
		check(game.frontier_map.pan.length() > 0, "touch dragging pans the strategic chart")
		game.frontier_map.fit()
		var crew: Array[int] = [int(game.sim.units[0]["id"])]
		check(game.sim.frontier.begin(game.sim, "starwatch-ridge", crew), "existing expeditions can provide real map status")
		game.frontier_map.refresh(game.sim)
		check(game.frontier_map.signature[3] == "starwatch-ridge", "map tracks the real active expedition without inventing travel or supply state")
	game.free()
	await process_frame
	print("FRONTIER_MAP ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)


func capture(game) -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--capture-dir=") or DisplayServer.get_name() == "headless": continue
		var directory: String = argument.trim_prefix("--capture-dir=")
		if not directory.is_absolute_path() or not DirAccess.dir_exists_absolute(directory):
			check(false, "capture directory exists")
			return
		for width: int in [390, 1280]:
			DisplayServer.window_set_size(Vector2i(width, 844 if width == 390 else 800))
			await process_frame
			game._layout_ui()
			game.frontier_map.fit()
			(game.side_content.get_parent() as ScrollContainer).scroll_vertical = 0
			await process_frame
			await RenderingServer.frame_post_draw
			for marker: Button in game.frontier_map.markers.values():
				check(marker.size.x >= 44 and marker.size.y >= 44, "map markers retain 44px touch targets")
			var separated: bool = true
			var markers: Array = game.frontier_map.markers.values()
			for index: int in markers.size():
				separated = separated and markers[index].visible and game.frontier_map.get_global_rect().encloses(markers[index].get_global_rect())
				for other: int in range(index + 1, markers.size()):
					separated = separated and not markers[index].get_global_rect().intersects(markers[other].get_global_rect())
			check(separated, "Fit shows all map markers without overlapping touch targets")
			check(game.sidebar.get_global_rect().encloses(game.frontier_map.get_global_rect()), "the complete map fits inside the visible sheet")
			check(root.get_texture().get_image().save_png(directory.path_join("frontier-map-%d.png" % width)) == OK, "native world-map capture succeeds")
			game.frontier_map.markers["whisperwood"].pressed.emit()
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			check(game.sidebar.get_global_rect().encloses(game.frontier_action.get_global_rect()), "selecting a region brings its full 44px action into view")
			check(root.get_texture().get_image().save_png(directory.path_join("frontier-details-%d.png" % width)) == OK, "native region-details capture succeeds")
