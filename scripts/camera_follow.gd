extends Camera2D

## Side-scrolling camera with boss-arena lock and trauma-based screen shake.

@export var target_path: NodePath
@export var arena_lock_x: float = 2160.0

var _trauma: float = 0.0
var _locked_to_boss: bool = false
var _target: Node2D


func _ready() -> void:
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node2D
	GameState.screen_shake_requested.connect(_on_shake_requested)
	GameState.boss_started.connect(_on_boss_started)


func _process(delta: float) -> void:
	if _target and is_instance_valid(_target):
		if _locked_to_boss:
			global_position.x = lerpf(global_position.x, arena_lock_x + 320.0, 6.0 * delta)
		else:
			global_position.x = maxf(global_position.x, _target.global_position.x + 60.0)
			global_position.x = clampf(global_position.x, 320.0, 2480.0)
	global_position.y = 180.0

	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - delta * 2.2)
		var shake := _trauma * _trauma * 12.0
		offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	else:
		offset = Vector2.ZERO


func _on_shake_requested(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func _on_boss_started(_name: String, _max_hp: int) -> void:
	_locked_to_boss = true
	limit_left = int(arena_lock_x)
