extends "res://tests/test_case.gd"
## The camera stays inside every room from the first frame.

# How far the view pokes outside the room during the first second, with no teleporting.


func run() -> void:
	for room: String in ["movement_test", "combat_test", "enemy_test", "0", "1", "2"]:
		if room.is_valid_int():
			open_run(room.to_int())
		else:
			change_scene_to_file("res://levels/test/%s.tscn" % room)
			while current_scene == null or not current_scene.scene_file_path.ends_with(room + ".tscn"): await process_frame
		var cam: Camera2D = current_scene.get_node("Player/FollowCamera")
		var worst: float = 0.0
		var bad_ticks: int = 0
		for i in 60:
			await physics_frame
			await process_frame
			var c: Vector2 = cam.get_screen_center_position()
			var out: float = maxf(maxf(cam.limit_left - (c.x - 960), c.x + 960 - cam.limit_right), maxf(cam.limit_top - (c.y - 540), c.y + 540 - cam.limit_bottom))
			worst = maxf(worst, out)
			if out > 0.5: bad_ticks += 1
		check("run room " + room if room.is_valid_int() else room, bad_ticks == 0, "worst %.0f px outside, %d ticks" % [worst, bad_ticks])
