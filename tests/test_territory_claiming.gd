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


func fixture():
	var sim = Sim.new()
	sim.chronicle.act = 4
	sim.next_raid_at = 10000
	sim.quests.clear()
	return sim


func secure(sim, region: String) -> void:
	for state: String in ["scouted", "contested", "secured"]:
		sim.chronicle.set_region(region, state)


func _run() -> void:
	var sim = fixture()
	var world = sim.territories
	check(world.claimable_parcels().size() > 0, "starter Manor advertises adjacent expansion")
	var target: String = world.claimable_parcels()[0]
	var linked: String = world.parcel_region(target)
	check(not sim.claim_reason(target).is_empty(), "unsecured linked region blocks claiming")
	secure(sim, linked)
	sim.resources["wood"] = 5
	check(not sim.claim_parcel(target), "claim cost blocks penniless expansion")
	check(world.claims == ["manor"], "failed claim grants no land and spends nothing")
	sim.resources["wood"] = 5000
	sim.resources["gold"] = 5000
	var before_wood: float = float(sim.resources["wood"])
	var before_gold: float = float(sim.resources["gold"])
	check(sim.claim_reason(target).is_empty(), "secured adjacent parcel with funds validates")
	check(sim.claim_parcel(target), "claim transaction succeeds")
	check(sim.resources["wood"] == before_wood - 80 and sim.resources["gold"] == before_gold - 30, "claim charges exactly once")
	check(world.is_claimed(target) and world.is_tile_claimed(world.parcel_bounds(target).position), "claimed tiles join the home domain")
	check(sim.build_reason("farm", world.parcel_bounds(target).position.x, world.parcel_bounds(target).position.y).is_empty(), "claimed land accepts valid construction")
	check(not sim.claim_parcel(target), "territory cannot be claimed twice")
	check(sim.resources["wood"] == before_wood - 80, "duplicate claim spends nothing")
	check(not sim.claim_reason("parcel:999,999").is_empty() and not sim.claim_parcel("parcel:999,999"), "unknown parcels rejected")
	var far: String = ""
	for id: String in ["parcel:9,9", "parcel:-9,-9", "parcel:9,-9", "parcel:-9,9"]:
		if world.parcel_bounds(id).has_area() and not world.is_claimed(id) and not world.is_adjacent_to_claims(id):
			far = id
			break
	if not far.is_empty():
		secure(sim, world.parcel_region(far))
		check(not sim.claim_parcel(far), "disconnected parcels rejected even with funds and region")
	# Alarm gate.
	sim.raid_warning = true
	var next: String = "" if world.claimable_parcels().is_empty() else world.claimable_parcels()[0]
	if not next.is_empty():
		secure(sim, world.parcel_region(next))
		check(not sim.claim_parcel(next), "claims wait until the alarm passes")
	sim.raid_warning = false
	# Persistence round-trip.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(sim.export_state()))
	var copy = Sim.new()
	check(copy.restore_state(saved), "claims survive JSON save/load")
	check(copy.territories.claims == sim.territories.claims, "claim list persists exactly")
	check(copy.claim_reason(target) == "Already claimed.", "loaded claims reject duplicates")
	check(copy.export_state()["territories"]["claims"] == saved["territories"]["claims"] and copy.export_state()["territories"]["regions"] == saved["territories"]["regions"], "claim migration is idempotent")
	# Legacy saves grant no free land.
	var legacy: Dictionary = saved.duplicate(true)
	legacy["version"] = 4
	legacy.erase("territories")
	var old = Sim.new()
	check(old.restore_state(legacy), "v4 migrates cleanly")
	check(old.territories.claims == ["manor"], "legacy saves grant no free expansion")
	await test_claim_ui()
	finish()


func test_claim_ui() -> void:
	root.size = Vector2i(390, 844)
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	game.sim.chronicle.act = 4
	var world = game.sim.territories
	for id: String in world.regions:
		world.regions[id] = "secured"
	game.sim.resources["wood"] = 5000
	game.sim.resources["gold"] = 5000
	var before: Dictionary = game.sim.export_state().duplicate(true)
	game._open_panel("frontier")
	await process_frame
	check(game.frontier_claims.get_child_count() > 0, "map lists border parcels with claim actions")
	var first_row: HBoxContainer = game.frontier_claims.get_child(0)
	var button: Button = first_row.get_child(1)
	check(button.size.y >= 44, "claim actions keep 44px touch targets")
	check(game.frontier_claim_label.text.contains("80 Wood"), "expansion header states the claim price")
	game.combat_banner.hide()
	game._claim_parcel("parcel:999,999")
	await process_frame
	check(not game.combat_banner.visible, "a refused claim raises no celebration")
	button = game.frontier_claims.get_child(0).get_child(1)
	button.pressed.emit()
	await process_frame
	check(game.sim.territories.claims.size() == 2, "map claim button executes the territory transaction")
	check(game.sim.export_state() != before, "claiming changes persistent state, not just the chart")
	check(game.combat_banner.visible and game.combat_banner.text == "NEW LAND CLAIMED", "a successful claim raises the celebration banner")
	await capture_claim(game)
	game.free()
	await process_frame


func capture_claim(game) -> void:
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--capture-dir=") or DisplayServer.get_name() == "headless": continue
		var directory: String = argument.trim_prefix("--capture-dir=")
		if not directory.is_absolute_path() or not DirAccess.dir_exists_absolute(directory):
			check(false, "capture directory exists")
			return
		for width: int in [390, 1280]:
			root.size = Vector2i(width, 844 if width == 390 else 800)
			await process_frame
			game._layout_ui()
			(game.side_content.get_parent() as ScrollContainer).scroll_vertical = 0
			await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png(directory.path_join("frontier-claim-%d.png" % width)) == OK, "native claim-flow capture succeeds")
		root.size = Vector2i(390, 844)
		await process_frame


func finish() -> void:
	print("TERRITORY_CLAIMING ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
