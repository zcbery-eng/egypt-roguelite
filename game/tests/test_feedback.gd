extends "res://tests/test_case.gd"
## Sounds, sparks and screen shake.

var p: Player
var cam: FollowCamera
var heard: Array[String] = []
var sparks: int = 0


func _on_added(node: Node) -> void:
	if node is SoundEffect: heard.append(node.stream.resource_path.get_file().get_basename())
	if node is HitEffect: sparks += 1


func fresh(room: String, x: float) -> void:
	release()
	change_scene_to_file("res://levels/%s.tscn" % room)
	await ticks(3)
	p = current_scene.get_node("Player")
	cam = p.get_node("FollowCamera")
	p.global_position.x = x
	await ticks(10)
	heard.clear()
	sparks = 0


# Largest camera offset over n ticks
func shake_over(n: int) -> float:
	var top: float = 0.0
	for i in n:
		await physics_frame
		top = maxf(top, cam.offset.length())
	return top


func run() -> void:
	node_added.connect(_on_added)
	await fresh("test/combat_test", 300)
	await tap("light_attack")
	var s: float = await shake_over(25)
	check("miss: swing sound only, no shake or sparks", heard == ["swing_light"] and s == 0.0 and sparks == 0, "%s %.1f %d" % [heard, s, sparks])
	await fresh("test/combat_test", 600)
	await tap("light_attack")
	var sl: float = await shake_over(40)
	check("light hit: swing, hit, sparks, small shake", heard == ["swing_light", "hit_light"] and sparks == 1 and sl > 1.0 and sl <= 3.0, "%s %.1f" % [heard, sl])
	await fresh("test/combat_test", 600)
	await tap("heavy_attack")
	var sh: float = await shake_over(45)
	check("heavy hit is stronger", heard == ["swing_heavy", "hit_heavy"] and sh > 7.0 and sh <= 11.0, "%s %.1f" % [heard, sh])
	check("shake settles back to zero", cam.offset == Vector2.ZERO, str(cam.offset))
	await fresh("test/combat_test", 600)
	cam.shake_scale = 0.0
	await tap("heavy_attack")
	var s0: float = await shake_over(45)
	check("shake can be turned off", s0 == 0.0, str(s0))
	await fresh("test/combat_test", 1090)
	await tap("heavy_attack")
	await ticks(45)
	check("sparks for each target hit", sparks == 2, str(sparks))
	await fresh("test/combat_test", 300)
	Input.action_press("jump")
	await ticks(50)
	Input.action_release("jump")
	check("jump then land", heard == ["jump", "land"], str(heard))
	await fresh("test/combat_test", 300)
	await tap("dodge")
	await ticks(20)
	check("dodge sound", heard == ["dodge"], str(heard))
	await fresh("test/combat_test", 1400)
	for i in 120:
		await physics_frame
		if p.is_hurt(): break
	var ss: float = await shake_over(5)
	check("trap: strike, hurt, shake", heard.has("trap_strike") and heard.has("player_hurt") and ss > 5.0 and sparks == 1, "%s %.1f" % [heard, ss])
	await fresh("test/enemy_test", 200)
	p.global_position.x = 700
	for i in 150:
		await physics_frame
		if p.is_hurt(): break
	check("warrior: alert, swing, hit, hurt in order", heard.slice(0, 4) == ["warrior_alert", "swing_heavy", "hit_heavy", "player_hurt"], str(heard))
	heard.clear()
	var heavy: AttackData = load("res://weapons/khopesh/khopesh.tres").heavy_attack
	for i in 3: current_scene.get_node("Enemies/WarriorFloor/Hurtbox").receive_hit(heavy, 1.0)
	check("warrior death sound", heard.has("warrior_death"), str(heard))
	var silent := AttackData.new()
	p.health.restore()
	await ticks(90)
	check("attack without sounds is safe", p.get_node("Hurtbox").receive_hit(silent, 1.0), "ok")
