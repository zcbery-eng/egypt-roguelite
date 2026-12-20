extends "res://tests/test_case.gd"
## Finished sounds and sparks remove themselves. Runs in real time.

var made: int = 0


func left() -> int:
	var n: int = 0
	for c: Node in current_scene.get_children():
		if c is SoundEffect or c is HitEffect: n += 1
	return n


func run() -> void:
	node_added.connect(func(node: Node) -> void:
		if node is SoundEffect or node is HitEffect: made += 1)
	change_scene_to_file("res://levels/test/combat_test.tscn")
	while current_scene == null or not current_scene.is_node_ready(): await process_frame
	await physics_frame
	current_scene.get_node("PulseTrap").queue_free()
	(current_scene.get_node("Player") as Player).global_position.x = 600
	for i in 6:
		for a: String in ["light_attack", "jump", "dodge"]:
			Input.action_press(a)
			await physics_frame
			Input.action_release(a)
			for k in 12: await physics_frame
	var most: int = left()
	# Wait for the result, not a fixed time; give up after 8 s.
	var start: int = Time.get_ticks_msec()
	while left() > 0 and Time.get_ticks_msec() - start < 8000: await process_frame
	var ok: bool = made >= 10 and left() == 0
	check("effects clean up at normal speed", ok, "%d made, %d at once, %d left after %d ms" % [made, most, left(), Time.get_ticks_msec() - start])
