extends Area2D

## Weapon upgrade crate (upgrades SMG -> Rifle -> Machine Gun).

@export_enum("Rifle", "MachineGun") var upgrade_to: int = 2

var _bob_time: float = 0.0
@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	collision_layer = 32 # layer 6: pickups
	collision_mask = 1 # layer 1: player
	var sprite_path := "res://assets/sprites/pickup_rifle.png" if upgrade_to == 2 else "res://assets/sprites/pickup_mg.png"
	if ResourceLoader.exists(sprite_path):
		_sprite.texture = load(sprite_path)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_bob_time += delta * 3.5
	_sprite.position.y = -16.0 + sin(_bob_time) * 3.0


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		Audio.play("pickup")
		GameState.upgrade_weapon(upgrade_to)
		GameState.add_score(100)
		queue_free()
