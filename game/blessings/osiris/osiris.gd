extends BlessingEffect
## Once per run, a blow that would kill leaves the player with some health.

const SPARK_COLOR: Color = Color(0.45, 0.9, 0.45)

@export var health_left: int = 30
## Protection afterwards, to get away.
@export var protection: float = 1.5

@onready var _sound: AudioStreamPlayer = $Sound


func begin() -> void:
	player.health.last_stand = health_left
	player.health.saved.connect(_on_saved)


func is_ready() -> bool:
	return player.health.last_stand > 0


func _on_saved() -> void:
	player.hurtbox.grant_invulnerability(protection)
	for direction: float in [-1.0, 1.0]:
		HitEffect.spawn(player, player.get_center(), direction, 2, SPARK_COLOR)
	_sound.play()
