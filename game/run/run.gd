class_name Run
extends Node2D
## One attempt at the game: a series of rooms, played until death or the last exit.
##
## Keeps the player, camera and health display while rooms are swapped beneath
## them, so anything on the player carries over. Reloading it starts a new run.

const FADE_OUT_TIME: float = 0.15
const FADE_IN_TIME: float = 0.2
const CHOICE_FADE: float = 0.8
const CHOICE_COUNT: int = 3
const NOTICE_TIME: float = 3.0
const CHOICE_FADE_IN_TIME: float = 0.25
const DEATH_DELAY: float = 2.0
const RESULT_TIME: float = 4.0

## Always the first room.
@export var first_room: PackedScene
## Rooms that can come in between, easiest first. A run keeps their order.
@export var middle_rooms: Array[PackedScene] = []
## How many middle rooms a run uses.
@export var middle_count: int = 2
## Always the last rooms, in this order.
@export var last_rooms: Array[PackedScene] = []
## Plays exactly these rooms instead of choosing. For testing; empty is normal.
@export var fixed_rooms: Array[PackedScene] = []
## Weapons to choose from at the start. Up to three.
@export var weapons: Array[WeaponData] = []
## Every blessing that can be offered.
@export var blessing_pool: Array[BlessingData] = []
## Which room to begin in. Change it to try a later room; 0 is the normal start.
@export var start_room: int = 0
## Skips the weapon choice and starts with this one. -1 asks, the normal start.
@export var start_weapon: int = -1

## Remembered between runs, so trying again takes one press.
static var _last_weapon: int = 0

## This run's rooms, in the order they are played.
var rooms: Array[PackedScene] = []
var room: Room
var _room_index: int = 0
var _elapsed: float = 0.0
var _enemy_count: int = 0
var _defeated_count: int = 0
## True while changing rooms and once the run has ended.
var _is_locked: bool = false

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Player/FollowCamera
@onready var _blessings: BlessingSet = $Player/Blessings
@onready var _card_choice: CardChoice = $CardChoice
@onready var _notice_label: Label = $ResultLayer/NoticeLabel
@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _result_label: Label = $ResultLayer/ResultLabel


func _ready() -> void:
	_player.died.connect(_on_player_died)
	rooms = fixed_rooms.duplicate() if not fixed_rooms.is_empty() else _pick_rooms()
	_open_room(start_room)
	if start_weapon >= 0:
		_player.combat.equip(weapons[start_weapon])
	else:
		_choose_weapon()


func _physics_process(delta: float) -> void:
	if not _is_locked:
		_elapsed += delta


func get_room_index() -> int:
	return _room_index


## The first room, some middle rooms at random from easiest to hardest, and the last ones.
func _pick_rooms() -> Array[PackedScene]:
	var picks: Array = range(middle_rooms.size())
	picks.shuffle()
	picks = picks.slice(0, mini(middle_count, picks.size()))
	picks.sort()
	var picked: Array[PackedScene] = [first_room]
	for index: int in picks:
		picked.append(middle_rooms[index])
	picked.append_array(last_rooms)
	return picked


func _choose_weapon() -> void:
	get_tree().paused = true
	_fade.color.a = CHOICE_FADE
	_last_weapon = await _card_choice.choose("Choose your weapon", weapons, _last_weapon)
	_player.combat.equip(weapons[_last_weapon])
	# Still paused, so the press that chose does not also jump or attack.
	await _fade_to(0.0, CHOICE_FADE_IN_TIME)
	get_tree().paused = false


func _open_room(index: int) -> void:
	if room != null:
		remove_child(room)
		room.queue_free()
	_room_index = index
	room = rooms[index].instantiate() as Room
	room.exit_reached.connect(_on_exit_reached)
	room.enemy_defeated.connect(_on_enemy_defeated)
	room.cleared.connect(_on_room_cleared)
	add_child(room)
	# First in the tree, so the player is drawn in front.
	move_child(room, 0)
	_enemy_count += room.get_enemy_count()
	_player.enter_room(room.get_entrance_position(), room.entrance_facing)
	_blessings.enter_room()
	_camera.show_area(room.bounds)
	_notice_label.hide()


func _on_exit_reached() -> void:
	if _is_locked or _player.is_dead():
		return
	_is_locked = true
	if _has_next_room():
		_change_room(_room_index + 1)
	else:
		_finish(_get_summary(), RESULT_TIME)


func _change_room(index: int) -> void:
	get_tree().paused = true
	if room.is_cleared():
		await _offer_blessings()
	await _fade_to(1.0, FADE_OUT_TIME)
	_open_room(index)
	get_tree().paused = false
	_is_locked = false
	_fade_to(0.0, FADE_IN_TIME)


func _has_next_room() -> bool:
	return _room_index + 1 < rooms.size()


func _offer_blessings() -> void:
	var options: Array[BlessingData] = blessing_pool.filter(_blessings.can_offer)
	if options.is_empty():
		return
	_notice_label.hide()
	options.shuffle()
	options.resize(mini(options.size(), CHOICE_COUNT))
	await _fade_to(CHOICE_FADE, FADE_OUT_TIME)
	var index: int = await _card_choice.choose("Choose a blessing", options)
	_blessings.grant(options[index])


func _fade_to(alpha: float, duration: float) -> void:
	var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade, "color:a", alpha, duration)
	await tween.finished


func _on_enemy_defeated() -> void:
	_defeated_count += 1
	_blessings.enemy_defeated()


func _on_room_cleared() -> void:
	if not _has_next_room():
		return
	_notice_label.show()
	await get_tree().create_timer(NOTICE_TIME, false).timeout
	_notice_label.hide()


func _on_player_died() -> void:
	if _is_locked:
		return
	_is_locked = true
	_finish("You have fallen", DEATH_DELAY)


func _finish(message: String, delay: float) -> void:
	_result_label.text = message
	_result_label.show()
	await get_tree().create_timer(delay).timeout
	get_tree().reload_current_scene()


func _get_summary() -> String:
	var seconds: int = floori(_elapsed)
	return "Tomb cleared in %d:%02d\nEnemies defeated: %d of %d" % [
		floori(seconds / 60.0), seconds % 60, _defeated_count, _enemy_count,
	]
