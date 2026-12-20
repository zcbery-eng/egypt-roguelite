class_name PulseTrap
extends Node2D
## Warns, then strikes its area on a fixed rhythm. For practicing dodges.

enum Phase { IDLE, WARNING, ACTIVE }

## Frames of the sprite sheet, in order.
enum Frame { IDLE, WARNING, LATE_WARNING, STRIKE, RETRACTING }

## Harmless moment after a strike while the spikes sink back.
const RETRACT_TIME: float = 0.15

## Its windup is the warning time and its active time is the strike.
@export var attack: AttackData
@export var idle_time: float = 0.9
## Extra wait before the first cycle, to offset neighboring traps.
@export var start_delay: float = 0.0
## 1.0 knocks targets right, -1.0 left.
@export var direction: float = -1.0

var _phase: Phase = Phase.IDLE
var _phase_timer: float = 0.0
var _retract_timer: float = 0.0

@onready var _hitbox: Hitbox = $Hitbox
@onready var _visual: Sprite2D = $Visual


func _ready() -> void:
	_enter_phase(Phase.IDLE, idle_time + start_delay)


func _physics_process(delta: float) -> void:
	_phase_timer -= delta
	if _phase_timer < delta * 0.5:
		match _phase:
			Phase.IDLE:
				_enter_phase(Phase.WARNING, attack.windup)
			Phase.WARNING:
				_hitbox.begin_swing(attack, direction)
				_enter_phase(Phase.ACTIVE, attack.active)
			Phase.ACTIVE:
				_enter_phase(Phase.IDLE, idle_time)
				_retract_timer = RETRACT_TIME
	if _phase == Phase.ACTIVE:
		_hitbox.strike()
	_retract_timer = maxf(_retract_timer - delta, 0.0)
	_update_visual()


func _enter_phase(phase: Phase, duration: float) -> void:
	_phase = phase
	_phase_timer = duration


func _update_visual() -> void:
	match _phase:
		Phase.IDLE:
			_visual.frame = Frame.RETRACTING if _retract_timer > 0.0 else Frame.IDLE
		Phase.WARNING:
			var is_late: bool = _phase_timer < attack.windup * 0.5
			_visual.frame = Frame.LATE_WARNING if is_late else Frame.WARNING
		Phase.ACTIVE:
			_visual.frame = Frame.STRIKE
