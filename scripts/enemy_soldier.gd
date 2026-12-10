extends CharacterBody2D

## Yellow-uniform enemy soldier with 3 weapon variants: Pistol, SMG, and RPG.

enum WeaponKind {
	PISTOL = 0,
	SMG = 1,
	RPG = 2,
}

const BULLET_SCENE := preload("res://scenes/projectiles/bullet.tscn")
const VARIANT_CONFIG := {
	WeaponKind.PISTOL: {
		"sprite": "res://assets/sprites/enemy_pistol.png",
		"hp": 3,
		"score": 100,
		"cooldown": 1.6,
		"burst": 1,
		"burst_delay": 0.0,
		"bullet_speed": 260.0,
		"damage": 1,
		"is_rocket": false,
		"color": Color(1.0, 0.85, 0.35),
		"range": 340.0,
	},
	WeaponKind.SMG: {
		"sprite": "res://assets/sprites/enemy_smg.png",
		"hp": 4,
		"score": 150,
		"cooldown": 1.9,
		"burst": 3,
		"burst_delay": 0.12,
		"bullet_speed": 310.0,
		"damage": 1,
		"is_rocket": false,
		"color": Color(1.0, 0.65, 0.25),
		"range": 320.0,
	},
	WeaponKind.RPG: {
		"sprite": "res://assets/sprites/enemy_rpg.png",
		"hp": 5,
		"score": 250,
		"cooldown": 2.5,
		"burst": 1,
		"burst_delay": 0.0,
		"bullet_speed": 220.0,
		"damage": 2,
		"is_rocket": true,
		"color": Color(1.0, 0.35, 0.15),
		"range": 420.0,
	},
}

@export_enum("Pistol", "SMG", "RPG") var weapon_kind: int = WeaponKind.PISTOL
@export var patrol_distance: float = 48.0
@export var move_speed: float = 55.0

var hp: int = 3
var _gravity: float = 980.0
var _spawn_x: float = 0.0
var _patrol_dir: int = -1
var _facing: int = -1
var _fire_timer: float = 0.8
var _burst_remaining: int = 0
var _burst_timer: float = 0.0
var _flash_timer: float = 0.0
var _cfg: Dictionary = {}

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _muzzle: Marker2D = $Muzzle


func _ready() -> void:
	add_to_group("enemies")
	_spawn_x = global_position.x
	_cfg = VARIANT_CONFIG.get(weapon_kind, VARIANT_CONFIG[WeaponKind.PISTOL])
	hp = _cfg["hp"]
	_fire_timer = randf_range(0.5, _cfg["cooldown"])

	var sprite_path: String = _cfg["sprite"]
	if ResourceLoader.exists(sprite_path):
		_sprite.texture = load(sprite_path)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += _gravity * delta

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_sprite.modulate = Color.WHITE

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player and not GameState.is_ended:
		var dx := player.global_position.x - global_position.x
		var dist := global_position.distance_to(player.global_position)
		if dist <= _cfg["range"]:
			_facing = 1 if dx >= 0.0 else -1
			_sprite.flip_h = _facing < 0
			velocity.x = 0.0
			_process_attack(delta, player)
		else:
			_patrol()
	else:
		_patrol()

	move_and_slide()


func _patrol() -> void:
	if patrol_distance <= 0.0:
		velocity.x = 0.0
		return
	if global_position.x < _spawn_x - patrol_distance:
		_patrol_dir = 1
	elif global_position.x > _spawn_x + patrol_distance:
		_patrol_dir = -1
	_facing = _patrol_dir
	_sprite.flip_h = _facing < 0
	velocity.x = _patrol_dir * move_speed


func _process_attack(delta: float, player: Node2D) -> void:
	if _burst_remaining > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_fire_projectile(player)
			_burst_remaining -= 1
			_burst_timer = _cfg["burst_delay"]
		return

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = _cfg["cooldown"]
		_burst_remaining = _cfg["burst"]
		_burst_timer = 0.0


func _fire_projectile(player: Node2D) -> void:
	var bullet := BULLET_SCENE.instantiate()
	bullet.is_player_bullet = false
	bullet.is_rocket = _cfg["is_rocket"]
	bullet.speed = _cfg["bullet_speed"]
	bullet.damage = _cfg["damage"]
	bullet.bullet_color = _cfg["color"]
	_muzzle.position.x = _facing * 18.0
	var target_pos := player.global_position + Vector2(0, -24)
	var dir := (target_pos - _muzzle.global_position).normalized()
	if not _cfg["is_rocket"]:
		dir = Vector2(_facing, clampf(dir.y, -0.35, 0.35)).normalized()
	else:
		dir = Vector2(_facing, clampf(dir.y, -0.25, 0.25)).normalized()
	bullet.direction = dir
	bullet.global_position = _muzzle.global_position
	get_tree().current_scene.add_child(bullet)
	Audio.play(_fire_sfx(), -14.0)


func _fire_sfx() -> String:
	match weapon_kind:
		WeaponKind.SMG:
			return "shoot_smg"
		WeaponKind.RPG:
			return "shoot_rifle"
		_:
			return "shoot_rifle"


func take_damage(amount: int, _hit_dir: Vector2 = Vector2.ZERO) -> void:
	hp -= amount
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	_flash_timer = 0.08
	if hp <= 0:
		_die()


func _die() -> void:
	GameState.add_score(_cfg["score"])
	GameState.request_shake(0.15)
	Audio.play("enemy_die")
	var fx_script: Script = load("res://scripts/fx_explosion.gd")
	var fx := Node2D.new()
	fx.set_script(fx_script)
	fx.global_position = global_position + Vector2(0, -24)
	fx.set("radius", 26.0)
	get_tree().current_scene.add_child(fx)
	queue_free()
