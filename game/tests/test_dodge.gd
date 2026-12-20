extends "res://tests/test_case.gd"
## Ground dodge distance, cooldown, buffering and input.

var p: Player


func reset(x: float, y: float, face: String = "move_right", settle: int = 40) -> void:
	release()
	await ticks(2)
	Input.action_press(face)
	await ticks(2)
	Input.action_release(face)
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(settle)


# Runs a dodge to its end: [ticks, distance while dodging]
func dodge() -> Array:
	var x0: float = p.position.x
	Input.action_press("dodge")
	var n: int = 0
	var x1: float = x0
	for i in 60:
		await physics_frame
		if p.is_dodging():
			n += 1
			x1 = p.position.x
		elif n > 0: break
	Input.action_release("dodge")
	return [n, x1 - x0]


func key_event(code: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.shift_pressed = code == KEY_SHIFT and pressed
	e.pressed = pressed
	Input.parse_input_event(e)


func run() -> void:
	change_scene_to_file("res://levels/test/movement_test.tscn")
	await ticks(5)
	p = current_scene.get_node("Player")
	await reset(100, 960)
	var r: Array = await dodge()
	print("  raw ", r)
	check("dodge right when idle", r[0] >= 14 and r[0] <= 16 and r[1] > 235 and r[1] < 265, str(r))
	await ticks(30)
	check("total travel including slide", p.position.x - 100 < 330, str(p.position.x - 100))
	await reset(440, 960, "move_left")
	r = await dodge()
	check("dodges the way it faces", r[1] < -235, str(r))
	await reset(300, 960, "move_right")
	Input.action_press("move_left")
	r = await dodge()
	check("held direction beats facing", r[1] < -200, str(r))
	await reset(70, 960)
	Input.action_press("dodge")
	var starts: int = 0
	var was: bool = false
	for i in 70:
		await physics_frame
		if p.is_dodging() and not was: starts += 1
		was = p.is_dodging()
	check("holding does not repeat", starts == 1, str(starts))
	# Cooldown: mash every other tick and measure gap between dodges
	await reset(1936, 960)
	var ends: int = -1
	var gap: int = -1
	was = false
	for i in 90:
		if i % 2 == 0: Input.action_press("dodge")
		else: Input.action_release("dodge")
		await physics_frame
		if was and not p.is_dodging() and ends < 0: ends = i
		if ends >= 0 and p.is_dodging():
			gap = i - ends
			break
		was = p.is_dodging()
	check("cooldown enforced when mashing", gap >= 17 and gap <= 20, "%d ticks" % gap)
	await reset(240, 960)
	Input.action_press("jump")
	await ticks(8)
	Input.action_press("dodge")
	var air: bool = false
	for i in 30:
		await physics_frame
		if p.is_dodging() and not p.is_on_floor(): air = true
	check("no air dodge", not air, str(air))
	# Buffer before landing (fall from 600 lands on tick ~23)
	var ok: Array[int] = []
	for k in range(1, 10):
		await reset(240, 600, "move_right", 1)
		var did: bool = false
		for i in 50:
			if i == 23 - k: Input.action_press("dodge")
			await physics_frame
			if p.is_dodging(): did = true
		if did: ok.append(k)
	check("dodge buffered before landing only briefly", ok.size() >= 4 and ok.size() <= 7 and not ok.has(9), str(ok))
	# Off a ledge: ends and speed returns to run speed
	await reset(1240, 768)
	Input.action_press("move_right")
	Input.action_press("dodge")
	var airborne_speed: float = 0.0
	var dodge_air: int = 0
	for i in 40:
		await physics_frame
		if not p.is_on_floor():
			if p.is_dodging(): dodge_air += 1
			else: airborne_speed = maxf(airborne_speed, p.velocity.x)
	check("ledge ends dodge at run speed", dodge_air <= 1 and airborne_speed <= p.max_speed + 1, "%d, %.0f" % [dodge_air, airborne_speed])
	# Jump pressed near the end of a dodge fires right after it; early press is dropped
	for c: Array in [[12, true], [3, false]]:
		await reset(100, 960)
		Input.action_press("dodge")
		await ticks(c[0])
		Input.action_press("jump")
		var jumped: bool = false
		var during: bool = false
		for i in 25:
			await physics_frame
			if p.velocity.y < -100:
				jumped = true
				if p.is_dodging(): during = true
		check("jump at dodge tick %d fires=%s" % c, jumped == c[1] and not during, str(jumped))
	await reset(150, 960, "move_left")
	r = await dodge()
	check("wall stops dodge", absf(p.position.x - 60) < 1, str(p.position))
	await reset(2070, -160)
	r = await dodge()
	check("full dodge along a one-way platform", r[0] == 15 and absf(r[1] - 260) < 2 and absf(p.position.y + 160) < 1, "%s %s" % [r, p.position])
	for code: int in [KEY_SHIFT, KEY_C]:
		await reset(100, 960)
		key_event(code, true)
		var hit: bool = false
		for i in 5:
			await physics_frame
			if p.is_dodging(): hit = true
		key_event(code, false)
		check("key %s dodges" % OS.get_keycode_string(code), hit, str(hit))
	await reset(100, 960)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	Input.parse_input_event(b)
	await ticks(4)
	check("gamepad B dodges", p.is_dodging(), str(p.is_dodging()))
	var label: Label = current_scene.get_node("MovementReadout/Label")
	await process_frame
	await process_frame
	check("readout shows Dodging", label.text.contains("Dodging"), label.text.get_slice("\n", 0))
