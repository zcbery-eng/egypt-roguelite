extends "res://tests/test_case.gd"
## Undead warrior frames match its state.

const ST := UndeadWarrior.State
const AN := UndeadWarriorVisual.SheetRow
var p: Player
var w: UndeadWarrior
var v: UndeadWarriorVisual


func fresh(x: float) -> void:
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	for i in 3: await physics_frame
	p = current_scene.get_node("Player")
	w = current_scene.get_node("Enemies/WarriorFloor")
	v = w.get_node("Visual")
	p.global_position.x = x


func run() -> void:
	await fresh(60)
	var seen: Dictionary = {}
	var travelled: float = 0.0
	var last: float = w.global_position.x
	var changes: int = 0
	var frame: int = v.frame_coords.x
	var flip_ok: bool = true
	for i in 240:
		await physics_frame
		travelled += absf(w.global_position.x - last)
		last = w.global_position.x
		if w._state == ST.PATROL: seen[v.frame_coords] = true
		if v.frame_coords.x != frame: changes += 1
		frame = v.frame_coords.x
		if v.flip_h != (w._facing < 0.0): flip_ok = false
	check("patrol plays all 8 walk frames", seen.size() == 8 and seen.keys().all(func(c: Vector2i) -> bool: return c.y == AN.WALK), str(seen.size()))
	check("walk frames follow distance", absf(travelled / 12.0 - changes) <= 2.0, "%.0f px, %d changes" % [travelled, changes])
	check("sprite faces its direction", flip_ok, str(flip_ok))
	# Full attack: which frames show in each state, tick by tick
	await fresh(700)
	var log_: Dictionary = {}
	var mismatch: String = ""
	var rows: Dictionary = {ST.WINDUP: AN.WINDUP, ST.STRIKE: AN.STRIKE, ST.RECOVER: AN.RECOVER}
	var frozen: int = 0
	for i in 300:
		await physics_frame
		if rows.has(w._state):
			if (v.z_index == 1) != (w._state == ST.STRIKE): mismatch = "draw order"
			if v.frame_coords.y != rows[w._state]: mismatch = "%s row %d" % [ST.keys()[w._state], v.frame_coords.y]
			var key: Vector2i = v.frame_coords
			log_[key] = log_.get(key, 0) + 1
		if w._state == ST.CHASE and log_.size() > 8: break
	check("attack rows match the state every tick", mismatch == "", mismatch)
	check("every attack frame is shown", log_.size() == 10, str(log_))
	check("player was hit during the strike", p.health.current == 85, str(p.health.current))
	# Hits
	await fresh(60)
	var heavy: AttackData = load("res://weapons/khopesh/khopesh.tres").heavy_attack
	var light: AttackData = load("res://weapons/khopesh/khopesh.tres").light_combo[0]
	var other: Sprite2D = current_scene.get_node("Enemies/WarriorLedge/Visual")
	var box: Hurtbox = w.get_node("Hurtbox")
	box.receive_hit(light, 1.0)
	check("hit flashes at once, only on the one hit", v.material.get_shader_parameter("is_flashing") and not other.material.get_shader_parameter("is_flashing"), "ok")
	for i in 20: await physics_frame
	check("flash ends", not v.material.get_shader_parameter("is_flashing"), "ok")
	box.receive_hit(heavy, 1.0)
	check("stagger shows at once", v.frame_coords == Vector2i(0, AN.STAGGER), str(v.frame_coords))
	for i in 55: await physics_frame
	check("immunity tint shows", w._stagger_immunity_timer > 0.0 and v.self_modulate != Color.WHITE, str(v.self_modulate))
	for i in 70: await physics_frame
	check("immunity tint ends", v.self_modulate == Color.WHITE, str(v.self_modulate))
	box.receive_hit(heavy, 1.0)
	for i in 5: await physics_frame
	box.receive_hit(heavy, 1.0)
	check("death starts", w._state == ST.DEAD and v.frame_coords.y == AN.DEATH, str(v.frame_coords))
	for i in 50: await physics_frame
	check("remains stay on screen", v.frame_coords == Vector2i(4, AN.DEATH) and v.self_modulate == Color.WHITE, str(v.frame_coords))
	for i in 30: await physics_frame
	check("then are removed", not is_instance_valid(w), "ok")
