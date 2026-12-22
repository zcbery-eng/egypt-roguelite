extends "res://tests/test_case.gd"
## The tomb guardian: waking, each attack, breaking open, and the way out.

const GS := TombGuardian.State
const FLOOR_Y: float = 960.0

var r: Run
var p: Player
var g: TombGuardian


# The guardian's hall on its own, the player at the entrance
func fresh() -> void:
	release()
	var rooms: Array[String] = ["guardian_hall"]
	r = open_run(0, 0, rooms)
	await ticks(3)
	p = r.get_node("Player")
	g = r.room.get_node("Enemies/Guardian")


func place(x: float, y: float = FLOOR_Y) -> void:
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO


func hit_guardian(damage: int) -> void:
	var attack := AttackData.new()
	attack.damage = damage
	attack.stagger_power = 3
	attack.hit_stop = 0.0
	(g.get_node("Hurtbox") as Hurtbox).receive_hit(attack, 1.0)


# Wakes it and waits until it rests, with the player kept out of reach
func awake(player_x: float = 600.0) -> void:
	place(player_x)
	for i in 200:
		await physics_frame
		place(player_x)
		if g.get_state() == GS.REST:
			return


func waves() -> Array[Projectile]:
	var found: Array[Projectile] = []
	for child: Node in r.room.get_node("Enemies").get_children():
		if child is Projectile:
			found.append(child)
	return found


func swarms() -> int:
	return r.room.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is ScarabSwarm).size()


func run() -> void:
	await check_waking()
	await check_slam()
	await check_swipe()
	await check_no_stagger_and_break()
	await check_freed_attacks()
	await check_summon()
	await check_victory()


func check_waking() -> void:
	await fresh()
	var bar: BossBar = g.get_node("BossBar")
	check("asleep at the entrance, no health bar", g.get_state() == GS.ASLEEP and not bar.visible, str(g.get_state()))
	var seal: CanvasItem = r.room.get_node("Exit/Seal")
	check("the exit is sealed", seal.visible and r.room.is_sealed(), "ok")
	place(2640)
	await ticks(10)
	check("the sealed exit does not lead on", not (r.get_node("ResultLayer/ResultLabel") as Label).visible, "ok")
	await fresh()
	bar = g.get_node("BossBar")
	place(900)
	await ticks(3)
	check("walking in wakes it, and its name and health appear", g.get_state() == GS.WAKING and bar.visible and (bar.get_node("Name") as Label).text == g.display_name, str(g.get_state()))
	await fresh()
	hit_guardian(5)
	await ticks(1)
	check("a hit from afar wakes it too", g.get_state() == GS.WAKING, str(g.get_state()))


func check_slam() -> void:
	await fresh()
	await awake(1100)
	g._enter_state(GS.CROUCH)
	var lands: float = 0.0
	for i in 120:
		await physics_frame
		place(1100)
		if g.get_state() == GS.LANDED:
			lands = g.global_position.x
			break
	check("a hop lands where the player stood", absf(lands - 1100) < 40, "%.0f" % lands)
	await ticks(2)
	var found: Array[Projectile] = waves()
	check("the landing sends a shockwave each way", found.size() == 2 and found[0].direction != found[1].direction, str(found.size()))

	# A wave reaching a player on the floor hurts once; jumping clears it
	await fresh()
	await awake(400)
	var wave := (load("res://enemies/tomb_guardian/shockwave.tscn") as PackedScene).instantiate() as Projectile
	wave.direction = -1.0
	wave.position = Vector2(1000, FLOOR_Y)
	r.room.get_node("Enemies").add_child(wave)
	g.set_physics_process(false)
	var damage: int = wave.attack.damage
	for i in 80:
		await physics_frame
		place(400)
	check("a shockwave hurts a player standing in its way, once", p.health.current == 100 - damage, str(p.health.current))
	p.health.restore()
	var jumper := (load("res://enemies/tomb_guardian/shockwave.tscn") as PackedScene).instantiate() as Projectile
	jumper.direction = -1.0
	jumper.position = Vector2(1000, FLOOR_Y)
	r.room.get_node("Enemies").add_child(jumper)
	place(400)
	for i in 80:
		await physics_frame
		if is_instance_valid(jumper) and absf(jumper.global_position.x - p.global_position.x) < 190 and p.is_on_floor():
			Input.action_press("jump")
		elif p.is_on_floor():
			Input.action_release("jump")
	release()
	check("jumping over a shockwave avoids it", p.health.current == 100, str(p.health.current))
	await ticks(60)
	check("shockwaves end at the walls", not is_instance_valid(wave) and not is_instance_valid(jumper), "ok")


func check_swipe() -> void:
	await fresh()
	await awake(1600)
	g._state_timer = 0.0
	place(1600)
	await ticks(2)
	check("close up, it swings its lid", g.get_state() == GS.SWIPE_WINDUP, str(g.get_state()))
	var health_before: int = p.health.current
	for i in 60:
		await physics_frame
		place(1620)
		if g.get_state() == GS.SWIPE_RECOVER:
			break
	check("the swing hits the player in front", p.health.current == health_before - g.swipe.damage, str(p.health.current))
	await fresh()
	await awake(1400)
	g._enter_state(GS.SWIPE_WINDUP)
	for i in 60:
		await physics_frame
		place(1400)
	check("a few steps back is out of its reach", p.health.current == 100, str(p.health.current))


func check_no_stagger_and_break() -> void:
	await fresh()
	await awake()
	g._enter_state(GS.SWIPE_WINDUP)
	hit_guardian(10)
	await ticks(1)
	check("heavy hits do not interrupt it", g.get_state() == GS.SWIPE_WINDUP, str(g.get_state()))
	hit_guardian(g.health.max_health / 2 - 10)
	await ticks(1)
	check("at half health its lid breaks", g.get_state() == GS.BREAKING, str(g.get_state()))
	var before: int = g.health.current
	hit_guardian(50)
	check("breaking open, it cannot be hurt", g.health.current == before, str(g.health.current))
	for i in 120:
		await physics_frame
		place(600)
		if g.phase == TombGuardian.Phase.FREED:
			break
	var body: Vector2 = ((g.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D).size
	var coffins: int = r.room.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Sprite2D).size()
	check("the mummy-king steps out, smaller, leaving the empty coffin", g.phase == TombGuardian.Phase.FREED and body == g.freed_body and coffins == 1, "%s, %d" % [body, coffins])


func check_freed_attacks() -> void:
	await fresh()
	await awake()
	g.health.take_damage(g.health.max_health / 2)
	g._free_the_king()
	var x: float = g.global_position.x
	await ticks(20)
	check("freed, it walks toward the player between attacks", g.global_position.x < x - 10, "%.0f to %.0f" % [x, g.global_position.x])
	# A double slam lands twice
	g._enter_state(GS.REST)
	g._last_attack = GS.SWIPE_WINDUP
	g._slams_left = 2
	g._enter_state(GS.CROUCH)
	var landings: int = 0
	var was_landed: bool = false
	for i in 200:
		await physics_frame
		place(800)
		if g.get_state() == GS.LANDED and not was_landed:
			landings += 1
		was_landed = g.get_state() == GS.LANDED
		if g.get_state() == GS.REST:
			break
	check("freed, it slams twice in a row", landings == 2, str(landings))
	# The charge stops at a wall, dazed, sending a wave back
	await fresh()
	await awake()
	g.health.take_damage(g.health.max_health / 2)
	g._free_the_king()
	place(600)
	g._enter_state(GS.CHARGE_WINDUP)
	for i in 150:
		await physics_frame
		if g.get_state() == GS.DAZED:
			break
	check("the charge runs the player down", p.health.current <= 100 - g.charge_attack.damage, str(p.health.current))
	check("a charge into the wall leaves it dazed, a wave rolling back", g.get_state() == GS.DAZED and g.global_position.x < 250 and waves().size() == 1, "%s at %.0f" % [g.get_state(), g.global_position.x])
	await fresh()
	await awake()
	g.health.take_damage(g.health.max_health / 2)
	g._free_the_king()
	place(600)
	g._enter_state(GS.CHARGE_WINDUP)
	var has_dodged: bool = false
	for i in 120:
		await physics_frame
		if g.get_state() == GS.CHARGE and absf(g.global_position.x - p.global_position.x) < 260 and not has_dodged:
			has_dodged = true
			tap("dodge")
		if g.get_state() == GS.DAZED:
			break
	check("dodging through the charge avoids it", p.health.current == 100, str(p.health.current))


func check_summon() -> void:
	await fresh()
	await awake(800)
	for n in 4:
		g._enter_state(GS.SUMMON)
		for i in 80:
			await physics_frame
			place(800)
			if g.get_state() == GS.REST:
				break
		g._last_attack = GS.CROUCH
	check("it releases swarms", swarms() >= 1, str(swarms()))
	var choices: Dictionary = {}
	for n in 60:
		g._last_attack = GS.CROUCH
		g._enter_state(GS.REST)
		g._choose_attack()
		choices[g.get_state()] = true
	check("no more than two at once", not choices.has(GS.SUMMON) or swarms() < g.max_swarms, "%d swarms" % swarms())


func check_victory() -> void:
	await fresh()
	await awake()
	g._enter_state(GS.SUMMON)
	for i in 80:
		await physics_frame
		place(600)
	var swarm_count: int = swarms()
	g.health.take_damage(g.health.max_health / 2)
	g._free_the_king()
	await ticks(2)
	hit_guardian(g.health.current)
	await ticks(2)
	var bar: BossBar = g.get_node("BossBar")
	check("defeated, its health bar goes", g.get_state() == GS.DEAD and not bar.visible, str(g.get_state()))
	check("the room counts as cleared and the seal lifts", r.room.is_cleared() and not r.room.is_sealed(), "ok")
	await ticks(110)
	var left: int = r.room.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is ScarabSwarm and n._state != Enemy.State.DEAD).size()
	check("its swarms crumble with it", swarm_count >= 1 and left == 0, "%d of %d" % [left, swarm_count])
	check("then it is gone", not is_instance_valid(g), "ok")
	var label: Label = r.get_node("ResultLayer/ResultLabel")
	place(2450)
	Input.action_press("move_right")
	for i in 120:
		await physics_frame
		if label.visible:
			break
	release()
	check("the open portal ends the run", label.visible and label.text.contains("Run complete"), label.text.replace("\n", " | "))

