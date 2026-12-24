extends "res://tests/test_case.gd"
## Art lines up with collision, and trap frames match its danger.

func run() -> void:
	var rooms: Array[String] = ["antechamber", "tomb", "burial_chamber", "temple/colonnade", "temple/cistern", "temple/well", "temple/hall_of_sobek", "judgement/hall_of_judgement"]
	for index in rooms.size():
		open_run(index, 0, rooms)
		for i in 3: await physics_frame
		# Art of each solid covers its collision box to within one art pixel
		var off: String = ""
		var n: int = 0
		for body: Node in current_scene.find_children("*", "StaticBody2D", true, false):
			var shape: CollisionShape2D = body.get_node("CollisionShape2D")
			var v: Sprite2D = body.get_node("Visual")
			var box := Rect2(shape.global_position - shape.shape.size / 2, shape.shape.size)
			var r: Rect2 = v.get_global_transform() * v.get_rect()
			n += 1
			var is_platform: bool = shape.one_way_collision
			if absf(r.position.x - box.position.x) > 3 or absf(r.end.x - box.end.x) > 3 or absf(r.position.y - box.position.y) > 3: off += body.name + " "
			# Weeds may hang below a ceiling
			var hangs_lower: bool = body.name == "Ceiling" and r.end.y > box.end.y
			if not is_platform and not hangs_lower and absf(r.end.y - box.end.y) > 3: off += body.name + "(bottom) "
		check("art matches collision edges in room %d" % index, off == "" and n >= 6, "%d solids %s" % [n, off])
	open_run(1)
	for i in 3: await physics_frame
	var t: PulseTrap = (current_scene as Run).room.get_node("TrapFirst")
	var v2: Sprite2D = t.get_node("Visual")
	var order: Array[int] = []
	var wrong: String = ""
	for i in 200:
		await physics_frame
		await process_frame
		if order.is_empty() or order[-1] != v2.frame: order.append(v2.frame)
		if (v2.frame == PulseTrap.Frame.STRIKE) != (t._phase == PulseTrap.Phase.ACTIVE): wrong = str(i)
	check("trap frames in order", order.slice(0, 6) == [0, 1, 2, 3, 4, 0], str(order))
	check("spikes up exactly while it can hurt", wrong == "", wrong)
