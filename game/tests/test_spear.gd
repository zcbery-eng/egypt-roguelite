extends "res://tests/test_case.gd"
## How the spear behaves: long, narrow and slow.

const SPEAR: String = "res://weapons/spear/spear.tres"
const KHOPESH: String = "res://weapons/khopesh/khopesh.tres"

var p: Player
var e: Enemy


# Enemies that never act, at the given distances to the player's right
func fight(kind: String, gaps: Array, weapon: String = SPEAR) -> Array[Enemy]:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	p.combat.equip(load(weapon))
	for enemy: Node in current_scene.get_node("Enemies").get_children():
		enemy.free()
	p.global_position = Vector2(500, 960)
	var all: Array[Enemy] = []
	for gap: float in gaps:
		var enemy: Enemy = (load("res://enemies/%s/%s.tscn" % [kind, kind]) as PackedScene).instantiate()
		enemy.position = Vector2(500 + gap, 960)
		enemy.notice_range = Vector2.ZERO
		enemy.patrol_speed = 0.0
		enemy.alert_time = 99.0
		current_scene.get_node("Enemies").add_child(enemy)
		enemy.health.max_health = 500
		enemy.health.restore()
		all.append(enemy)
	e = all[0]
	await ticks(2)
	return all


# Damage of each hit while pressing light over and over
func mash(count: int, limit: int = 160) -> Array[int]:
	var hits: Array[int] = []
	var last: int = e.health.current
	for i in limit:
		if i % 3 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
		if e.health.current != last:
			hits.append(last - e.health.current)
			last = e.health.current
		if hits.size() == count: break
	release()
	return hits


# The farthest gap one attack lands from
func get_reach(action: String, weapon: String) -> int:
	var farthest: int = 0
	for gap in range(150, 290, 10):
		await fight("undead_warrior", [gap], weapon)
		await tap(action)
		await ticks(40)
		if e.health.current < 500: farthest = gap
	return farthest


func run() -> void:
	await fight("undead_warrior", [110])
	var hits: Array[int] = await mash(3)
	check("three thrusts", hits == [11, 11, 18], str(hits))
	check("the finisher staggers", e._state == Enemy.State.STAGGERED, "ok")
	for action: String in ["light_attack", "heavy_attack"]:
		var reach: Array[int] = [await get_reach(action, SPEAR), await get_reach(action, KHOPESH)]
		check("%s outreaches the khopesh" % action, reach[0] >= reach[1] + 30, str(reach))

	# Low and small enemies too, from just outside touching distance
	for kind: String in ["undead_warrior", "scarab_swarm"]:
		var missed: Array[String] = []
		for action: String in ["light_attack", "heavy_attack"]:
			for gap in [80, 120, 170]:
				await fight(kind, [gap])
				await tap(action)
				await ticks(40)
				if e.health.current == 500: missed.append("%s at %d" % [action, gap])
		check("%s: hit from near and far" % kind, missed.is_empty(), str(missed))
	await fight("undead_warrior", [150])
	hits = await mash(3)
	check("the whole combo lands from a distance", hits == [11, 11, 18] and p.health.current == 100, str(hits))

	var line: Array[Enemy] = await fight("undead_warrior", [80, 140, 200])
	await tap("heavy_attack")
	await ticks(45)
	check("the heavy attack goes through a line", line.all(func(enemy: Enemy) -> bool: return enemy.health.current == 474), str(line.map(func(enemy: Enemy) -> int: return enemy.health.current)))

	# Slower than the khopesh: fewer hits land in the same time
	var damage: Array[int] = []
	for path: String in [SPEAR, KHOPESH]:
		await fight("undead_warrior", [90], path)
		for i in 240:
			e.global_position = Vector2(p.global_position.x + 90, 960)
			if i % 3 == 0: Input.action_press("light_attack")
			else: Input.action_release("light_attack")
			await physics_frame
		release()
		damage.append(500 - e.health.current)
	check("safer, so it does less damage over time", damage[0] < damage[1] and damage[0] > damage[1] * 0.7, "%s in four seconds" % [damage])

	var stabs: Array[int] = []
	for k in range(4, 48, 2):
		await fight("scarab_swarm", [400])
		Input.action_press("jump")
		await ticks(3)
		e.global_position.x = 500
		await ticks(k - 3)
		Input.action_press("move_down")
		await tap("light_attack")
		await ticks(50 - k)
		release()
		if e.health.current == 488: stabs.append(k)
	check("the plunge has a fair window in a jump", stabs.size() >= 4, "press ticks after jumping: %s" % [stabs])

	# Every attack shows its streak exactly while it can hit
	await fight("undead_warrior", [900])
	var v: PlayerVisual = p.get_node("Visual")
	var starts: Dictionary = {4: 1, 5: 1, 6: 2, 7: 3}
	var seen: Dictionary = {}
	var wrong: String = ""
	for i in 200:
		if i % 4 == 0: Input.action_press("heavy_attack" if seen.has(6) else "light_attack")
		await physics_frame
		await process_frame
		release()
		if not p.is_attacking(): continue
		var f: Vector2i = v.frame_coords
		seen[f.y] = true
		var first: int = starts.get(f.y, 99)
		if (f.x >= first and f.x < first + 2) != (p.combat.get_phase() == PlayerCombat.Phase.ACTIVE): wrong = str(f)
	check("streaks match the moments that hurt", wrong == "" and seen.keys() == [4, 5, 6, 7], "%s %s" % [wrong, seen.keys()])
