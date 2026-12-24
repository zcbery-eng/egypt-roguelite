class_name Run
extends Node2D
## One attempt at the game: a series of rooms, played until death or the last exit.
##
## Keeps the player, camera and health display while rooms are swapped beneath
## them, so anything on the player carries over. Ends in the sanctuary, where the
## next run starts.

const SANCTUARY: String = "res://sanctuary/sanctuary.tscn"
const FADE_OUT_TIME: float = 0.15
const FADE_IN_TIME: float = 0.2
const CHOICE_FADE: float = 0.8
const CHOICE_COUNT: int = 3
## Share of full health restored on the way into the next region.
const REGION_HEAL: float = 1.0 / 3.0
const CLEAR_TITLE: String = "Room Cleared"
const CLEAR_SUBTITLE: String = "A blessing waits at the door"
const BLESSING_LIGHT: PackedScene = preload("res://blessings/blessing_light.tscn")
const RESULT_TIME: float = 4.0
const RETURN_FADE_TIME: float = 0.4
const ANKH_DROP: PackedScene = preload("res://progress/ankh_drop.tscn")
## Larger amounts are split over this many drops, each worth more.
const MAX_DROPS: int = 10
## Where drops appear, above the feet of the defeated enemy.
const DROP_HEIGHT: float = 50.0
## Fastest sideways, and slowest and fastest upward, that drops burst out.
const DROP_SPREAD: float = 260.0
const DROP_RISE: Vector2 = Vector2(450, 750)

## Played in this order. The last one ends the run.
@export var regions: Array[RegionData] = []
## Plays exactly these rooms instead of choosing. For testing; empty is normal.
@export var fixed_rooms: Array[PackedScene] = []
## Every blessing that can be offered.
@export var blessing_pool: Array[BlessingData] = []
## Which room to begin in. Change it to try a later room; 0 is the normal start.
@export var start_room: int = 0

## Set by the sanctuary before a run. The player's own weapon when null.
static var chosen_weapon: WeaponData
## Set by the developer menu: the next run begins in this room.
static var first_level: PackedScene
## True after a death, until the sanctuary has let the player get up.
static var has_fallen: bool = false

## This run's rooms, in the order they are played.
var rooms: Array[PackedScene] = []
var room: Room
## Regions by the index of their first room. Empty when playing fixed_rooms.
var _region_starts: Dictionary[int, RegionData] = {}
var _room_index: int = 0
var _elapsed: float = 0.0
var _enemy_count: int = 0
var _defeated_count: int = 0
var _earned_ankhs: int = 0
## Where the latest enemy fell.
var _last_defeat: Vector2
## True while changing rooms and once the run has ended.
var _is_locked: bool = false

@onready var _player: Player = $Player
@onready var _camera: FollowCamera = $Player/FollowCamera
@onready var _blessings: BlessingSet = $Player/Blessings
@onready var _card_choice: CardChoice = $CardChoice
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _dev_menu: DevMenu = $DevMenu
@onready var _notice: Notice = $ResultLayer/Notice
@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _death_screen: DeathScreen = $DeathScreen
@onready var _result_label: Label = $ResultLayer/ResultLabel


func _ready() -> void:
	Progress.load_once()
	Settings.load_once()
	_pause_menu.run_abandoned.connect(_on_run_abandoned)
	_player.died.connect(_on_player_died)
	if fixed_rooms.is_empty():
		_pick_rooms()
	else:
		rooms = fixed_rooms.duplicate()
	if first_level in rooms:
		start_room = rooms.find(first_level)
	first_level = null
	_open_room(start_room)
	_player.dodge.air_dash_enabled = Progress.is_unlocked(Progress.AIR_DASH)
	if chosen_weapon != null:
		_player.combat.equip(chosen_weapon)
	_fade.color.a = 1.0
	_fade_to(0.0, FADE_IN_TIME)


func _physics_process(delta: float) -> void:
	if not _is_locked:
		_elapsed += delta


# Also reached when the game is closed in the middle of a run.
func _exit_tree() -> void:
	_collect_cleared_room()
	Progress.save()


func get_room_index() -> int:
	return _room_index


func _pick_rooms() -> void:
	for region: RegionData in regions:
		_region_starts[rooms.size()] = region
		rooms.append_array(region.pick_rooms(first_level))


## Rooms come in a different order each run, so only the run knows which is last.
func _is_region_end(index: int) -> bool:
	return not _region_starts.is_empty() and (index + 1 == rooms.size() or _region_starts.has(index + 1))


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
	if _is_region_end(index):
		room.show_portal()
	_enemy_count += room.get_enemy_count()
	_player.enter_room(room.get_entrance_position(), room.entrance_facing)
	_blessings.enter_room()
	_camera.show_area(room.bounds)
	_notice.dismiss()


func _on_exit_reached() -> void:
	if _is_locked or _player.is_dead():
		return
	_is_locked = true
	_collect_cleared_room()
	if _has_next_room():
		_change_room(_room_index + 1)
	else:
		_finish(_get_summary(), RESULT_TIME)


func _change_room(index: int) -> void:
	get_tree().paused = true
	Progress.save()
	if room.is_cleared():
		await _offer_blessings()
	await _fade_to(1.0, FADE_OUT_TIME)
	_open_room(index)
	if _region_starts.has(index):
		_enter_region(_region_starts[index])
	get_tree().paused = false
	_is_locked = false
	_fade_to(0.0, FADE_IN_TIME)


func _enter_region(region: RegionData) -> void:
	_player.health.heal(ceili(_player.health.max_health * REGION_HEAL))
	_notice.announce(region.display_name)


func _has_next_room() -> bool:
	return _room_index + 1 < rooms.size()


## Unlocked blessings the player could use now.
func _get_offers() -> Array[BlessingData]:
	return blessing_pool.filter(func(blessing: BlessingData) -> bool:
		return Progress.is_unlocked(blessing.unlock_id) and _blessings.can_offer(blessing))


func _offer_blessings() -> void:
	var options: Array[BlessingData] = _get_offers()
	if options.is_empty():
		return
	_notice.dismiss()
	options.shuffle()
	options.resize(mini(options.size(), CHOICE_COUNT))
	await _fade_to(CHOICE_FADE, FADE_OUT_TIME)
	var index: int = await _card_choice.choose("Choose a blessing", options)
	_blessings.grant(options[index])


func _fade_to(alpha: float, duration: float) -> void:
	var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade, "color:a", alpha, duration)
	await tween.finished


func _on_enemy_defeated(enemy: Node2D) -> void:
	_defeated_count += 1
	_last_defeat = enemy.global_position + Vector2.UP * DROP_HEIGHT
	_drop_ankhs(enemy.ankhs, _last_defeat)
	_blessings.enemy_defeated()


func _drop_ankhs(amount: int, from: Vector2) -> void:
	var count: int = mini(amount, MAX_DROPS)
	for i: int in count:
		var drop := ANKH_DROP.instantiate() as AnkhDrop
		# The first drops take what does not divide evenly.
		drop.amount = amount / count + (1 if i < amount % count else 0)
		drop.position = from
		drop.velocity = Vector2(randf_range(-DROP_SPREAD, DROP_SPREAD), -randf_range(DROP_RISE.x, DROP_RISE.y))
		drop.collected.connect(_on_ankhs_collected)
		# Leaving the room leaves them behind.
		room.add_child(drop)


func _get_drops() -> Array[Node]:
	return room.get_children().filter(
		func(node: Node) -> bool: return node is AnkhDrop and not node.is_queued_for_deletion())


## A cleared room pays in full, even when left before its last ankhs arrive.
func _collect_cleared_room() -> void:
	if room.is_cleared():
		for drop: AnkhDrop in _get_drops():
			drop.collect()


func _on_ankhs_collected(amount: int) -> void:
	_earned_ankhs += amount
	Progress.add_ankhs(amount)


func _on_room_cleared() -> void:
	for drop: AnkhDrop in _get_drops():
		drop.call_in()
	if not _has_next_room() or _get_offers().is_empty():
		return
	_notice.announce(CLEAR_TITLE, CLEAR_SUBTITLE)
	var light := BLESSING_LIGHT.instantiate() as BlessingLight
	room.add_child(light)
	light.fly(_last_defeat, room.get_door_position())


func _on_player_died() -> void:
	if _is_locked:
		return
	_is_locked = true
	_collect_cleared_room()
	_end()
	await _death_screen.play($Player/Visual as Sprite2D)
	has_fallen = true
	get_tree().change_scene_to_file(SANCTUARY)


## Skips the result: whoever gives up wants to be gone.
func _on_run_abandoned() -> void:
	_is_locked = true
	_collect_cleared_room()
	Progress.save()
	await _fade_to(1.0, FADE_OUT_TIME)
	get_tree().paused = false
	get_tree().change_scene_to_file(SANCTUARY)


func _end() -> void:
	# The scene changes by itself soon, which must not happen while paused.
	_pause_menu.is_enabled = false
	_dev_menu.is_enabled = false
	Progress.save()


func _finish(message: String, delay: float) -> void:
	_end()
	_result_label.text = "%s\nAnkhs earned: %d" % [message, _earned_ankhs]
	_result_label.show()
	await get_tree().create_timer(delay).timeout
	create_tween().tween_property(_result_label, "modulate:a", 0.0, RETURN_FADE_TIME)
	await _fade_to(1.0, RETURN_FADE_TIME)
	get_tree().change_scene_to_file(SANCTUARY)


func _get_summary() -> String:
	var seconds: int = floori(_elapsed)
	return "Run complete in %d:%02d\nEnemies defeated: %d of %d" % [
		floori(seconds / 60.0), seconds % 60, _defeated_count, _enemy_count,
	]
