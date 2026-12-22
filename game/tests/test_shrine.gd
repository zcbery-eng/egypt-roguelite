extends "res://tests/test_case.gd"
## Buying unlocks at the shrine, and what they change in a run.

var s: Sanctuary
var p: Player
var choice: CardChoice


func open_sanctuary(ankhs: int, unlocked: Array[StringName] = []) -> void:
	release()
	paused = false
	Progress.load_once()
	Progress.ankhs = ankhs
	Progress.unlocked = unlocked
	Progress.save()
	if current_scene != null:
		current_scene.free()
	change_scene_to_file("res://sanctuary/sanctuary.tscn")
	while not current_scene is Sanctuary:
		await physics_frame
	await ticks(5)
	s = current_scene
	p = s.get_node("Player")
	choice = s.get_node("CardChoice")


func use_shrine() -> void:
	p.global_position = (s.get_node("Shrine") as Node2D).global_position
	await ticks(3)
	await tap("move_up")
	await ticks(40)


func press(action: String) -> void:
	await tap(action)
	await ticks(30)


func notes() -> Array[String]:
	var texts: Array[String] = []
	for card: ChoiceCard in choice._cards:
		if card.visible:
			texts.append((card.get_node("TitleLabel") as Label).text + ": " + (card.get_node("NoteLabel") as Label).text)
	return texts


func saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(save_path))


# Tries the air dash in the current scene
func can_air_dash() -> bool:
	p.global_position.y -= 250
	await ticks(2)
	await tap("dodge")
	await ticks(2)
	var is_dashing: bool = p.is_air_dashing()
	await ticks(60)
	return is_dashing


func run() -> void:
	await check_buying()
	await check_runs()


func check_buying() -> void:
	await open_sanctuary(50)
	check("a new player has no air dash", not await can_air_dash(), "ok")
	await use_shrine()
	check("the shrine opens, paused", paused and choice.visible, "ok")
	check("it shows prices and what is needed first", notes() == ["Air Dash: 60 ankhs", "Anubis: 100 ankhs", "Spear: 150 ankhs"], str(notes()))
	await press("jump")
	check("too expensive things cannot be bought", choice.visible and Progress.ankhs == 50 and Progress.unlocked.is_empty(), str(Progress.ankhs))
	await press("dodge")
	check("dodge leaves the shrine", not paused and not choice.visible and not p.is_dodging(), "ok")
	check("the screen is clear again", (s.get_node("FadeLayer/Fade") as ColorRect).color.a == 0.0, "ok")

	# Set only comes into view early once something else is bought
	await open_sanctuary(800, [&"anubis"])
	await use_shrine()
	check("it says what is needed first", notes()[-1] == "Set: Needs Air Dash", str(notes()))
	await press("move_left")
	await press("jump")
	check("a needed unlock comes first, whatever you can pay", Progress.unlocked == [&"anubis"], str(Progress.unlocked))
	await press("move_right")
	await press("jump")
	check("buying pays the price", Progress.unlocked == [&"anubis", &"air_dash"] and Progress.ankhs == 740, str(Progress.ankhs))
	check("and is saved at once", saved().unlocked == ["anubis", "air_dash"] and saved().ankhs == 740, str(saved()))
	check("the counter follows while the shrine is open", (s.get_node("Hud/AnkhCounter/Label") as Label).text == "740", "ok")
	check("the rest stay on offer", choice.visible and notes() == ["Spear: 150 ankhs", "Set: 120 ankhs", "Thoth: 100 ankhs"], str(notes()))
	await press("move_right")
	for i in 4:
		await press("jump")
	check("buying everything closes the shrine", not paused and not choice.visible and Progress.unlocked.size() == 6 and Progress.ankhs == 220, "%s, %d" % [Progress.unlocked, Progress.ankhs])
	check("the last press does not also jump", p.is_on_floor(), "ok")
	check("the shrine says so", (s.get_node("Shrine/Prompt/HintLabel") as Label).text == "You own every gift", "ok")
	await press("move_up")
	check("and no longer opens", not paused and not choice.visible, "ok")
	var stand: WeaponStand = s.get_node("WeaponStands/Spear")
	p.global_position = stand.global_position
	await ticks(3)
	await tap("move_up")
	await ticks(2)
	check("the spear can be taken straight away", p.combat.weapon == stand.weapon and stand.is_empty, p.combat.weapon.title)
	check("the air dash works straight away", await can_air_dash(), "ok")

	await open_sanctuary(60)
	await use_shrine()
	await press("jump")
	check("an exact price is enough", Progress.unlocked == [&"air_dash"] and Progress.ankhs == 0, str(Progress.ankhs))
	await press("dodge")


func check_runs() -> void:
	has_unlocks = false
	var r: Run = open_run()
	await ticks(3)
	p = r.get_node("Player")
	check("no air dash in a run either", not await can_air_dash(), "ok")
	p.health.take_damage(50)
	check("new players are offered six blessings", get_titles(r) == ["Sekhmet", "Horus", "Sobek", "Isis", "Ra", "Bastet"], str(get_titles(r)))

	# Everything they can get, at full health: the door must not promise a blessing
	p.health.restore()
	for blessing: BlessingData in r._get_offers():
		r._blessings.grant(blessing)
	r._on_room_cleared()
	await ticks(2)
	check("no blessing is promised when none are left", not (r.get_node("ResultLayer/NoticeLabel") as Label).visible, str(get_titles(r)))

	has_unlocks = true
	r = open_run()
	await ticks(3)
	p = r.get_node("Player")
	p.health.take_damage(50)
	check("unlocked blessings join the rest", get_titles(r).size() == 10, str(get_titles(r)))
	check("the air dash works in a run", await can_air_dash(), "ok")

	# The save must not promise things that do not exist
	var shrine: Shrine = (load("res://sanctuary/shrine.tscn") as PackedScene).instantiate()
	var ids: Array = shrine.unlocks.map(func(u: UnlockData) -> StringName: return u.id)
	var locks: Array = r.blessing_pool.map(func(b: BlessingData) -> StringName: return b.unlock_id)
	for stand: WeaponStand in s_stands():
		locks.append(stand.weapon.unlock_id)
	locks = locks.filter(func(id: StringName) -> bool: return id != &"") + [Progress.AIR_DASH]
	locks.sort()
	ids.sort()
	check("everything locked is for sale, and nothing else", ids == locks, "%s %s" % [ids, locks])
	shrine.free()


func s_stands() -> Array[Node]:
	var scene: Node = (load("res://sanctuary/sanctuary.tscn") as PackedScene).instantiate()
	var stands: Array[Node] = scene.get_node("WeaponStands").get_children()
	for stand: Node in stands:
		stand.get_parent().remove_child(stand)
		stand.queue_free()
	scene.free()
	return stands


func get_titles(r: Run) -> Array:
	return r._get_offers().map(func(b: BlessingData) -> String: return b.title)
