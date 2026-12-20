extends BlessingEffect
## After a dodge, the next heavy attack hits harder and staggers any enemy.

const READY_TINT: Color = Color(1.45, 1.15, 0.7)

## How long after a dodge starts the heavy attack stays empowered.
@export var window: float = 1.5
@export var damage_multiplier: float = 1.5

var _timer: float = 0.0


func begin() -> void:
	player.dodged.connect(_on_dodged)


func _physics_process(delta: float) -> void:
	if not is_ready():
		return
	_timer -= delta
	# The attack takes the override when it starts.
	if _timer <= 0.0 or player.combat.next_heavy == null:
		_end()


func enter_room() -> void:
	_end()


func is_ready() -> bool:
	return _timer > 0.0


func _on_dodged() -> void:
	if not player.is_dodging():
		return
	var attack := player.combat.weapon.heavy_attack.duplicate() as AttackData
	attack.damage = roundi(attack.damage * damage_multiplier)
	attack.breaks_stagger_immunity = true
	player.combat.next_heavy = attack
	_timer = window
	(player.get_node("Visual") as CanvasItem).modulate = READY_TINT


func _end() -> void:
	_timer = 0.0
	player.combat.next_heavy = null
	(player.get_node("Visual") as CanvasItem).modulate = Color.WHITE
