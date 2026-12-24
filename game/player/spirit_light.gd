class_name SpiritLight
extends Node2D
## Turquoise light around a body that turns into spirit, or back.

const FADE_TIME: float = 0.5

@onready var _glow: Sprite2D = $Glow
@onready var _motes: CPUParticles2D = $Motes


func _ready() -> void:
	_glow.modulate.a = 0.0


## Shines for this long, then fades.
func shine(duration: float) -> void:
	_motes.emitting = true
	var tween: Tween = create_tween()
	tween.tween_property(_glow, "modulate:a", 1.0, FADE_TIME)
	tween.tween_interval(maxf(duration - FADE_TIME, 0.0))
	tween.tween_callback(func() -> void: _motes.emitting = false)
	tween.tween_property(_glow, "modulate:a", 0.0, FADE_TIME)
