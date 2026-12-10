extends CharacterBody2D

## Rambo-inspired player controller with Metal Slug-style aiming, crouch, and 3-tier weapons.

const BULLET_SCENE := preload("res://scenes/projectiles/bullet.tscn")
const TEX_STAND := preload("res://assets/sprites/player_rambo.png")
const TEX_CROUCH := preload("res://assets/sprites/player_rambo_crouch.png")

@export var move_speed: float = 185.0
@export var jump_velocity: float = -395.0
@export var gravity: float = 980.0
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.10

var facing: int = 1
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _fire_cooldown: float = 0.0
var _invuln_timer: float = 0.0
var _is_crouching: bool = false

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _muzzle: Marker2D = $Muzzle
@onready var _body_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("player")
	_sprite.texture = TEX_STAND


func _physics_process(delta: float) -> void:
	if GameState.is_ended:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		return

	_update_timers(delta)
	_handle_movement(delta)
	_handle_shooting()
	move_and_slide()


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		_sprite.visible = int(_invuln_timer * 18.0) % 2 == 0
		if _invuln_timer <= 0.0:
			_sprite.visible = true


func _handle_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	var dir := Input.get_axis("move_left", "move_right")
	_is_crouching = is_on_floor() and Input.is_action_pressed("crouch")

	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
		_sprite.flip_h = facing < 0
		var speed_scale := 0.45 if _is_crouching else 1.0
		velocity.x = dir * move_speed * speed_scale
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)

	_apply_crouch_pose()

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not _is_crouching:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		Audio.play("jump")

	# Variable jump height
	if Input.is_action_just_released("jump") and velocity.y < -120.0:
		velocity.y *= 0.55


func _apply_crouch_pose() -> void:
	var rect := _body_shape.shape as RectangleShape2D
	if _is_crouching:
		_sprite.texture = TEX_CROUCH
		_sprite.scale = Vector2.ONE
		_sprite.position.y = -25.0
		if rect:
			rect.size = Vector2(22, 30)
		_body_shape.position.y = -15.0
	else:
		_sprite.texture = TEX_STAND
		_sprite.scale = Vector2.ONE
		_sprite.position.y = -28.0
		if rect:
			rect.size = Vector2(22, 48)
		_body_shape.position.y = -24.0


func _handle_shooting() -> void:
	if not Input.is_action_pressed("shoot") or _fire_cooldown > 0.0:
		return

	var cfg := GameState.get_weapon_config()
	_fire_cooldown = cfg["fire_interval"]

	var aim_dir := _get_aim_direction()
	var muzzle_offset := Vector2(facing * 20.0, -18.0 if _is_crouching else -34.0)
	if aim_dir.y < -0.5:
		muzzle_offset = Vector2(facing * 8.0, -52.0)
	_muzzle.position = muzzle_offset

	var pellets: int = cfg["pellets"]
	var spread_rad := deg_to_rad(cfg["spread_deg"])

	for i in pellets:
		var bullet := BULLET_SCENE.instantiate()
		bullet.is_player_bullet = true
		bullet.speed = cfg["speed"]
		bullet.damage = cfg["damage"]
		bullet.bullet_color = cfg["color"]
		bullet.bullet_size = cfg["bullet_size"]
		var angle_jitter := randf_range(-spread_rad, spread_rad)
		bullet.direction = aim_dir.rotated(angle_jitter).normalized()
		bullet.global_position = _muzzle.global_position
		get_tree().current_scene.add_child(bullet)

	Audio.play(_shoot_sfx(), -2.0)
	GameState.request_shake(cfg["shake"])


func _shoot_sfx() -> String:
	if GameState.current_weapon == GameState.WeaponLevel.RIFLE:
		return "shoot_rifle"
	if GameState.current_weapon == GameState.WeaponLevel.MACHINE_GUN:
		return "shoot_mg"
	return "shoot_smg"


func _get_aim_direction() -> Vector2:
	var horiz := Input.get_axis("move_left", "move_right")
	if not _is_crouching and Input.is_action_pressed("aim_up"):
		if absf(horiz) > 0.1:
			return Vector2(facing, -1.0).normalized()
		return Vector2.UP
	return Vector2(facing, 0.0)


func take_damage(amount: int, hit_dir: Vector2 = Vector2.ZERO) -> void:
	if _invuln_timer > 0.0 or GameState.is_ended:
		return
	_invuln_timer = 1.0
	Audio.play("hurt")
	GameState.set_player_hp(GameState.player_hp - amount)
	GameState.request_shake(0.32)
	if hit_dir != Vector2.ZERO:
		velocity.x = signf(hit_dir.x) * 140.0
		velocity.y = -150.0
