class_name SoundEffect
extends AudioStreamPlayer2D
## A one-shot sound that removes itself when finished.

const HEARING_DISTANCE: float = 1400.0
const PITCH_VARIATION: float = 0.06


## Plays a sound where the source is, at a volume from 0 to 1. Does nothing if no
## sound is assigned.
static func play_from(source: Node2D, sound: AudioStream, volume: float = 1.0) -> void:
	if sound == null or not source.is_inside_tree():
		return
	var level: Node = source.get_tree().current_scene
	if level == null:
		return
	var effect := SoundEffect.new()
	effect.stream = sound
	effect.volume_linear = volume
	effect.max_distance = HEARING_DISTANCE
	effect.pitch_scale = randf_range(1.0 - PITCH_VARIATION, 1.0 + PITCH_VARIATION)
	effect.position = source.global_position
	effect.finished.connect(effect.queue_free)
	# Lets a sound finish while the game pauses to change rooms.
	effect.process_mode = Node.PROCESS_MODE_ALWAYS
	level.add_child(effect)
	effect.play()
