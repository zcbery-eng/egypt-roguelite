extends "res://tests/route_test_case.gd"
## From the tomb to the temple, and out of the temple.

const TEMPLE_START: int = 5

var r: Run


func start(index: int) -> void:
	release()
	paused = false
	if current_scene != null:
		current_scene.free()
	Progress.load_once()
	Run.chosen_weapon = null
	r = (load("res://run/run.tscn") as PackedScene).instantiate()
	r.start_room = index
	# A healing blessing would hide how much the region itself restores
	r.blessing_pool = r.blessing_pool.filter(func(blessing: BlessingData) -> bool: return blessing.heal == 0)
	root.add_child(r)
	current_scene = r
	p = r.get_node("Player")
	await ticks(4)


# Steps into the exit and accepts a blessing if offered. Returns whether one was.
func leave() -> bool:
	var index: int = r.get_room_index()
	p.global_position = (r.room.get_node("Exit") as Node2D).global_position + Vector2(-90, -4)
	p.velocity = Vector2.ZERO
	Input.action_press("move_right")
	var was_offered: bool = false
	for i in 300:
		await physics_frame
		if (r.get_node("CardChoice") as CanvasLayer).visible:
			was_offered = true
			await tap("jump")
		if (r.get_node("ResultLayer/ResultLabel") as Label).visible or (r.get_room_index() != index and not paused):
			break
	release()
	return was_offered


# A second blow in case the first only brought out its second phase
func defeat_boss() -> void:
	var boss: Node = r.room.get_node("Enemies").get_child(0)
	var blow := AttackData.new()
	blow.damage = boss.health.max_health
	(boss.get_node("Hurtbox") as Hurtbox).receive_hit(blow, 1.0)
	if not r.room.is_cleared():
		await ticks(110)
		(boss.get_node("Hurtbox") as Hurtbox).receive_hit(blow, 1.0)
	await ticks(60)


func has_portal() -> bool:
	return r.room.has_node("Exit/Doorway/Portal")


func run() -> void:
	await check_picks()
	await check_passage()
	await check_healing_limit()


func check_picks() -> void:
	var temple: RegionData = load("res://levels/temple/temple_region.tres")
	var names: Array = temple.middle_rooms.map(func(s: PackedScene) -> String: return s.resource_path.get_file().get_basename())
	check("temple rooms, easiest first", names == ["colonnade", "flooded_hall", "cistern", "well"], str(names))
	var seen: Dictionary = {}
	var is_valid: bool = true
	for i in 300:
		var picks: Array = temple.pick_rooms().map(func(s: PackedScene) -> int: return temple.middle_rooms.find(s))
		is_valid = is_valid and picks.size() == 4 and picks[0] < picks[1] and picks[2] == -1 and picks[3] == -1
		seen[picks] = true
	check("all six pairs of temple rooms happen, in rising difficulty", is_valid and seen.size() == 6, str(seen.keys()))


func check_passage() -> void:
	await start(TEMPLE_START - 1)
	check("the guardian's hall comes fifth, with a portal", r.room.name == "GuardianHall" and has_portal(), r.room.name)
	p.health.take_damage(60)
	var guardian: Node = r.room.get_node("Enemies").get_child(0)
	var blow := AttackData.new()
	blow.damage = guardian.health.max_health
	(guardian.get_node("Hurtbox") as Hurtbox).receive_hit(blow, 1.0)
	await ticks(150)
	var was_offered: bool = await leave()
	var notice: Notice = r.get_node("ResultLayer/Notice")
	check("its portal leads into the temple", r.get_room_index() == TEMPLE_START and "temple" in r.room.scene_file_path, r.room.scene_file_path)
	check("beating the guardian earns a blessing", was_offered, "ok")
	check("a third of full health comes back", p.health.current == 40 + ceili(p.health.max_health / 3.0), str(p.health.current))
	check("the temple is named", notice.visible and notice._title.text == "The Sunken Temple", notice._title.text)
	await ticks(200)
	check("only for a moment", not notice.visible, "ok")
	check("its first room has a plain door", not has_portal(), "ok")
	# Nobody near the door may hurt the player on the way out
	for enemy: Node in r.room.get_node("Enemies").get_children():
		enemy.free()
	var health: int = p.health.current
	await leave()
	check("no healing between rooms of a region", r.get_room_index() == TEMPLE_START + 1 and p.health.current == health, str(p.health.current))
	check("nor a portal in the second", not has_portal(), "ok")
	await leave()
	check("the Hall of Sobek comes next, sealed and without a portal", r.room.name == "HallOfSobek" and r.room.is_sealed() and not has_portal(), r.room.name)
	await defeat_boss()
	check("beating its boss earns a blessing", await leave(), "ok")
	check("the Hall of Judgement comes last", r.room.name == "HallOfJudgement" and r.room.is_sealed(), r.room.name)
	check("it has the portal, in the door's place", has_portal() and (r.room.get_node("Exit/Doorway") as Node2D).position == Vector2(-78, -222), "ok")
	await defeat_boss()
	await leave()
	var result: Label = r.get_node("ResultLayer/ResultLabel")
	check("which ends the run", result.visible and "Run complete" in result.text, result.text.replace("\n", " | "))
	# Any of them can still be last in its region
	for room_name: String in ["colonnade", "flooded_hall", "cistern", "well"]:
		var temple_room: Room = (load("res://levels/temple/%s.tscn" % room_name) as PackedScene).instantiate()
		root.add_child(temple_room)
		temple_room.show_portal()
		check("%s can be last" % room_name, temple_room.has_node("Exit/Doorway/Portal"), "ok")
		temple_room.free()


func check_healing_limit() -> void:
	await start(TEMPLE_START - 1)
	p.health.take_damage(10)
	r._change_room(TEMPLE_START)
	await ticks(60)
	check("healing stops at full health", p.health.current == p.health.max_health, str(p.health.current))
	await start(TEMPLE_START)
	check("a run can be started in the temple, for trying it", "temple" in r.room.scene_file_path, r.room.scene_file_path)
