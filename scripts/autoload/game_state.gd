extends Node

## Global game state, weapon progression, and HUD event bus.

enum WeaponLevel {
	SMG = 1,
	RIFLE = 2,
	MACHINE_GUN = 3,
}

const WEAPON_CONFIGS := {
	WeaponLevel.SMG: {
		"name": "SMG (衝鋒槍)",
		"fire_interval": 0.14,
		"damage": 1,
		"speed": 480.0,
		"spread_deg": 3.5,
		"pellets": 1,
		"bullet_size": Vector2(8, 3),
		"color": Color(1.0, 0.9, 0.3),
		"shake": 0.06,
	},
	WeaponLevel.RIFLE: {
		"name": "RIFLE (步槍)",
		"fire_interval": 0.24,
		"damage": 3,
		"speed": 680.0,
		"spread_deg": 0.5,
		"pellets": 1,
		"bullet_size": Vector2(14, 4),
		"color": Color(0.35, 0.95, 1.0),
		"shake": 0.14,
	},
	WeaponLevel.MACHINE_GUN: {
		"name": "MACHINE GUN (機關槍)",
		"fire_interval": 0.08,
		"damage": 2,
		"speed": 560.0,
		"spread_deg": 6.5,
		"pellets": 2,
		"bullet_size": Vector2(10, 4),
		"color": Color(1.0, 0.55, 0.15),
		"shake": 0.10,
	},
}

signal score_changed(new_score: int)
signal player_hp_changed(hp: int, max_hp: int)
signal weapon_changed(weapon_name: String, level: int)
signal boss_started(boss_name: String, max_hp: int)
signal boss_hp_changed(hp: int, max_hp: int)
signal screen_shake_requested(trauma: float)
signal game_over_triggered
signal victory_triggered

var score: int = 0
var player_max_hp: int = 10
var player_hp: int = 10
var current_weapon: int = WeaponLevel.SMG
var is_ended: bool = false


func reset() -> void:
	score = 0
	player_hp = player_max_hp
	current_weapon = WeaponLevel.SMG
	is_ended = false
	score_changed.emit(score)
	player_hp_changed.emit(player_hp, player_max_hp)
	weapon_changed.emit(get_weapon_config()["name"], current_weapon)


func get_weapon_config() -> Dictionary:
	return WEAPON_CONFIGS.get(current_weapon, WEAPON_CONFIGS[WeaponLevel.SMG])


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func set_player_hp(new_hp: int) -> void:
	player_hp = clampi(new_hp, 0, player_max_hp)
	player_hp_changed.emit(player_hp, player_max_hp)
	if player_hp <= 0 and not is_ended:
		is_ended = true
		game_over_triggered.emit()


func upgrade_weapon(target_level: int) -> void:
	if target_level > current_weapon:
		current_weapon = clampi(target_level, WeaponLevel.SMG, WeaponLevel.MACHINE_GUN)
		weapon_changed.emit(get_weapon_config()["name"], current_weapon)
	else:
		add_score(250)


func start_boss(boss_name: String, max_hp: int) -> void:
	boss_started.emit(boss_name, max_hp)


func update_boss_hp(hp: int, max_hp: int) -> void:
	boss_hp_changed.emit(hp, max_hp)


func trigger_victory() -> void:
	if not is_ended:
		is_ended = true
		add_score(2000)
		victory_triggered.emit()


func request_shake(trauma: float) -> void:
	screen_shake_requested.emit(trauma)
