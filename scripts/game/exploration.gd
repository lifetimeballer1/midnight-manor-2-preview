extends RefCounted

const PHASES: Array[String] = ["muster", "departing", "travel", "return_travel", "returning"]
var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/exploration.json"))
var active: Dictionary = {}
var last_result: Dictionary = {}
var attempt: int = 0


func reserved(id: int) -> bool:
	for member: Dictionary in active.get("crew", []):
		if int(member["id"]) == id: return true
	return false


func offsite(id: int) -> bool:
	return active.get("phase", "") in ["travel", "return_travel"] and reserved(id)


func eligible(sim, unit: Dictionary) -> bool:
	return not unit.is_empty() and float(unit["hp"]) > 0 and (str(unit["type"]) in config["roles"] or sim.troop_specs[unit["type"]]["role"] == "combat") and not sim.unit_reserved(int(unit["id"]))


func reason(sim, region: String, crew: Array) -> String:
	if not active.is_empty() or not sim.frontier.active.is_empty(): return "A party is already away."
	if sim.chronicle.region_data(region).is_empty(): return "Unknown region."
	if sim.territories.region_state(region) != "unseen": return "Already charted / use a patrol or contest expedition."
	if sim.chronicle.act < int(config["min_act"]): return "Scouting opens in Act IV."
	if sim.raid_active or sim.raid_warning: return "Hold the Manor until the alarm passes."
	if crew.is_empty() or crew.size() > int(config["max_crew"]): return "Choose one to four scouts or escorts."
	var seen: Dictionary = {}
	for id: Variant in crew:
		if not id is int or seen.has(id) or not eligible(sim, sim.get_unit(int(id))): return "Choose each living eligible villager once."
		seen[id] = true
	return "" if sim._affordable(config["cost"]) else "Scouting requires 15 Food and 5 Gold."


func _duration(crew: Array, roles: Dictionary) -> float:
	var duration: float = float(config["travel_seconds"])
	for member: Dictionary in crew:
		duration = minf(duration, float(roles[member["type"]].get("expedition", {}).get("durationSec", duration)))
	return duration


func _event(region: String, number: int) -> String:
	if number % 2 != 0: return ""
	var index: int = posmod(region.hash() + number, config["events"].size())
	return str(config["events"][index]["id"])


func _exit(sim, crew: Array, region: String) -> Dictionary:
	var destination: Vector2 = Vector2(sim.territories.region_data(region)["world_position"])
	var candidates: Array[Vector2i] = []
	var bounds: Rect2i = sim.territories.current_playable_bounds()
	for y: int in range(maxi(0, bounds.position.y), bounds.end.y):
		for x: int in range(maxi(0, bounds.position.x), bounds.end.x):
			var tile := Vector2i(x, y)
			if not sim._inside(tile) or sim._blocked(tile, false): continue
			for direction: Vector2i in sim.DIRECTIONS:
				if not sim._inside(tile + direction):
					candidates.append(tile)
					break
	candidates.sort_custom(func(a: Vector2i, b: Vector2i): return Vector2(sim.territories.to_macro(a)).distance_squared_to(destination) < Vector2(sim.territories.to_macro(b)).distance_squared_to(destination))
	for tile: Vector2i in candidates:
		var point: Vector2 = Vector2(tile) + Vector2(0.5, 0.5)
		var muster: Vector2 = point
		for direction: Vector2i in sim.DIRECTIONS:
			var inside: Vector2i = tile + direction
			if inside.x >= 0 and inside.y >= 0 and sim._inside(inside) and not sim._blocked(inside, false):
				muster = Vector2(inside) + Vector2(0.5, 0.5)
				break
		for building: Dictionary in sim.buildings:
			if building["type"] == "gate" and building["hp"] > 0 and building["remaining"] <= 0 and not sim._blocked(Vector2i(int(building["x"]), int(building["y"])), false):
				var gate: Vector2 = sim.center(building)
				var accessible: bool = not sim._cached_route(Vector2i(gate), tile, false).is_empty()
				for member: Dictionary in crew:
					accessible = accessible and not sim._cached_route(Vector2i(sim.position_of(sim.get_unit(int(member["id"])))), Vector2i(gate), false).is_empty()
				if accessible:
					muster = gate
					break
		var reachable: bool = true
		for member: Dictionary in crew:
			var unit: Dictionary = sim.get_unit(int(member["id"]))
			var start := Vector2i(floori(float(unit["x"])), floori(float(unit["y"])))
			reachable = reachable and not sim._cached_route(start, Vector2i(muster), false).is_empty()
			reachable = reachable and not sim._cached_route(Vector2i(muster), tile, false).is_empty()
		if reachable: return {"exit": [point.x, point.y], "muster": [muster.x, muster.y]}
	return {}


func begin(sim, region: String, ids: Array) -> bool:
	sim.notice = reason(sim, region, ids)
	if not sim.notice.is_empty(): return false
	var crew: Array[Dictionary] = []
	for id: int in ids:
		var unit: Dictionary = sim.get_unit(id)
		crew.append({"id": id, "type": unit["type"], "level": unit["level"], "max_hp": unit["max_hp"], "home": [unit["x"], unit["y"]], "workplace": unit["workplace"], "order": unit["order"].duplicate(), "hold": unit["hold"]})
	var route: Dictionary = _exit(sim, crew, region)
	if route.is_empty():
		sim.notice = "No reachable frontier exit / open a route through the walls."
		return false
	if not sim._spend(config["cost"]): return false
	attempt += 1
	var duration: float = _duration(crew, sim.troop_specs)
	active = {"id": attempt, "region": region, "phase": "muster", "crew": crew, "exit": route["exit"], "muster": route["muster"], "duration": duration, "remaining": duration, "clock": 0.0, "local_seconds": 0.0, "discovered": false, "cancelled": false, "event": _event(region, attempt), "gold": 0, "insight": 0.0}
	for member: Dictionary in crew:
		var unit: Dictionary = sim.get_unit(int(member["id"]))
		unit["workplace"] = -1
		unit["post"] = -1
		unit["sx"] = -1.0
		unit["sy"] = -1.0
		unit["order"] = []
		unit["hold"] = false
		sim._clear_facing(unit)
		sim.paths.erase(int(unit["id"]))
	sim.notice = "Scouting party mustering / provisions committed."
	return true


func cancel(sim) -> bool:
	if active.is_empty() or active["phase"] in ["return_travel", "returning"]: return false
	active["cancelled"] = true
	active["phase"] = "return_travel" if active["phase"] == "travel" else "returning"
	active["remaining"] = active["duration"]
	active["local_seconds"] = 0.0
	sim.notice = "Scouting party recalled / used provisions are not refunded."
	return true


func tick(sim, dt: float) -> void:
	if active.is_empty() or sim.paused or not is_finite(dt) or dt <= 0 or dt > 1: return
	var phase: String = active["phase"]
	if phase in ["muster", "departing", "returning"]:
		if phase != "returning" and (sim.raid_warning or sim.raid_active): cancel(sim); return
		active["local_seconds"] += dt
		var arrived: bool = true
		for member: Dictionary in active["crew"]:
			var unit: Dictionary = sim.get_unit(int(member["id"]))
			if unit["hp"] <= 0:
				_finish(sim, "blocked")
				return
			var values: Array = member["home"] if phase == "returning" else active["muster"] if phase == "muster" else active["exit"]
			var goal := Vector2(float(values[0]), float(values[1]))
			if phase == "returning" and sim._blocked(Vector2i(goal), false): goal = sim._cached_edge_goal(unit, sim._hall())
			var reached: bool = sim._walk(unit, goal, dt)
			if reached: unit["phase"] = "idle"
			arrived = arrived and reached
		if active["local_seconds"] > float(config["local_timeout"]):
			_finish(sim, "blocked")
		elif arrived:
			active["local_seconds"] = 0.0
			if phase == "muster": active["phase"] = "departing"
			elif phase == "departing": active["phase"] = "travel"
			else: _finish(sim, "recalled" if active["cancelled"] else "returned")
		return
	active["clock"] += dt
	if active["clock"] < 1.0: return
	var step: float = floorf(float(active["clock"]))
	active["clock"] -= step
	active["remaining"] = maxf(0.0, float(active["remaining"]) - step)
	if active["remaining"] > 0: return
	if phase == "travel":
		_discover(sim)
		active["phase"] = "return_travel"
		active["remaining"] = active["duration"]
	else:
		var entry: Dictionary = _exit(sim, active["crew"], active["region"])
		if entry.is_empty():
			# The world changed while the party was away (a new building can
			# block the old exit tile). Reuse the route out rather than
			# stranding the party in return_travel forever; the returning
			# walk's local timeout still finishes a truly blocked party.
			entry = {"exit": active["exit"], "muster": active["muster"]}
		active["exit"] = entry["exit"]
		for member: Dictionary in active["crew"]:
			var unit: Dictionary = sim.get_unit(int(member["id"]))
			unit["x"] = entry["exit"][0]
			unit["y"] = entry["exit"][1]
			unit["phase"] = "idle"
		active["phase"] = "returning"
		active["local_seconds"] = 0.0


func _discover(sim) -> void:
	if active["discovered"]: return
	active["discovered"] = true
	if sim.territories.region_state(active["region"]) != "unseen": return
	if not sim.chronicle.set_region(active["region"], "scouted").is_empty(): return
	var before: float = sim.living.insight
	sim.living.insight = minf(float(sim.living.config["research"]["insight_cap"]), before + float(config["discovery_insight"]))
	active["insight"] = sim.living.insight - before
	sim.notice = "Charted / " + str(sim.chronicle.region_data(active["region"])["name"]) + ". The scouting party is returning."
	for event: Dictionary in config["events"]:
		if event["id"] == active["event"]:
			active["gold"] = int(event["gold"])
			sim._reward({"gold": int(event["gold"])})
			sim.notice += " " + str(event["text"])
			break


func _finish(sim, status: String) -> void:
	var members: Array = active["crew"].duplicate(true)
	if status == "returned" and active["discovered"]: sim.raid_stats["expeditions"] += 1
	last_result = {"id": active["id"], "region": active["region"], "status": status, "event": active["event"] if active["discovered"] else "", "gold": active["gold"], "insight": active["insight"]}
	active = {}
	for member: Dictionary in members:
		var unit: Dictionary = sim.get_unit(int(member["id"]))
		if int(member["workplace"]) >= 0: sim.assign(int(member["id"]), int(member["workplace"]))
		unit["order"] = member["order"].duplicate()
		unit["hold"] = member["hold"]
		unit["phase"] = "idle" if unit["hp"] > 0 else "death"
		sim.paths.erase(int(member["id"]))
	sim._auto_assign()
	sim.notice = "Scouting party %s / village duties resume." % status


func macro_position(sim) -> Vector2:
	if active.is_empty(): return Vector2.ZERO
	var start := Vector2(float(active["exit"][0]), float(active["exit"][1])) + Vector2(sim.territories.manor_origin)
	var target: Vector2 = Vector2(sim.territories.region_data(active["region"])["world_position"])
	var progress: float = 1.0 - float(active["remaining"]) / float(active["duration"])
	if active["phase"] == "travel": return start.lerp(target, progress)
	if active["phase"] == "return_travel": return target.lerp(start, progress)
	var unit: Dictionary = sim.get_unit(int(active["crew"][0]["id"]))
	return sim.position_of(unit) + Vector2(sim.territories.manor_origin)


func state() -> Dictionary:
	return {"version": 1, "active": active.duplicate(true), "last_result": last_result.duplicate(true), "attempt": attempt}


func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0


func _point(value: Variant, world) -> bool:
	if not value is Array or value.size() != 2: return false
	for part: Variant in value:
		if not (part is int or part is float) or not is_finite(float(part)): return false
	return world.can_unit_enter_point(float(value[0]), float(value[1]))


func valid(data: Variant, payload: Dictionary, world, roles: Dictionary) -> bool:
	if not data is Dictionary or data.get("version") != 1 or not data.get("active") is Dictionary or not data.get("last_result") is Dictionary: return false
	if not _number(data.get("attempt")) or float(data["attempt"]) != floorf(float(data["attempt"])): return false
	var result: Dictionary = data["last_result"]
	if not result.is_empty():
		if result.get("region", "") not in world.region_definitions or result.get("status", "") not in ["returned", "recalled", "blocked"]: return false
		for field: String in ["id", "gold", "insight"]:
			if not _number(result.get(field)): return false
		if result["id"] < 1 or result["id"] > data["attempt"] or result["gold"] > 10 or result["insight"] > config["discovery_insight"]: return false
		if float(result["id"]) != floorf(float(result["id"])) or float(result["gold"]) != floorf(float(result["gold"])): return false
		if not result.get("event") is String or (result["event"] != "" and result["event"] != _event(str(result["region"]), int(result["id"]))): return false
	var party: Dictionary = data["active"]
	if party.is_empty(): return true
	if int(payload["chronicle"]["act"]) < int(config["min_act"]) or not payload["frontier"]["active"].is_empty(): return false
	if party.get("id") != data["attempt"] or party["id"] < 1 or party.get("region", "") not in world.region_definitions or party.get("phase", "") not in PHASES: return false
	if not party.get("discovered") is bool or not party.get("cancelled") is bool or not party.get("crew") is Array or party["crew"].is_empty() or party["crew"].size() > int(config["max_crew"]): return false
	if party.get("event", "") != _event(str(party["region"]), int(party["id"])): return false
	for field: String in ["duration", "remaining", "clock", "local_seconds", "gold", "insight"]:
		if not _number(party.get(field)): return false
	if party["remaining"] > party["duration"] or party["clock"] >= 1 or party["local_seconds"] > float(config["local_timeout"]) + 1 or party["gold"] > 10 or party["insight"] > config["discovery_insight"]: return false
	if not _point(party.get("exit"), world) or not _point(party.get("muster"), world): return false
	if party["phase"] in ["muster", "departing", "travel"] and (party["discovered"] or party["cancelled"] or world.region_state(party["region"]) != "unseen"): return false
	if party["discovered"] and world.region_state(party["region"]) == "unseen": return false
	if not party["discovered"] and (party["gold"] != 0 or party["insight"] != 0): return false
	if party["phase"] in ["return_travel", "returning"] and not party["discovered"] and not party["cancelled"]: return false
	var seen: Dictionary = {}
	for member: Variant in party["crew"]:
		if not member is Dictionary or not _number(member.get("id")) or float(member["id"]) != floorf(float(member["id"])) or seen.has(int(member["id"])): return false
		if member.get("type", "") not in roles or not _number(member.get("level")) or not _number(member.get("max_hp")): return false
		if member["type"] not in config["roles"] and roles[member["type"]]["role"] != "combat": return false
		if not _point(member.get("home"), world) or not member.get("hold") is bool or not member.get("order") is Array: return false
		if not member["order"].is_empty() and not _point(member["order"], world): return false
		if not (member.get("workplace") is int or member.get("workplace") is float) or float(member["workplace"]) != floorf(float(member["workplace"])) or member["workplace"] < -1: return false
		if member["workplace"] != -1:
			var workplace_exists: bool = false
			for building: Dictionary in payload["buildings"]:
				if building["id"] == member["workplace"]: workplace_exists = true
			if not workplace_exists: return false
		var found: bool = false
		for unit: Dictionary in payload["units"]:
			if unit["id"] == member["id"] and unit["type"] == member["type"] and unit["level"] == member["level"] and unit["max_hp"] == member["max_hp"] and unit["workplace"] == -1: found = true
		if not found: return false
		seen[int(member["id"])] = true
	return party["duration"] == _duration(party["crew"], roles)


func restore(data: Dictionary) -> void:
	active = data["active"].duplicate(true)
	last_result = data["last_result"].duplicate(true)
	attempt = int(data["attempt"])
