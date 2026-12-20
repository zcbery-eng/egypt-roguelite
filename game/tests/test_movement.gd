extends "res://tests/test_case.gd"
## Running, jump height and reaching ledges.

var p: Player


func reset(x: float, y: float) -> void:
	release()
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(20)


# Returns [height, airtime ticks]
func jump(hold: int) -> Array:
	var y0: float = p.position.y
	var top: float = y0
	Input.action_press("jump")
	for i in 120:
		if i == hold: Input.action_release("jump")
		await physics_frame
		top = minf(top, p.position.y)
		if i > 3 and p.is_on_floor():
			return [y0 - top, i]
	return [y0 - top, -1]


func run() -> void:
	change_scene_to_file("res://levels/test/movement_test.tscn")
	await ticks(5)
	p = current_scene.get_node("Player")
	await reset(240, 960)
	check("stands on floor", p.is_on_floor() and absf(p.position.y - 960) < 1, str(p.position))
	var full: Array = await jump(60)
	check("full jump", full[0] > 192 and full[0] < 256, str(full))
	await reset(240, 960)
	var short: Array = await jump(2)
	check("tap jump is shorter", short[0] < full[0] * 0.6 and short[0] > 20, str(short))
	await reset(240, 960)
	Input.action_press("jump")
	await ticks(100)
	check("holding jump does not repeat", p.is_on_floor(), str(p.position))
	await reset(100, 960)
	Input.action_press("move_right")
	var n: int = 0
	while p.velocity.x < p.max_speed and n < 100:
		await physics_frame
		n += 1
	check("reaches top speed", p.velocity.x == p.max_speed, "%d ticks" % n)
	Input.action_release("move_right")
	n = 0
	while p.velocity.x > 0 and n < 100:
		await physics_frame
		n += 1
	check("stops", p.velocity.x == 0, "%d ticks" % n)
	await reset(100, 960)
	Input.action_press("move_left")
	await ticks(60)
	check("left wall blocks", absf(p.position.x - 60) < 1, str(p.position))
	# Standing jumps against each ledge from the floor: x start, ledge top, reachable
	for c: Array in [[440, 896, true], [760, 832, true], [1080, 768, true], [1464, 704, false]]:
		await reset(c[0], 960)
		Input.action_press("move_right")
		Input.action_press("jump")
		var landed: bool = false
		for i in 70:
			if c[1] == 896 and i == 4: Input.action_release("jump")
			if c[1] == 896 and p.position.x > 530: Input.action_release("move_right")
			await physics_frame
			if p.is_on_floor() and absf(p.position.y - float(c[1])) < 1:
				landed = true
				break
		check("ledge top %d from floor reachable=%s" % [c[1], c[2]], landed == c[2], str(p.position))
	await reset(1270, 768)
	Input.action_press("move_right")
	Input.action_press("jump")
	var crossed: bool = false
	for i in 70:
		await physics_frame
		if p.is_on_floor() and absf(p.position.y - 704) < 1:
			crossed = true
			break
	check("192 ledge to 256 ledge across gap", crossed, str(p.position))
	await reset(1440, 960)
	Input.action_press("move_left")
	Input.action_press("jump")
	var out: bool = false
	for i in 70:
		await physics_frame
		if p.is_on_floor() and absf(p.position.y - 768) < 1:
			out = true
			break
	check("can escape the gap", out, str(p.position))
