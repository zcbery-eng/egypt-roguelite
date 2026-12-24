class_name Sanctuary
extends Node2D
## The safe room where the game starts and every run ends.
##
## The player spends ankhs at the shrine, takes a weapon from a stand, then
## starts a run through the portal.
## Holds its own player: nothing carries over from a run.

const FADE_OUT_TIME: float = 0.15
const FADE_IN_TIME: float = 0.35
## Slower after a death, while the player lies by the ankh.
const RETURN_FADE_TIME: float = 1.1
## When the ankhs start to count up, once there is light to see them by.
const COUNT_DELAY: float = 0.7
const SPIRIT_LIGHT: PackedScene = preload("res://player/spirit_light.tscn")
## How dark the room gets behind the shrine's cards.
const SHRINE_FADE: float = 0.8

@export var bounds: Rect2i = Rect2i(0, 0, 1920, 1080)
## Loaded together with the sanctuary, so leaving is instant.
@export var run_scene: PackedScene

@onready var _player: Player = $Player
@onready var _stands: Node2D = $WeaponStands
@onready var _shrine: Shrine = $Shrine
@onready var _card_choice: CardChoice = $CardChoice
@onready var _exit: Area2D = $Exit
@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _take_sound: AudioStreamPlayer = $TakeSound
@onready var _buy_sound: AudioStreamPlayer = $BuySound
@onready var _ambience: Ambience = $Ambience


func _ready() -> void:
	_player.enter_room(($Entrance as Marker2D).global_position, 1.0)
	($Player/FollowCamera as FollowCamera).show_area(bounds)
	for stand: WeaponStand in _stands.get_children():
		stand.taken.connect(_on_weapon_taken)
	Progress.load_once()
	Settings.load_once()
	_equip(_get_last_weapon())
	_apply_unlocks()
	_shrine.used.connect(_on_shrine_used)
	_exit.body_entered.connect(_on_exit_entered)
	_fade.color.a = 1.0
	_fade_to(0.0, RETURN_FADE_TIME if Run.has_fallen else FADE_IN_TIME)
	if Run.has_fallen:
		_return_player()


## The fallen player's light gathers at the ankh, and they get up.
func _return_player() -> void:
	Run.has_fallen = false
	_player.rise()
	($Hud/AnkhCounter as AnkhCounter).count_up(COUNT_DELAY)
	var light := SPIRIT_LIGHT.instantiate() as SpiritLight
	light.position = _player.position
	add_child(light)
	light.shine(Player.RISE_REST)


## The weapon taken last time, if there is still a stand that offers it.
func _get_last_weapon() -> WeaponData:
	for stand: WeaponStand in _stands.get_children():
		if stand.weapon.id == Progress.weapon_id and not stand.is_locked():
			return stand.weapon
	return _player.combat.weapon


func _equip(weapon: WeaponData) -> void:
	Run.chosen_weapon = weapon
	_player.combat.equip(weapon)
	for stand: WeaponStand in _stands.get_children():
		stand.set_empty(stand.weapon == weapon)


func _on_weapon_taken(weapon: WeaponData) -> void:
	# Equipping would cut the swing short.
	if _player.is_attacking():
		return
	_equip(weapon)
	Progress.weapon_id = weapon.id
	Progress.save()
	_take_sound.play()


func _apply_unlocks() -> void:
	_player.dodge.air_dash_enabled = Progress.is_unlocked(Progress.AIR_DASH)
	_shrine.refresh()
	for stand: WeaponStand in _stands.get_children():
		stand.refresh()


## Offers until the player leaves or owns everything.
func _on_shrine_used() -> void:
	if _shrine.get_offers().is_empty():
		return
	get_tree().paused = true
	await _fade_to(SHRINE_FADE, FADE_OUT_TIME)
	while not _shrine.get_offers().is_empty():
		var offers: Array[UnlockData] = _shrine.get_offers()
		var cards: Array[CardData] = []
		var notes: Array[String] = []
		var is_available: Array[bool] = []
		for unlock: UnlockData in offers:
			cards.append(unlock.card)
			notes.append(_shrine.get_note(unlock))
			is_available.append(Progress.can_buy(unlock))
		var index: int = await _card_choice.choose_or_leave("Make an offering", cards, notes, is_available)
		if index == CardChoice.LEFT:
			break
		Progress.buy(offers[index])
		_apply_unlocks()
		_buy_sound.play()
	# Still paused, so the last press does not also jump or dodge.
	await _fade_to(0.0, FADE_OUT_TIME)
	get_tree().paused = false


func _fade_to(alpha: float, duration: float) -> void:
	var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade, "color:a", alpha, duration)
	await tween.finished


func _on_exit_entered(_body: Node2D) -> void:
	get_tree().paused = true
	_ambience.fade_to(0.0, FADE_OUT_TIME)
	await _fade_to(1.0, FADE_OUT_TIME)
	get_tree().paused = false
	get_tree().change_scene_to_packed(run_scene)
