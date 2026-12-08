extends Node

## Editor-only tooling (the Godot MCP services and the debug menu) is
## autoloaded by project.godot so it works while developing. Exported builds
## run from an export template and must not carry it, so this guard frees
## those nodes one frame after startup. It is a no-op in editor runs and in
## headless test runs, which use the editor binary.

const DEV_AUTOLOADS: Array[String] = ["MCPScreenshot", "MCPInputService", "MCPGameInspector", "DebugMenu"]


func _ready() -> void:
	if not OS.has_feature("template"):
		return
	await get_tree().process_frame
	for name: String in DEV_AUTOLOADS:
		var node := get_node_or_null("/root/" + name)
		if node != null:
			node.queue_free()
	print("[DevGuard] freed editor-only autoloads in export build")
