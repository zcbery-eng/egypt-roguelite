class_name PlayerVisual
extends Sprite2D
## Shows the player's animation frames.
##
## It only reads what the player is doing and never affects it. Timed actions use
## their own progress, so animations match gameplay and freeze during hit-stop.

## Rows of the sprite sheet, in order.
enum SheetRow {
	IDLE, RUN, AIR, DODGE,
	LIGHT_1, LIGHT_2, LIGHT_3, HEAVY,
	AIR_LIGHT_1, AIR_LIGHT_2, AIR_LIGHT_3, AIR_HEAVY,
	HURT, DEATH,
	AIR_DASH, DOWN_LIGHT,
	RISE,
}

## Ground row and frames in the windup, active and recovery of each attack.
const ATTACKS: Dictionary[StringName, Array] = {
	&"light_1": [SheetRow.LIGHT_1, 1, 2, 2],
	&"light_2": [SheetRow.LIGHT_2, 1, 2, 2],
	&"light_3": [SheetRow.LIGHT_3, 2, 2, 3],
	&"heavy": [SheetRow.HEAVY, 3, 2, 3],
	&"down_light": [SheetRow.DOWN_LIGHT, 1, 2, 2],
}
const AIR_ATTACK_ROW_OFFSET: int = SheetRow.AIR_LIGHT_1 - SheetRow.LIGHT_1
const IDLE_FRAMES: int = 4
const RUN_FRAMES: int = 8
const DODGE_FRAMES: int = 4
const AIR_DASH_FRAMES: int = 3
const HURT_FRAMES: int = 2
const IDLE_FRAME_TIME: float = 0.18
## Distance one run frame covers, so feet do not slide at any speed.
const RUN_FRAME_DISTANCE: float = 24.0
const MIN_RUN_SPEED: float = 20.0
## Slower vertical speeds show the top-of-the-jump frame.
const JUMP_PEAK_SPEED: float = 300.0
## When each frame of dying ends: to the knees, face down, then into light. The
## last one stays.
const DEATH_ENDS: Array[float] = [0.12, 0.32, 0.55, 0.68, 1.5, 1.7, 1.95]
## The fall starts on the ground, but not much later than this.
const MAX_DEATH_WAIT: float = 1.2
## The light gathers into the body again, which then gets up. Repeats are held.
const RISE_FRAMES: Array[Vector2i] = [
	Vector2i(7, SheetRow.DEATH), Vector2i(6, SheetRow.DEATH), Vector2i(5, SheetRow.DEATH),
	Vector2i(4, SheetRow.DEATH), Vector2i(4, SheetRow.DEATH), Vector2i(4, SheetRow.DEATH), Vector2i(4, SheetRow.DEATH),
	Vector2i(0, SheetRow.RISE), Vector2i(0, SheetRow.RISE), Vector2i(1, SheetRow.RISE), Vector2i(2, SheetRow.RISE),
	Vector2i(3, SheetRow.RISE), Vector2i(3, SheetRow.RISE), Vector2i(4, SheetRow.RISE), Vector2i(5, SheetRow.RISE), Vector2i(6, SheetRow.RISE),
]
const FLASH_TIME: float = 0.1
const INVULNERABLE_ALPHA: float = 0.5

var _idle_time: float = 0.0
var _run_distance: float = 0.0
var _death_time: float = 0.0
var _death_wait: float = 0.0
var _flash_timer: float = 0.0

@onready var _player: Player = get_parent()
@onready var _combat: PlayerCombat = $"../Combat"


func _ready() -> void:
	_player.hit_taken.connect(_on_hit_taken)
	_combat.weapon_changed.connect(_show_weapon)
	_show_weapon()


## Runs after the player's own update, because children update after parents.
func _physics_process(delta: float) -> void:
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_update_frame(delta)


func _update_frame(delta: float) -> void:
	flip_h = _player.get_facing() < 0.0
	(material as ShaderMaterial).set_shader_parameter("is_flashing", _flash_timer > 0.0)
	# Faded means hits are ignored.
	var is_faded: bool = _player.is_invulnerable() and not _player.is_dead() and _flash_timer <= 0.0
	self_modulate.a = INVULNERABLE_ALPHA if is_faded else 1.0

	if _player.is_dead():
		_show_death(delta)
	elif _player.is_rising():
		frame_coords = RISE_FRAMES[mini(int(_player.get_rise_progress() * RISE_FRAMES.size()), RISE_FRAMES.size() - 1)]
	elif _player.is_hurt():
		_show_progress(SheetRow.HURT, HURT_FRAMES, _player.get_hurt_progress())
	elif _player.is_dodging():
		_show_progress(SheetRow.DODGE, DODGE_FRAMES, _player.get_dodge_progress())
	elif _player.is_air_dashing():
		_show_progress(SheetRow.AIR_DASH, AIR_DASH_FRAMES, _player.get_dodge_progress())
	elif _player.is_attacking():
		_show_attack()
	elif not _player.is_on_floor():
		_show_air()
	elif absf(_player.velocity.x) > MIN_RUN_SPEED:
		_run_distance += absf(_player.velocity.x) * delta
		frame_coords = Vector2i(int(_run_distance / RUN_FRAME_DISTANCE) % RUN_FRAMES, SheetRow.RUN)
	else:
		_idle_time += delta
		frame_coords = Vector2i(int(_idle_time / IDLE_FRAME_TIME) % IDLE_FRAMES, SheetRow.IDLE)


func _show_death(delta: float) -> void:
	if _player.is_on_floor() or _death_wait >= MAX_DEATH_WAIT:
		_death_time += delta
	else:
		_death_wait += delta
	var ended: Array[float] = DEATH_ENDS.filter(func(end: float) -> bool: return end <= _death_time)
	frame_coords = Vector2i(ended.size(), SheetRow.DEATH)


func _show_attack() -> void:
	var layout: Array = ATTACKS[_combat.get_animation()]
	var row: int = layout[0]
	if not _player.is_on_floor() and row != SheetRow.DOWN_LIGHT:
		row += AIR_ATTACK_ROW_OFFSET
	var phase: PlayerCombat.Phase = _combat.get_phase()
	var first_frame: int = 0
	if phase >= PlayerCombat.Phase.ACTIVE:
		first_frame += layout[1]
	if phase == PlayerCombat.Phase.RECOVERY:
		first_frame += layout[2]
	_show_progress(row, layout[phase], _combat.get_phase_progress(), first_frame)


func _show_air() -> void:
	var column: int = 1
	if _player.velocity.y < -JUMP_PEAK_SPEED:
		column = 0
	elif _player.velocity.y > JUMP_PEAK_SPEED:
		column = 2
	frame_coords = Vector2i(column, SheetRow.AIR)


func _show_progress(row: int, frame_count: int, progress: float, first_frame: int = 0) -> void:
	var index: int = clampi(int(progress * frame_count), 0, frame_count - 1)
	frame_coords = Vector2i(first_frame + index, row)


func _show_weapon() -> void:
	texture = _combat.weapon.player_sheet


func _on_hit_taken(_attack: AttackData) -> void:
	_flash_timer = FLASH_TIME
