extends "res://tests/test_case.gd"
## The pause menu and the settings it changes.

var menu: PauseMenu
var p: Player


func use(scene: Node) -> void:
	menu = scene.get_node("PauseMenu")
	p = scene.get_node("Player")


func in_run() -> Run:
	var r: Run = open_run()
	await ticks(30)
	use(r)
	return r


func in_sanctuary() -> void:
	release()
	paused = false
	if current_scene != null:
		current_scene.free()
	change_scene_to_file("res://sanctuary/sanctuary.tscn")
	while not current_scene is Sanctuary:
		await physics_frame
	await ticks(30)
	use(current_scene)


# The menu listens on drawn frames, so hold each press over a few
func press(action: String) -> void:
	Input.action_press(action)
	await process_frame
	await process_frame
	Input.action_release(action)
	await ticks(5)


func row_name() -> String:
	return menu._rows[menu._selected].name


func go_to(row: String) -> void:
	for i in 6:
		if row_name() == row: return
		await press("move_down")


func run() -> void:
	await check_pausing()
	await check_volume()
	await check_settings_file()
	await check_giving_up()
	await check_blocked()
	await check_mouse()
	await check_text_fits()


func check_pausing() -> void:
	var r: Run = await in_run()
	Input.action_press("move_right")
	await ticks(20)
	var elapsed: float = r._elapsed
	await press("pause")
	var at: Vector2 = p.position
	await ticks(30)
	check("pausing stops everything", paused and menu.visible and p.position == at, "ok")
	check("the run's clock stops too", r._elapsed - elapsed < 0.2, "%.2f" % (r._elapsed - elapsed))
	release()
	for action: String in ["jump", "dodge", "pause"]:
		if not menu.visible:
			await press("pause")
		await press(action)
		check("%s closes it" % action, not paused and not menu.visible, "ok")
		check("without also acting in the game", p.is_on_floor() and not p.is_dodging() and not p.is_attacking(), "ok")
	await tap("jump")
	await ticks(5)
	check("the player can jump afterwards", not p.is_on_floor(), "ok")
	await ticks(60)
	await press("pause")
	var names: Array[String] = []
	for i in menu._rows.size():
		names.append(row_name())
		await press("move_down")
	check("rows in a run, wrapping around", names == ["Resume", "Volume", "Screen", "GiveUp", "Quit"] and row_name() == "Resume", str(names))
	await press("move_up")
	check("up wraps the other way", row_name() == "Quit", row_name())


func check_volume() -> void:
	await in_run()
	await press("pause")
	await go_to("Volume")
	for i in 5: await press("move_left")
	check("left lowers the volume", is_equal_approx(Settings.volume, 0.5) and (menu._volume.get_node("Value") as Label).text == "50%", str(Settings.volume))
	check("which quietens the game", is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.25), str(AudioServer.get_bus_volume_linear(0)))
	for i in 7: await press("move_left")
	check("all the way to silence", Settings.volume == 0.0 and AudioServer.get_bus_volume_linear(0) < 0.0001, str(Settings.volume))
	for i in 12: await press("move_right")
	check("and never above full", Settings.volume == 1.0, str(Settings.volume))
	menu._slider.value = 0.3
	check("the slider works with a mouse", is_equal_approx(Settings.volume, 0.3), str(Settings.volume))
	await press("pause")
	Settings.set_volume(1.0)
	Settings.use_file(settings_path)
	await in_sanctuary()
	var saved := ConfigFile.new()
	saved.load(settings_path)
	check("the screen mode is not saved until it is chosen", not saved.has_section_key("settings", "fullscreen"), "ok")
	check("it is remembered next time", is_equal_approx(Settings.volume, 0.3) and is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.09), str(Settings.volume))


func check_settings_file() -> void:
	for text: String in ["", "nonsense [[[", "[settings]\nvolume=\"loud\"\nfullscreen=7\n", "[settings]\nvolume=nan\n", "[settings]\nvolume=-4.0\n"]:
		var file := FileAccess.open(settings_path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		Settings.volume = 0.3
		Settings.use_file(settings_path)
		Settings.load_once()
		check("unusable settings are ignored: %s" % text.replace("\n", " "), Settings.volume == (0.0 if text.contains("-4") else 1.0), str(Settings.volume))


func check_giving_up() -> void:
	var r: Run = await in_run()
	Progress.ankhs = 0
	r._on_ankhs_collected(12)
	await press("pause")
	await go_to("GiveUp")
	await press("jump")
	check("giving up asks first", current_scene == r and menu._give_up.text.begins_with("Sure?"), menu._give_up.text)
	await press("move_up")
	await press("move_down")
	check("moving away takes it back", not menu._give_up.text.begins_with("Sure?"), menu._give_up.text)
	await press("jump")
	await press("jump")
	for i in 60:
		await physics_frame
		if current_scene is Sanctuary: break
	await ticks(5)
	check("the second press returns to the sanctuary, unpaused", current_scene is Sanctuary and not paused, "ok")
	check("ankhs are kept", Progress.ankhs == 12 and JSON.parse_string(FileAccess.get_file_as_string(save_path)).ankhs == 12, str(Progress.ankhs))
	await ticks(30)
	use(current_scene)
	var from: float = p.position.x
	Input.action_press("move_right")
	await ticks(15)
	release()
	check("and the player can move there", p.position.x > from + 20, "ok")
	await press("pause")
	var names: Array = menu._rows.map(func(row: Button) -> String: return row.name)
	check("the sanctuary has a menu, with no run to give up", paused and names == ["Resume", "Volume", "Screen", "Quit"], str(names))
	await go_to("Screen")
	await press("jump")
	await press("pause")
	var saved := ConfigFile.new()
	saved.load(settings_path)
	check("a chosen screen mode is saved", saved.has_section_key("settings", "fullscreen"), "ok")
	r = await in_run()
	await press("pause")
	await go_to("Quit")
	await press("jump")
	check("quitting during a run asks first", current_scene == r and menu._quit.text.begins_with("Sure?"), menu._quit.text)


func check_blocked() -> void:
	# The shrine's cards close with the same key
	await in_sanctuary()
	p.global_position = (current_scene.get_node("Shrine") as Node2D).global_position
	Progress.unlocked = []
	await ticks(3)
	await tap("move_up")
	await ticks(40)
	Input.action_press("pause")
	Input.action_press("ui_cancel")
	await ticks(3)
	Input.action_release("pause")
	Input.action_release("ui_cancel")
	await ticks(30)
	check("Esc at the shrine only closes the shrine", not menu.visible and not paused and not (current_scene.get_node("CardChoice") as CardChoice).visible, "ok")

	var r: Run = await in_run()
	for enemy: Node in r.room.get_node("Enemies").get_children():
		while not (enemy as Enemy).health.is_depleted():
			(enemy.get_node("Hurtbox") as Hurtbox).receive_hit(p.combat.weapon.heavy_attack, 1.0)
	p.global_position = (r.room.get_node("Exit") as Node2D).global_position
	await ticks(40)
	await press("pause")
	check("not over a blessing choice", (r.get_node("CardChoice") as CardChoice).visible and not menu.visible, "ok")

	r = await in_run()
	p.health.take_damage(999)
	p.died.emit()
	await ticks(5)
	await press("pause")
	check("not once the run has ended", not menu.visible and not paused, "ok")
	var arrived: bool = false
	for i in 400:
		await physics_frame
		if current_scene is Sanctuary:
			arrived = true
			break
	check("so the ending always finishes", arrived and not paused, "ok")


# As the system sends it: in window pixels, through Input
func point(at: Control) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at.get_global_rect().get_center()
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await ticks(2)
	return motion


func click(at: Control) -> void:
	var motion: InputEventMouseMotion = await point(at)
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = motion.position
		event.global_position = motion.position
		Input.parse_input_event(event)
		await ticks(3)
	await ticks(3)


func check_mouse() -> void:
	var r: Run = await in_run()
	await press("pause")
	await point(menu._quit)
	check("pointing selects a row", row_name() == "Quit", row_name())
	await click(menu._slider)
	check("clicking the slider sets the volume", is_equal_approx(Settings.volume, 0.5), str(Settings.volume))
	await click(menu._give_up)
	check("clicking gives up only after asking", current_scene == r and menu._give_up.text.begins_with("Sure?"), menu._give_up.text)
	await click(menu._resume)
	check("clicking resumes, without attacking", not paused and not p.is_attacking(), "ok")

	await in_sanctuary()
	Progress.unlocked = []
	Progress.ankhs = 0
	p.global_position = (current_scene.get_node("Shrine") as Node2D).global_position
	await ticks(3)
	await tap("move_up")
	await ticks(40)
	var choice: CardChoice = current_scene.get_node("CardChoice")
	var was_open: bool = choice.visible
	await click(choice.get_node("LeaveButton"))
	await ticks(20)
	check("the shrine can be left with the mouse", was_open and not choice.visible and not paused and not p.is_attacking(), "ok")
	r = await in_run()
	choice = r.get_node("CardChoice")
	choice.choose("Test", r.blessing_pool.slice(0, 2))
	check("a blessing cannot be declined", not (choice.get_node("LeaveButton") as Button).visible, "ok")


# Every card on offer anywhere, in the game's own font
func check_text_fits() -> void:
	await in_sanctuary()
	var card: ChoiceCard = current_scene.get_node("CardChoice/Card1")
	(current_scene.get_node("CardChoice") as CardChoice).show()
	var description: Label = card.get_node("DescriptionLabel")
	var title: Label = card.get_node("TitleLabel")
	var count: int = 0
	var too_long: Array[String] = []
	for folder: String in ["res://blessings", "res://progress/unlocks", "res://weapons"]:
		for path: String in find_resources(folder):
			var data := load(path) as CardData
			if data == null:
				continue
			count += 1
			card.show_card(data)
			await process_frame
			if description.get_line_count() * description.get_line_height() > description.size.y or title.get_minimum_size().x > title.size.x:
				too_long.append(data.title)
	check("the text of all %d cards fits" % count, count >= 13 and too_long.is_empty(), str(too_long))


func find_resources(folder: String) -> Array[String]:
	var found: Array[String] = []
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(".tres"):
			found.append(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(folder):
		found.append_array(find_resources(folder.path_join(name)))
	return found
