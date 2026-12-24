extends "res://tests/route_test_case.gd"
## The rooms a run can use, and how each run picks them.

const ST := Enemy.State
## Routes from each new room's entrance to its exit, with normal jumps.
const ROUTES: Dictionary[String, Array] = {
	"shaft": [
		[450, 620, 800], [720, 880, 640], [960, 1180, 480], [1250, 1380, 320], [1350, 1150, 160],
		[1050, 850, 0], [750, 500, -160], [550, 780, -320], [850, 1080, -480], [1150, 1420, -640],
	],
	"trap_hall": [[1780, 1950, 800], [2050, 2230, 640], [2330, 2530, 800], [3400]],
	"temple/colonnade": [[1400], [1660], [1740, 1980, 960], [2380], [2700], [2900, 3120, 960], [3480, 3680, 900]],
	"temple/cistern": [
		[2000], [2160, 2300, 1380], [2450, 2455, 1220], [2450, 2455, 1080], [2390, 2050, 1180], [1400, 1264, 960],
		[1264, 1080, 800], [980, 780, 640], [830, 1000, 500], [1130, 1360, 600], [2040, 2176, 380], [2176, 2340, 380],
	],
	"temple/well": [
		[690], [1050], [1290], [1050], [1440], [1640, 1640, 1700], [1720, 2080, 1420],
		[2050, 1880, 1140], [1900, 2150, 900], [2190, 2340, 720],
	],
	"arena": [[1200, 1400, 780], [1550, 1900, 800], [2000, 2200, 640], [2450], [2640]],
}


func get_run() -> Run:
	return current_scene as Run


# A run of just this room and the last one, emptied of enemies and traps if asked
func start(room_name: String, is_empty: bool) -> void:
	var rooms: Array[String] = [room_name, "burial_chamber"]
	open_run(0, 0, rooms)
	await ticks(3)
	p = current_scene.get_node("Player")
	if is_empty:
		for child: Node in get_run().room.get_children():
			if child is PulseTrap:
				child.free()
		for enemy: Node in get_run().room.get_node("Enemies").get_children():
			enemy.free()
	await ticks(2)


# Every route must work for a new player, who has no air dash.
func _init() -> void:
	has_unlocks = false


func run() -> void:
	await check_order()
	for room_name: String in ROUTES:
		await check_room(room_name)
	await check_trap_hall()
	await check_shared_exit_spot()


func check_order() -> void:
	open_run()
	var tomb: RegionData = load("res://levels/tomb/tomb_region.tres")
	var names: Array = tomb.middle_rooms.map(func(r: PackedScene) -> String: return r.resource_path.get_file().get_basename())
	check("middle rooms, easiest first", names == ["trap_hall", "shaft", "tomb", "arena"], str(names))
	var seen: Dictionary = {}
	var is_valid: bool = true
	for i in 300:
		var picked: Array[PackedScene] = tomb.pick_rooms()
		var middle: Array = picked.slice(1, 3).map(func(r: PackedScene) -> int: return tomb.middle_rooms.find(r))
		is_valid = is_valid and picked.size() == 5 and picked[0] == tomb.first_room and picked.slice(3) == tomb.last_rooms and middle[0] < middle[1]
		seen[middle] = true
	check("every tomb: antechamber, two rooms in rising difficulty, burial chamber, guardian's hall", is_valid, "ok")
	check("all six pairs of middle rooms happen", seen.size() == 6, str(seen.keys()))
	# A real run, as the game starts it
	var normal: Run = (load("res://run/run.tscn") as PackedScene).instantiate()
	root.add_child(normal)
	current_scene.free()
	current_scene = normal
	await ticks(3)
	check("a normal run has five tomb rooms, two temple rooms, the Hall of Sobek and the Hall of Judgement", normal.rooms.size() == 9 and normal.get_room_index() == 0, str(normal.rooms.size()))


func check_room(room_name: String) -> void:
	await start(room_name, true)
	var problem: String = await route(ROUTES[room_name])
	check("%s can be crossed with normal jumps" % room_name, problem == "", problem)
	var exit_x: float = (get_run().room.get_node("Exit") as Node2D).global_position.x
	Input.action_press("move_right" if exit_x > p.global_position.x else "move_left")
	for i in 200:
		await physics_frame
		if (get_run().get_node("CardChoice") as CanvasLayer).visible:
			await tap("jump")
		if get_run().get_room_index() == 1:
			break
	release()
	check("%s: the exit leads on" % room_name, get_run().get_room_index() == 1, str(p.position))

	await start(room_name, false)
	var homes: Dictionary = {}
	for enemy: Enemy in get_run().room.get_node("Enemies").get_children():
		homes[enemy] = enemy.position.y
	var is_calm: bool = true
	for i in 700:
		await physics_frame
		for enemy: Enemy in homes:
			if enemy._state != ST.PATROL or absf(enemy.position.y - homes[enemy]) > 2:
				is_calm = false
	check("%s: entrance is safe and enemies stay put" % room_name, is_calm and p.health.current == 100, "%d enemies" % homes.size())
	var area: Rect2i = get_run().room.bounds
	check("%s fills the screen, with a plain exit" % room_name, area.size.x >= 1920 and area.size.y >= 1080 and not get_run().room.has_node("Exit/Doorway/Portal"), str(area))


func check_trap_hall() -> void:
	await start("trap_hall", false)
	for enemy: Node in get_run().room.get_node("Enemies").get_children():
		enemy.free()
	var traps: Array[float] = []
	for child: Node in get_run().room.get_children():
		if child is PulseTrap:
			traps.append((child as Node2D).global_position.x)
	traps.sort()
	var unsafe: Array[float] = []
	for i in traps.size() - 1:
		var spot: float = (traps[i] + traps[i + 1]) / 2.0
		p.health.restore()
		for t in 200:
			p.global_position = Vector2(spot, 960)
			p.velocity = Vector2.ZERO
			await physics_frame
		if p.health.current < 100: unsafe.append(spot)
	check("there is a safe spot between every two traps", unsafe.is_empty(), str(unsafe))
	p.health.restore()
	for spot: float in [1980.0, 2250.0, 2590.0]:
		for t in 200:
			p.global_position = Vector2(spot, 800.0 if spot != 2250.0 else 640.0)
			p.velocity = Vector2.ZERO
			await physics_frame
	check("the platforms over the wave are safe", p.health.current == 100, str(p.health.current))


# The arena and the burial chamber have their exits in the same spot. Arriving
# must not count as leaving, but walking into the exit afterwards must.
func check_shared_exit_spot() -> void:
	var rooms: Array[String] = ["arena", "burial_chamber"]
	var r: Run = open_run(0, 0, rooms)
	await ticks(3)
	p = r.get_node("Player")
	for enemy: Node in r.room.get_node("Enemies").get_children():
		enemy.free()
	var result: Label = r.get_node("ResultLayer/ResultLabel")
	p.global_position = (r.room.get_node("Exit") as Node2D).global_position + Vector2(-150, -10)
	Input.action_press("move_right")
	for t in 200:
		await physics_frame
		if r.get_room_index() == 1:
			break
	release()
	await ticks(120)
	check("arriving from the arena does not end the run", r.get_room_index() == 1 and not result.visible, str(p.global_position))
	await start_route_at(p, (r.room.get_node("Exit") as Node2D).global_position + Vector2(-200, -10))
	Input.action_press("move_right")
	for t in 200:
		await physics_frame
		if result.visible:
			break
	release()
	check("the burial chamber's exit still ends the run", result.visible, str(p.global_position))


func start_route_at(player: Player, spot: Vector2) -> void:
	player.global_position = spot
	player.velocity = Vector2.ZERO
	await ticks(2)
