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


func visual_row() -> int:
	return (p.get_node("Visual") as Sprite2D).frame_coords.y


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
	await check_oasis()
	await check_stands()
	await check_locked_stand()
	await check_blessing_cards()
	await check_loop()
	await check_quick_return()


func check_oasis() -> void:
	await open_sanctuary()
	var places: Array[float] = [(current_scene.get_node("Entrance") as Node2D).position.x, (current_scene.get_node("Shrine") as Node2D).position.x]
	for weapon_stand: WeaponStand in current_scene.get_node("WeaponStands").get_children():
		places.append(weapon_stand.position.x)
	places.append((current_scene.get_node("Exit") as Node2D).position.x)
	var gaps: Array = range(places.size() - 1).map(func(i: int) -> float: return places[i + 1] - places[i])
	check("everything stands well apart", gaps.min() >= 240, str(gaps))
	# The background has to reach the far end of the room
	var camera_travel: float = current_scene.bounds.size.x - 1920.0
	for layer: String in ["Sky", "Far", "Near"]:
		var parallax: Parallax2D = current_scene.get_node("Background/%sLayer" % layer)
		var picture: Sprite2D = parallax.get_child(0)
		var needed: float = 1920.0 + camera_travel * parallax.scroll_scale.x
		check("the %s background covers the room" % layer.to_lower(), picture.texture.get_width() * 3 >= needed, "%d of %.0f" % [picture.texture.get_width() * 3, needed])
	# On foot into each pool, up to the rock, and back out
	for side: String in ["Left", "Right"]:
		var is_left: bool = side == "Left"
		var pool: Water = current_scene.get_node(side + "Pool")
		p.global_position = Vector2(540, 960) if is_left else Vector2(current_scene.bounds.size.x - 540, 960)
		Input.action_press("move_left" if is_left else "move_right")
		var swam: bool = false
		for i in 90:
			await physics_frame
			swam = swam or p.is_in_water()
		var is_wading: bool = p.is_on_floor() and p.global_position.y > pool.global_position.y + 40.0
		var reached: float = p.global_position.x
		release()
		check("the %s pool can be waded through, up to the rock" % side.to_lower(), is_wading and not swam and absf(reached - (124.0 if is_left else current_scene.bounds.size.x - 124.0)) < 4.0, str(p.global_position))
		Input.action_press("move_right" if is_left else "move_left")
		for i in 120:
			await physics_frame
			if p.global_position.y < 961.0:
				break
		release()
		check("and left again without jumping", p.is_on_floor() and p.global_position.y < 961.0, str(p.global_position))
	# The right pool is behind the portal
	p.global_position = Vector2(places[-1] - 260.0, 960)
	await ticks(3)
	Input.action_press("move_right")
	await ticks(12)
	Input.action_press("jump")
	await ticks(60)
	release()
	check("a jump over the portal does not start a run", current_scene is Sanctuary and p.global_position.x > places[-1] + 100.0, str(p.global_position))
	var stream: FallingStream = current_scene.get_node("Background/LeftSide/Waterfall")
	var before: float = stream.region_rect.position.y
	await ticks(10)
	check("the waterfall falls, by whole pixels", stream.region_rect.position.y != before and stream.region_rect.position.y == roundf(stream.region_rect.position.y), "%.1f to %.1f" % [before, stream.region_rect.position.y])

	check_sand()


## The sand has to run from the top of the cliff to the ground without a break.
func check_sand() -> void:
	for side: String in ["Left", "Right"]:
		var sand: Sprite2D = current_scene.get_node("Background/%sSide/Sand" % side)
		var path: Image = sand.texture.get_image()
		var grains: Texture2D = (sand.material as ShaderMaterial).get_shader_parameter("sand")
		var reached: Dictionary[Vector2i, bool] = {}
		var next: Array[Vector2i] = []
		for x in path.get_width():
			if path.get_pixel(x, 0).a > 0.0:
				next.append(Vector2i(x, 0))
		var lowest: int = 0
		var strands: int = 0
		var jumps: int = 0
		while not next.is_empty():
			var cell: Vector2i = next.pop_back()
			if reached.has(cell):
				continue
			reached[cell] = true
			lowest = maxi(lowest, cell.y)
			var here: Color = path.get_pixelv(cell)
			strands = maxi(strands, here.r8 + 1)
			for step: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT]:
				var there: Vector2i = cell + step
				if there.x >= path.get_width() or there.y >= path.get_height() or path.get_pixelv(there).a == 0.0:
					continue
				next.append(there)
				# Along one strand the sand must move on by a pixel or two
				var color: Color = path.get_pixelv(there)
				if step == Vector2i.DOWN and color.r8 == here.r8 and posmod(color.g8 - here.g8, grains.get_height()) > 2:
					jumps += 1
		var bottom: float = sand.global_position.y + (lowest + 1) * sand.scale.y
		check("the %s sand pours unbroken to the ground" % side.to_lower(), bottom >= 960.0 and jumps == 0, "down to %.0f, %d jumps" % [bottom, jumps])
		check("and every strand has its grains", strands == grains.get_width(), "%d of %d" % [strands, grains.get_width()])


func check_stands() -> void:
	var shrine: Station = current_scene.get_node("Shrine")
	var text: Control = shrine.get_node("Prompt/HintLabel")
	var grotto: Sprite2D = shrine.get_node("Grotto")
	check("the shrine's text clears the rock", text.get_global_rect().end.y <= grotto.global_position.y + 9.0, "%s, %s" % [text.get_global_rect().end.y, grotto.global_position.y])
	var spiral: AnimatedSprite2D = current_scene.get_node("Exit/Portal/Spiral")
	check("the portal turns", spiral.is_playing() and spiral.sprite_frames.get_frame_count(&"default") == 12, "ok")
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

	check("only a stand with a weapon to take is lit", (stand("Khopesh").get_node("Light") as Sprite2D).modulate.a > (stand("Daggers").get_node("Light") as Sprite2D).modulate.a, "ok")

	# The weapon floats, in whole art pixels
	var weapon: Sprite2D = stand("Khopesh").get_node("Weapon")
	var heights: Dictionary[float, bool] = {}
	for i in 200:
		await physics_frame
		heights[weapon.position.y] = true
	var is_on_grid: bool = heights.keys().all(func(y: float) -> bool: return is_zero_approx(fposmod(y, 3.0)))
	check("a waiting weapon floats on the pixel grid", heights.size() == 5 and is_on_grid, str(heights.keys()))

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

	p.health.take_damage(99)
	p.hurtbox.receive_hit(load(KHOPESH).heavy_attack, 1.0)
	var screen: DeathScreen = current_scene.get_node("DeathScreen")
	var visual: Sprite2D = p.get_node("Visual")
	await ticks(60)
	var double: Sprite2D = screen.get_node("Stage/Double")
	check("the fallen player stays in sight as it gets dark", double.global_position.distance_to(visual.global_position) < 1.0 and double.frame == visual.frame and (screen.get_node("Dark") as ColorRect).color.a > 0.3, str(double.global_position))
	var back: int = await wait_for_scene(400)
	check("all black before the sanctuary", (current_scene.get_node("FadeLayer/Fade") as ColorRect).color.a > 0.9 and back < 200, "%d ticks" % back)
	check("dying returns to the sanctuary", current_scene is Sanctuary, "%d ticks" % back)
	check("alive, with full health and the same weapon", not p.is_dead() and p.health.current == 100 and p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	check("the player lies by the ankh", p.is_rising() and visual_row() == PlayerVisual.SheetRow.DEATH, str(p.global_position))
	await ticks(75)
	check("the sanctuary is fully lit", (current_scene.get_node("FadeLayer/Fade") as ColorRect).color.a == 0.0, "ok")
	check("and gets up", p.is_rising() and visual_row() == PlayerVisual.SheetRow.RISE and p.velocity == Vector2.ZERO, "ok")
	Input.action_press("move_right")
	await ticks(35)
	check("sooner when they want to move", not p.is_rising() and p.velocity.x > 0.0, str(p.velocity.x))
	check("another run can start straight away", await wait_for_scene(400) > 0 and current_scene is Run, "ok")


func check_quick_return() -> void:
	await open_sanctuary()
	check("starting the game does not begin on the ground", not p.is_rising() and not Run.has_fallen, "ok")
	Progress.ankhs = 240
	# Pressing a button once the message shows cuts it short
	change_scene_to_file("res://run/run.tscn")
	await wait_for_scene(200)
	await ticks(20)
	p.health.take_damage(99)
	p.hurtbox.receive_hit(load(KHOPESH).heavy_attack, 1.0)
	await ticks(95)
	await tap("jump")
	var back: int = await wait_for_scene(400)
	check("a press skips ahead once it is dark", current_scene is Sanctuary and back < 45, "%d ticks" % back)
	var counter: Label = current_scene.get_node("Hud/AnkhCounter/Label")
	check("the ankhs start from 0", counter.text == "0", counter.text)
	await ticks(60)
	var halfway: int = int(counter.text)
	await ticks(90)
	check("and count up to all the player has", halfway > 0 and halfway < 240 and counter.text == "240", "%d, then %s" % [halfway, counter.text])
	Progress.add_ankhs(5)
	await ticks(3)
	check("then follow changes as usual", counter.text == "245", counter.text)
	Progress.add_ankhs(-245)
