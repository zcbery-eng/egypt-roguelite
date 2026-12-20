extends CanvasLayer
## Shows the player's speed and state while tuning movement. Test rooms only.

@export var player: Player

@onready var _label: Label = $Label


func _process(_delta: float) -> void:
	_label.text = "State: %s\nHorizontal: %d px/s\nVertical: %d px/s\nHealth: %d / %d" % [
		_get_state_name(),
		roundi(absf(player.velocity.x)),
		# Godot's Y axis points down; flip it so rising reads as positive.
		roundi(-player.velocity.y),
		player.health.current,
		player.health.max_health,
	]


func _get_state_name() -> String:
	if player.is_dead():
		return "Dead"
	if player.is_hurt():
		return "Hurt"
	if player.is_dodging():
		return "Dodging"
	if player.is_air_dashing():
		return "Air dashing"
	if player.is_attacking():
		return "Attacking"
	if player.is_on_floor():
		return "Grounded"
	return "Rising" if player.velocity.y < 0.0 else "Falling"
