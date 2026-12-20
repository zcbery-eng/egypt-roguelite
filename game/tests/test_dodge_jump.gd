extends "res://tests/test_case.gd"
## Extra speed from jumping right after a dodge.

var p: Player


func reset(x: float, y: float, dir: String) -> void:
	release()
	await ticks(2)
	Input.action_press(dir)
	await ticks(2)
	Input.action_release(dir)
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(45)


# Jump held from current state until landing: [distance, height, top speed, landed y]
func flight() -> Array:
	var start: Vector2 = p.position
	Input.action_press("jump")
	var peak: float = start.y
	var top: float = 0.0
	var left: bool = false
	for i in 90:
		await physics_frame
		peak = minf(peak, p.position.y)
		if not p.is_on_floor():
			left = true
			top = maxf(top, absf(p.velocity.x))
		elif left: break
	return [absf(p.position.x - start.x), start.y - peak, top, p.position.y]


# Dodge, wait k ticks after it ends, then jump.
func dodge_jump(k: int, dir: String, hold: bool = true, then: String = "") -> Array:
	if hold: Input.action_press(dir)
	Input.action_press("dodge")
	await ticks(3)
	while p.is_dodging(): await physics_frame
	if then != "":
		Input.action_release(dir)
		Input.action_press(then)
		await ticks(2)
	await ticks(k)
	return await flight()


func run() -> void:
	# Wide empty floor so ledges cannot interfere.
	change_scene_to_file("res://levels/test/movement_test.tscn")
	await ticks(5)
	p = current_scene.get_node("Player")
	for c: Node in current_scene.get_children():
		if c.name.begins_with("Ledge") or c.name.begins_with("OneWay"): c.queue_free()
	await ticks(3)
	await reset(600, 960, "move_right")
	Input.action_press("move_right")
	await ticks(20)
	var normal: Array = await flight()
	await reset(600, 960, "move_right")
	var boost: Array = await dodge_jump(0, "move_right")
	print("  normal ", normal, "\n  boosted ", boost)
	check("normal jump never exceeds run speed", normal[2] <= 520.01, str(normal[2]))
	check("boost gives extra speed", boost[2] > 680 and boost[2] <= 700, str(boost[2]))
	check("boost goes farther", boost[0] > normal[0] + 30, "+%.0f px" % (boost[0] - normal[0]))
	check("same jump height", absf(boost[1] - normal[1]) < 1, "%s %s" % [boost[1], normal[1]])
	await reset(2200, 960, "move_left")
	var l: Array = await dodge_jump(0, "move_left")
	check("boost works leftwards equally", absf(l[0] - boost[0]) < 2, str(l[0]))
	await reset(600, 960, "move_right")
	var n: Array = await dodge_jump(0, "move_right", false)
	check("boost with no direction held", n[2] > 520, str(n))
	var ok: Array[int] = []
	for k in 14:
		await reset(600, 960, "move_right")
		var r: Array = await dodge_jump(k, "move_right")
		if r[2] > 521: ok.append(k)
	check("window about 9 ticks, then closes", ok.size() >= 7 and ok.size() <= 10 and ok[-1] == ok.size() - 1, str(ok))
	await reset(1400, 960, "move_right")
	var t: Array = await dodge_jump(0, "move_right", true, "move_left")
	check("turning around loses boost", t[2] <= 520.01, str(t[2]))
	# Buffered press during the end of the dodge
	await reset(600, 960, "move_right")
	Input.action_press("move_right")
	Input.action_press("dodge")
	await ticks(12)
	Input.action_press("jump")
	var top: float = 0.0
	for i in 12:
		await physics_frame
		if not p.is_on_floor(): top = maxf(top, p.velocity.x)
	check("jump buffered during dodge gets boost", top > 680, str(top))
	# One boost per dodge: land from it and jump again at once
	await reset(400, 960, "move_right")
	await dodge_jump(0, "move_right")
	Input.action_release("jump")
	await ticks(6)
	var second: Array = await flight()
	check("next jump is normal", second[2] <= 520.01, str(second[2]))
	# Off a ledge: dodge right over the edge of the solid upper ledge, then coyote jump
	await reset(1740, -320, "move_right")
	var e: Array = await dodge_jump(1, "move_right")
	check("boost works in coyote time off a ledge", e[2] > 680 and e[1] > 200, str(e))
