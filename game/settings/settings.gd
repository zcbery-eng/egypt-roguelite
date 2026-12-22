class_name Settings
extends RefCounted
## The player's choices about the game itself, such as volume. Kept apart from
## Progress, so losing one never affects the other.
##
## Call load_once() when a scene that can be played starts.

const SECTION: String = "settings"
## Part of the screen's height a window takes when leaving full screen.
const WINDOW_HEIGHT: float = 0.75

## From 0.0 to 1.0.
static var volume: float = 1.0

static var _path: String = "user://settings.cfg"
static var _is_loaded: bool = false
## True or false once the player picks a screen mode, null until then. The editor
## and exported games start in different ones and share this file, so only a real
## choice is saved.
static var _fullscreen_choice: Variant = null


## Reads and applies the settings the first time it is called. Anything missing
## or unusable keeps its default.
static func load_once() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	var file := ConfigFile.new()
	file.load(_path)
	var saved_volume: Variant = file.get_value(SECTION, "volume", 1.0)
	set_volume(saved_volume if saved_volume is float else 1.0)
	# Without a choice, the project's own window mode stays.
	var saved_mode: Variant = file.get_value(SECTION, "fullscreen", "")
	_fullscreen_choice = saved_mode if saved_mode is bool else null
	if saved_mode is bool and saved_mode != is_fullscreen() and can_change_screen():
		set_fullscreen(saved_mode)


static func save() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "volume", volume)
	if _fullscreen_choice != null:
		file.set_value(SECTION, "fullscreen", _fullscreen_choice)
	if file.save(_path) != OK:
		push_warning("Settings could not be saved.")


static func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0) if is_finite(value) else 1.0
	# Squared, because hearing is not linear: half should sound like half.
	AudioServer.set_bus_volume_linear(0, volume * volume)


## The editor's own game view cannot go full screen.
static func can_change_screen() -> bool:
	return not Engine.is_embedded_in_editor()


static func is_fullscreen() -> bool:
	return _get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


static func set_fullscreen(value: bool) -> void:
	_fullscreen_choice = value
	var window: Window = _get_window()
	if value:
		window.mode = Window.MODE_FULLSCREEN
		return
	window.mode = Window.MODE_WINDOWED
	var height: float = DisplayServer.screen_get_usable_rect(window.current_screen).size.y * WINDOW_HEIGHT
	window.size = Vector2i(roundi(height * 16.0 / 9.0), roundi(height))
	window.move_to_center()


## Switches to another file. For automated checks, before anything loads.
static func use_file(path: String) -> void:
	_path = path
	_is_loaded = false


static func _get_window() -> Window:
	return (Engine.get_main_loop() as SceneTree).root
