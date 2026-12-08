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
	sim.quests.clear()
	sim.next_raid_at = 10000
	return sim


func advance(sim, phase: String, maximum: float = 300.0) -> bool:
	for step: int in ceili(maximum / 0.1):
		if (phase == "done" and sim.exploration.active.is_empty()) or sim.exploration.active.get("phase", "") == phase: return true
		sim.tick(0.1)
	return false


func _run() -> void:
	var sim = fixture()
	check(sim.get("exploration") != null, "scouting has a persistent data-only party model")
	if sim.get("exploration") == null:
		finish()
		return
	check("scout" in sim.playable_roles() and sim.recruit_reason("scout").is_empty(), "Act IV offers a Wayfinder before the ridge's scouting mission requires one")
	check(sim.recruit("scout"), "Wayfinder recruitment uses its real profession and hire cost")
	var scout: int = int(sim.units.back()["id"])
	var warrior: int = int(sim.units[0]["id"])
	var crew: Array[int] = [warrior, scout]
	var resources: Dictionary = sim.resources.duplicate()
	check(not sim.exploration.begin(sim, "whisperwood", [warrior, warrior]), "duplicate party identities are rejected")
	check(sim.resources == resources, "invalid dispatch spends nothing")
	check(sim.exploration.begin(sim, "whisperwood", crew), "living Wayfinders and fighters can form a scouting party")
	check(sim.resources["food"] == resources["food"] - 15 and sim.resources["gold"] == resources["gold"] - 5, "scouting provisions charge once at dispatch")
	check(sim.exploration.active["phase"] == "muster" and not sim.exploration.offsite(warrior), "dispatch starts with a visible local muster rather than instant disappearance")
	check(not sim.order_unit(warrior, 1.5, 1.5) and not sim.assign(warrior, -1) and not sim.train(warrior), "party identities are reserved against orders, assignment and stat mutation")
	check(not sim.frontier.begin(sim, "starwatch-ridge", [warrior]), "a scout party cannot also be dispatched into another battle")
	var position: Vector2 = sim.position_of(sim.get_unit(warrior))
	sim.tick(0.1)
	check(sim.position_of(sim.get_unit(warrior)) != position and sim.elapsed > 0, "party walks physically while the home simulation continues")
	var restored = fixture()
	check(restored.restore_state(JSON.parse_string(JSON.stringify(sim.export_state()))), "muster survives save/load")
	check(restored.exploration.reserved(scout) and restored.exploration.active["phase"] == "muster", "restored party keeps its member reservation and phase")
	check(advance(sim, "travel", 80), "party reaches the border before becoming strategic travel data")
	check(sim.exploration.offsite(warrior) and sim.territories.region_state("whisperwood") == "unseen", "offsite travel is hidden locally and has not discovered its destination early")
	var alarmed = fixture()
	alarmed.restore_state(JSON.parse_string(JSON.stringify(sim.export_state())))
	alarmed._spawn_raid()
	alarmed.enemies[0]["x"] = alarmed.get_unit(warrior)["x"]
	alarmed.enemies[0]["y"] = alarmed.get_unit(warrior)["y"]
	var hp: float = float(alarmed.get_unit(warrior)["hp"])
	alarmed._raid_tick(0.05)
	check(alarmed.get_unit(warrior)["hp"] == hp, "home raiders cannot attack a data-only offsite party at its parked coordinates")
	var countdown: float = float(sim.exploration.active["remaining"])
	sim.paused = true
	sim.tick(1.0)
	check(sim.exploration.active["remaining"] == countdown, "pause freezes strategic travel without offline catch-up")
	sim.paused = false
	var payload: Dictionary = JSON.parse_string(JSON.stringify(sim.export_state()))
	check(restored.restore_state(payload), "strategic travel survives JSON save/load")
	check(restored.exploration.active["remaining"] == payload["exploration"]["active"]["remaining"], "load does not restart or complete the travel timer")
	var before: Dictionary = restored.export_state().duplicate(true)
	for corrupt: String in ["member", "phase", "timer", "coordinates", "event", "early discovery", "scalar member", "empty member"]:
		var bad: Dictionary = before.duplicate(true)
		match corrupt:
			"member": bad["exploration"]["active"]["crew"][0]["id"] = 99999
			"phase": bad["exploration"]["active"]["phase"] = "teleported"
			"timer": bad["exploration"]["active"]["remaining"] = -1
			"coordinates": bad["exploration"]["active"]["exit"] = [4294967305.5, 10.5]
			"event": bad["exploration"]["active"]["event"] = "made-up-reward"
			"early discovery": bad["exploration"]["active"]["discovered"] = true
			"scalar member": bad["exploration"]["active"]["crew"] = [4]
			"empty member": bad["exploration"]["active"]["crew"] = [{}]
		check(not restored.restore_state(bad), "corrupt party %s is rejected" % corrupt)
		check(restored.export_state() == before, "corrupt party %s cannot partially mutate the village" % corrupt)
	check(advance(sim, "return_travel", 130), "scouting reveals a region and begins its return journey")
	check(sim.territories.region_state("whisperwood") == "scouted", "discovery advances unseen to scouted without securing or claiming land")
	check(sim._objective_value({"kind": "scout_region", "region": "whisperwood"}) == 1, "scouted, not contested, earns the scouting objective")
	check(not sim.territories.can_unit_enter_tile(sim.territories.to_local(Vector2i(46, 10))), "discovery does not authorize ordinary villagers to enter remote land")
	check(restored.restore_state(JSON.parse_string(JSON.stringify(sim.export_state()))), "discovered return travel survives reload without replaying discovery")
	var pending: Dictionary = restored.pending_rewards.duplicate()
	check(advance(restored, "done", 160), "saved returning party comes home and releases every reservation")
	check(not restored.exploration.reserved(warrior) and restored.exploration.last_result["status"] == "returned", "returned members retain identity and can resume village duties")
	check(restored.raid_stats["expeditions"] == 1, "a successfully returned scouting party earns one completed-expedition credit")
	check(not restored.exploration.begin(restored, "whisperwood", crew), "a discovered region cannot pay another scouting reward")
	check(restored.pending_rewards.get("gold", 0) <= pending.get("gold", 0), "return and repeated dispatch cannot duplicate discovery rewards")
	var recalled = fixture()
	check(recalled.exploration.begin(recalled, "starwatch-ridge", [int(recalled.units[0]["id"])]), "fighters can scout without requiring the not-yet-hired Wayfinder")
	check(recalled.exploration.cancel(recalled), "local parties can be recalled")
	check(advance(recalled, "done", 80) and recalled.territories.region_state("starwatch-ridge") == "unseen", "recall returns the party without claiming discovery or refunding consumed provisions")
	var event_party = fixture()
	event_party.exploration.attempt = 1
	event_party.exploration.begin(event_party, "ashfall-march", [int(event_party.units[0]["id"])])
	advance(event_party, "travel", 80)
	var insight: float = event_party.living.insight
	for second: int in 121: event_party.exploration.tick(event_party, 1.0)
	check(event_party.exploration.active["phase"] == "return_travel" and event_party.exploration.active["event"] != "", "occasional exploration stories are chosen once and retained in party state")
	check(event_party.living.insight == insight + 15, "discovery awards its authored Insight exactly once")
	var event_copy = fixture()
	check(event_copy.restore_state(JSON.parse_string(JSON.stringify(event_party.export_state()))), "event and discovery receipts survive reload")
	var event_rewards: Dictionary = event_copy.pending_rewards.duplicate()
	insight = event_copy.living.insight
	event_copy.exploration.tick(event_copy, 1.0)
	check(event_copy.pending_rewards == event_rewards and event_copy.living.insight == insight, "saved return travel cannot replay event rewards or Insight")
	var interrupted = fixture()
	interrupted.exploration.begin(interrupted, "whisperwood", [int(interrupted.units[0]["id"])])
	interrupted.raid_warning = true
	interrupted.tick(0.1)
	check(interrupted.exploration.active.get("cancelled", false), "an alarm recalls a still-local scouting party rather than sending it through closing gates")
	var legacy: Dictionary = fixture().export_state()
	legacy.erase("exploration")
	check(fixture().restore_state(legacy), "earlier v5 saves default to no active scouting party")
	var sealed = fixture()
	for y: int in 16:
		for x: int in 20:
			if (x in [0, 19] or y in [0, 15]) and sealed.building_at(x, y).is_empty(): sealed.buildings.append(sealed._new_building("wall", x, y, false))
	resources = sealed.resources.duplicate()
	check(not sealed.exploration.begin(sealed, "whisperwood", [int(sealed.units[0]["id"])]), "sealed borders reject physical departure instead of stranding a party")
	check(sealed.resources == resources and sealed.exploration.active.is_empty(), "an unreachable exit spends nothing")
	var combat = fixture()
	var defender: int = int(combat.units[0]["id"])
	combat.frontier.begin(combat, "starwatch-ridge", [defender])
	check(not combat.train(defender), "battle snapshots also reserve defenders against training mutations")
	var fabricated: Dictionary = combat.export_state()
	fabricated["frontier"]["active"]["status"] = "won"
	check(not fixture().restore_state(fabricated), "a saved victory with living enemies cannot forge discovery or rewards")
	await test_actors()
	finish()


func test_actors() -> void:
	var game = load("res://scenes/game.tscn").instantiate()
	game.no_save = true
	root.add_child(game)
	await process_frame
	game._enter_village()
	game.set_process(false)
	game.sim = fixture()
	var id: int = int(game.sim.units[0]["id"])
	game._prepare_expedition("whisperwood")
	game.expedition_crew.assign([id])
	game._refresh_progression_panels()
	check(game.expedition_mode == "scout" and not game.expedition_launch.disabled, "unknown regions prepare a physical scouting party through the live UI")
	game._start_expedition()
	check(not is_instance_valid(game.battle_view) and game.sim.exploration.active["phase"] == "muster", "sending scouts does not open the unrelated tactical arena")
	game._update_actors(0.0)
	check(game.actors.has(id), "mustering member has a real animated home actor")
	advance(game.sim, "travel", 80)
	game._update_actors(0.0)
	check(not game.actors.has(id) and game.sim.get_unit(id)["id"] == id, "offsite party removes its actor, not its persistent identity")
	advance(game.sim, "returning", 300)
	game._update_actors(0.0)
	check(game.actors.has(id), "returning party reinstantiates its home actor")
	game.free()
	await process_frame


func finish() -> void:
	print("EXPLORATION ", "PASS" if failures.is_empty() else "FAIL", " checks=", checks, " failures=", failures.size())
	quit(0 if failures.is_empty() else 1)
