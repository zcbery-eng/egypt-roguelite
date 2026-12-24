extends "res://tests/route_test_case.gd"
## Moving between rooms, what carries over, and how a run ends.

const ST := Enemy.State
const ROUTES: Array[Array] = [
	[[700, 860, 832], [1600, 1826, 800], [1870, 2086, 640], [2450]],
	[
		[850, 1000, 832], [1300], [3180, 3360, 800], [3440, 3584, 640], [3500, 3360, 480],
		[3275, 3120, 400], [2360, 2200, 220], [1830], [1800, 1650, 240], [1560, 1448, 60], [1000],
	],
	[[1700, 1520, 220], [1200], [780], [740, 546, 680], [400], [1430, 1860, 960], [2300]],
]


func get_run() -> Run:
	return current_scene as Run


func start(index: int, is_empty: bool) -> void:
	open_run(index)
	await ticks(3)
	p = current_scene.get_node("Player")
	if is_empty:
		clear_room()
	await ticks(2)


func clear_room() -> void:
	for child: Node in get_run().room.get_children():
		if child is PulseTrap:
			child.free()
	for enemy: Node in get_run().room.get_node("Enemies").get_children():
		enemy.free()


# Walks into the exit, accepting any blessing. Returns ticks from touching it until control returns, or -1.
func leave_room() -> int:
	var index: int = get_run().get_room_index()
	var exit_x: float = (get_run().room.get_node("Exit") as Node2D).global_position.x
	Input.action_press("move_right" if exit_x > p.global_position.x else "move_left")
	var paused_for: int = 0
	for i in 300:
		await physics_frame
		if (get_run().get_node("CardChoice") as CanvasLayer).visible:
			await tap("jump")
		if paused:
			paused_for += 1
		elif get_run().get_room_index() != index:
			return paused_for
	return -1


func wait_for_sanctuary() -> bool:
	var old: Node = current_scene
	for i in 400:
		await physics_frame
		if current_scene != null and current_scene != old:
			await ticks(3)
			p = current_scene.get_node("Player")
			return current_scene is Sanctuary
	return false


func run() -> void:
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	check("F5 opens the sanctuary", main == "res://sanctuary/sanctuary.tscn", main)
	await start(0, false)
	check("starts in the first room, at its entrance", get_run().get_room_index() == 0 and absf(p.position.x - 240) < 1 and p.is_on_floor(), str(p.position))

	# The whole run on foot, hurt on the way in
	await start(0, true)
	p.health.take_damage(35)
	for index in 3:
		clear_room()
		var problem: String = await route(ROUTES[index])
		check("room %d can be crossed with normal jumps" % index, problem == "", problem)
		if index == 2:
			break
		var old_room: Room = get_run().room
		var wait: int = await leave_room()
		check("leaving room %d is quick" % index, wait >= 0 and wait <= 15, "%d ticks" % wait)
		var entrance: Vector2 = get_run().room.get_entrance_position()
		check("arrives at the next entrance", p.position.distance_to(entrance) < 30, "%s, entrance %s" % [p.position, entrance])
		check("health carries over", p.health.current == 65, str(p.health.current))
		var way: float = p.velocity.x
		await ticks(6)
		check("held direction keeps running", absf(p.velocity.x) > 300 and signf(p.velocity.x) == get_run().room.entrance_facing, "%.0f then %.0f" % [way, p.velocity.x])
		release()
		await ticks(20)
		check("old room is gone, screen is clear", not is_instance_valid(old_room) and (get_run().get_node("FadeLayer/Fade") as ColorRect).color.a == 0.0, "ok")
	Input.action_press("move_right")
	var label: Label = get_run().get_node("ResultLayer/ResultLabel")
	for i in 200:
		await physics_frame
		if label.visible:
			break
	release()
	check("last exit shows a result for the whole run", label.text.contains("Run complete") and label.text.contains("0 of 13"), label.text.replace("\n", " | "))
	p.health.take_damage(999)
	p.died.emit()
	check("dying afterwards does not replace it", label.text.contains("Run complete"), "ok")
	check("then the player returns to the sanctuary, with full health", await wait_for_sanctuary() and p.health.current == 100, str(p.health.current))

	# Every room greets the player calmly
	for index in 3:
		await start(index, false)
		var homes: Dictionary = {}
		for warrior: Enemy in get_run().room.get_node("Enemies").get_children():
			homes[warrior] = warrior.position.y
		var is_calm: bool = true
		for i in 700:
			await physics_frame
			for warrior: Enemy in homes:
				if warrior._state != ST.PATROL or absf(warrior.position.y - homes[warrior]) > 2:
					is_calm = false
		check("room %d: entrance is safe and enemies stay put" % index, is_calm and p.health.current == 100, "%d enemies" % homes.size())
		var has_portal: bool = get_run().room.has_node("Exit/Doorway/Portal")
		check("room %d: a plain door; the portal is in the guardian's hall" % index, not has_portal, str(has_portal))
		var area: Rect2i = get_run().room.bounds
		check("room %d fills the screen" % index, area.size.x >= 1920 and area.size.y >= 1080, str(area))

	# Whatever the player was doing ends at the door
	for action: String in ["dodge", "heavy_attack", "air dash"]:
		await start(0, true)
		p.global_position = Vector2(2500, 800 if action == "air dash" else 960)
		await ticks(2)
		Input.action_press("move_right")
		await ticks(2)
		await tap("dodge" if action == "air dash" else action)
		await leave_room()
		check("%s does not continue in the next room" % action, get_run().get_room_index() == 1 and not (p.is_dodging() or p.is_air_dashing() or p.is_attacking()), "ok")
		release()
		await ticks(20)
		check("can act normally after %s" % action, p.is_on_floor() and p.get_collision_mask_value(2), str(p.position))

	# Defeats are counted across rooms
	await start(0, false)
	var heavy: AttackData = load("res://weapons/khopesh/khopesh.tres").heavy_attack
	for i in 3:
		get_run().room.get_node("Enemies/Warrior/Hurtbox").receive_hit(heavy, 1.0)
	await ticks(80)
	p.global_position = Vector2(2560, 960)
	await leave_room()
	check("defeats are remembered", get_run()._get_summary().contains("1 of 7"), get_run()._get_summary().replace("\n", " | "))

	# Dying in a later room
	release()
	await ticks(5)
	# The walker accepted a random blessing. Sobek's would stop the last hit,
	# and Osiris's would survive it.
	p.hurtbox.blocks_left = 0
	p.health.last_stand = 0
	p.health.take_damage(99)
	p.get_node("Hurtbox").receive_hit(heavy, 1.0)
	await ticks(120)
	var notice: Notice = get_run().get_node("DeathScreen/NoticeLayer/Notice")
	check("death shows a message", notice.visible and notice._title.text == "You Have Fallen" and notice._subtitle.text.is_empty(), notice._title.text)
	check("death returns to the sanctuary with full health", await wait_for_sanctuary() and p.health.current == 100, str(p.health.current))
