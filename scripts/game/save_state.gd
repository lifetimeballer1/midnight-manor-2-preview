extends RefCounted
## Phase 2 seam (ADR-0004): save-file handling and legacy payload migration.
## Owns no village state; the simulation stays the authority for validation
## and restore. Behavior-preserving extraction from village_sim.gd.

const Chronicle = preload("res://scripts/game/chronicle.gd")
const Living = preload("res://scripts/game/living_village.gd")
const Needs = preload("res://scripts/game/village_needs.gd")
const Frontier = preload("res://scripts/game/frontier_combat.gd")
const Exploration = preload("res://scripts/game/exploration.gd")

var sim


func setup(owner) -> void:
	sim = owner


func migrate(state: Dictionary) -> Dictionary:
	var migrated: Dictionary = migrate_v4(state)
	if int(migrated["version"]) >= 5:
		if migrated.has("exploration") and migrated.has("outpost_paid") and migrated.has("threat"):
			return migrated
		migrated = migrated.duplicate(true)
		if not migrated.has("exploration"):
			migrated["exploration"] = Exploration.new().state()
		if not migrated.has("outpost_paid"):
			migrated["outpost_paid"] = {}
		if not migrated.has("threat"):
			migrated["threat"] = {}
		return migrated
	migrated = migrated.duplicate(true)
	var world = Chronicle.Territory.new()
	for id: String in world.regions:
		world.regions[id] = migrated["chronicle"]["regions"].get(id, "unseen")
	migrated["version"] = 5
	migrated["territories"] = world.state()
	migrated["chronicle"]["regions"] = world.regions.duplicate()
	migrated["exploration"] = Exploration.new().state()
	migrated["outpost_paid"] = {}
	migrated["threat"] = {}
	return migrated


func migrate_v4(state: Dictionary) -> Dictionary:
	# v1 and v2 saves stay valid. New progression sections get safe defaults and
	# the act is derived from the quests the player already finished.
	var version: int = int(state.get("version", 1))
	if version >= 4:
		return state
	var migrated: Dictionary = state.duplicate(true)
	migrated["version"] = 4
	migrated["needs"] = Needs.new().state()
	migrated["frontier"] = Frontier.new().state()
	if version == 3:
		return migrated
	# v1 predates Living Village and v2 predates the Chronicle: give the new
	# sections their real defaults instead of rejecting the save.
	if not migrated.get("living") is Dictionary:
		migrated["living"] = Living.new().state()
	migrated["quest_progress"] = state.get("quest_progress", {})
	migrated["optional_won"] = state.get("optional_won", {})
	migrated["raid_stats"] = {"defended": 0, "kills": 0, "kills_by": {}, "built_lost": 0,
		"defenders_lost": 0, "gates_lost": 0, "seconds_held": 0.0, "prestige": 0,
		"expeditions": 0, "delivered": {}}
	migrated["home_raid"] = {"active": {}, "last": {}}
	migrated["raid_active"] = false
	migrated["raid_warning"] = false
	migrated["enemies"] = []
	var migrated_chronicle = Chronicle.new()
	if migrated_chronicle.valid(state.get("chronicle")):
		migrated_chronicle.restore(state["chronicle"])
	# A returning player is as far along as their quest record proves.
	var reached: int = 1
	var done: Dictionary = {}
	for quest_id: Variant in state.get("completed_quests", []):
		done[str(quest_id)] = true
	for quest: Dictionary in sim.quests:
		if str(quest["id"]) in done:
			reached = maxi(reached, int(quest["act"]) + 1)
	for quest: Dictionary in sim.quests:
		if str(quest["id"]) in done:
			continue
		reached = mini(reached, int(quest["act"]))
		break
	migrated_chronicle.act = clampi(reached, 1, sim.chronicle.act_count())
	# Re-derive what the player's finished missions already introduced, so an old
	# save never loses content it had earned. Missions complete independently,
	# so membership is checked per mission rather than by list position.
	for quest: Dictionary in sim.quests:
		if str(quest["id"]) not in done:
			continue
		migrated_chronicle.grant_many(quest.get("introduces", []), "story:" + str(quest["id"]) + "/introduces")
		migrated_chronicle.grant_many(quest.get("unlocks", []), "story:" + str(quest["id"]))
	for technology: String in migrated["living"]["discoveries"]:
		migrated_chronicle.grant_many(migrated_chronicle.node(technology).get("unlocks", []), "research:" + technology)
	migrated["chronicle"] = migrated_chronicle.state()
	# Stone is a v3 resource; old saves simply start at zero.
	var clean: Dictionary = migrated["resources"]
	if not clean.has("stone"):
		clean["stone"] = 0.0
	return migrated


func save_game(path: String) -> bool:
	if FileAccess.file_exists(path):
		var existing: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not existing is Dictionary or not sim._validate_state(existing):
			sim.notice = "Save failed / existing save unreadable; original and backup retained."
			return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		sim.notice = "Save failed / could not open storage."
		return false
	file.store_string(JSON.stringify(sim.export_state()))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		sim.notice = "Save failed / could not write storage."
		return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		if DirAccess.rename_absolute(path, path + ".bak") != OK:
			sim.notice = "Save failed / previous save retained."
			return false
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.rename_absolute(path + ".bak", path)
		sim.notice = "Save failed / previous save retained."
		return false
	return true


func load_game(path: String) -> bool:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if value is Dictionary and sim.restore_state(value):
			sim.notice = "Village restored." if candidate == path else "Primary save unreadable / restored backup."
			return true
	sim.notice = "Save unreadable / original files retained."
	return false
