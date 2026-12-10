extends Node

## Headless verification test for VwV (Stage 01, Player, Weapons, 3 Enemy types, Boss).
##
## Run with: godot --headless --path . tests/test_game.tscn
## Must run as a SCENE (not via -s/--script): in --script mode Godot does not
## register autoload identifiers, so any script referencing `GameState` fails
## to compile.

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	await _run_tests()
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func _run_tests() -> void:
	var stage_scene: PackedScene = load("res://scenes/levels/stage_01.tscn")
	assert_true(stage_scene != null, "stage_01.tscn loads")
	if stage_scene == null:
		return

	# The tree root is still busy setting up children during _ready().
	await get_tree().process_frame

	var stage := stage_scene.instantiate()
	get_tree().root.add_child(stage)

	for _i in 4:
		await get_tree().physics_frame

	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	assert_true(player != null, "player exists")
	if player:
		assert_true(player.is_on_floor(), "player is on floor")
		# Verify crouch uses crouch sprite instead of shrinking
		Input.action_press("crouch")
		await get_tree().physics_frame
		var sp := player.get_node("Sprite2D") as Sprite2D
		assert_eq(sp.texture, player.TEX_CROUCH, "crouch switches to crouch texture")
		assert_eq(sp.scale, Vector2.ONE, "crouch does not shrink sprite scale")
		Input.action_release("crouch")
		await get_tree().physics_frame
		assert_eq(sp.texture, player.TEX_STAND, "standing restores stand texture")
		# Verify jump works
		Input.action_press("jump")
		await get_tree().physics_frame
		await get_tree().physics_frame
		assert_true(player.velocity.y < 0.0, "jump applies upward velocity (vel.y=%s)" % str(player.velocity.y))
		Input.action_release("jump")

	assert_eq(GameState.current_weapon, GameState.WeaponLevel.SMG, "initial weapon is SMG")
	GameState.upgrade_weapon(GameState.WeaponLevel.RIFLE)
	assert_eq(GameState.current_weapon, GameState.WeaponLevel.RIFLE, "upgrades to Rifle")
	GameState.upgrade_weapon(GameState.WeaponLevel.MACHINE_GUN)
	assert_eq(GameState.current_weapon, GameState.WeaponLevel.MACHINE_GUN, "upgrades to Machine Gun")

	var enemies := get_tree().get_nodes_in_group("enemies")
	var kinds_found := {}
	for e in enemies:
		if not e.is_in_group("boss"):
			kinds_found[e.get("weapon_kind")] = true
	assert_true(kinds_found.has(0) and kinds_found.has(1) and kinds_found.has(2), "all 3 enemy weapon kinds present")

	var boss := get_tree().get_first_node_in_group("boss")
	assert_true(boss != null, "boss exists")
	if boss:
		boss.activate()
		boss.take_damage(10)
		assert_eq(boss.hp, boss.max_hp - 10, "boss takes damage")
		boss.take_damage(boss.max_hp)
		assert_true(GameState.is_ended, "defeating boss ends game with victory")

	stage.queue_free()
	await get_tree().process_frame
