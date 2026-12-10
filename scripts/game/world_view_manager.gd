extends Node3D

const Sector = preload("res://scenes/active_territory.tscn")
var max_active: int = 3
var render_origin := Vector3(-20, 0, -16)
var tile_size: float = 2.0
var loaded: Dictionary = {}


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func sync(world, requested: Array) -> bool:
	if requested.size() > world.region_definitions.size() + world.claims.size(): return false
	var records: Dictionary = {}
	for id: Variant in requested:
		if not id is String: return false
		var data: Dictionary = world.region_data(id)
		if data.is_empty() or (id != "manor" and data["state"] == "unseen"): return false
		if records.size() < clampi(max_active, 1, 3): records[id] = data
	# Detach before instantiating replacements so inactive roots leave the tree now.
	for id: String in loaded.keys():
		if not records.has(id):
			var view: Node3D = loaded[id]
			loaded.erase(id)
			remove_child(view)
			view.queue_free()
	for id: String in records:
		if loaded.has(id): continue
		var view = Sector.instantiate()
		add_child(view)
		view.configure(records[id], render_origin, tile_size)
		loaded[id] = view
	return true
