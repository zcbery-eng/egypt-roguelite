class_name HitEffect
extends CPUParticles2D
## A burst of sparks that flies in the direction of a hit, then removes itself.

const SCENE_PATH: String = "res://combat/hit_effect.tscn"


static func spawn(source: Node2D, at: Vector2, hit_direction: float, power: int, tint: Color) -> void:
	var level: Node = source.get_tree().current_scene
	if level == null:
		return
	var effect := (load(SCENE_PATH) as PackedScene).instantiate() as HitEffect
	effect.position = at
	effect.direction = Vector2(hit_direction, -0.4)
	effect.color = tint
	# Stronger attacks throw more and larger sparks.
	effect.amount += 8 * (power - 1)
	effect.scale_amount_max += 3.0 * (power - 1)
	effect.finished.connect(effect.queue_free)
	level.add_child(effect)
	effect.emitting = true
