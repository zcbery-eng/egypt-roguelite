extends "res://tests/test_case.gd"
## Shared helpers for the checks of Petsuchos and the Hall of Sobek.

const CS := SacredCrocodile.State
const MOVE := SacredCrocodile.Move
const FLOOR_Y: float = 960.0
const HIGH_LEDGE := Vector2(880, 560)
const WARNINGS: Array[int] = [CS.BITE_WINDUP, CS.TAIL_WINDUP, CS.CHARGE_WINDUP, CS.LEAP_WINDUP, CS.SURGE_WINDUP]
const DANGER: Array[int] = [CS.BITE, CS.TAIL, CS.CHARGE, CS.LEAP, CS.SURGE]
const PAUSES: Array[int] = [CS.RECOVER, CS.DAZED]

var r: Run
var p: Player
var c: SacredCrocodile
var tide: Tide


func open_hall() -> void:
	release()
	var rooms: Array[String] = ["temple/hall_of_sobek", "judgement/hall_of_judgement"]
	r = open_run(0, 0, rooms)
	await ticks(3)
	p = r.get_node("Player")
	c = r.room.get_node("Enemies/Petsuchos")
	tide = r.room.get_node("Tide")


# The hall with still water and the boss resting for as long as the check likes
func fresh(is_high: bool, player_at: Vector2, boss_x: float, second_phase: bool = false) -> void:
	await open_hall()
	tide._surface = tide.high_surface if is_high else tide.low_surface
	tide._show_surface()
	c.is_second_phase = second_phase
	c.global_position = Vector2(boss_x, 725.0 if is_high else FLOOR_Y)
	p.global_position = player_at
	c._enter_state(CS.REST)
	c._face_player()
	c._state_timer = 1000.0
	c.spacing = 9999.0
	await ticks(3)


func on_floor(x: float) -> Vector2:
	return Vector2(x, FLOOR_Y)


func until(states: Array, limit: int = 400) -> bool:
	for i in limit:
		if c.get_state() in states:
			return true
		await physics_frame
	return false


func hit(damage: int) -> void:
	var blow := AttackData.new()
	blow.damage = damage
	blow.stagger_power = 3
	blow.hit_stop = 0.0
	(c.get_node("Hurtbox") as Hurtbox).receive_hit(blow, 1.0)


# How many of the given delays after an attack's warning avoid it entirely. Of a
# charge, only the first crossing counts.
func windows(is_high: bool, player_at: Vector2, boss_x: float, move: int, act: String, delays: Array) -> Array:
	var good: Array = []
	for delay: int in delays:
		await fresh(is_high, player_at, boss_x)
		c.charge_returns = 0
		if move == MOVE.TAIL:
			c._set_facing(-c._facing)
		c._start_move(move)
		await until(WARNINGS)
		await ticks(delay)
		var toward: String = "move_right" if c.global_position.x > p.global_position.x else "move_left"
		var away: String = "move_left" if toward == "move_right" else "move_right"
		match act:
			"dodge":
				Input.action_press(toward)
				await tap("dodge")
			"jump":
				Input.action_press("jump")
				await ticks(25)
			"walk away":
				Input.action_press(away)
				await ticks(30)
		await until(PAUSES)
		release()
		if p.health.current == 100:
			good.append(delay)
	return good
