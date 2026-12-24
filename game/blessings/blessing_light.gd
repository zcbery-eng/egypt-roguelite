class_name BlessingLight
extends Node2D
## Light that leaves the last enemy of a room and flies to the door, where it
## stays to show that a blessing waits there.

signal arrived

## In pixels per second, within these times.
const SPEED: float = 1300.0
const FLIGHT_TIME: Vector2 = Vector2(0.7, 1.5)
## How far the flight arcs upward.
const ARC: float = 200.0
const SETTLE_TIME: float = 0.6
const DOOR_GLOW: Vector2 = Vector2(5.5, 7.0)
## The door's light breathes by this much.
const PULSE: float = 0.15
const PULSE_TIME: float = 2.4
## In front of everything while flying, and behind the player at the door.
const FLYING_Z: int = 7

@onready var _glow: Sprite2D = $Glow
@onready var _star: Sprite2D = $Star
@onready var _trail: CPUParticles2D = $Trail
@onready var _burst: CPUParticles2D = $Burst
@onready var _motes: CPUParticles2D = $Motes


## Both in the parent's coordinates.
func fly(from: Vector2, to: Vector2) -> void:
	position = from
	z_index = FLYING_Z
	_trail.emitting = true
	var middle: Vector2 = (from + to) / 2.0 + Vector2.UP * ARC
	var time: float = clampf(from.distance_to(to) / SPEED, FLIGHT_TIME.x, FLIGHT_TIME.y)
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void: position = from.lerp(middle, t).lerp(middle.lerp(to, t), t),
		0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(_settle)


func _settle() -> void:
	z_index = 0
	_trail.emitting = false
	_burst.emitting = true
	_motes.emitting = true
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_star, "modulate:a", 0.0, SETTLE_TIME)
	tween.tween_property(_glow, "scale", DOOR_GLOW, SETTLE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(_pulse)
	arrived.emit()


func _pulse() -> void:
	var tween: Tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_glow, "modulate:a", 1.0 - PULSE * 2.0, PULSE_TIME / 2.0)
	tween.tween_property(_glow, "modulate:a", 1.0, PULSE_TIME / 2.0)
