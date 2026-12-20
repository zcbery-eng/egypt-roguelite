extends "res://tests/test_case.gd"
## Patrol, chase, attack, stagger and defeat.

var p: Player
var w: Enemy
var l: Enemy
const ST := Enemy.State


func st(e: Enemy) -> String:
	return ST.keys()[e._state]


# Fresh room each time, player parked at x
func fresh(x: float, y: float = 960.0) -> void:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	w = current_scene.get_node("Enemies/WarriorFloor")
	l = current_scene.get_node("Enemies/WarriorLedge")
	p.global_position = Vector2(x, y)
	await ticks(2)


func until(e: Enemy, s: int, limit: int = 300) -> int:
	for i in limit:
		if e._state == s: return i
		await physics_frame
	return -1


func run() -> void:
	# Patrol
	await fresh(100)
	var lo: float = INF
	var hi: float = -INF
	var ledge_lo: float = INF
	var ledge_y: float = 0.0
	var states_ok: bool = true
	for i in 700:
		await physics_frame
		lo = minf(lo, w.position.x)
		hi = maxf(hi, w.position.x)
		ledge_lo = minf(ledge_lo, l.position.x)
		ledge_y = maxf(ledge_y, l.position.y)
		if w._state != ST.PATROL or l._state != ST.PATROL: states_ok = false
	check("patrols both ways around home", lo < 770 and lo > 750 and hi > 1030 and hi < 1050, "%.0f to %.0f" % [lo, hi])
	check("turns at ledge instead of falling", ledge_y < 781 and ledge_lo < 1350 and ledge_lo >= 1300, "min x %.0f, y %.0f" % [ledge_lo, ledge_y])
	check("distant player not noticed", states_ok, "ok")
	# Notice, pause, chase, attack
	await fresh(560)
	var seen: int = await until(w, ST.ALERT)
	check("notices nearby player", seen >= 0 and w._alert_label.visible, "%d ticks" % seen)
	var pause: int = await until(w, ST.CHASE)
	check("pauses before chasing", absi(pause - 21) <= 2, "%d ticks" % pause)
	var wind: int = await until(w, ST.WINDUP)
	check("approaches into range", wind > 0 and absf(w.position.x - p.position.x) <= 111, "gap %.0f" % absf(w.position.x - p.position.x))
	var t: int = await until(w, ST.STRIKE)
	check("warns for 0.5 s", absi(t - 30) <= 2, "%d ticks" % t)
	await ticks(3)
	check("swing hurts a standing player", p.health.current == 85 and p.is_hurt(), str(p.health.current))
	await ticks(5)
	await until(w, ST.RECOVER)
	var rec: int = await until(w, ST.CHASE)
	check("open for about 0.8 s after", absi(rec - 48) <= 3, "%d ticks" % rec)
	check("ledge warrior ignores floor fight", l._state == ST.PATROL, st(l))
	# Dodge timing
	var good: Array[int] = []
	for k in range(0, 34, 3):
		await fresh(760)
		await until(w, ST.WINDUP)
		await ticks(k)
		Input.action_press("move_right")
		await tap("dodge")
		await ticks(14)
		Input.action_release("move_right")
		await ticks(40)
		if p.health.current == 100: good.append(k)
	check("dodging the swing works with timing", good.size() >= 3, "press ticks after warning starts: %s" % [good])
	# Light hits do not interrupt
	await fresh(760)
	await until(w, ST.WINDUP)
	await tap("light_attack")
	await ticks(12)
	check("light damages but does not interrupt", w.health.current == 50 and w._state == ST.WINDUP, "%d %s" % [w.health.current, st(w)])
	# Heavy does. Start it as the warrior closes in so it lands in the warning.
	await fresh(760)
	await until(w, ST.WINDUP)
	var before: float = w.position.x
	await tap("heavy_attack")
	await ticks(30)
	check("heavy interrupts the swing", w.health.current == 35 and w._state == ST.STAGGERED and p.health.current == 100, "%d %s" % [w.health.current, st(w)])
	for i in 60:
		if w._state != ST.STAGGERED or (w.is_on_floor() and w.velocity.x == 0.0): break
		await physics_frame
	check("stagger knocks it back", w.position.x > before + 60, "%.0f" % (w.position.x - before))
	var back: int = await until(w, ST.CHASE)
	check("recovers from stagger", back > 0 and back < 45, "%d more ticks" % back)
	# Finisher staggers, first two do not
	await fresh(760)
	await until(w, ST.WINDUP)
	await until(w, ST.RECOVER)
	p.health.restore()
	await ticks(1)
	p.global_position.x = w.global_position.x - 100
	p.velocity = Vector2.ZERO
	while p.is_hurt(): await physics_frame
	p.global_position.x = w.global_position.x - 100
	Input.action_press("move_right")
	await ticks(1)
	Input.action_release("move_right")
	var log: Array = []
	var hp: int = w.health.current
	for i in 70:
		if i % 4 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
		if w.health.current != hp:
			log.append([hp - w.health.current, w._state == ST.STAGGERED])
			hp = w.health.current
		if log.size() == 3: break
	Input.action_release("light_attack")
	check("only the finisher staggers", log == [[10, false], [10, false], [16, true]], str(log))
	# Stagger immunity
	await fresh(100)
	var strong: AttackData = load("res://weapons/khopesh/khopesh.tres").heavy_attack.duplicate()
	strong.damage = 1
	var box: Hurtbox = w.get_node("Hurtbox")
	box.receive_hit(strong, 1.0)
	check("first heavy staggers", w._state == ST.STAGGERED, st(w))
	await ticks(20)
	box.receive_hit(strong, 1.0)
	var total: int = 20
	while w._state == ST.STAGGERED and total < 120:
		await physics_frame
		total += 1
	check("hits during a stagger do not extend it", total >= 40 and total <= 52, "%d ticks" % total)
	box.receive_hit(strong, 1.0)
	check("cannot be staggered again right away", w._state != ST.STAGGERED and w.health.current == 57, "%s %d" % [st(w), w.health.current])
	await ticks(75)
	box.receive_hit(strong, 1.0)
	check("can be staggered again after about 1 s", w._state == ST.STAGGERED, st(w))
	# Hit from behind alerts it
	await fresh(100)
	p.get_node("Hurtbox")
	w.get_node("Hurtbox").receive_hit(load("res://weapons/khopesh/khopesh.tres").light_combo[0], 1.0)
	check("being hit alerts it", w._state == ST.ALERT and w._facing == -1.0, st(w))
	# Gives up
	await fresh(560)
	await until(w, ST.CHASE)
	p.global_position.x = 60
	w.global_position.x = 1000
	await ticks(3)
	check("gives up when player is far", w._state == ST.PATROL, st(w))
	# Chasing warrior drops down after the player
	await fresh(1600, 780)
	await until(l, ST.CHASE)
	p.global_position = Vector2(1200, 960)
	p.velocity = Vector2.ZERO
	p.hurtbox.grant_invulnerability(99.0)
	await ticks(150)
	check("follows the player off a ledge", l.position.y > 950, "%s %s" % [l.position, st(l)])
	p.health.take_damage(999)
	p._state = Player.State.DEAD
	var landed_x: float = l.position.x
	l._enter_state(ST.PATROL)
	var turns: int = 0
	var way: float = l._facing
	lo = INF
	hi = -INF
	for i in 110:
		await physics_frame
		if l._facing != way: turns += 1
		way = l._facing
		lo = minf(lo, l.position.x)
		hi = maxf(hi, l.position.x)
	check("then patrols where it landed", turns <= 3 and lo > landed_x - 150 and hi < landed_x + 150 and hi - lo > 50, "%d turns, %.0f to %.0f from %.0f" % [turns, lo, hi, landed_x])
	# Not across a gap, or after a player on the same level
	await fresh(1600, 780)
	await until(l, ST.CHASE)
	p.hurtbox.grant_invulnerability(99.0)
	for i in 150:
		p.global_position = Vector2(1200, 780)
		p.velocity = Vector2.ZERO
		await physics_frame
	check("stays up when the player is not lower", l.position.y < 781, str(l.position))
	# In the burial chamber: off the upper floor, then through the thin platform below it
	var burial: Run = open_run(2)
	await ticks(4)
	p = burial.get_node("Player")
	var upper: Enemy = burial.room.get_node("Enemies/WarriorUpperEnd")
	for other: Node in burial.room.get_node("Enemies").get_children():
		if other != upper: other.free()
	p.hurtbox.grant_invulnerability(999.0)
	p.global_position = Vector2(1050, 400)
	await until(upper, ST.CHASE)
	p.global_position = Vector2(400, 960)
	p.velocity = Vector2.ZERO
	for i in 400:
		await physics_frame
		if upper.position.y > 950: break
	check("follows down a whole floor, through thin platforms", upper.position.y > 950, str(upper.position))
	# Player on the ledge above: floor warrior does not jitter or reach
	await fresh(1250)
	await until(w, ST.CHASE)
	p.global_position = Vector2(1500, 780)
	await ticks(120)
	var xs: float = w.position.x
	await ticks(20)
	check("floor warrior waits at wall", absf(w.position.x - xs) < 1.5, "%.1f %s" % [w.position.x, st(w)])
	# Player death ends the fight
	await fresh(760)
	p.health.take_damage(90)
	await until(w, ST.STRIKE)
	await ticks(30)
	check("swing can kill the player", p.is_dead(), str(p.health.current))
	await ticks(60)
	check("returns to patrol after killing", w._state == ST.PATROL, st(w))
	var old: Node = current_scene
	for i in 200:
		await physics_frame
		if current_scene != null and current_scene != old: break
	await ticks(3)
	check("room restarts after death", (current_scene.get_node("Player") as Player).health.current == 100, "ok")
	# Kill both with the real weapon data
	await fresh(100)
	var heavy: AttackData = load("res://weapons/khopesh/khopesh.tres").heavy_attack
	for i in 3: w.get_node("Hurtbox").receive_hit(heavy, 1.0)
	check("dies at zero health", w._state == ST.DEAD and not w.get_node("Hurtbox").receive_hit(heavy, 1.0), st(w))
	await ticks(90)
	check("body is removed", not is_instance_valid(w), "ok")
	old = current_scene
	await ticks(90)
	check("room waits while an enemy is left", current_scene == old, "ok")
	for i in 3: l.get_node("Hurtbox").receive_hit(heavy, 1.0)
	for i in 200:
		await physics_frame
		if current_scene != null and current_scene != old: break
	await ticks(3)
	check("room restarts when all are defeated", current_scene != old and current_scene.get_node("Enemies").get_child_count() == 2, "ok")
