class_name ScarabSwarm
extends Enemy
## A low, fast swarm. It gathers, then rushes along the ground at the player.
##
## One jump clears its rush.

## Rush speed. With the attack's active time this sets how far it goes.
@export var rush_speed: float = 760.0


func _move_in_timed_state(delta: float) -> void:
	var is_rushing: bool = _state == State.STRIKE
	if (is_rushing or _state == State.RECOVER) and _is_blocked_ahead():
		# Stop at walls and ledges, even while still slowing down.
		velocity.x = 0.0
		if is_rushing:
			_state_timer = 0.0
	elif is_rushing:
		velocity.x = _facing * rush_speed
	else:
		super(delta)
