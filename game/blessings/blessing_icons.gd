extends Node2D
## A row of medallions for the blessings in effect. Dim ones are not ready.

const SPACING: float = 69.0
const DIM_COLOR: Color = Color(0.4, 0.4, 0.45, 0.8)

@export var blessings: BlessingSet

var _sprites: Array[Sprite2D] = []


func _ready() -> void:
	blessings.changed.connect(_rebuild)


func _process(_delta: float) -> void:
	for i: int in _sprites.size():
		_sprites[i].modulate = Color.WHITE if blessings.effects[i].is_ready() else DIM_COLOR


func _rebuild() -> void:
	while _sprites.size() < blessings.icons.size():
		var sprite := Sprite2D.new()
		sprite.texture = blessings.icons[_sprites.size()]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(3, 3)
		sprite.centered = false
		sprite.position.x = SPACING * _sprites.size()
		add_child(sprite)
		_sprites.append(sprite)
