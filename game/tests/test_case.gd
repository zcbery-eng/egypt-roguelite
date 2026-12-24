extends SceneTree
## Shared base for automated checks. Each test_*.gd file extends this and
## overrides run(). See run_all.gd for how to run them.

const ACTIONS: Array[String] = [
	"move_left", "move_right", "move_up", "move_down", "jump", "dodge", "light_attack", "heavy_attack", "pause", "dev_menu",
]

var save_path: String = "res://.godot/test_save_%d.json" % OS.get_process_id()
var settings_path: String = "res://.godot/test_settings_%d.cfg" % OS.get_process_id()
## Whether runs start with everything from the shrine already bought.
var has_unlocks: bool = true
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	# Never the player's own files. Each test runs in its own process, side by side.
	Progress.use_file(save_path)
	Settings.use_file(settings_path)
	_run_and_quit()


## Override with the checks to make.
func run() -> void:
	await physics_frame


func check(label: String, is_ok: bool, detail: String = "") -> void:
	if is_ok:
		_passed += 1
	else:
		_failed += 1
	print("PASS " if is_ok else "FAIL ", label, ": ", detail)


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


## Presses an action for one tick.
func tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)


func release() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


## Starts a run in the given room. Unless rooms are given, the run is always the
## antechamber, the tomb and the burial chamber: 0, 1 and 2.
## Tomb rooms by name, others with their folder, such as "temple/well".
## Weapons: 0 khopesh, 1 daggers, 2 spear.
func open_run(room_index: int = 0, weapon_index: int = 0, rooms: Array[String] = []) -> Run:
	release()
	paused = false
	if current_scene != null:
		current_scene.free()
	var new_run := (load("res://run/run.tscn") as PackedScene).instantiate() as Run
	new_run.start_room = room_index
	Progress.load_once()
	Progress.unlocked.assign([&"air_dash", &"anubis", &"spear", &"set", &"thoth", &"osiris"] if has_unlocks else [])
	var weapon: String = ["khopesh", "daggers", "spear"][weapon_index]
	Run.chosen_weapon = load("res://weapons/%s/%s.tres" % [weapon, weapon])
	for name: String in (rooms if not rooms.is_empty() else ["antechamber", "tomb", "burial_chamber"]):
		new_run.fixed_rooms.append(load("res://levels/%s.tscn" % (name if "/" in name else "tomb/" + name)))
	root.add_child(new_run)
	current_scene = new_run
	return new_run


func _run_and_quit() -> void:
	await run()
	release()
	# A run saves when it closes, so close it before cleaning up.
	if current_scene != null:
		current_scene.free()
	for path: String in [save_path, save_path + ".damaged", settings_path]:
		DirAccess.remove_absolute(path)
	print("%d passed, %d failed" % [_passed, _failed])
	# Making no checks at all counts as a failure.
	quit(0 if _failed == 0 and _passed > 0 else 1)
