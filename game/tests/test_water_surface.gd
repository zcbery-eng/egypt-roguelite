extends "res://tests/test_case.gd"
## What stirs a pool: splashes that grow with the fall, waves, steps through
## shallow water, and the oasis's own sounds.

const FLOOR_Y: float = 960.0

var s: Node2D
var p: Player
var pool: Water
var surface: WaterSurface


func open_oasis(is_still: bool = true) -> void:
	release()
	if current_scene != null:
		current_scene.free()
	change_scene_to_file("res://sanctuary/sanctuary.tscn")
	while not current_scene is Sanctuary:
		await physics_frame
	s = current_scene
	p = s.get_node("Player")
	pool = s.get_node("LeftPool")
	surface = pool.get_node("Surface")
	if is_still:
		# Otherwise the waterfall never lets the pool rest
		(s.get_node("Background/LeftSide/Waterfall") as FallingStream).pool = null
	await ticks(5)


func get_sounds(sound: AudioStream) -> Array:
	return s.get_children().filter(func(node: Node) -> bool: return node is SoundEffect and node.stream == sound)


# Falls into the pool from a height above its surface. Returns the splash's drops,
# highest wave in pixels, and volume
func fall_from(height: float) -> Array:
	await open_oasis()
	p.global_position = Vector2(260, pool.global_position.y - height)
	p.velocity = Vector2.ZERO
	var drops: CPUParticles2D = pool.get_node("Splash")
	drops.emitting = false
	var highest: float = 0.0
	var volume: float = 0.0
	var amount: int = 0
	for i in 90:
		await physics_frame
		for x: int in range(120, 400, 12):
			highest = maxf(highest, absf(pool.get_surface_y(x) - pool.global_position.y))
		for sound: SoundEffect in get_sounds(pool.splash_sound) + get_sounds(pool.small_splash_sound):
			volume = maxf(volume, sound.volume_linear)
		if drops.emitting:
			amount = drops.amount
	return [amount, highest, volume]


func run() -> void:
	await check_edges()
	await check_splashes()
	await check_wading()
	await check_waves()
	await check_ambience()


func check_edges() -> void:
	await open_oasis()
	for side: String in ["Left", "Right"]:
		var water: Water = s.get_node(side + "Pool")
		var line: PackedVector2Array = (s.get_node("Ground/CollisionPolygon2D") as CollisionPolygon2D).polygon
		var wall: StaticBody2D = s.get_node(side + "Wall")
		var bank_end: float = water.global_position.x + (water.size.x if side == "Left" else 0.0)
		var rock_end: float = water.global_position.x + (0.0 if side == "Left" else water.size.x)
		# Height of the ground where the water ends
		var ground: float = FLOOR_Y
		for i in line.size() - 1:
			if minf(line[i].x, line[i + 1].x) <= bank_end and bank_end <= maxf(line[i].x, line[i + 1].x) and line[i].x != line[i + 1].x and line[i].y < 1100.0:
				ground = lerpf(line[i].y, line[i + 1].y, (bank_end - line[i].x) / (line[i + 1].x - line[i].x))
		# The surface is drawn up to 12 pixels above the water line
		check("the %s pool ends under its bank" % side.to_lower(), ground <= water.global_position.y - 12.0, "ground %.0f, water %.0f" % [ground, water.global_position.y])
		check("and behind the rock", rock_end > wall.global_position.x and rock_end < wall.global_position.x + 96.0, "%.0f" % rock_end)


func check_splashes() -> void:
	var low: Array = await fall_from(70)
	var middle: Array = await fall_from(200)
	var high: Array = await fall_from(500)
	check("a higher fall splashes more", low[0] > 0 and low[0] < middle[0] and middle[0] < high[0], "%s drops" % [[low[0], middle[0], high[0]]])
	check("makes higher waves", low[1] >= 3.0 and low[1] <= middle[1] and low[1] < high[1], "%s pixels" % [[low[1], middle[1], high[1]]])
	check("and is louder, the lowest being faint", low[2] > 0.0 and low[2] < 0.5 and low[2] < middle[2] and middle[2] < high[2], "%s" % [[low[2], middle[2], high[2]]])


func check_wading() -> void:
	await open_oasis()
	p.global_position = Vector2(540, FLOOR_Y)
	await ticks(10)
	Input.action_press("move_left")
	var steps: Dictionary = {}
	var splashes: int = 0
	var is_stirred: bool = false
	var hops: int = 0
	for i in 60:
		await physics_frame
		hops += int(not p.is_on_floor())
		for sound: SoundEffect in get_sounds(pool.wade_sound):
			steps[sound.get_instance_id()] = sound.volume_linear
		splashes += (get_sounds(pool.splash_sound) + get_sounds(pool.small_splash_sound)).size()
		is_stirred = is_stirred or surface.is_moving()
	release()
	check("the player keeps their feet on the bank", hops == 0, "%d ticks in the air" % hops)
	check("walking in makes faint steps and ripples, but no splash", steps.size() >= 3 and steps.values().max() <= 0.35 and splashes == 0 and is_stirred, "%d steps" % steps.size())
	await ticks(20)
	var step_count: int = steps.size()
	for i in 60:
		await physics_frame
		for sound: SoundEffect in get_sounds(pool.wade_sound):
			steps[sound.get_instance_id()] = 0.0
	check("standing still is silent", steps.size() == step_count, str(steps.size() - step_count))
	Input.action_press("jump")
	await ticks(12)
	release()
	check("jumping out splashes a little", get_sounds(pool.small_splash_sound).size() == 1, str(get_sounds(pool.small_splash_sound).size()))


func check_waves() -> void:
	await open_oasis()
	await ticks(60)
	check("undisturbed water lies still", not surface.is_moving(), "ok")
	pool.ripple(pool.global_position.x + 216.0, 2.0)
	var reached: int = -1
	var highest: float = 0.0
	var waited: int = 0
	while surface.is_moving() and waited < 900:
		waited += 1
		await physics_frame
		highest = maxf(highest, absf(pool.get_surface_y(pool.global_position.x + 216.0) - pool.global_position.y))
		if reached < 0 and pool.get_surface_y(pool.global_position.x + 100.0) != pool.global_position.y:
			reached = waited
	check("a wave travels outward", reached > 3 and reached < 60, "116 pixels in %d ticks" % reached)
	check("stays within bounds, and settles", highest <= 21.0 and waited < 600, "%.0f pixels high, %.1f s" % [highest, waited / 60.0])
	# A pool resized while it moves, as the tide does
	pool.ripple(pool.global_position.x + 216.0, 2.0)
	pool.size = Vector2(300, 60)
	await ticks(5)
	check("a pool can change size while it moves", surface.size == Vector2(300, 60), str(surface.size))
	await open_oasis(false)
	await ticks(60)
	var lotus: FloatingPlant = pool.get_node("Lotus1")
	var heights: Dictionary = {}
	# The ripples are random, so it may lie still for a while
	waited = 0
	while heights.size() < 2 and waited < 600:
		waited += 1
		await physics_frame
		heights[lotus.position.y] = true
	check("the waterfall keeps its pool moving, and the lotus with it", surface.is_moving() and heights.size() > 1, "after %d ticks" % waited)


func check_ambience() -> void:
	await open_oasis()
	var players: Array[Node] = s.get_node("Ambience").get_children()
	check("the oasis has a background sound and two waterfalls", players.size() == 3 and players.all(func(node: Node) -> bool: return node.playing), str(players.size()))
	for player: Node in [players[0], players[1]]:
		var stream: AudioStreamWAV = player.stream
		check("%s loops from end to start" % player.name, stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0 and absf(stream.loop_end / float(stream.mix_rate) - stream.get_length()) < 0.01, "%.2f s" % stream.get_length())
	var early: float = players[0].volume_linear
	paused = true
	await ticks(110)
	check("it fades in, also while the game is paused", early < 0.2 and players[0].volume_linear > 0.45 and players[0].playing, "%.2f to %.2f" % [early, players[0].volume_linear])
	paused = false
