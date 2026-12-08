extends RefCounted

const STATES: Array[String] = ["unseen", "scouted", "contested", "secured", "developed"]
var definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/territories.json"))
var region_definitions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chronicle.json"))["regions"]
var regions: Dictionary = {}
var claims: Array[String] = ["manor"]
var manor_origin: Vector2i
var starter_bounds: Rect2i
var world_bounds: Rect2i
var revision: int = 0
var _home_tiles: Dictionary = {}
var _playable_bounds: Rect2i


func _init() -> void:
	manor_origin = Vector2i(int(definitions["manor_origin"][0]), int(definitions["manor_origin"][1]))
	var b: Array = definitions["starter_bounds"]
	starter_bounds = Rect2i(int(b[0]), int(b[1]), int(b[2]), int(b[3]))
	var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	world_bounds = Rect2i(-manor_origin, Vector2i(int(world["width"]), int(world["height"])))
	for id: String in region_definitions:
		regions[id] = "unseen"
	_rebuild_claims()


func to_macro(tile: Vector2i) -> Vector2i:
	return tile + manor_origin


func to_local(tile: Vector2i) -> Vector2i:
	return tile - manor_origin


func is_tile_inside_world(tile: Vector2i) -> bool:
	return world_bounds.has_point(tile)


func territory_for_tile(tile: Vector2i) -> String:
	if not is_tile_inside_world(tile): return ""
	if starter_bounds.has_point(tile): return "manor"
	for id: String in claims:
		if parcel_bounds(id).has_point(tile): return id
	for id: String in region_definitions:
		if region_bounds(id).has_point(tile): return id
	var size: int = int(definitions["parcel_size"])
	return "parcel:%d,%d" % [floori(float(tile.x) / size), floori(float(tile.y) / size)]


func region_state(id: String) -> String:
	return str(regions.get(id, "unseen"))


func region_owner(id: String) -> String:
	var state: String = region_state(id)
	if state in ["secured", "developed"]: return "manor"
	return str(region_definitions.get(id, {}).get("faction", "unknown")) if state == "contested" else "unknown"


func region_bounds(id: String) -> Rect2i:
	var b: Array = definitions["regions"].get(id, {}).get("bounds", [])
	return Rect2i(to_local(Vector2i(int(b[0]), int(b[1]))), Vector2i(int(b[2]), int(b[3]))) if b.size() == 4 else Rect2i()


func region_data(id: String) -> Dictionary:
	if id == "manor":
		return {"id": id, "name": "The Manor", "bounds": starter_bounds, "biome": "plains", "state": "developed", "owner": "manor"}
	if id.begins_with("parcel:"):
		var bounds: Rect2i = parcel_bounds(id)
		if not bounds.has_area(): return {}
		var linked: String = parcel_region(id)
		return {"id": id, "name": "Frontier Parcel", "bounds": bounds, "biome": definitions["regions"][linked]["biome"], "state": "secured" if id in claims else region_state(linked), "owner": "manor" if id in claims else "unknown"}
	if not region_definitions.has(id): return {}
	var data: Dictionary = region_definitions[id].duplicate(true)
	data.merge({"id": id, "world_position": Vector2i(int(data["x"]), int(data["y"])), "bounds": region_bounds(id), "biome": definitions["regions"][id]["biome"], "state": region_state(id), "owner": region_owner(id)}, true)
	return data


func is_tile_claimed(tile: Vector2i) -> bool:
	if _home_tiles.has(tile): return true
	for id: String in region_definitions:
		if region_owner(id) == "manor" and region_bounds(id).has_point(tile): return true
	return false


func is_tile_buildable(tile: Vector2i) -> bool:
	return _home_tiles.has(tile)


# Remote ownership does not connect a distant domain to the local tile router.
func can_unit_enter_tile(tile: Vector2i) -> bool:
	return _home_tiles.has(tile)


func can_unit_enter_point(x: float, y: float) -> bool:
	if not is_finite(x) or not is_finite(y): return false
	# Validate before Vector2i conversion, which would wrap oversized coordinates.
	if x < world_bounds.position.x or x >= world_bounds.end.x or y < world_bounds.position.y or y >= world_bounds.end.y: return false
	return can_unit_enter_tile(Vector2i(floori(x), floori(y)))


func can_build_at_tile(tile: Vector2i, size: int) -> bool:
	if size < 1 or not world_bounds.encloses(Rect2i(tile, Vector2i.ONE * size)): return false
	for y: int in range(tile.y, tile.y + size):
		for x: int in range(tile.x, tile.x + size):
			if not is_tile_buildable(Vector2i(x, y)): return false
	return true


func current_playable_bounds() -> Rect2i:
	return _playable_bounds


func buildable_tile_count() -> int:
	return _home_tiles.size()


func parcel_bounds(id: String) -> Rect2i:
	if id == "manor": return starter_bounds
	if not id.begins_with("parcel:"): return Rect2i()
	var parts: PackedStringArray = id.trim_prefix("parcel:").split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return Rect2i()
	var x: int = int(parts[0])
	var y: int = int(parts[1])
	if id != "parcel:%d,%d" % [x, y]: return Rect2i()
	var size: int = int(definitions["parcel_size"])
	if absi(x) > world_bounds.size.x or absi(y) > world_bounds.size.y: return Rect2i()
	var bounds := Rect2i(x * size, y * size, size, size)
	if not world_bounds.encloses(bounds) or starter_bounds.intersects(bounds): return Rect2i()
	return bounds


func parcel_region(id: String) -> String:
	var bounds: Rect2i = parcel_bounds(id)
	if not bounds.has_area() or id == "manor": return ""
	var centre: Vector2 = Vector2(bounds.position) + Vector2(bounds.size) * 0.5 + Vector2(manor_origin)
	var nearest: String = ""
	var distance: float = INF
	for region_id: String in region_definitions:
		var data: Dictionary = region_definitions[region_id]
		var gap: float = centre.distance_squared_to(Vector2(float(data["x"]), float(data["y"])))
		if gap < distance:
			distance = gap
			nearest = region_id
	return nearest


func claim_cost() -> Dictionary:
	return definitions.get("claim_cost", {"wood": 80, "gold": 30})


func claim_min_act() -> int:
	return int(definitions.get("claim_min_act", 4))


func is_claimed(id: String) -> bool:
	return id in claims


func is_adjacent_to_claims(id: String) -> bool:
	var bounds: Rect2i = parcel_bounds(id)
	if not bounds.has_area():
		return false
	for claimed: String in claims:
		if _adjacent(parcel_bounds(claimed), bounds):
			return true
	return false


func claimable_parcels() -> Array[String]:
	var out: Array[String] = []
	var size: int = int(definitions["parcel_size"])
	var min_px: int = floori(float(world_bounds.position.x) / size) - 1
	var max_px: int = floori(float(world_bounds.end.x) / size) + 1
	var min_py: int = floori(float(world_bounds.position.y) / size) - 1
	var max_py: int = floori(float(world_bounds.end.y) / size) + 1
	for px: int in range(min_px, max_px + 1):
		for py: int in range(min_py, max_py + 1):
			var id: String = "parcel:%d,%d" % [px, py]
			if id in claims:
				continue
			if not parcel_bounds(id).has_area():
				continue
			if is_adjacent_to_claims(id):
				out.append(id)
	return out


func add_claim(id: String) -> bool:
	if id in claims:
		return false
	var candidate: Dictionary = {"version": 1, "map": definitions["map"], "claims": claims.duplicate(), "regions": regions.duplicate()}
	(candidate["claims"] as Array).append(id)
	if not valid(candidate):
		return false
	claims.assign(candidate["claims"])
	_rebuild_claims()
	revision += 1
	return true


func state() -> Dictionary:
	return {"version": 1, "map": definitions["map"], "claims": claims.duplicate(), "regions": regions.duplicate()}


func valid(data: Variant) -> bool:
	if not data is Dictionary: return false
	if not (data.get("version") is int or data.get("version") is float) or data["version"] != 1 or data.get("map") != definitions["map"]: return false
	if not data.get("claims") is Array or not data.get("regions") is Dictionary: return false
	if data["regions"].size() != region_definitions.size(): return false
	for id: Variant in data["regions"]:
		if not id is String or not region_definitions.has(id) or not data["regions"][id] is String or data["regions"][id] not in STATES: return false
	if data["claims"].is_empty() or data["claims"].size() > world_bounds.get_area() or "manor" not in data["claims"]: return false
	var pending: Dictionary = {}
	for id: Variant in data["claims"]:
		if not id is String or pending.has(id): return false
		var bounds: Rect2i = parcel_bounds(id)
		if not bounds.has_area(): return false
		if id != "manor" and data["regions"][parcel_region(id)] not in ["secured", "developed"]: return false
		pending[id] = bounds
	var connected: Array[Rect2i] = [starter_bounds]
	pending.erase("manor")
	# Flood adjacent parcel rectangles, never their enclosing bounding rectangle.
	while not pending.is_empty():
		var reached: Array[String] = []
		for id: String in pending:
			for bounds: Rect2i in connected:
				if _adjacent(bounds, pending[id]):
					reached.append(id)
					break
		if reached.is_empty(): return false
		for id: String in reached:
			connected.append(pending[id])
			pending.erase(id)
	return true


func _adjacent(a: Rect2i, b: Rect2i) -> bool:
	var shared_x: bool = maxi(a.position.x, b.position.x) < mini(a.end.x, b.end.x)
	var shared_y: bool = maxi(a.position.y, b.position.y) < mini(a.end.y, b.end.y)
	return (shared_x and (a.end.y == b.position.y or b.end.y == a.position.y)) or (shared_y and (a.end.x == b.position.x or b.end.x == a.position.x))


func restore(data: Dictionary) -> bool:
	if not valid(data): return false
	claims.assign(data["claims"])
	regions = data["regions"].duplicate()
	_rebuild_claims()
	revision += 1
	return true


func _rebuild_claims() -> void:
	_home_tiles.clear()
	_playable_bounds = starter_bounds
	for id: String in claims:
		var bounds: Rect2i = parcel_bounds(id)
		_playable_bounds = _playable_bounds.merge(bounds)
		for y: int in range(bounds.position.y, bounds.end.y):
			for x: int in range(bounds.position.x, bounds.end.x):
				_home_tiles[Vector2i(x, y)] = true
