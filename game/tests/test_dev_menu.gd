extends "res://tests/test_case.gd"
## The developer menu and its level select.

var menu: DevMenu


func use_sanctuary() -> void:
	release()
	paused = false
	if current_scene != null:
		current_scene.free()
	change_scene_to_file("res://sanctuary/sanctuary.tscn")
	while not current_scene is Sanctuary:
		await physics_frame
	await ticks(30)
	menu = current_scene.get_node("DevMenu")


# The menu listens on drawn frames, so hold each press over a few
func press(action: String) -> void:
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	await ticks(5)


# A real key, as the keyboard sends it
func press_key(key: Key, has_shift: bool) -> void:
	for is_pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.shift_pressed = has_shift
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await process_frame
		await process_frame
	await ticks(5)


func run() -> void:
	await check_opening()
	await check_every_level()
	await check_leaving_a_run()
	await check_blocked()


func check_opening() -> void:
	await use_sanctuary()
	await press_key(KEY_QUOTELEFT, false)
	check("the ` key opens it", menu.visible and paused, "ok")
	await press("pause")
	check("Esc closes it, without opening the pause menu", not menu.visible and not paused and not (current_scene.get_node("PauseMenu") as PauseMenu).visible, "ok")
	await press_key(KEY_QUOTELEFT, true)
	check("so does ~, with shift", menu.visible and paused, "ok")
	await press("dev_menu")
	check("the same key closes it", not menu.visible and not paused, "ok")
	await press("pause")
	await press("dev_menu")
	check("not over the pause menu", not menu.visible, "ok")
	await press("pause")
	await press("dev_menu")
	var sizes: Array = menu._columns.map(func(column: Array) -> int: return column.size())
	check("lists the sanctuary, tomb and temple", sizes == [1, 7, 5], str(sizes))
	await press("move_right")
	await press("move_up")
	check("up wraps within a column", menu._selected.text == "Guardian Hall", menu._selected.text)
	await press("move_right")
	check("a shorter column is entered at its end", menu._selected.text == "Hall Of Judgement", menu._selected.text)
	await press("jump")
	await ticks(30)
	var r := current_scene as Run
	check("the keys start the chosen level", r != null and r.room.name == "HallOfJudgement" and not paused, "ok")


func check_every_level() -> void:
	await use_sanctuary()
	await press("dev_menu")
	var names: Array[String] = []
	for column: Array in menu._columns.slice(1):
		for row: Button in column:
			names.append(row.text)
	var wrong: Array[String] = []
	for name: String in names:
		if not menu.visible:
			await press("dev_menu")
		for column: Array in menu._columns:
			for row: Button in column:
				if row.text == name:
					row.pressed.emit()
		await ticks(10)
		var r := current_scene as Run
		if r == null or paused or r.room.scene_file_path.get_file().get_basename().capitalize() != name or r.rooms.size() != 8:
			wrong.append(name)
			break
		menu = r.get_node("DevMenu")
	check("all %d levels open, each in its place in a full run" % names.size(), names.size() == 12 and wrong.is_empty(), str(wrong))
	check("the next run starts normally", Run.first_level == null, "ok")


func check_leaving_a_run() -> void:
	var r: Run = open_run()
	await ticks(30)
	r._on_ankhs_collected(7)
	var ankhs: int = Progress.ankhs
	menu = r.get_node("DevMenu")
	await press("dev_menu")
	await press("jump")
	await ticks(30)
	check("the sanctuary can be chosen during a run", current_scene is Sanctuary and not paused, "ok")
	check("ankhs earned so far are kept", Progress.ankhs == ankhs, str(Progress.ankhs))


func check_blocked() -> void:
	var r: Run = open_run()
	await ticks(30)
	menu = r.get_node("DevMenu")
	r._finish("Test", 5.0)
	await press("dev_menu")
	check("not once the run has ended", not menu.visible and not paused, "ok")
