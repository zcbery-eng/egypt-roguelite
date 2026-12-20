extends "res://tests/test_case.gd"
## Choosing a weapon at the start of a run, and how the daggers behave.

const ST := Enemy.State
const DAGGERS: String = "res://weapons/daggers/daggers.tres"

var p: Player
var e: Enemy


# An enemy that never acts, and the player to its left, holding the daggers
func fight(kind: String, gap: float, health: int = 500) -> void:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	p.combat.equip(load(DAGGERS))
	for enemy: Node in current_scene.get_node("Enemies").get_children():
		enemy.free()
	e = (load("res://enemies/%s/%s.tscn" % [kind, kind]) as PackedScene).instantiate()
	e.position = Vector2(900, 960)
	e.notice_range = Vector2.ZERO
	e.patrol_speed = 0.0
	e.alert_time = 99.0
	current_scene.get_node("Enemies").add_child(e)
	e.health.max_health = health
	e.health.restore()
	p.global_position = Vector2(900 - gap, 960)
	await ticks(2)


func mash(limit: int) -> Array[int]:
	var hits: Array[int] = []
	var last: int = e.health.current
	for i in limit:
		if i % 3 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
		if e.health.current != last:
			hits.append(last - e.health.current)
			last = e.health.current
		if hits.size() == 5: break
	release()
	return hits


func run() -> void:
	await check_choice()
	await check_daggers()


func check_choice() -> void:
	var r: Run = open_run(0, -1)
	var choice: CardChoice = r.get_node("CardChoice")
	p = r.get_node("Player")
	await ticks(5)
	var titles: Array = choice._options.map(func(c: CardData) -> String: return c.title)
	check("a run begins with a weapon choice, paused", paused and choice.visible and titles == ["Khopesh", "Dual Daggers"], str(titles))
	check("only two cards show, centered", not choice.get_node("Card3").visible and is_equal_approx(choice.get_node("Card1").position.x + choice.get_node("Card2").position.x + 360, 1920), "ok")
	await ticks(30)
	await tap("move_right")
	await ticks(2)
	await tap("jump")
	for i in 60:
		await physics_frame
		if not paused: break
	await ticks(5)
	check("choosing equips the daggers", not paused and p.combat.weapon == load(DAGGERS), p.combat.weapon.title)
	check("the player is drawn holding them", p.get_node("Visual").texture == load(DAGGERS).player_sheet, "ok")
	check("accepting does not also jump", p.is_on_floor(), str(p.position.y))
	check("the screen is clear again", (r.get_node("FadeLayer/Fade") as ColorRect).color.a == 0.0, "ok")
	r = open_run(0, -1)
	choice = r.get_node("CardChoice")
	await ticks(5)
	check("the next run starts on the same weapon", choice._selected == 1, str(choice._selected))
	await ticks(30)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (choice.get_node("Card1") as Control).get_global_rect().get_center()
	click.global_position = click.position
	root.push_input(click, true)
	for i in 60:
		await physics_frame
		if not paused: break
	p = r.get_node("Player")
	check("clicking a card picks it", p.combat.weapon.title == "Khopesh" and not p.is_attacking(), p.combat.weapon.title)
	r = open_run(1, 1)
	await ticks(3)
	check("start_weapon skips the choice", not paused and r.get_node("Player").combat.weapon.title == "Dual Daggers", "ok")


func check_daggers() -> void:
	await fight("undead_warrior", 100)
	var hits: Array[int] = await mash(120)
	check("flurry of five", hits == [7, 7, 7, 7, 15], str(hits))
	check("the finisher staggers", e._state == ST.STAGGERED, "ok")
	var reached: Array[bool] = []
	for path: String in [DAGGERS, "res://weapons/khopesh/khopesh.tres"]:
		await fight("undead_warrior", 155)
		p.combat.equip(load(path))
		await tap("light_attack")
		await ticks(20)
		reached.append(e.health.current < 500)
	check("shorter reach than the khopesh", reached == [false, true], str(reached))

	for kind: String in ["undead_warrior", "scarab_swarm"]:
		var lost: int = 0
		var landed: int = 0
		for gap in range(80, 130, 10):
			await fight(kind, gap)
			if (await mash(120)).size() == 5: landed += 1
			lost += 100 - p.health.current
		check("%s: the flurry never steps into it" % kind, lost == 0 and landed == 5, "lost %d, %d of 5 landed" % [lost, landed])
		lost = 0
		var lunges: Array[int] = []
		for gap in range(70, 260, 15):
			await fight(kind, gap)
			await tap("heavy_attack")
			await ticks(45)
			lost += 100 - p.health.current if gap >= 85 else 0
			if e.health.current == 482: lunges.append(gap)
		check("%s: the lunge closes in without touching" % kind, lost == 0 and lunges.size() >= 8 and lunges[-1] >= 190, "lost %d, lands from %s" % [lost, lunges])

	await fight("undead_warrior", 700)
	var from: float = p.position.x
	await tap("heavy_attack")
	await ticks(45)
	check("lunge distance", absf(p.position.x - from - 90) < 12, "%.0f" % (p.position.x - from))
	await fight("undead_warrior", 700)
	p.global_position = Vector2(1340, 780)
	Input.action_press("move_left")
	await ticks(2)
	release()
	await ticks(8)
	from = p.position.x
	await tap("heavy_attack")
	await ticks(45)
	check("a lunge off a ledge is not a leap", p.position.x > 1300 - 160, "from %.0f to %.0f" % [from, p.position.x])

	var stabs: Array[int] = []
	for k in range(4, 48, 2):
		await fight("scarab_swarm", 300)
		Input.action_press("jump")
		await ticks(3)
		e.global_position.x = 600
		await ticks(k - 3)
		Input.action_press("move_down")
		await tap("light_attack")
		await ticks(50 - k)
		release()
		if e.health.current == 492: stabs.append(k)
	check("down stab has a fair window in a jump", stabs.size() >= 4, "press ticks after jumping: %s" % [stabs])

	await fight("undead_warrior", 700)
	await tap("light_attack")
	await ticks(8)
	await tap("dodge")
	await ticks(2)
	check("a cut can be dodged out of quickly", p.is_dodging(), "ok")

	# Every attack shows its slash exactly while it can hit
	await fight("undead_warrior", 700)
	var v: PlayerVisual = p.get_node("Visual")
	var starts: Dictionary = {4: 1, 5: 1, 6: 2, 7: 3}
	var seen: Dictionary = {}
	var wrong: String = ""
	for i in 160:
		if i % 4 == 0: Input.action_press("heavy_attack" if seen.has(6) else "light_attack")
		await physics_frame
		await process_frame
		release()
		if not p.is_attacking(): continue
		var f: Vector2i = v.frame_coords
		seen[f.y] = true
		var first: int = starts.get(f.y, 99)
		if (f.x >= first and f.x < first + 2) != (p.combat.get_phase() == PlayerCombat.Phase.ACTIVE): wrong = str(f)
	check("slashes match the moments that hurt", wrong == "" and seen.keys() == [4, 5, 6, 7], "%s %s" % [wrong, seen.keys()])
