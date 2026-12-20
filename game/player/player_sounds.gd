extends Node
## Plays the player's movement and hurt sounds. Attack sounds are in AttackData.

@export var jump_sound: AudioStream
@export var land_sound: AudioStream
@export var dodge_sound: AudioStream
@export var hurt_sound: AudioStream

@onready var _player: Player = get_parent()


func _ready() -> void:
	_player.jumped.connect(_play.bind(jump_sound))
	_player.landed.connect(_play.bind(land_sound))
	_player.dodged.connect(_play.bind(dodge_sound))
	_player.hit_taken.connect(_on_hit_taken)


func _on_hit_taken(_attack: AttackData) -> void:
	_play(hurt_sound)


func _play(sound: AudioStream) -> void:
	SoundEffect.play_from(_player, sound)
