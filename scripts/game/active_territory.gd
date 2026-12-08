extends Node3D

var territory_id: String = ""


func configure(data: Dictionary, render_origin: Vector3, tile_size: float) -> void:
	territory_id = str(data["id"])
	set_process(false)
	set_physics_process(false)
	var terrain: MeshInstance3D = $Terrain
	# The existing Manor renderer remains authoritative until physical expansion.
	if territory_id == "manor":
		terrain.hide()
		return
	var bounds: Rect2i = data["bounds"]
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(bounds.size) * tile_size
	terrain.mesh = mesh
	var centre: Vector2 = Vector2(bounds.position) + Vector2(bounds.size) * 0.5
	position = render_origin + Vector3(centre.x * tile_size, -0.01, centre.y * tile_size)
	var material := StandardMaterial3D.new()
	var colors: Dictionary = {"forest": Color("344b34"), "water": Color("334955"), "hills": Color("665e4d"), "plains": Color("66704b")}
	material.albedo_color = colors.get(str(data.get("biome", "plains")), colors["plains"])
	material.roughness = 1.0
	terrain.material_override = material
	if str(data.get("state", "")) == "developed":
		_build_outpost()


# Developed regions read as settled land: one hut, a banner pole and a lamp
# post. Static decoration only; no actors, AI or processing.
func _build_outpost() -> void:
	var post := Node3D.new()
	post.name = "Outpost"
	add_child(post)
	_add_part(post, Vector3(2.2, 1.4, 1.8), Vector3(0, 0.7, 0), Color("4a3a28"))
	_add_part(post, Vector3(2.6, 0.2, 2.2), Vector3(0, 1.5, 0), Color("6b3a2e"))
	_add_part(post, Vector3(0.12, 2.6, 0.12), Vector3(1.8, 1.3, 1.2), Color("3a2f22"))
	_add_part(post, Vector3(0.7, 0.5, 0.06), Vector3(1.8, 2.2, 1.2), Color("c9a44c"))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("e8b64c")
	lamp.light_energy = 0.6
	lamp.omni_range = 6.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(-1.6, 2.0, -1.0)
	post.add_child(lamp)


func _add_part(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	node.material_override = material
	node.position = at
	parent.add_child(node)
