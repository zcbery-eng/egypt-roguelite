class_name Progress
extends RefCounted
## What the player keeps between runs, and the file it is saved in.
##
## Shared values rather than a node: call load_once() before reading them and
## save() after changing them. Anything that ends with a run belongs on Run.

const VERSION: int = 1
const MAX_ANKHS: int = 999_999
## Id of the unlock that lets the player dash in the air.
const AIR_DASH: StringName = &"air_dash"

static var ankhs: int = 0
## WeaponData.id of the weapon last taken. Empty before the first.
static var weapon_id: StringName = &""
## Ids of everything bought at the shrine.
static var unlocked: Array[StringName] = []

static var _path: String = "user://progress.json"
static var _is_loaded: bool = false
## False when a save exists that could be neither read nor set aside.
static var _can_save: bool = true


## Reads the save file the first time it is called. Without a usable file,
## progress starts fresh; a damaged one is kept next to it as a backup.
static func load_once() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	ankhs = 0
	weapon_id = &""
	unlocked = []
	_can_save = true
	if FileAccess.file_exists(_path) and not _read():
		_can_save = DirAccess.rename_absolute(_path, _path + ".damaged") == OK
		push_warning("The save file could not be used. Starting fresh.")


static func add_ankhs(amount: int) -> void:
	ankhs = clampi(ankhs + amount, 0, MAX_ANKHS)


## True for an empty id, which marks things that are never locked.
static func is_unlocked(id: StringName) -> bool:
	return id == &"" or id in unlocked


static func can_buy(unlock: UnlockData) -> bool:
	var is_allowed: bool = unlock.requires == null or is_unlocked(unlock.requires.id)
	return is_allowed and not is_unlocked(unlock.id) and ankhs >= unlock.price


## Pays for an unlock and saves. Does nothing when it cannot be bought.
static func buy(unlock: UnlockData) -> void:
	if not can_buy(unlock):
		return
	add_ankhs(-unlock.price)
	unlocked.append(unlock.id)
	save()


## Writes a new file first, so a crash halfway cannot ruin the old one.
static func save() -> void:
	if not _is_loaded or not _can_save:
		return
	var temporary_path: String = _path + ".new"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("Progress could not be saved.")
		return
	var data: Dictionary = {
		"version": VERSION,
		"ankhs": ankhs,
		"weapon": String(weapon_id),
		"unlocked": unlocked,
	}
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if file.get_error() != OK or DirAccess.rename_absolute(temporary_path, _path) != OK:
		push_warning("Progress could not be saved.")


## Switches to another save file. For automated checks, before anything loads.
static func use_file(path: String) -> void:
	_path = path
	_is_loaded = false


## Returns false, changing nothing, unless the whole file makes sense.
static func _read() -> bool:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) != OK or not json.data is Dictionary:
		return false
	var data: Dictionary = json.data
	# JSON has only one kind of number, so whole numbers arrive as floats.
	if not (data.get("version") is float and data.get("ankhs") is float and data.get("weapon") is String):
		return false
	if data.version != VERSION or data.ankhs < 0:
		return false
	# Saves from before the shrine have no unlocks.
	var ids: Variant = data.get("unlocked", [])
	if not ids is Array or not ids.all(func(id: Variant) -> bool: return id is String):
		return false
	ankhs = int(minf(data.ankhs, MAX_ANKHS))
	weapon_id = StringName(data.weapon)
	unlocked = []
	for id: String in ids:
		unlocked.append(StringName(id))
	return true
