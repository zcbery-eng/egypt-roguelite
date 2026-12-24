class_name Room
extends Node2D
## One handcrafted room of a run. Needs Entrance, Exit and Enemies child nodes.
##
## Holds no player. Run places the player and decides what reaching the exit does.

signal exit_reached
signal enemy_defeated(enemy: Node2D)
## Every enemy has been defeated.
signal cleared

const PORTAL_DOORWAY: PackedScene = preload("res://levels/tomb/portal_doorway.tscn")
const SEAL_FADE_TIME: float = 0.8
## Middle of a doorway, above its threshold.
const DOOR_MIDDLE: float = 96.0

## The area the camera may show. At least 1920x1080.
@export var bounds: Rect2i = Rect2i(0, 0, 1920, 1080)
## Direction the player faces on arrival. 1.0 is right, -1.0 is left.
@export var entrance_facing: float = 1.0
## The exit opens only once every enemy is defeated. Its Seal node, if any,
## covers the doorway until then.
@export var sealed_until_cleared: bool = false

var _enemies_left: int = 0

@onready var _entrance: Marker2D = $Entrance
@onready var _exit: Area2D = $Exit
@onready var _enemies: Node2D = $Enemies


func _ready() -> void:
	_exit.body_entered.connect(_on_exit_entered)
	# Anything here with a died signal counts, bosses included.
	for enemy: Node2D in _enemies.get_children():
		_enemies_left += 1
		enemy.died.connect(_on_enemy_died.bind(enemy))
	if _exit.has_node("Seal"):
		(_exit.get_node("Seal") as CanvasItem).visible = is_sealed()


func get_entrance_position() -> Vector2:
	return _entrance.global_position


func get_door_position() -> Vector2:
	return _exit.global_position + Vector2.UP * DOOR_MIDDLE


func get_enemy_count() -> int:
	return _enemies.get_child_count()


func is_cleared() -> bool:
	return _enemies_left == 0


func is_sealed() -> bool:
	return sealed_until_cleared and not is_cleared()


## Makes the exit the way out of its region.
func show_portal() -> void:
	var doorway: Node2D = _exit.get_node("Doorway")
	if doorway.has_node("Portal"):
		return
	var portal := PORTAL_DOORWAY.instantiate() as Node2D
	portal.position = doorway.position
	_exit.remove_child(doorway)
	doorway.queue_free()
	portal.name = "Doorway"
	_exit.add_child(portal)
	_exit.move_child(portal, 0)


func _on_enemy_died(enemy: Node2D) -> void:
	_enemies_left -= 1
	enemy_defeated.emit(enemy)
	if is_cleared():
		cleared.emit()
		if sealed_until_cleared:
			_unseal()


func _on_exit_entered(body: Node2D) -> void:
	if _is_in_exit(body) and not is_sealed():
		exit_reached.emit()


func _unseal() -> void:
	if _exit.has_node("Seal"):
		var seal: CanvasItem = _exit.get_node("Seal")
		create_tween().tween_property(seal, "modulate:a", 0.0, SEAL_FADE_TIME)
	# Someone already standing in the doorway goes through.
	for body: Node2D in _exit.get_overlapping_bodies():
		_on_exit_entered(body)


# Asks physics afresh. Rooms change while paused, and on the first tick after,
# the exit can report the player from where they left the previous room. Rooms
# may share an exit spot, so that would end the new room at once.
func _is_in_exit(body: Node2D) -> bool:
	var shape: CollisionShape2D = $Exit/CollisionShape2D
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape.shape
	query.transform = shape.global_transform
	query.collision_mask = _exit.collision_mask
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider == body:
			return true
	return false
