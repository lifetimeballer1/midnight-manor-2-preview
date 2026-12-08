extends Control

signal region_selected(id: String)

const UI = preload("res://scripts/game/village_ui.gd")
const STAMPS: Dictionary = {"unseen": "?", "scouted": "S", "contested": "!", "secured": "+", "developed": "D"}
var markers: Dictionary = {}
var selected: String = "manor"
var zoom: float = 1.0
var pan := Vector2.ZERO
var source
var kit
var signature: Array = []
var dragging: bool = false
var touch_id: int = -1
var last_pointer := Vector2.ZERO


func setup(sim, ui, selection: String) -> void:
	source = sim
	kit = ui
	selected = selection
	custom_minimum_size = Vector2(0, 300)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var ids: Array = ["manor"]
	ids.append_array(sim.chronicle.region_order())
	for id: String in ids:
		var marker: Button = kit.command_button("?", select_region.bind(id), self, 44.0)
		marker.custom_minimum_size = Vector2(44, 44)
		marker.add_theme_font_size_override("font_size", 17)
		markers[id] = marker
	resized.connect(_layout_markers)
	refresh(sim)
	set_process(false)
	set_physics_process(false)


func refresh(sim) -> void:
	source = sim
	var next: Array = [sim.territories.revision, sim.territories.regions.hash(), sim.living.revision, sim.frontier.active.get("region", ""), sim.frontier.active.get("status", ""), sim.exploration.active.get("phase", ""), ceili(float(sim.exploration.active.get("remaining", 0)))]
	if next == signature: return
	signature = next
	for id: String in markers:
		var state: String = "developed" if id == "manor" else sim.territories.region_state(id)
		var marker: Button = markers[id]
		marker.text = "M" if id == "manor" else STAMPS[state]
		marker.tooltip_text = "The Manor" if id == "manor" else ("Uncharted land / scout to reveal" if state == "unseen" else str(sim.chronicle.region_data(id)["name"]) + " / " + state.capitalize())
		kit.paint_command(marker, "gold" if id == selected else ("danger" if state == "contested" else "normal"))
	_layout_markers()


func select_region(id: String) -> void:
	if not markers.has(id): return
	selected = id
	signature.clear()
	refresh(source)
	region_selected.emit(id)


func fit() -> void:
	zoom = 1.0
	pan = Vector2.ZERO
	dragging = false
	touch_id = -1
	_layout_markers()


func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, 1.0, 3.0)
	_layout_markers()


func _scale() -> float:
	var dimensions: Vector2 = Vector2(source.territories.world_bounds.size)
	return maxf(0.1, minf((size.x - 52) / dimensions.x, (size.y - 52) / dimensions.y)) * zoom


func _point(macro: Vector2) -> Vector2:
	var dimensions: Vector2 = Vector2(source.territories.world_bounds.size)
	return (size - dimensions * _scale()) * 0.5 + macro * _scale() + pan


func _macro_position(id: String) -> Vector2:
	if id == "manor":
		var bounds: Rect2i = source.territories.starter_bounds
		return Vector2(source.territories.manor_origin + bounds.position) + Vector2(bounds.size) * 0.5
	return Vector2(source.territories.region_data(id)["world_position"])


func _layout_markers() -> void:
	if source == null or size.x < 52 or size.y < 52: return
	var extent: Vector2 = (Vector2(source.territories.world_bounds.size) * _scale() - (size - Vector2(52, 52))).max(Vector2.ZERO) * 0.5
	pan = pan.clamp(-extent, extent)
	var occupied: Array[Rect2] = []
	for id: String in markers:
		var point: Vector2 = _point(_macro_position(id))
		var marker: Button = markers[id]
		marker.visible = Rect2(Vector2(22, 22), size - Vector2(44, 44)).has_point(point)
		if not marker.visible: continue
		var position: Vector2 = point - Vector2(22, 22)
		# Offset close touch targets without changing their geographic anchor.
		var candidates: Array[Vector2] = [position]
		for bounds: Rect2 in occupied:
			candidates.append_array([Vector2(position.x, bounds.end.y + 4), Vector2(position.x, bounds.position.y - 48), Vector2(bounds.end.x + 4, position.y), Vector2(bounds.position.x - 48, position.y)])
		var closest: float = INF
		for location: Vector2 in candidates:
			var candidate := Rect2(location, Vector2(44, 44))
			if not Rect2(Vector2.ZERO, size).encloses(candidate): continue
			var overlap: bool = false
			for bounds: Rect2 in occupied:
				if bounds.grow(2).intersects(candidate): overlap = true
			var distance: float = location.distance_squared_to(point - Vector2(22, 22))
			if not overlap and distance < closest:
				position = candidate.position
				closest = distance
		if closest == INF:
			marker.hide()
			continue
		marker.position = position
		marker.size = Vector2(44, 44)
		occupied.append(Rect2(position, marker.size))
	queue_redraw()


func _draw() -> void:
	if source == null: return
	draw_rect(Rect2(Vector2.ZERO, size), UI.IRON)
	var world = source.territories
	var macro_size: Vector2 = Vector2(world.world_bounds.size)
	for x: int in range(0, int(macro_size.x) + 1, 4):
		draw_line(_point(Vector2(x, 0)), _point(Vector2(x, macro_size.y)), Color(UI.EDGE, 0.12), 1.0)
	for y: int in range(0, int(macro_size.y) + 1, 4):
		draw_line(_point(Vector2(0, y)), _point(Vector2(macro_size.x, y)), Color(UI.EDGE, 0.12), 1.0)
	var colors: Dictionary = {"forest": Color("344737"), "plains": Color("655c3c"), "hills": Color("66564b"), "water": Color("334550")}
	for id: String in world.regions:
		if world.region_state(id) == "unseen": continue
		var data: Dictionary = world.region_data(id)
		var bounds: Rect2i = data["bounds"]
		var area := Rect2(_point(Vector2(world.to_macro(bounds.position))), Vector2(bounds.size) * _scale())
		draw_rect(area, colors[data["biome"]])
		draw_rect(area, UI.BRASS if world.region_owner(id) == "manor" else UI.EDGE, false, 1.0)
	for id: String in world.claims:
		var bounds: Rect2i = world.parcel_bounds(id)
		var area := Rect2(_point(Vector2(world.to_macro(bounds.position))), Vector2(bounds.size) * _scale())
		draw_rect(area, UI.WALNUT_LIGHT)
		draw_rect(area, UI.BRASS, false, 2.0)
	for parcel: String in world.claimable_parcels().slice(0, 24):
		var edge: Rect2i = world.parcel_bounds(parcel)
		var outline := Rect2(_point(Vector2(world.to_macro(edge.position))), Vector2(edge.size) * _scale())
		draw_rect(outline, Color(UI.BRASS, 0.12))
		draw_rect(outline, Color(UI.BRASS, 0.65), false, 1.0)
	for key: String in source.living.cells:
		if not source.living.cells[key].get("stone", false): continue
		var parts: PackedStringArray = key.split(",")
		var tile := Vector2i(int(parts[0]), int(parts[1]))
		draw_circle(_point(Vector2(world.to_macro(tile)) + Vector2(0.5, 0.5)), maxf(1.0, _scale() * 0.25), UI.GOLD)
	for id: String in markers:
		var marker: Button = markers[id]
		if marker.visible:
			draw_line(_point(_macro_position(id)), marker.position + marker.size * 0.5, UI.EDGE, 1.0)
	var expedition: String = str(source.frontier.active.get("region", ""))
	if markers.has(expedition):
		var point: Vector2 = _point(_macro_position(expedition))
		draw_circle(point + Vector2(20, -20), 6.0, UI.PAPER)
	if not source.exploration.active.is_empty():
		var position: Vector2 = _point(source.exploration.macro_position(source))
		draw_circle(position, 7.0, UI.PAPER)
		draw_arc(position, 9.0, 0, TAU, 16, UI.BRASS, 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), UI.EDGE, false, 1.0)
	draw_string(get_theme_default_font(), Vector2(8, 18), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.BRASS)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			last_pointer = event.position
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2)
	elif event is InputEventMouseMotion and dragging:
		pan += event.position - last_pointer
		last_pointer = event.position
		_layout_markers()
	elif event is InputEventScreenTouch:
		if event.pressed and touch_id < 0:
			touch_id = event.index
			last_pointer = event.position
		elif not event.pressed and event.index == touch_id:
			touch_id = -1
	elif event is InputEventScreenDrag and event.index == touch_id:
		pan += event.position - last_pointer
		last_pointer = event.position
		_layout_markers()
	else:
		return
	accept_event()
