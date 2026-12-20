class_name AttackData
extends Resource
## Read-only definition of one attack. Times in seconds, distances in pixels.
##
## Resources are shared, so never store per-swing state here.

@export var damage: int = 10

@export_group("Timing")
## Delay before the attack can hit.
@export_range(0.0, 2.0, 0.01) var windup: float = 0.1
## How long the attack can hit.
@export_range(0.01, 2.0, 0.01) var active: float = 0.1
## Time after the active phase before the player can act freely.
@export_range(0.0, 2.0, 0.01) var recovery: float = 0.2
## How far into recovery a dodge can interrupt the attack.
@export_range(0.0, 2.0, 0.01) var dodge_cancel_delay: float = 0.0
## How far into recovery another attack can follow. Set it to the full recovery
## time to prevent early follow-ups.
@export_range(0.0, 2.0, 0.01) var chain_delay: float = 0.2

@export_group("Reach")
@export var hitbox_size: Vector2 = Vector2(100, 100)
## Center of the hitbox from the attacker's feet, when facing right.
@export var hitbox_offset: Vector2 = Vector2(70, -60)
## Roughly how far a grounded attacker steps forward as the attack starts.
@export var step_distance: float = 0.0

@export_group("Impact")
## Speed given to the target. X is away from the attacker, negative Y is up.
@export var knockback: Vector2 = Vector2(200, 0)
## Interrupts enemies whose stagger resistance is this high or lower.
@export var stagger_power: int = 1
## Also interrupts enemies that were staggered moments ago.
@export var breaks_stagger_immunity: bool = false
## How long attacker and target freeze when the attack lands.
@export_range(0.0, 0.5, 0.01) var hit_stop: float = 0.05

@export_group("Feedback")
## Which player animation to show (see PlayerVisual). Enemies and traps ignore it.
@export var animation: StringName = &"light_1"
## Largest camera offset in pixels when the player lands or takes this attack.
@export var screen_shake: float = 4.0
@export var swing_sound: AudioStream
@export var hit_sound: AudioStream
