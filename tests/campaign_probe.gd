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
## Observed (2026-12-07, Godot 4.7.2 headless, seeded):
## - Act II at 69s, Act III at 401s, Act IV at 1330s, Act V at 1671s
##   (29 of 44 quests in a 3600s budget).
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


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--seconds="):
			seconds_budget = float(argument.trim_prefix("--seconds="))
	_run.call_deferred()


func _run() -> void:
	sim = Sim.new()
	seed(12345)
	act_time[sim.chronicle.act] = 0.0
	act_open[sim.chronicle.act] = sim.chronicle.act_name(sim.chronicle.act)
	var elapsed := 0.0
	while elapsed < seconds_budget and sim.chronicle.act <= sim.chronicle.act_count():
		if policy_wait <= 0.0:
			_policy()
			policy_wait = 1.0
		sim.tick(STEP)
		_frontier_tick()
		elapsed += STEP
		policy_wait -= STEP
		var act: int = sim.chronicle.act
		if not act_time.has(act):
			act_time[act] = elapsed
			act_open[act] = sim.chronicle.act_name(act)
			print("ACT %d OPEN at t=%.0fs / %s / resources=%s" % [act, elapsed, act_open[act], JSON.stringify(sim.resources)])
	print("REACHED_ACT=", sim.chronicle.act, " QUESTS_DONE=", sim.completed_quests.size(), " OF=", sim.quests.size(), " ELAPSED=%.0fs" % elapsed)
	print("ACT_TIMES=", JSON.stringify(act_time))
	print("ACTIONS=", JSON.stringify(actions))
	var region_states := {}
	for region: String in sim.chronicle.region_order():
		region_states[region] = sim.territories.region_state(region)
	print("REGIONS=", JSON.stringify(region_states), " FRONTIER_LAST=", JSON.stringify(sim.frontier.last_result), " ATTEMPTS=", sim.frontier.attempt, " EXPLORATION=", JSON.stringify(sim.exploration.active), " EXPLO_LAST=", JSON.stringify(sim.exploration.last_result))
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
	for building: Dictionary in sim.buildings:
		if float(building.get("hp", 0.0)) <= 0.0 or float(building.get("remaining", 0.0)) > 0.0:
			continue
		var workplace: String = str(sim.building_specs[building["type"]].get("workplace", ""))
		if workplace == "":
			continue
		var crew := 0
		for unit: Dictionary in sim.units:
			if int(unit.get("workplace", -1)) == int(building["id"]):
				crew += 1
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
	var act: int = sim.chronicle.act
	var wanted_builds: Dictionary = {}
	var wanted_recruits: Dictionary = {}
	for quest: Dictionary in sim.quests:
		if int(quest["act"]) != act or str(quest["id"]) in sim.completed_quests:
			continue
		for objective: Dictionary in quest["objectives"]:
			if sim._objective_value(objective) >= sim._objective_target(objective):
				continue
			_handle_objective(objective, wanted_builds, wanted_recruits)
	pending_build = not _build_needed(wanted_builds)
	_recruit_needed(wanted_recruits)


func _handle_objective(objective: Dictionary, wanted_builds: Dictionary, wanted_recruits: Dictionary) -> void:
	match str(objective["kind"]):
		"build", "upgrade":
			var level: int = int(objective.get("level", 1))
			var types: Array = _types_of(objective)
			var count_target: int = int(objective.get("count", 0))
			for type_name: String in types:
				var have := 0
				for building: Dictionary in sim.buildings:
					if str(building["type"]) == type_name and float(building.get("hp", 1.0)) > 0.0:
						have += 1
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
				var count := 0
				for unit: Dictionary in sim.units:
					if str(unit["type"]) == role:
						count += 1
				if count == 0:
					wanted_recruits[role] = maxi(int(wanted_recruits.get(role, 0)), 1)
		"population":
			var beds := 0
			for building: Dictionary in sim.buildings:
				if str(building["type"]) == "cottage" and float(building.get("hp", 1.0)) > 0.0:
					beds += 2
			if sim.units.size() < int(objective.get("count", 8)) or beds < int(objective.get("count", 8)):
				wanted_builds["cottage"] = maxi(int(wanted_builds.get("cottage", 0)), 1)
		"deliver_resources":
			var resource: String = str(objective.get("resource", "wood"))
			if sim.resources.get(resource, 0.0) >= float(objective.get("amount", 0)):
				if sim.deliver(resource, int(objective.get("amount", 0))):
					_count("deliver")
		"scout_region":
			var region: String = str(objective.get("region", ""))
			if sim.territories.region_state(region) == "unseen" and sim.exploration.active.is_empty():
				var crew: Array = []
				for unit: Dictionary in sim.units:
					if crew.size() < 2 and not sim.exploration.reserved(int(unit["id"])):
						crew.append(int(unit["id"]))
				if not crew.is_empty() and sim.exploration.begin(sim, region, crew):
					_count("scout")
		"secure_region":
			var region: String = str(objective.get("region", ""))
			var state: String = sim.territories.region_state(region)
			if state in ["scouted", "contested"] and sim.frontier.active.is_empty() and sim.exploration.active.is_empty():
				var crew: Array = []
				for unit: Dictionary in sim.units:
					if crew.size() >= 4:
						break
					if float(unit["hp"]) <= 0.0 or sim.frontier.reserved(int(unit["id"])):
						continue
					if str(sim.troop_specs[unit["type"]]["role"]) == "combat":
						crew.append(int(unit["id"]))
				if not crew.is_empty() and sim.frontier.begin(sim, region, crew):
					_count("frontier")
		"defeat", "survive_raid", "preserve_gate", "defend_for_time":
			pass  # handled by the live raid simulation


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
