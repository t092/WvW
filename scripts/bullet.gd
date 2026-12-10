extends Area2D

## Shared projectile for player, enemy soldiers, rockets, and boss gatling.

@export var speed: float = 480.0
@export var damage: int = 1
@export var lifetime: float = 2.2
@export var is_player_bullet: bool = true
@export var is_rocket: bool = false

var direction: Vector2 = Vector2.RIGHT
var bullet_color: Color = Color(1.0, 0.9, 0.3)
var bullet_size: Vector2 = Vector2(8, 3)

var _elapsed: float = 0.0
@onready var _visual: ColorRect = $Visual


func _ready() -> void:
	if is_player_bullet:
		collision_layer = 8 # layer 4: player_bullets
		collision_mask = 2 | 4 # layer 2: world, layer 3: enemies
	else:
		collision_layer = 16 # layer 5: enemy_bullets
		collision_mask = 2 | 1 # layer 2: world, layer 1: player

	if is_rocket:
		bullet_size = Vector2(14, 6)
		bullet_color = Color(1.0, 0.35, 0.15)

	_visual.size = bullet_size
	_visual.position = -bullet_size * 0.5
	_visual.color = bullet_color
	rotation = direction.angle()

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if is_rocket:
		_detonate_rocket()
		queue_free()
		return

	if body.has_method("take_damage"):
		body.take_damage(damage, direction)
	queue_free()


func _detonate_rocket() -> void:
	Audio.play("explosion", -4.0)
	GameState.request_shake(0.35)
	_spawn_explosion()
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 44.0
	query.shape = circle
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 1 if not is_player_bullet else 4
	var hits := space.intersect_shape(query)
	for hit in hits:
		var collider: Object = hit.get("collider")
		if collider and collider.has_method("take_damage"):
			collider.take_damage(damage, direction)


func _spawn_explosion() -> void:
	var fx_script: Script = load("res://scripts/fx_explosion.gd")
	var fx := Node2D.new()
	fx.set_script(fx_script)
	fx.global_position = global_position
	fx.set("radius", 34.0)
	fx.set("color", Color(1.0, 0.55, 0.15))
	get_tree().current_scene.add_child(fx)
