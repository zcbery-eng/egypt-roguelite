extends "res://tests/test_case.gd"
## Earning ankhs, and saving what the player keeps between runs.

const KHOPESH: String = "res://weapons/khopesh/khopesh.tres"


func reload() -> void:
	Progress.use_file(save_path)
	Progress.load_once()


func write(text: String) -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func open_scene(path: String) -> void:
	release()
	paused = false
	if current_scene != null:
		current_scene.free()
	change_scene_to_file(path)
	while current_scene == null:
		await physics_frame
	await ticks(3)


func defeat(enemy: Node) -> void:
	enemy.health.take_damage(enemy.health.current - 1)
	(enemy.get_node("Hurtbox") as Hurtbox).receive_hit(load(KHOPESH).heavy_attack, 1.0)


func earn_five(r: Run) -> void:
	defeat(r.room.get_node("Enemies").get_child(0))
	for drop: AnkhDrop in get_drops(r):
		drop.collect()


func run() -> void:
	check("checks never use the player's save", Progress._path == save_path and not save_path.begins_with("user://"), Progress._path)
	check_file()
	await check_earning()
	await check_landing()
	await check_keeping()


func check_file() -> void:
	Progress.save()
	check("nothing is written before loading", not FileAccess.file_exists(save_path), "ok")
	Progress.load_once()
	check("no save file means a fresh start", Progress.ankhs == 0 and Progress.weapon_id == &"", str(Progress.ankhs))
	Progress.add_ankhs(37)
	Progress.weapon_id = &"daggers"
	Progress.save()
	reload()
	check("progress survives closing the game", Progress.ankhs == 37 and Progress.weapon_id == &"daggers", "%d, %s" % [Progress.ankhs, Progress.weapon_id])
	Progress.add_ankhs(5)
	Progress.save()
	reload()
	check("saving again replaces the file", Progress.ankhs == 42 and not FileAccess.file_exists(save_path + ".new"), str(Progress.ankhs))

	write('{"version": 1, "ankhs": 42, "weapon": "daggers"}')
	reload()
	check("a save from before the shrine still works", Progress.ankhs == 42 and Progress.unlocked.is_empty(), str(Progress.ankhs))
	Progress.save()

	var good: String = FileAccess.get_file_as_string(save_path)
	var bad: Dictionary[String, String] = {
		"empty": "",
		"cut short": good.left(good.length() / 2),
		"not an object": "[1, 2]",
		"missing a value": '{"version": 1, "ankhs": 5}',
		"wrong kind of value": '{"version": 1, "ankhs": "many", "weapon": "khopesh"}',
		"wrong kind of unlock": '{"version": 1, "ankhs": 5, "weapon": "khopesh", "unlocked": [7]}',
		"negative ankhs": '{"version": 1, "ankhs": -5, "weapon": "khopesh"}',
		"from a newer version": '{"version": 2, "ankhs": 5, "weapon": "khopesh"}',
	}
	var problems: Array[String] = []
	for kind: String in bad:
		write(bad[kind])
		reload()
		if Progress.ankhs != 0 or Progress.weapon_id != &"" or FileAccess.get_file_as_string(save_path + ".damaged") != bad[kind]:
			problems.append(kind)
		Progress.add_ankhs(3)
		Progress.save()
		reload()
		if Progress.ankhs != 3:
			problems.append(kind + ", then saving")
	check("damaged saves start fresh, and are kept as a backup", problems.is_empty(), "%d kinds %s" % [bad.size(), problems])


func get_drops(r: Run) -> Array[AnkhDrop]:
	var drops: Array[AnkhDrop] = []
	drops.assign(r._get_drops())
	return drops


func total(drops: Array[AnkhDrop]) -> int:
	return drops.reduce(func(sum: int, d: AnkhDrop) -> int: return sum + d.amount, 0)


func check_earning() -> void:
	var r: Run = open_run(0, 0, ["arena", "guardian_hall"])
	await ticks(3)
	var p: Player = r.get_node("Player")
	p.hurtbox.grant_invulnerability(999)
	var before: int = Progress.ankhs
	var enemies: Node = r.room.get_node("Enemies")
	var counter: Label = r.get_node("PlayerHud/AnkhCounter/Label")
	check("the counter shows the total", counter.text == str(before), counter.text)
	defeat(enemies.get_node("SwarmLeft"))
	check("a swarm drops 2", total(get_drops(r)) == 2 and get_drops(r).size() == 2, str(total(get_drops(r))))
	defeat(enemies.get_node("WarriorDais"))
	check("a warrior drops 5", total(get_drops(r)) == 7 and get_drops(r).size() == 7, str(total(get_drops(r))))
	await ticks(120)
	var drops: Array[AnkhDrop] = get_drops(r)
	check("drops wait on the ground", drops.size() == 7 and drops.all(func(d: AnkhDrop) -> bool: return d.is_on_floor() and d.velocity.is_zero_approx()), str(drops.map(func(d: AnkhDrop) -> Vector2: return d.position.round())))
	check("nothing is earned until they are picked up", Progress.ankhs == before, str(Progress.ankhs - before))
	# On foot, as a player would
	Input.action_press("move_right")
	for i in 150:
		await physics_frame
		if Progress.ankhs >= before + 2:
			break
	release()
	check("walking near them picks them up", Progress.ankhs >= before + 2, str(Progress.ankhs - before))
	await ticks(3)
	check("the counter follows", counter.text == str(Progress.ankhs), counter.text)

	# Leaving early leaves them behind
	p.global_position = Vector2(300, 960)
	defeat(enemies.get_node("WarriorFloor"))
	await ticks(5)
	var kept: int = Progress.ankhs
	r._on_exit_reached()
	await ticks(40)
	check("drops are lost with an uncleared room", r.get_room_index() == 1 and Progress.ankhs == kept, str(Progress.ankhs - kept))

	# Clearing a room brings everything in, however far away or high up
	r = open_run(0, 0, ["arena", "guardian_hall"])
	await ticks(3)
	(r.get_node("Player") as Player).hurtbox.grant_invulnerability(999)
	before = Progress.ankhs
	for enemy: Node in r.room.get_node("Enemies").get_children():
		defeat(enemy)
	await ticks(20)
	check("they burst out before flying in", Progress.ankhs == before, str(Progress.ankhs - before))
	await ticks(220)
	check("clearing a room brings in every ankh", Progress.ankhs == before + 19 and get_drops(r).is_empty(), str(Progress.ankhs - before))

	r = open_run(0, 0, ["arena", "guardian_hall"])
	await ticks(3)
	before = Progress.ankhs
	for enemy: Node in r.room.get_node("Enemies").get_children():
		defeat(enemy)
	await ticks(2)
	r._on_exit_reached()
	check("leaving a cleared room at once still pays in full", Progress.ankhs == before + 19, str(Progress.ankhs - before))
	paused = false

	r = open_run(1, 0, ["arena", "guardian_hall"])
	await ticks(3)
	before = Progress.ankhs
	var guardian: TombGuardian = r.room.get_node("Enemies/Guardian")
	var swarm: Node2D = guardian.summon_scene.instantiate()
	swarm.position = Vector2(2300, 960)
	r.room.get_node("Enemies").add_child(swarm)
	await ticks(3)
	defeat(swarm)
	check("a summoned swarm drops nothing", get_drops(r).is_empty(), "ok")
	guardian._free_the_king()
	defeat(guardian)
	drops = get_drops(r)
	check("the guardian drops 50, in ten pieces", total(drops) == 50 and drops.size() == 10, "%d in %d" % [total(drops), drops.size()])
	defeat(r.get_node("Player"))
	check("falling together with the guardian still pays", Progress.ankhs == before + 50, str(Progress.ankhs - before))


# Drops from every enemy's own spot must land inside the room
func check_landing() -> void:
	var problems: Array[String] = []
	var count: int = 0
	var slowest: int = 0
	for name: String in ["antechamber", "trap_hall", "shaft", "tomb", "arena", "burial_chamber"]:
		var r: Run = open_run(0, 0, [name])
		await ticks(2)
		# Keeps the room uncleared and the player away, so the drops stay put
		r.get_node("Player").process_mode = Node.PROCESS_MODE_DISABLED
		for enemy: Node2D in r.room.get_node("Enemies").get_children():
			for i in 4:
				r._drop_ankhs(5, enemy.global_position + Vector2.UP * Run.DROP_HEIGHT)
		for drop: AnkhDrop in get_drops(r):
			drop.pull_range = 0.0
		var is_settled: Callable = func(d: AnkhDrop) -> bool: return d.is_on_floor() and d.velocity.is_zero_approx()
		for i in 600:
			await physics_frame
			if get_drops(r).all(is_settled):
				slowest = maxi(slowest, i)
				break
		for drop: AnkhDrop in get_drops(r):
			count += 1
			if not (is_settled.call(drop) and Rect2(r.room.bounds).grow(-90).has_point(drop.global_position)):
				problems.append("%s %s" % [name, drop.global_position.round()])
	check("drops always land where they can be reached", problems.is_empty() and count > 300, "%d drops, the slowest after %d ticks %s" % [count, slowest, problems])


func check_keeping() -> void:
	# Quitting in the middle of a run
	var r: Run = open_run()
	await ticks(3)
	var before: int = Progress.ankhs
	earn_five(r)
	current_scene.free()
	reload()
	check("closing the game during a run keeps its ankhs", Progress.ankhs == before + 5, str(Progress.ankhs - before))

	# Dying
	r = open_run()
	await ticks(3)
	earn_five(r)
	var player: Player = r.get_node("Player")
	defeat(player)
	await ticks(2)
	var label: Label = r.get_node("ResultLayer/ResultLabel")
	check("the result tells what was earned", label.text.contains("Ankhs earned: 5"), label.text.replace("\n", " | "))
	reload()
	check("dying loses nothing, and saves at once", Progress.ankhs == before + 10, str(Progress.ankhs - before))

	# The sanctuary, as if just started
	Progress.weapon_id = &"daggers"
	Progress.save()
	Run.chosen_weapon = null
	reload()
	await open_scene("res://sanctuary/sanctuary.tscn")
	player = current_scene.get_node("Player")
	check("the sanctuary remembers the weapon", player.combat.weapon.id == &"daggers", player.combat.weapon.title)
	var counter: Label = current_scene.get_node("Hud/AnkhCounter/Label")
	check("and shows the ankhs", counter.text == str(before + 10), counter.text)
	player.global_position = (current_scene.get_node("WeaponStands/Khopesh") as Node2D).global_position
	await ticks(3)
	await tap("move_up")
	await ticks(2)
	reload()
	check("taking a weapon saves it", Progress.weapon_id == &"khopesh", Progress.weapon_id)
	Progress.weapon_id = &"a weapon that no longer exists"
	await open_scene("res://sanctuary/sanctuary.tscn")
	player = current_scene.get_node("Player")
	check("an unknown weapon becomes the khopesh", player.combat.weapon.id == &"khopesh", player.combat.weapon.title)
	var ids: Array = current_scene.get_node("WeaponStands").get_children().map(func(s: WeaponStand) -> StringName: return s.weapon.id)
	check("every weapon has its own id", ids.all(func(id: StringName) -> bool: return id != &"" and ids.count(id) == 1), str(ids))
