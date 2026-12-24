extends "res://tests/test_case.gd"
## The sanctuary: taking weapons, starting a run, and coming back from one.

const SANCTUARY: String = "res://sanctuary/sanctuary.tscn"
const KHOPESH: String = "res://weapons/khopesh/khopesh.tres"
const DAGGERS: String = "res://weapons/daggers/daggers.tres"

var p: Player


func open_sanctuary() -> void:
	release()
	if current_scene != null:
		current_scene.free()
	change_scene_to_file(SANCTUARY)
	while not current_scene is Sanctuary:
		await physics_frame
	await ticks(5)
	p = current_scene.get_node("Player")


func stand(name: String) -> WeaponStand:
	return current_scene.get_node("WeaponStands/" + name)


func stand_at(name: String) -> void:
	p.global_position = stand(name).global_position
	await ticks(3)


func push_stick_up(amount: float) -> void:
	for value: float in [-amount, 0.0]:
		var motion := InputEventJoypadMotion.new()
		motion.axis = JOY_AXIS_LEFT_Y
		motion.axis_value = value
		Input.parse_input_event(motion)
		await ticks(3)


# Ticks until the current scene is of another kind, or -1
func wait_for_scene(limit: int) -> int:
	var old: Node = current_scene
	for i in limit:
		await physics_frame
		if current_scene != null and current_scene != old:
			await ticks(2)
			p = current_scene.get_node("Player")
			return i
	return -1


func run() -> void:
	await check_stands()
	await check_locked_stand()
	await check_blessing_cards()
	await check_loop()


func check_stands() -> void:
	Progress.weapon_id = &""
	await open_sanctuary()
	check("starts on the ground with the khopesh", p.is_on_floor() and p.combat.weapon == load(KHOPESH), str(p.position))
	check("the khopesh's stand is empty, the daggers' is not", stand("Khopesh").is_empty and not stand("Daggers").is_empty, "ok")
	check("every stand has a picture", stand("Khopesh").weapon.stand_sprite != null and stand("Daggers").weapon.stand_sprite != null, "ok")
	await tap("move_up")
	await ticks(3)
	check("pressing up elsewhere takes nothing", p.combat.weapon == load(KHOPESH), p.combat.weapon.title)
	await ticks(20)
	var prompt: Control = stand("Daggers").get_node("Prompt")
	# Without it, exporting moves the text of every scene that inherits the prompt
	var state: SceneState = (load("res://sanctuary/station.tscn") as PackedScene).get_state()
	var laid_out: int = 0
	for i in state.get_node_count():
		for j in state.get_node_property_count(i):
			if str(state.get_node_path(i)).begins_with("./Prompt/") and state.get_node_property_name(i, j) == &"layout_mode":
				laid_out += 1
	check("the prompt's text keeps its place in an exported game", laid_out == prompt.get_child_count(), str(laid_out))
	check("the prompt hides at a distance", prompt.modulate.a == 0.0, str(prompt.modulate.a))
	await stand_at("Daggers")
	await ticks(15)
	check("the prompt shows up close", prompt.modulate.a == 1.0, str(prompt.modulate.a))

	await push_stick_up(0.5)
	check("a slightly raised stick takes nothing", p.combat.weapon == load(KHOPESH), p.combat.weapon.title)
	await push_stick_up(1.0)
	check("a fully raised stick takes the daggers", p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	await stand_at("Khopesh")
	await tap("move_up")
	await ticks(2)
	check("and the khopesh can be taken back", p.combat.weapon == load(KHOPESH), p.combat.weapon.title)
	await stand_at("Daggers")
	await process_frame
	Input.action_press("move_up")
	Input.action_release("move_up")
	await ticks(3)
	check("even the briefest press takes the daggers", p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	check("the player is drawn holding them", p.get_node("Visual").texture == load(DAGGERS).player_sheet, "ok")
	check("the stands swap", stand("Daggers").is_empty and not (stand("Daggers").get_node("Weapon") as Sprite2D).visible and (stand("Khopesh").get_node("Weapon") as Sprite2D).visible, "ok")

	# Walking between stands with up held must not swap again
	await stand_at("Daggers")
	Input.action_press("move_up")
	await ticks(3)
	await stand_at("Khopesh")
	check("holding up takes only once", p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	release()
	await ticks(2)
	await tap("light_attack")
	await ticks(2)
	await tap("move_up")
	await ticks(2)
	check("no swapping in the middle of a swing", p.combat.weapon == load(DAGGERS) and p.is_attacking(), "ok")


func check_locked_stand() -> void:
	# A save naming a weapon that is not owned, as if edited or from another version
	Progress.weapon_id = &"spear"
	Progress.unlocked = []
	await open_sanctuary()
	check("a weapon not owned is not carried in", p.combat.weapon == load(KHOPESH), p.combat.weapon.title)
	await stand_at("Spear")
	await tap("move_up")
	await ticks(2)
	check("nor can it be taken", p.combat.weapon == load(KHOPESH) and not stand("Spear").is_empty, p.combat.weapon.title)
	check("its stand says where to get it", (stand("Spear").get_node("Prompt/HintLabel") as Label).text == "Sold at the shrine", "ok")
	Progress.unlocked = [&"spear"]
	await open_sanctuary()
	check("once owned, it is remembered", p.combat.weapon == stand("Spear").weapon and stand("Spear").is_empty, p.combat.weapon.title)
	Progress.unlocked = []


func check_blessing_cards() -> void:
	var r: Run = open_run()
	await ticks(3)
	var choice: CardChoice = r.get_node("CardChoice")
	var picked: Array[int] = []
	var ask: Callable = func(count: int) -> void: picked.append(await choice.choose("Test", r.blessing_pool.slice(0, count)))
	ask.call(2)
	await ticks(30)
	check("two cards show, centered", not choice.get_node("Card3").visible and is_equal_approx(choice.get_node("Card1").position.x + choice.get_node("Card2").position.x + 360, 1920), "ok")
	await tap("move_right")
	await ticks(2)
	await tap("jump")
	await ticks(3)
	check("cards can be picked with keys", picked == [1] and not choice.visible, str(picked))
	ask.call(3)
	await ticks(30)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (choice.get_node("Card3") as Control).get_global_rect().get_center()
	click.global_position = click.position
	root.push_input(click, true)
	await ticks(3)
	check("cards can be clicked", picked == [1, 2], str(picked))


func check_loop() -> void:
	# On foot from the ankh to the portal, taking the daggers on the way
	Progress.weapon_id = &""
	await open_sanctuary()
	Input.action_press("move_right")
	for i in 300:
		await physics_frame
		if absf(p.global_position.x - stand("Daggers").global_position.x) < 40:
			await tap("move_up")
			break
	var walk: int = await wait_for_scene(400)
	release()
	check("walking through the portal starts a run", walk > 0 and current_scene is Run, "%d ticks after the daggers" % walk)
	check("quick to leave", walk > 0 and walk < 120, "%d ticks" % walk)
	check("the run uses the chosen weapon", p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	check("nothing asks for a weapon", not paused and not (current_scene.get_node("CardChoice") as CanvasLayer).visible, "ok")
	await ticks(20)
	check("the screen is clear", (current_scene.get_node("FadeLayer/Fade") as ColorRect).color.a == 0.0, "ok")

	p.hurtbox.receive_hit(load(KHOPESH).heavy_attack, 1.0)
	p.health.take_damage(999)
	p.died.emit()
	var back: int = await wait_for_scene(400)
	check("dying returns to the sanctuary", current_scene is Sanctuary, "%d ticks" % back)
	check("alive, with full health and the same weapon", not p.is_dead() and p.health.current == 100 and p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	await ticks(30)
	check("the sanctuary is fully lit", (current_scene.get_node("FadeLayer/Fade") as ColorRect).color.a == 0.0, "ok")
	Input.action_press("move_right")
	check("another run can start straight away", await wait_for_scene(400) > 0 and current_scene is Run, "ok")
