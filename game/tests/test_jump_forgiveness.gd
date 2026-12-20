extends "res://tests/test_case.gd"
## Coyote time, jump buffering and fall speed.

var p: Player


func reset(x: float, y: float, settle: int = 20) -> void:
	release()
	await ticks(20)
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(settle)


# Walk right off the 192 ledge, press jump k ticks after leaving.
func coyote(k: int) -> bool:
	await reset(1200, 768)
	Input.action_press("move_right")
	while p.is_on_floor(): await physics_frame
	await ticks(k)
	Input.action_press("jump")
	for i in 4:
		await physics_frame
		if p.velocity.y < 0: return true
	return false


# Fall from y=600; returns ticks until landing, pressing jump at press_at.
func drop(press_at: int, release_at: int) -> Dictionary:
	await reset(240, 600, 1)
	var landed: int = -1
	var jumps: int = 0
	var was_rising: bool = false
	var top: float = 960.0
	for i in 110:
		if i == press_at: Input.action_press("jump")
		if i == release_at: Input.action_release("jump")
		await physics_frame
		if landed < 0 and p.position.y > 958: landed = i
		var rising: bool = p.velocity.y < 0
		if rising and not was_rising: jumps += 1
		was_rising = rising
		if jumps > 0: top = minf(top, p.position.y)
	return {"landed": landed, "jumps": jumps, "height": 960.0 - top}


func run() -> void:
	change_scene_to_file("res://levels/test/movement_test.tscn")
	await ticks(5)
	p = current_scene.get_node("Player")
	var ok: Array[int] = []
	for k in 12:
		if await coyote(k): ok.append(k)
	check("coyote window about 6 ticks, then closes", ok.size() >= 5 and ok.size() <= 7 and ok[-1] == ok.size() - 1, str(ok))
	var base: Dictionary = await drop(-1, -1)
	check("fall without press never jumps", base.jumps == 0 and base.landed > 10, str(base))
	ok.clear()
	var single: bool = true
	for k in range(1, 13):
		var r: Dictionary = await drop(base.landed - k, -1)
		if r.jumps > 0: ok.append(k)
		if r.jumps > 1: single = false
	check("buffer window about 6 ticks, then closes", ok.size() >= 5 and ok.size() <= 7, str(ok))
	check("one press gives one jump", single, str(single))
	var held: Dictionary = await drop(base.landed - 3, -1)
	var tapped: Dictionary = await drop(base.landed - 3, base.landed - 1)
	check("buffered tap stays short", tapped.jumps == 1 and tapped.height < held.height * 0.6, "%s vs %s" % [tapped, held])
	# Second press shortly after a real jump must not double jump.
	var doubled: bool = false
	for gap in range(1, 9):
		await reset(240, 960)
		Input.action_press("jump")
		await ticks(gap)
		Input.action_release("jump")
		await physics_frame
		Input.action_press("jump")
		var prev: float = p.velocity.y
		for i in 8:
			await physics_frame
			if p.velocity.y < prev - 1.0 and not p.is_on_floor(): doubled = true
			prev = p.velocity.y
	check("no double jump", not doubled, str(doubled))
	await reset(240, 130, 0)
	var fastest: float = 0.0
	for i in 80:
		await physics_frame
		fastest = maxf(fastest, p.velocity.y)
	check("fall speed capped", is_equal_approx(fastest, p.jump.max_fall_speed), str(fastest))
	check("lands after capped fall", p.is_on_floor() and absf(p.position.y - 960) < 1, str(p.position))
	await reset(240, 960)
	Input.action_press("jump")
	fastest = 0.0
	for i in 60:
		await physics_frame
		fastest = maxf(fastest, p.velocity.y)
	check("cap does not affect a normal jump", fastest < p.jump.max_fall_speed, str(fastest))
