extends SceneTree


func _initialize() -> void:
	_open.call_deferred()


func _open() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	var demo: bool = "--map-demo" in OS.get_cmdline_user_args()
	var scout_demo: bool = "--scout-demo" in OS.get_cmdline_user_args()
	var claim_demo: bool = "--claim-demo" in OS.get_cmdline_user_args()
	if demo or scout_demo or claim_demo:
		game.sim.chronicle.act = 4
		game.sim.recruit("scout")
		game.sim.chronicle.grant("aura:region-development", "map-demo")
		game.sim.resources["stone"] = 40
		game.sim.resources["wood"] = 5000.0
		game.sim.resources["gold"] = 5000.0
	if claim_demo:
		for state: String in ["scouted", "contested", "secured"]:
			game.sim.chronicle.set_region("whisperwood", state)
	if demo:
		game.sim.territories.regions["whisperwood"] = "scouted"
		game.sim.territories.regions["starwatch-ridge"] = "contested"
		game.sim.territories.regions["dawnfields"] = "secured"
		game.sim.territories.regions["southreach"] = "developed"
	game._enter_village()
	game.paused = not (scout_demo or claim_demo)
	var mode: String = "Claim Demo" if claim_demo else ("Scout Demo" if scout_demo else ("Map Demo" if demo else "Fresh Village"))
	game.sim.notice = "Claim demo: Whisperwood secured / claim border parcels from Frontier EXPANSION; saves disabled." if claim_demo else ("Scout demo: Whisperwood unseen / send party from Frontier; saves disabled." if scout_demo else ("Map demo: staged region states; village saves disabled." if demo else "Fresh village preview; village saves disabled."))
	game._refresh_hud()
	game._open_panel("frontier")
	if scout_demo or claim_demo:
		game._select_frontier_region("whisperwood")
	root.title = "Midnight Manor II - " + mode + " (Village Saves Disabled)"
	print("FRONTIER_PREVIEW_READY demo=", demo, " no_save=", game.no_save, " project=", ProjectSettings.globalize_path("res://"))
