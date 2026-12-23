extends "res://tests/route_test_case.gd"
## Moving through water, and the flooded hall that introduces it.

const DRY_ROUTE: Array = [[700, 980, 800], [1070, 1340, 800], [1440, 1720, 800], [2050]]
const WET_ROUTE: Array = [[1000], [1170, 1325, 1062], [1560], [1660, 1800, 1160], [1820, 1990, 960]]
const DEEP_ROUTE: Array = [[2800], [3060], [3080, 3240, 1320], [3260, 3420, 1160], [3440, 3600, 960]]

var r: Run


# Every route must work for a new player, who has no air dash.
func _init() -> void:
	has_unlocks = false


func start(is_empty: bool = true) -> void:
	release()
	paused = false
	if current_scene != null:
		current_scene.free()
	Progress.load_once()
	Progress.unlocked = []
	Run.chosen_weapon = null
	r = (load("res://levels/test/water_test.tscn") as PackedScene).instantiate()
	root.add_child(r)
	current_scene = r
	p = r.get_node("Player")
	await ticks(2)
	if is_empty:
		for enemy: Node in r.room.get_node("Enemies").get_children():
			enemy.free()
	await ticks(5)


func put(spot: Vector2) -> void:
	release()
	p.global_position = spot
	p.velocity = Vector2.ZERO
	await ticks(3)


func top_speed(action: String) -> float:
	Input.action_press(action)
	await ticks(20)
	var speed: float = absf(p.velocity.x)
	release()
	return speed


# Height reached, and ticks until landing again
func measure_jump() -> Vector2:
	var from: float = p.global_position.y
	var highest: float = from
	Input.action_press("jump")
	var time: int = 0
	for i in 200:
		await physics_frame
		time += 1
		highest = minf(highest, p.global_position.y)
		if i > 3 and p.is_on_floor(): break
	release()
	return Vector2(from - highest, time)


func run() -> void:
	await check_movement()
	await check_surface()
	await check_actions()
	await check_routes()
	await check_enemies()
	await check_leaving()


func check_movement() -> void:
	await start()
	await put(Vector2(300, 960))
	var dry_speed: float = await top_speed("move_right")
	await put(Vector2(300, 960))
	var dry_jump: Vector2 = await measure_jump()
	await put(Vector2(2720, 1500))
	check("deep water counts as water, dry land does not", p.is_in_water() and Water.at(p, Vector2(300, 900)) == null, "ok")
	var wet_speed: float = await top_speed("move_right")
	await put(Vector2(2780, 1500))
	var wet_jump: Vector2 = await measure_jump()
	check("running is slower in water", absf(wet_speed / dry_speed - 0.7) < 0.02, "%d and %d" % [dry_speed, wet_speed])
	check("jumps go higher", wet_jump.x > 350 and dry_jump.x < 230, "%d and %d" % [dry_jump.x, wet_jump.x])
	check("and take longer", wet_jump.y > dry_jump.y * 1.6, "%d and %d ticks" % [dry_jump.y, wet_jump.y])


func check_surface() -> void:
	var pool: Water = r.room.get_node("DeepPool")
	var drops: CPUParticles2D = pool.get_node("Splash")
	await put(Vector2(2800, 700))
	var fastest: float = 0.0
	for i in 200:
		await physics_frame
		if p.is_in_water():
			fastest = p.velocity.y
			break
	check("falling in splashes where the player is", drops.emitting and absf(drops.global_position.x - 2800) < 2, "at %d px/s" % fastest)
	await ticks(12)
	check("and the fall soon slows", p.velocity.y <= pool.max_fall_speed + 1 and p.is_in_water(), str(p.velocity.y))
	# Up to the waist is only wading
	await put(Vector2(1325, 1062))
	check("wading changes nothing", not p.is_in_water() and p.is_on_floor(), str(p.global_position))


func check_actions() -> void:
	await put(Vector2(2720, 1500))
	var from: float = p.global_position.x
	Input.action_press("move_right")
	await tap("dodge")
	await ticks(1)
	release()
	var was_dodging: bool = p.is_dodging()
	await ticks(25)
	check("dodging works in water, as far as on land", was_dodging and absf(p.global_position.x - from - p.dodge.dodge_distance) < 60, "%d" % (p.global_position.x - from))
	await tap("light_attack")
	await ticks(1)
	check("so does attacking", p.is_attacking(), "ok")
	await ticks(60)
	# A dodge jump must not glide on underwater
	await put(Vector2(2700, 1500))
	Input.action_press("move_right")
	await tap("dodge")
	await ticks(1)
	await ticks(13)
	Input.action_press("jump")
	await ticks(14)
	check("a dodge jump loses its extra speed in water", not p.is_on_floor() and absf(p.velocity.x) < 380, "%d" % p.velocity.x)
	release()


func check_routes() -> void:
	var routes: Dictionary[String, Array] = {"over the first pool, staying dry": DRY_ROUTE, "through the first pool": WET_ROUTE}
	for label: String in routes:
		await start()
		var problem: String = await route(routes[label])
		check("the room can be crossed %s" % label, problem == "", problem)
	await put(Vector2(2300, 960))
	var deep: String = await route(DEEP_ROUTE)
	check("and under the hanging wall in the deep pool", deep == "", deep)
	await put(Vector2(2800, 1500))
	var back: String = await route([[2770, 2600, 1160], [2580, 2420, 960]])
	check("the deep pool can also be left the way the player came", back == "", back)
	# Over the wall is no way through
	await put(Vector2(2400, 960))
	Input.action_press("move_right")
	Input.action_press("jump")
	var is_blocked: bool = true
	for i in 60:
		await physics_frame
		if p.global_position.y < 1176 and p.global_position.x > 3010: is_blocked = false
	release()
	check("the hanging wall blocks the way above", is_blocked, "ok")


func check_enemies() -> void:
	await start(false)
	var homes: Dictionary = {}
	for enemy: Enemy in r.room.get_node("Enemies").get_children():
		homes[enemy] = enemy.position.y
	var is_calm: bool = true
	var speeds: Dictionary = {}
	for i in 500:
		await physics_frame
		for enemy: Enemy in homes:
			speeds[enemy.name] = maxf(speeds.get(enemy.name, 0.0), absf(enemy.velocity.x))
			if enemy._state != Enemy.State.PATROL or absf(enemy.position.y - homes[enemy]) > 2:
				is_calm = false
	check("the entrance is safe and enemies stay put", is_calm and p.health.current == 100, "%d enemies" % homes.size())
	check("water slows walking enemies too", is_equal_approx(speeds.WarriorPool, 63.0), str(speeds))


func check_leaving() -> void:
	# Straight from the deep pool into another room
	await put(Vector2(2800, 1500))
	var was_wet: bool = p.is_in_water()
	p.enter_room(Vector2(240, 960), 1.0)
	await ticks(2)
	check("entering a room dries the player off", was_wet and not p.is_in_water(), "ok")
	p.global_position = Vector2(3650, 960)
	Input.action_press("move_right")
	var result: Label = r.get_node("ResultLayer/ResultLabel")
	for i in 60:
		await physics_frame
		if result.visible: break
	release()
	check("the exit works", result.visible, "ok")
	# Art of each solid matches its collision
	var off: String = ""
	for body: Node in r.room.find_children("*", "StaticBody2D", true, false):
		var shape: CollisionShape2D = body.get_node("CollisionShape2D")
		var visual: Sprite2D = body.get_node("Visual")
		var box := Rect2(shape.global_position - shape.shape.size / 2, shape.shape.size)
		var drawn: Rect2 = visual.get_global_transform() * visual.get_rect()
		if absf(drawn.position.x - box.position.x) > 3 or absf(drawn.end.x - box.end.x) > 3 or absf(drawn.position.y - box.position.y) > 3:
			off += body.name + " "
	check("the art matches what is solid", off == "", off)
