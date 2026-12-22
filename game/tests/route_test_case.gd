extends "res://tests/test_case.gd"
## Adds a simple walker that crosses rooms with normal running and jumping.
##
## A route is a list of steps: [x] walks there, and [from_x, to_x, to_y] jumps
## from one spot to land on another.

var p: Player


func steer(tx: float) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	var ahead: float = tx - p.position.x - p.velocity.x * 0.08
	if absf(ahead) > 12: Input.action_press("move_right" if ahead > 0 else "move_left")


func walk(tx: float) -> bool:
	for i in 500:
		steer(tx)
		await physics_frame
		if absf(p.position.x - tx) < 20 and absf(p.velocity.x) < 60 and p.is_on_floor():
			release()
			return true
	release()
	return false


func hop(from_x: float, to_x: float, to_y: float) -> bool:
	if not await walk(from_x): return false
	Input.action_press("jump")
	var left: bool = false
	# Long enough for a slow jump under water
	for i in 130:
		steer(to_x)
		await physics_frame
		if not p.is_on_floor(): left = true
		elif left: break
	release()
	await ticks(10)
	return p.is_on_floor() and absf(p.position.y - to_y) < 1


func route(steps: Array) -> String:
	for s: Array in steps:
		var ok: bool = false
		if s.size() == 1: ok = await walk(s[0])
		else: ok = await hop(s[0], s[1], s[2])
		if not ok: return "stuck at %s on step %s" % [p.position, s]
	return ""
