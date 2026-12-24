extends "res://tests/test_case.gd"
## Earning and choosing blessings, and what each one does.

const ST := Enemy.State

var p: Player
var r: Run
var w: Enemy
var choice: CardChoice
var blessings: BlessingSet
var enemy_hit: AttackData


# A run in the given room. The first warrior stands still at x 1400 and ignores the player.
func start(god: String = "", room_index: int = 0) -> void:
	r = open_run(room_index)
	await ticks(3)
	p = r.get_node("Player")
	choice = r.get_node("CardChoice")
	blessings = r.get_node("Player/Blessings")
	w = r.room.get_node("Enemies").get_child(0)
	if room_index == 0:
		w.notice_range = Vector2.ZERO
		w.patrol_speed = 0.0
		w.global_position.x = 1400
	if god != "":
		grant(god)
	await ticks(2)


func grant(god: String) -> void:
	blessings.grant(load("res://blessings/%s/%s.tres" % [god, god]))


func place(x: float, y: float = 960.0) -> void:
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO


func hit_player() -> bool:
	return p.hurtbox.receive_hit(enemy_hit, 1.0)


func defeat_all() -> void:
	var heavy: AttackData = p.combat.weapon.heavy_attack
	for enemy: Enemy in r.room.get_node("Enemies").get_children():
		while not enemy.health.is_depleted():
			enemy.get_node("Hurtbox").receive_hit(heavy, 1.0)


# Moves to the exit. Returns whether a choice appeared before the next room.
func leave() -> bool:
	var index: int = r.get_room_index()
	p.global_position = (r.room.get_node("Exit") as Node2D).global_position
	for i in 120:
		await physics_frame
		if choice.visible:
			return true
		if r.get_room_index() != index:
			return false
	return false


func wait_for_room(index: int) -> bool:
	for i in 120:
		await physics_frame
		if r.get_room_index() == index and not paused:
			return true
	return false


# Dodges, then lands a heavy on the warrior after a wait. Returns its damage.
func dodge_then_heavy(wait: int) -> int:
	place(600)
	await ticks(30)
	await tap("dodge")
	await ticks(wait)
	place(w.global_position.x - 100)
	var before: int = w.health.current
	await tap("heavy_attack")
	for i in 60:
		await physics_frame
		if w.health.current != before:
			break
	return before - w.health.current


# Downward attack onto the warrior. Returns how far the player rises after hitting.
func pogo(holds_jump: bool) -> float:
	place(w.global_position.x, 780)
	await physics_frame
	p.jump.clear_coyote()
	Input.action_press("move_down")
	if holds_jump:
		Input.action_press("jump")
	await tap("light_attack")
	var before: int = w.health.current
	for i in 40:
		await physics_frame
		if w.health.current != before:
			break
	var from: float = p.position.y
	var top: float = from
	for i in 40:
		await physics_frame
		top = minf(top, p.position.y)
	release()
	return from - top


func dash_through() -> int:
	place(w.global_position.x - 110, 900)
	await physics_frame
	var before: int = w.health.current
	await tap("dodge")
	await ticks(14)
	return before - w.health.current


func run() -> void:
	enemy_hit = AttackData.new()
	enemy_hit.damage = 15
	await check_choice()
	await check_sekhmet()
	await check_others()


func check_choice() -> void:
	await start()
	check("no blessing for running past enemies", not await leave() and r.get_room_index() == 1, "ok")
	await start()
	var notice: Notice = r.get_node("ResultLayer/Notice")
	var was_hidden: bool = not notice.visible
	defeat_all()
	check("clearing the room is announced", was_hidden and notice.visible, notice._title.text)
	var light: BlessingLight = r.room.find_children("*", "BlessingLight", false, false)[0]
	var door: Vector2 = r.room.get_door_position()
	var distance: float = light.global_position.distance_to(door)
	check("a light leaves the last enemy", distance > 200.0, "%.0f from the door" % distance)
	await ticks(110)
	check("and settles in the doorway", light.global_position.distance_to(door) < 1.0 and (light.get_node("Motes") as CPUParticles2D).emitting, str(light.global_position))
	check("the wings are open", (notice.get_node("LeftWing") as Sprite2D).region_rect.size.x == 78.0, "ok")
	notice.announce(Run.CLEAR_TITLE, Run.CLEAR_SUBTITLE)
	check("clearing the room earns a choice", await leave() and paused, "ok")
	var offered: Array[BlessingData] = []
	offered.assign(choice._options)
	var names: Array = offered.map(func(b: BlessingData) -> String: return b.title)
	check("the notice makes way for the choice", not notice.visible, "ok")
	check("three different blessings, no healing at full health", offered.size() == 3 and names.all(func(n: String) -> bool: return names.count(n) == 1 and n != "Isis"), str(names))
	await tap("jump")
	await ticks(3)
	check("a jump through the door picks nothing", choice.visible and blessings.owned.is_empty(), "ok")
	await ticks(30)
	await tap("move_right")
	await ticks(2)
	check("right selects the second card", choice._selected == 1, str(choice._selected))
	await tap("move_left")
	await ticks(2)
	await tap("move_left")
	await ticks(2)
	check("left wraps around to the last card", choice._selected == 2, str(choice._selected))
	await tap("jump")
	check("play continues in the next room", await wait_for_room(1) and not choice.visible, "ok")
	check("the selected blessing is received", blessings.owned.size() == 1 and blessings.owned[0] == offered[2], blessings.owned[0].title)
	check("its medallion is shown", r.get_node("PlayerHud/BlessingIcons").get_child_count() == 1, "ok")
	check("accepting does not also jump", p.is_on_floor(), str(p.position.y))

	# The second choice, picked with the mouse
	p.health.take_damage(50)
	defeat_all()
	await leave()
	check("owned blessings are not offered again", blessings.owned[0] not in choice._options and choice._options.size() == 3, "ok")
	await ticks(30)
	var card: ChoiceCard = choice.get_node("Card2")
	var expected: BlessingData = choice._options[1]
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = card.get_global_rect().get_center()
		click.global_position = click.position
		root.push_input(click, true)
	check("clicking a card picks it", await wait_for_room(2) and expected in blessings.owned, expected.title)
	var isis: BlessingData = load("res://blessings/isis/isis.tres")
	p.health.take_damage(10)
	check("healing can be offered when hurt", blessings.can_offer(isis) or isis in blessings.owned, "ok")
	notice = r.get_node("ResultLayer/Notice")
	defeat_all()
	check("last room promises no blessing", not notice.visible and r.room.find_children("*", "BlessingLight", false, false).is_empty(), "ok")
	await start()
	check("a new run starts with none", blessings.owned.is_empty() and r.get_node("PlayerHud/BlessingIcons").get_child_count() == 0, "ok")


func check_sekhmet() -> void:
	await start()
	w._stagger_immunity_timer = 10.0
	var plain: int = await dodge_then_heavy(16)
	check("without Sekhmet: normal heavy, immunity holds", plain == 25 and w._state != ST.STAGGERED, "%d" % plain)
	await start("sekhmet")
	w._stagger_immunity_timer = 10.0
	check("Sekhmet waits for a dodge", not blessings.effects[0].is_ready(), "ok")
	var strong: int = await dodge_then_heavy(16)
	check("Sekhmet: stronger heavy that always staggers", strong == 38 and w._state == ST.STAGGERED, "%d" % strong)
	check("Sekhmet: used up by one heavy", not blessings.effects[0].is_ready() and p.combat.next_heavy == null, "ok")
	await start("sekhmet")
	var late: int = await dodge_then_heavy(95)
	check("Sekhmet: fades after 1.5 s", late == 25, str(late))
	await start("sekhmet")
	place(600, 600)
	await ticks(2)
	await tap("dodge")
	await ticks(3)
	check("Sekhmet: air dashes do not count", p.is_air_dashing() and not blessings.effects[0].is_ready(), "ok")
	check("weapon data unchanged", p.combat.weapon.heavy_attack.damage == 25 and not p.combat.weapon.heavy_attack.breaks_stagger_immunity, "ok")


func check_others() -> void:
	await start()
	var none: float = await pogo(false)
	check("without Horus: no bounce", none < 1.0, "%.0f" % none)
	await start("horus")
	p.dodge._has_air_dash = false
	var heights: Array[float] = [await pogo(false)]
	check("Horus: restores the air dash", w.health.current == 50 and p.dodge._has_air_dash, str(w.health.current))
	await start("horus")
	heights.append(await pogo(true))
	check("Horus: same bounce with or without jump held", heights[0] > 120 and heights[0] < 160 and absf(heights[0] - heights[1]) < 2, str(heights))

	await start()
	var uncut: int = await dash_through()
	await start("set")
	var cut: int = await dash_through()
	check("Set: air dash cuts once, only with the blessing", uncut == 0 and cut == 12, "%d, %d" % [uncut, cut])
	check("Set: passes through to the far side", p.global_position.x > w.global_position.x + 60, str(p.global_position.x))
	await start("set")
	place(600, 600)
	await tap("dodge")
	await ticks(4)
	check("Set: still no protection", p.is_air_dashing() and hit_player() and p.health.current == 85, str(p.health.current))

	await start("sobek")
	hit_player()
	check("Sobek: first hit is harmless", p.health.current == 100 and not p.is_hurt() and not blessings.effects[0].is_ready(), str(p.health.current))
	await ticks(45)
	hit_player()
	check("Sobek: second hit hurts", p.health.current == 85, str(p.health.current))
	blessings.enter_room()
	await ticks(60)
	hit_player()
	check("Sobek: renewed in the next room", p.health.current == 85, str(p.health.current))

	await start("anubis")
	p.health.take_damage(50)
	defeat_all()
	check("Anubis: a defeat restores 6", p.health.current == 56, str(p.health.current))
	await start("anubis")
	p.health.take_damage(3)
	defeat_all()
	check("Anubis: never above full", p.health.current == 100, str(p.health.current))
	p.health.take_damage(999)
	p.health.heal(6)
	check("healing cannot undo death", p.health.current == 0, "ok")

	await start()
	p.health.take_damage(70)
	grant("isis")
	check("Isis: restores 40 at once, with no medallion", p.health.current == 70 and blessings.effects.is_empty(), str(p.health.current))
