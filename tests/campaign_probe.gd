extends SceneTree

## Campaign reachability probe.
##
## Drives a fresh village_sim with ordinary player actions (build, recruit,
## assign, collect, research, deliver, upgrade) and reports how far the
## Chronicle campaign gets, with the time each act opened and the exact
## objectives left unmet where it stalls.
##
## Run:
##   godot --headless --path . --script res://tests/campaign_probe.gd -- --no-save
## Optional: -- --seconds=3600 to change the simulated budget.
##
## 2026-12-08: policy objective/count scans use a per-pass snapshot cache
## (_counts/_cached_objective_value, invalidated on mutating objectives
## and at pass start). Equivalence vs the pre-cache probe verified:
## identical ACT/ACTIONS/REGIONS output at --seconds=900 on current data
## (Act II 71s, Act III 417s, ORIG 69s vs OPT 76s wall — neutral early,
## sim tick dominates). Full new-data run uses --seconds=14400.
##
## Observed 2026-12-08 (optimized probe, current 46-quest data):
## - Act II 71s, III 417s, IV 1304s, V 1586s, VI 2329s, VII 3809s,
##   VIII 3809s, IX 4377s, X 5968s; QUESTS_DONE=46/46, no UNMET lines.
## - ELAPSED prints the full 14400s budget because act caps at 10 and the
##   Chronicle flips to endless instead of advancing past it.
## - End state: all 7 regions secured, ~110 parcels claimed, POP 104,
##   BUILDINGS 117. The bot never develops an outpost (no develop_region
##   calls in policy), so develop/supply/threat-choice coverage remains
##   fixture-suites + human pillar test only.
##
## 2026-12-08: `--develop-outpost` is an opt-in mode that leaves the
## proven default policy untouched. It makes the bot spend the real
## develop_region command once a region is secured, then logs the live
## supply_readout and threat at the moment of development and after 120s.
## It closes bot coverage for steps 5-6 of the pillar protocol without
## pretending to be the human play-feel gate.
## Observed 2026-12-08 (9500s opt-in run): default policy still reached
## 46/46, but the greedy bot never developed: it spent Wood on buildings
## and Insight on other research, so the Regional Outposts gate (village
## level 7, 130 Insight, 120 Wood + 40 Stone, no active frontier/raid)
## was never satisfied together. DEVELOP_SUMMARY now reports the real
## blocking conditions rather than a stale notice from another action.
##
## Observed (2026-12-07, Godot 4.7.2 headless, seeded):
## - Act II at 69s, Act III at 401s, Act IV at 1330s, Act V at 1669s,
##   Act VI at 1708s, Act VII at 3075s, Act VIII at 3075s, Act IX at 3630s,
##   Act X at 10443s - all 44 quests complete within a 10800s budget.
## - Act IX is the long pole in bot time (secure Pale Coast after the
##   southreach/blackwater claiming chain); a human scouts it directly.
## - Act III plate gate fixed by raid salvage (2 + wave/5 plate per won raid)
##   and a cumulative 60s hold-out; see docs/BALANCE_ACT3_REPORT.md.
## - Frontier scouting, delivery and the frontier battle are all driven from
##   the probe (scouted -> contested -> secured), so Act IV completes.
## - This is a reachability probe with a greedy bot, not a balance or
##   play-feel certification. Tight resource gates may be bot weakness or a
##   real pacing issue; a human playthrough is needed to tell them apart.

const Sim = preload("res://scripts/game/village_sim.gd")
const STEP := 0.05
const DEFENDERS := 10

var sim
var seconds_budget := 3600.0
var policy_wait := 0.0
var policy_ticks := 0
var pending_build := false
var beds_blocked := false
var act_time: Dictionary = {}
var act_open: Dictionary = {}
var actions: Dictionary = {}
var develop_outpost_mode: bool = false
var developed_region: String = ""
var developed_at: float = -1.0
var develop_attempts: int = 0
var develop_reasons: Dictionary = {}


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--seconds="):
			seconds_budget = float(argument.trim_prefix("--seconds="))
		elif argument == "--develop-outpost":
			develop_outpost_mode = true
	_run.call_deferred()


## Opt-in coverage for the develop step: spend the real develop_region
## command on the first secured region, once affordable. No cheat grants.
func _maybe_develop() -> void:
	if not develop_outpost_mode or not developed_region.is_empty():
		return
	for region: String in sim.territories.regions:
		if sim.territories.region_state(region) != "secured":
			continue
		if develop_outpost_mode and not sim._affordable({"wood": 120, "stone": 40}):
			continue
		if not sim.develop_region(region):
			develop_attempts += 1
			var reason: String = "frontier or raid active"
			if sim.chronicle.region_state(region) != "secured":
				reason = "region not secured in Chronicle"
			elif not sim.chronicle.effect("aura:region-development"):
				reason = "Regional Outposts not researched"
			elif not sim._affordable({"wood": 120, "stone": 40}):
				reason = "cannot afford 120 Wood + 40 Stone"
			if not develop_reasons.has(reason):
				develop_reasons[reason] = int(sim.elapsed)
				print("DEVELOP_BLOCKED region=%s t=%.0fs level=%d insight=%.0f wood=%.0f stone=%.0f reason=%s" % [region, sim.elapsed, sim.village_level(), sim.living.insight, float(sim.resources.get("wood", 0)), float(sim.resources.get("stone", 0)), reason])
			continue
		developed_region = region
		developed_at = sim.elapsed
		_count("develop:" + region)
		_log_outpost("DEVELOPED")
		return


func _log_outpost(label: String) -> void:
	if developed_region.is_empty():
		return
	var readout: Dictionary = sim.supply_readout(developed_region)
	var yields: Dictionary = readout["yield_per_minute"]
	var yield_text: String = "none"
	if not yields.is_empty():
		var parts: Array[String] = []
		for resource: String in yields:
			parts.append("%s=%s" % [resource, str(snappedf(float(yields[resource]), 0.1))])
		yield_text = " + ".join(parts)
	print("%s region=%s t=%.0fs supply=%s x%.1f paved=%d threat=%d yield=%s" % [
		label, developed_region, sim.elapsed, str(readout["state"]),
		float(readout["multiplier"]), int(readout["paved_roads"]),
		int(readout["threat"]), yield_text,
	])


func _run() -> void:
	sim = Sim.new()
	seed(12345)
	act_time[sim.chronicle.act] = 0.0
	act_open[sim.chronicle.act] = sim.chronicle.act_name(sim.chronicle.act)
	var elapsed := 0.0
	while elapsed < seconds_budget and sim.chronicle.act <= sim.chronicle.act_count():
		if policy_wait <= 0.0:
			_policy()
			_maybe_develop()
			policy_wait = 1.0
		sim.tick(STEP)
		_frontier_tick()
		elapsed += STEP
		policy_wait -= STEP
		if not developed_region.is_empty() and sim.elapsed >= developed_at + 120.0 and developed_at >= 0.0:
			_log_outpost("OUTPOST_120S")
			developed_at = -1.0
		var act: int = sim.chronicle.act
		if not act_time.has(act):
			act_time[act] = elapsed
			act_open[act] = sim.chronicle.act_name(act)
			print("ACT %d OPEN at t=%.0fs / %s / resources=%s" % [act, elapsed, act_open[act], JSON.stringify(sim.resources)])
	print("REACHED_ACT=", sim.chronicle.act, " QUESTS_DONE=", sim.completed_quests.size(), " OF=", sim.quests.size(), " ELAPSED=%.0fs" % elapsed)
	if develop_outpost_mode:
		print("DEVELOP_SUMMARY developed=%s attempts=%d reasons=%s aura=%s wood=%.0f stone=%.0f insight=%.0f" % [
			developed_region, develop_attempts, JSON.stringify(develop_reasons),
			str(sim.chronicle.effect("aura:region-development")),
			float(sim.resources.get("wood", 0)), float(sim.resources.get("stone", 0)), sim.living.insight,
		])
	print("ACT_TIMES=", JSON.stringify(act_time))
	print("ACTIONS=", JSON.stringify(actions))
	var region_states := {}
	for region: String in sim.chronicle.region_order():
		region_states[region] = sim.territories.region_state(region)
	print("REGIONS=", JSON.stringify(region_states), " FRONTIER_LAST=", JSON.stringify(sim.frontier.last_result), " ATTEMPTS=", sim.frontier.attempt, " EXPLORATION=", JSON.stringify(sim.exploration.active), " EXPLO_LAST=", JSON.stringify(sim.exploration.last_result), " POP=", sim.units.size(), " BEDS=", sim.beds(), " CLAIMS=", JSON.stringify(sim.territories.claims), " BUILDABLE_TILES=", sim.territories.buildable_tile_count(), " BUILDINGS=", sim.buildings.size())
	for quest: Dictionary in sim.quests:
		if int(quest["act"]) > sim.chronicle.act:
			continue
		if str(quest["id"]) in sim.completed_quests:
			continue
		for objective: Dictionary in quest["objectives"]:
			var value: float = sim._objective_value(objective)
			var target: float = sim._objective_target(objective)
			if value < target:
				print("UNMET act=%d quest=%s objective=%s value=%.1f target=%.1f%s" % [int(quest["act"]), str(quest["id"]), str(objective["id"]), value, target, _blocker(objective)])
	quit()


func _blocker(objective: Dictionary) -> String:
	if str(objective["kind"]) == "construct_great_work":
		var type_name: String = str(sim.chronicle.great_work_data(str(objective["id"])).get("building", str(objective["id"])))
		var best_gw := "no tile scanned"
		var found_gw := false
		for y: int in range(0, 16):
			for x: int in range(0, 20):
				var reason_gw: String = sim.build_reason(type_name, x, y)
				if reason_gw == "":
					return " [buildable now, not attempted]"
				if not found_gw or reason_gw.length() < best_gw.length():
					best_gw = reason_gw
					found_gw = true
		return " [build reason: %s | unlock: %s]" % [best_gw, sim.unlock_reason(type_name)]
	match str(objective["kind"]):
		"build", "upgrade":
			var type_name: String = str(objective.get("type", ""))
			var best := "no tile scanned"
			var found := false
			for y: int in range(0, 16):
				for x: int in range(0, 20):
					var reason: String = sim.build_reason(type_name, x, y)
					if reason == "":
						return " [buildable now, not attempted]"
					if not found or reason.length() < best.length():
						best = reason
						found = true
			return " [build reason: %s]" % best
		"recruit":
			return " [recruit reason: %s]" % sim.recruit_reason(str(objective.get("type", "")))
		"research":
			return " [insight=%d]" % int(sim.living.insight)
	return ""


func _count(key: String) -> void:
	actions[key] = int(actions.get(key, 0)) + 1


func _policy() -> void:
	policy_ticks += 1
	sim.collect_all()
	_repair()
	_keep_defenders()
	_staff_workplaces()
	_research()
	_follow_objectives()
	_ensure_beds()
	_grow_economy()


func _ensure_beds() -> void:
	if beds_blocked:
		var cottages := 0
		for building: Dictionary in sim.buildings:
			if str(building["type"]) == "cottage" and float(building.get("hp", 1.0)) > 0.0:
				cottages += 1
		if cottages < 12:
			_build_one("cottage")


func _frontier_tick() -> void:
	if sim.frontier.active.is_empty():
		return
	sim.frontier.tick(STEP)
	if str(sim.frontier.active.get("status", "")) != "running":
		if sim.frontier.settle(sim):
			_count("frontier_settle")


func _grow_economy() -> void:
	if policy_ticks % 10 != 0 or pending_build:
		return
	var producers: Dictionary = {}
	for building: Dictionary in sim.buildings:
		var type_name: String = str(building["type"])
		if not sim.building_specs.has(type_name):
			continue
		if str(sim.building_specs[type_name].get("production", "")) != "":
			producers[type_name] = int(producers.get(type_name, 0)) + 1
	for type_name: String in sim.building_specs.keys():
		if str(sim.building_specs[type_name].get("production", "")) == "":
			continue
		if int(producers.get(type_name, 0)) >= 2:
			continue
		if _build_one(type_name):
			return


func _repair() -> void:
	for building: Dictionary in sim.buildings:
		if float(building.get("hp", 1.0)) < float(building.get("max_hp", 1.0)) * 0.6:
			if sim.repair(int(building["id"])):
				_count("repair")


func _keep_defenders() -> void:
	var fighters := 0
	for unit: Dictionary in sim.units:
		if str(unit["type"]) in ["warrior", "archer", "longbowman", "halberdier", "pike", "pikewoman", "oathsworn"]:
			fighters += 1
	if fighters >= DEFENDERS:
		return
	for role: String in ["warrior", "archer"]:
		if sim.recruit_reason(role).is_empty() and sim.recruit(role):
			_count("recruit:" + role)
			return


func _staff_workplaces() -> void:
	var needed: Dictionary = {}
	var crew_by_building: Dictionary = {}
	for unit: Dictionary in sim.units:
		var post: int = int(unit.get("workplace", -1))
		if post >= 0:
			crew_by_building[post] = int(crew_by_building.get(post, 0)) + 1
	for building: Dictionary in sim.buildings:
		if float(building.get("hp", 0.0)) <= 0.0 or float(building.get("remaining", 0.0)) > 0.0:
			continue
		var workplace: String = str(sim.building_specs[building["type"]].get("workplace", ""))
		if workplace == "":
			continue
		var crew: int = int(crew_by_building.get(int(building["id"]), 0))
		if crew < 2:
			needed[workplace] = int(needed.get(workplace, 0)) + (2 - crew)
	for unit: Dictionary in sim.units:
		if int(unit.get("workplace", -1)) >= 0:
			continue
		var type_name: String = str(unit["type"])
		if int(needed.get(type_name, 0)) <= 0:
			continue
		for building: Dictionary in sim.buildings:
			if str(sim.building_specs[building["type"]].get("workplace", "")) != type_name:
				continue
			if sim.assign(int(unit["id"]), int(building["id"])):
				needed[type_name] = int(needed[type_name]) - 1
				_count("assign")
				break
	var workers := 0
	for unit: Dictionary in sim.units:
		if str(sim.troop_specs[unit["type"]]["role"]) != "combat":
			workers += 1
	if workers >= 14:
		return
	for workplace: String in needed.keys():
		if int(needed[workplace]) > 0 and sim.recruit_reason(workplace).is_empty():
			if sim.recruit(workplace):
				_count("recruit:" + workplace)
				return


func _research() -> void:
	for id: String in sim.chronicle.nodes().keys():
		if sim.chronicle.is_unlocked(id):
			continue
		if not sim.living.research_reason(sim, id).is_empty():
			continue
		if sim.living.research(sim, id):
			_count("research")
			return


func _follow_objectives() -> void:
	_counts_cache.clear()  # snapshot is per-pass: builds/recruits between passes mutate the sim
	var act: int = sim.chronicle.act
	var wanted_builds: Dictionary = {}
	var wanted_recruits: Dictionary = {}
	for quest: Dictionary in sim.quests:
		if int(quest["act"]) != act or str(quest["id"]) in sim.completed_quests:
			continue
		for objective: Dictionary in quest["objectives"]:
			if _cached_objective_value(objective) >= sim._objective_target(objective):
				continue
			_handle_objective(objective, wanted_builds, wanted_recruits)
			if str(objective["kind"]) in ["upgrade", "deliver_resources", "prestige_unit", "prestige", "scout_region", "secure_region"]:
				_counts_cache.clear()
	pending_build = not _build_needed(wanted_builds)
	_recruit_needed(wanted_recruits)


## Snapshot counts for one policy pass. _follow_objectives only reads the
## sim while collecting wants (mutations clear the cache), so every value
## below is identical to calling sim._objective_value per objective — the
## snapshot just avoids rescanning buildings/units dozens of times.
var _counts_cache: Dictionary = {}


func _counts() -> Dictionary:
	if not _counts_cache.is_empty():
		return _counts_cache
	var completed: Dictionary = {}
	var any_building: Dictionary = {}
	var tiers_by_type: Dictionary = {}
	var gates: int = 0
	for b: Dictionary in sim.buildings:
		if float(b.get("hp", 1.0)) <= 0.0:
			continue
		var type_name: String = str(b["type"])
		any_building[type_name] = int(any_building.get(type_name, 0)) + 1
		if type_name in ["gate", "stonewall"]:
			gates += 1
		if float(b.get("remaining", 0.0)) <= 0.0:
			completed[type_name] = int(completed.get(type_name, 0)) + 1
			if not tiers_by_type.has(type_name):
				tiers_by_type[type_name] = []
			(tiers_by_type[type_name] as Array).append(int(b.get("tier", 1)))
	var units_by_type: Dictionary = {}
	var assigned: int = 0
	for u: Dictionary in sim.units:
		units_by_type[str(u["type"])] = int(units_by_type.get(str(u["type"]), 0)) + 1
		if int(u.get("workplace", -1)) >= 0:
			assigned += 1
	_counts_cache = {
		"completed": completed,
		"any_building": any_building,
		"tiers": tiers_by_type,
		"units": units_by_type,
		"assigned": assigned,
		"gates": gates,
		"cottages": int(any_building.get("cottage", 0)),
	}
	return _counts_cache


func _cached_objective_value(objective: Dictionary) -> float:
	var kind: String = str(objective["kind"])
	var counts: Dictionary = _counts()
	match kind:
		"build":
			var total: int = 0
			for t: Variant in _types_of(objective):
				total += int((counts["completed"] as Dictionary).get(str(t), 0))
			return float(total)
		"upgrade":
			var level: int = int(objective.get("level", 1))
			var total_up: int = 0
			for t: Variant in _types_of(objective):
				for tier: Variant in (counts["tiers"] as Dictionary).get(str(t), []):
					if int(tier) >= level:
						total_up += 1
			return float(total_up)
		"recruit":
			var total_rec: int = 0
			for t: Variant in _types_of(objective):
				total_rec += int((counts["units"] as Dictionary).get(str(t), 0))
			return float(total_rec)
		"assign":
			return float(int(counts["assigned"]))
		"population":
			return float(sim.units.size())
		"gather":
			return float(sim.gathered.get(str(objective.get("resource", "")), 0))
		"research":
			return float(sim.living.discoveries.size())
		"defeat", "survive_raid":
			return float(int(sim.raid_stats["defended"]))
		"prestige_unit", "prestige":
			return float(int(sim.raid_stats["prestige"]))
		"defend_for_time":
			return float(sim.raid_stats["seconds_held"])
		"complete_expedition":
			return float(int(sim.raid_stats["expeditions"]))
		"deliver_resources":
			return float(sim.raid_stats.get("delivered", {}).get(str(objective.get("resource", "")), 0))
		"maintain_resource":
			return float(sim.resources.get(str(objective.get("resource", "")), 0))
		"kill_enemy":
			return float(int(sim.raid_stats["kills_by"].get(str(objective.get("enemy", "raider")), 0)))
		"preserve_gate":
			return float(int(counts["gates"]))
		"secure_region", "scout_region":
			var region_id: String = str(objective.get("region", ""))
			var wanted: int = 1 if kind == "scout_region" else 3
			var states: Array = sim.chronicle.region_states()
			return 1.0 if states.find(sim.chronicle.region_state(region_id)) >= wanted else 0.0
		"construct_great_work":
			var gw: String = str(objective.get("id", objective.get("type", "")))
			var building_type: String = str(sim.chronicle.great_work_data(gw).get("building", gw))
			return float(int((counts["completed"] as Dictionary).get(building_type, 0)))
		"wonder":
			var want: String = str(objective.get("type", ""))
			return 1.0 if (sim.chronicle.great_works.has(want) or sim.chronicle.is_unlocked(want)) else 0.0
		"all":
			return 1.0
	return float(sim._objective_value(objective))


func _handle_objective(objective: Dictionary, wanted_builds: Dictionary, wanted_recruits: Dictionary) -> void:
	match str(objective["kind"]):
		"build", "upgrade", "construct_great_work":
			var level: int = int(objective.get("level", 1))
			var types: Array = _types_of(objective)
			if types.is_empty() and str(objective["kind"]) == "construct_great_work":
				types = [str(sim.chronicle.great_work_data(str(objective["id"])).get("building", str(objective["id"])))]
			var count_target: int = int(objective.get("count", 0))
			for type_name: String in types:
				var have: int = int((_counts()["any_building"] as Dictionary).get(type_name, 0))
				var need := 1
				if types.size() == 1 and count_target > 0:
					need = maxi(0, count_target - have)
				elif have > 0:
					need = 0
				if need > 0:
					wanted_builds[type_name] = maxi(int(wanted_builds.get(type_name, 0)), need)
				elif str(objective["kind"]) == "upgrade":
					for building: Dictionary in sim.buildings:
						if str(building["type"]) == type_name and int(building.get("tier", 1)) < level:
							if sim.upgrade(int(building["id"])):
								_count("upgrade")
		"recruit":
			for role: String in _types_of(objective):
				var count: int = int((_counts()["units"] as Dictionary).get(role, 0))
				var target: int = int(objective.get("count", 1))
				if count < target:
					wanted_recruits[role] = maxi(int(wanted_recruits.get(role, 0)), target - count)
		"population":
			var beds: int = int(_counts()["cottages"]) * 2
			if sim.units.size() < int(objective.get("count", 8)) or beds < int(objective.get("count", 8)):
				wanted_builds["cottage"] = maxi(int(wanted_builds.get("cottage", 0)), 1)
		"deliver_resources":
			var resource: String = str(objective.get("resource", "wood"))
			if sim.resources.get(resource, 0.0) >= float(objective.get("amount", 0)):
				if sim.deliver(resource, int(objective.get("amount", 0))):
					_count("deliver")
		"scout_region":
			_scout_region(str(objective.get("region", "")))
		"secure_region":
			_scout_region(str(objective.get("region", "")))
			_secure_region(str(objective.get("region", "")))
		"prestige_unit", "prestige":
			var has_bell := false
			for building: Dictionary in sim.buildings:
				if str(building["type"]) == "bell-tower" and float(building.get("hp", 1.0)) > 0.0:
					has_bell = true
			if not has_bell:
				wanted_builds["bell-tower"] = maxi(int(wanted_builds.get("bell-tower", 0)), 1)
			else:
				for unit: Dictionary in sim.units:
					if str(sim.troop_specs[unit["type"]]["role"]) != "combat" or float(unit["hp"]) <= 0.0 or int(unit.get("prestige", 0)) >= 5:
						continue
					var max_level: int = int(sim.troop_specs[unit["type"]]["maxLevel"])
					while int(unit["level"]) < max_level and sim.train(int(unit["id"])):
						pass
					if int(unit["level"]) >= max_level and sim.prestige(int(unit["id"])):
						_count("prestige")
					break
		"defeat", "survive_raid", "preserve_gate", "defend_for_time":
			pass  # handled by the live raid simulation


func _scout_region(region: String) -> void:
	if region == "" or sim.territories.region_state(region) != "unseen" or not sim.exploration.active.is_empty():
		return
	var crew: Array = []
	for unit: Dictionary in sim.units:
		if crew.size() >= 2:
			break
		if not sim.exploration.eligible(sim, unit):
			continue
		# Route-finding starts from the unit's tile; a villager standing on a
		# building footprint cannot route to a frontier exit.
		if sim._blocked(Vector2i(floori(float(unit["x"])), floori(float(unit["y"]))), false):
			continue
		crew.append(int(unit["id"]))
	if not crew.is_empty() and sim.exploration.begin(sim, region, crew):
		_count("scout")


func _secure_region(region: String) -> void:
	if region == "" or sim.territories.region_state(region) not in ["scouted", "contested"]:
		return
	if not sim.frontier.active.is_empty() or not sim.exploration.active.is_empty():
		return
	var crew: Array = []
	var candidates: Array = []
	for unit: Dictionary in sim.units:
		if float(unit["hp"]) <= 0.0 or sim.frontier.reserved(int(unit["id"])):
			continue
		if str(sim.troop_specs[unit["type"]]["role"]) == "combat":
			candidates.append(unit)
	candidates.sort_custom(func(a, b) -> bool: return int(a["level"]) > int(b["level"]) or (int(a["level"]) == int(b["level"]) and float(a["hp"]) > float(b["hp"])))
	for unit: Dictionary in candidates:
		if crew.size() >= 8:
			break
		crew.append(int(unit["id"]))
	# A player trains defenders before a hard expedition; mirror that so the
	# bot can secure expansion regions beyond the Act IV tutorial fight.
	for id: Variant in crew:
		var unit: Dictionary = sim.get_unit(int(id))
		while int(unit["level"]) < 8 and sim.train(int(id)):
			pass
	if not crew.is_empty() and sim.frontier.begin(sim, region, crew):
		_count("frontier")


func _build_needed(wanted: Dictionary) -> bool:
	var all_built := true
	for type_name: String in wanted.keys():
		if not sim.building_specs.has(type_name):
			continue
		for i: int in int(wanted[type_name]):
			if not _build_one(type_name):
				all_built = false
				break
	return all_built


func _types_of(objective: Dictionary) -> Array:
	var types: Array = objective.get("types", [])
	if types.is_empty() and objective.has("type"):
		types = [str(objective["type"])]
	return types


func _build_one(type_name: String) -> bool:
	for y: int in range(0, 16):
		for x: int in range(0, 20):
			if sim.build_reason(type_name, x, y).is_empty() and sim.build(type_name, x, y):
				_count("build:" + type_name)
				return true
	for parcel: String in sim.territories.claims:
		var bounds: Rect2i = sim.territories.parcel_bounds(parcel)
		for y: int in range(bounds.position.y, bounds.end.y):
			for x: int in range(bounds.position.x, bounds.end.x):
				if sim.build_reason(type_name, x, y).is_empty() and sim.build(type_name, x, y):
					_count("build:" + type_name)
					return true
	_try_claim()
	return false


func _try_claim() -> void:
	for parcel: String in sim.territories.claimable_parcels():
		if sim.claim_reason(parcel).is_empty() and sim.claim_parcel(parcel):
			_count("claim")
			return
	# No adjacent parcel is claimable yet: advance the region that parcel
	# links to (in practice Whisperwood borders the manor), as a player would
	# when the home parcel fills up.
	for parcel: String in sim.territories.claimable_parcels():
		var region: String = sim.territories.parcel_region(parcel)
		_scout_region(region)
		_secure_region(region)
		return


func _recruit_needed(wanted: Dictionary) -> void:
	beds_blocked = false
	for role: String in wanted.keys():
		for i: int in int(wanted[role]):
			var reason: String = sim.recruit_reason(role)
			if reason.contains("beds"):
				beds_blocked = true
			if not reason.is_empty():
				break
			if sim.recruit(role):
				_count("recruit:" + role)
			else:
				break
