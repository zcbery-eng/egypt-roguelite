extends "res://tests/test_case.gd"
## One-way platforms, the full climb and the follow camera.

var p: Player
var cam: Camera2D
var worst: float = 0.0
var worst_y: float = 0.0
var hidden_ticks: int = 0


func tick() -> void:
	await physics_frame
	var off: Vector2 = (p.global_position + Vector2(0, -60) - cam.get_screen_center_position()).abs()
	worst = maxf(worst, maxf(off.x / 960.0, off.y / 540.0))
	worst_y = maxf(worst_y, off.y / 540.0)
	if off.x + 28 > 960 or off.y + 60 > 540: hidden_ticks += 1


func ticks(n: int) -> void:
	for i in n: await tick()


func reset(x: float, y: float, settle: int = 20) -> void:
	release()
	await ticks(20)
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(settle)


func on(y: float) -> bool:
	return p.is_on_floor() and absf(p.position.y - y) < 1


func steer(tx: float) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	var ahead: float = tx - p.position.x - p.velocity.x * 0.08
	if absf(ahead) > 15: Input.action_press("move_right" if ahead > 0 else "move_left")


func go(from_x: float, to_x: float, to_y: float) -> bool:
	for i in 120:
		steer(from_x)
		await tick()
		if absf(p.position.x - from_x) < 25 and absf(p.velocity.x) < 60: break
	Input.action_press("jump")
	var left_floor: bool = false
	for i in 70:
		steer(to_x)
		await tick()
		if not p.is_on_floor(): left_floor = true
		elif left_floor: break
	release()
	await ticks(8)
	return on(to_y)


func drop_result(strength: float) -> Array:
	Input.action_press("move_down", strength)
	Input.action_press("jump")
	var top: float = p.position.y
	for i in 50:
		await tick()
		top = minf(top, p.position.y)
		if i == 3: Input.action_release("move_down")
	release()
	await ticks(10)
	return [top, p.position.y]


func run() -> void:
	change_scene_to_file("res://levels/test/movement_test.tscn")
	await physics_frame
	await physics_frame
	p = current_scene.get_node("Player")
	cam = p.get_node("FollowCamera")
	await ticks(30)
	var c: Vector2 = cam.get_screen_center_position()
	check("camera clamped at start", c.distance_to(Vector2(960, 540)) < 1, str(c))
	# Full climb using real jumps
	await reset(2000, 960, 60)
	worst = 0.0
	var route: Array = [[2060, 2200, 800], [2310, 2500, 640], [2420, 2240, 480], [2310, 2500, 320], [2420, 2240, 160], [2208, 2208, 0], [2208, 2208, -160], [2110, 1800, -320], [1505, 1150, -480], [1025, 800, -640]]
	var climbed: bool = true
	for r: Array in route:
		var ok: bool = await go(r[0], r[1], r[2])
		if not ok:
			climbed = false
			print("  missed y=", r[2], " at ", p.position)
			break
	check("whole climb to the top", climbed, str(p.position))
	check("player stays on screen while climbing", worst < 0.85, "worst offset %.2f of half-screen" % worst)
	await ticks(60)
	c = cam.get_screen_center_position()
	check("camera reached upper area", c.y < -400 and c.y >= -541, str(c))
	# Long fall from the top
	worst_y = 0.0
	hidden_ticks = 0
	Input.action_press("move_left")
	for i in 150:
		await tick()
		if on(960): break
	check("long fall lands", on(960), str(p.position))
	check("player stays on screen in long fall", hidden_ticks == 0 and worst_y < 0.85, "worst vertical offset %.2f, ticks partly off screen %d" % [worst_y, hidden_ticks])
	# From the climb back to the left side
	await reset(2200, 800)
	check("can get back left over 256 ledge", await go(2110, 1780, 704), str(p.position))
	# Drop-through
	await reset(2208, -160)
	check("stands on one-way", on(-160), str(p.position))
	var d: Array = await drop_result(1.0)
	check("drops one platform at a time", absf(d[1] - 0.0) < 1 and d[0] >= -161, str(d))
	await reset(2208, -160)
	d = await drop_result(0.4)
	check("slightly lowered stick still jumps", d[0] < -300 and absf(d[1] + 160) < 1, str(d))
	await reset(1600, -320)
	d = await drop_result(1.0)
	check("down+jump on solid ground jumps", d[0] < -500 and absf(d[1] + 320) < 1, str(d))
	await reset(2208, -160)
	Input.action_press("move_down")
	await ticks(40)
	check("down alone does not drop", on(-160), str(p.position))
	await reset(2208, -160)
	Input.action_press("move_down")
	Input.action_press("jump")
	await ticks(2)
	Input.action_release("jump")
	Input.action_release("move_down")
	await tick()
	Input.action_press("jump")
	var rose: bool = false
	for i in 8:
		await tick()
		if p.velocity.y < 0: rose = true
	check("no mid-air jump after dropping", not rose, str(rose))
	await ticks(60)
	check("collision with platforms restored", p.get_collision_mask_value(2), str(p.collision_mask))
	await reset(1128, -1500, 0)
	p.velocity.y = p.jump.max_fall_speed
	await ticks(60)
	check("max-speed fall lands on thin platform", on(-480), str(p.position))
