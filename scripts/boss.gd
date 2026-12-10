extends CharacterBody2D

## Stage Boss: Muscular shirtless soldier with crossed ammo belts, camo shorts, and Gatling gun.

const BULLET_SCENE := preload("res://scenes/projectiles/bullet.tscn")
const SPRITE_PATH := "res://assets/sprites/boss_gatling.png"

enum State {
	DORMANT,
	CHASE,
	SPIN_UP,
	GATLING_STREAM,
	FAN_BARRAGE,
	LEAP,
}

@export var max_hp: int = 85
@export var arena_left: float = 2200.0
@export var arena_right: float = 2740.0

var hp: int = 85
var _state: int = State.DORMANT
var _gravity: float = 980.0
var _facing: int = -1
var _state_timer: float = 0.0
var _shot_timer: float = 0.0
var _shots_left: int = 0
var _next_attack_is_fan: bool = false
var _flash_timer: float = 0.0

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _muzzle: Marker2D = $Muzzle


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	hp = max_hp
	if ResourceLoader.exists(SPRITE_PATH):
		_sprite.texture = load(SPRITE_PATH)


func activate() -> void:
	if _state != State.DORMANT:
		return
	_state = State.CHASE
	_state_timer = 1.0
	Audio.play("boss_roar")
	GameState.start_boss("COLONEL GATLING", max_hp)
	GameState.update_boss_hp(hp, max_hp)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += _gravity * delta

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_sprite.modulate = Color.WHITE

	if _state == State.DORMANT or GameState.is_ended:
		velocity.x = move_toward(velocity.x, 0.0, 200.0)
		move_and_slide()
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		_facing = 1 if player.global_position.x >= global_position.x else -1
		_sprite.flip_h = _facing < 0

	match _state:
		State.CHASE:
			velocity.x = _facing * 45.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.SPIN_UP
				_state_timer = 0.55
				_sprite.modulate = Color(1.3, 1.0, 0.7)
		State.SPIN_UP:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_sprite.modulate = Color.WHITE
				if _next_attack_is_fan or hp < int(max_hp * 0.55) and randf() < 0.45:
					_state = State.FAN_BARRAGE
					_shots_left = 3
					_shot_timer = 0.0
				else:
					_state = State.GATLING_STREAM
					_shots_left = 14
					_shot_timer = 0.0
				_next_attack_is_fan = not _next_attack_is_fan
		State.GATLING_STREAM:
			velocity.x = 0.0
			_shot_timer -= delta
			if _shot_timer <= 0.0:
				_fire_gatling_round(player)
				_shots_left -= 1
				_shot_timer = 0.08
				if _shots_left <= 0:
					_enter_post_attack()
		State.FAN_BARRAGE:
			velocity.x = 0.0
			_shot_timer -= delta
			if _shot_timer <= 0.0:
				_fire_fan_wave()
				_shots_left -= 1
				_shot_timer = 0.36
				if _shots_left <= 0:
					_enter_post_attack()
		State.LEAP:
			if is_on_floor() and _state_timer <= 0.0:
				_state = State.CHASE
				_state_timer = 0.7
			_state_timer -= delta

	global_position.x = clampf(global_position.x, arena_left, arena_right)
	move_and_slide()


func _enter_post_attack() -> void:
	if randf() < 0.35 and is_on_floor():
		_state = State.LEAP
		_state_timer = 0.25
		var target_dir := -1.0 if global_position.x > (arena_left + arena_right) * 0.5 else 1.0
		velocity.x = target_dir * 190.0
		velocity.y = -320.0
	else:
		_state = State.CHASE
		_state_timer = 0.9


func _fire_gatling_round(player: Node2D) -> void:
	var bullet := BULLET_SCENE.instantiate()
	bullet.is_player_bullet = false
	bullet.speed = 320.0
	bullet.damage = 1
	bullet.bullet_color = Color(1.0, 0.75, 0.2)
	bullet.bullet_size = Vector2(10, 4)
	_muzzle.position.x = _facing * 38.0
	var base_dir := Vector2(_facing, 0.0)
	if player:
		var target_y := clampf((player.global_position.y - 24.0 - _muzzle.global_position.y) * 0.004, -0.3, 0.3)
		base_dir = Vector2(_facing, target_y).normalized()
	bullet.direction = base_dir.rotated(randf_range(-0.08, 0.08))
	bullet.global_position = _muzzle.global_position
	get_tree().current_scene.add_child(bullet)
	Audio.play("shoot_mg", -12.0)
	GameState.request_shake(0.08)


func _fire_fan_wave() -> void:
	_muzzle.position.x = _facing * 38.0
	for angle_deg in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		var bullet := BULLET_SCENE.instantiate()
		bullet.is_player_bullet = false
		bullet.speed = 260.0
		bullet.damage = 1
		bullet.bullet_color = Color(1.0, 0.45, 0.15)
		bullet.bullet_size = Vector2(9, 5)
		bullet.direction = Vector2(_facing, 0.0).rotated(deg_to_rad(angle_deg))
		bullet.global_position = _muzzle.global_position
		get_tree().current_scene.add_child(bullet)
	Audio.play("shoot_rifle", -10.0)
	GameState.request_shake(0.18)


func take_damage(amount: int, _hit_dir: Vector2 = Vector2.ZERO) -> void:
	if _state == State.DORMANT:
		return
	hp = maxi(0, hp - amount)
	GameState.update_boss_hp(hp, max_hp)
	_sprite.modulate = Color(2.5, 2.5, 2.5)
	_flash_timer = 0.07
	if hp <= 0:
		_die()


func _die() -> void:
	GameState.request_shake(0.65)
	var fx_script: Script = load("res://scripts/fx_explosion.gd")
	for offset in [Vector2(0, -48), Vector2(-24, -72), Vector2(24, -30)]:
		var fx := Node2D.new()
		fx.set_script(fx_script)
		fx.global_position = global_position + offset
		fx.set("radius", 48.0)
		fx.set("duration", 0.45)
		get_tree().current_scene.add_child(fx)
	Audio.play("explosion")
	GameState.trigger_victory()
	queue_free()
