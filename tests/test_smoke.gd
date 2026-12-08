extends SceneTree
## Fast import smoke test for the full game: project identity and main scene
## must exist and load. Deliberately does not instantiate the village or
## touch saves — the game's own suites under tests/ cover behaviour.
## Run:
##   godot --headless --path . --script res://tests/test_smoke.gd
## Exits 0 and prints PASS on success, 1 on any failure.

func _init() -> void:
	var failures: Array[String] = []

	if ProjectSettings.get_setting("application/config/name", "") != "Midnight Manor II":
		failures.append("application/config/name is not 'Midnight Manor II'")

	var main_scene_path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if main_scene_path.is_empty():
		failures.append("application/run/main_scene is not set")
	elif not ResourceLoader.exists(main_scene_path):
		failures.append("main scene does not exist: " + main_scene_path)
	elif load(main_scene_path) == null:
		failures.append("main scene failed to load: " + main_scene_path)

	if failures.is_empty():
		print("PASS test_smoke")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("FAIL test_smoke: ", failures.size(), " failure(s)")
		quit(1)
