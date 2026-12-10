extends CanvasLayer

## Event-driven HUD for player HP, weapon tier, score, boss bar, and end screens.

@onready var _hp_bar: ProgressBar = %HPBar
@onready var _hp_label: Label = %HPLabel
@onready var _weapon_label: Label = %WeaponLabel
@onready var _score_label: Label = %ScoreLabel
@onready var _boss_panel: VBoxContainer = %BossPanel
@onready var _boss_name: Label = %BossName
@onready var _boss_bar: ProgressBar = %BossBar
@onready var _end_panel: PanelContainer = %EndPanel
@onready var _end_title: Label = %EndTitle
@onready var _end_score: Label = %EndScore
@onready var _restart_btn: Button = %RestartButton


func _ready() -> void:
	_boss_panel.visible = false
	_end_panel.visible = false

	GameState.player_hp_changed.connect(_on_hp_changed)
	GameState.weapon_changed.connect(_on_weapon_changed)
	GameState.score_changed.connect(_on_score_changed)
	GameState.boss_started.connect(_on_boss_started)
	GameState.boss_hp_changed.connect(_on_boss_hp_changed)
	GameState.game_over_triggered.connect(_on_game_over)
	GameState.victory_triggered.connect(_on_victory)
	_restart_btn.pressed.connect(_on_restart_pressed)

	_on_hp_changed(GameState.player_hp, GameState.player_max_hp)
	_on_weapon_changed(GameState.get_weapon_config()["name"], GameState.current_weapon)
	_on_score_changed(GameState.score)


func _unhandled_input(event: InputEvent) -> void:
	if _end_panel.visible and event.is_action_pressed("restart"):
		_on_restart_pressed()


func _on_hp_changed(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_label.text = "HP %d/%d" % [hp, max_hp]


func _on_weapon_changed(weapon_name: String, _level: int) -> void:
	_weapon_label.text = "WEAPON: %s" % weapon_name


func _on_score_changed(new_score: int) -> void:
	_score_label.text = "SCORE: %06d" % new_score


func _on_boss_started(boss_name: String, max_hp: int) -> void:
	_boss_panel.visible = true
	_boss_name.text = boss_name
	_boss_bar.max_value = max_hp
	_boss_bar.value = max_hp


func _on_boss_hp_changed(hp: int, max_hp: int) -> void:
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp


func _on_game_over() -> void:
	Audio.stop_music(true)
	Audio.play("gameover")
	_end_title.text = "MISSION FAILED"
	_end_title.modulate = Color(1.0, 0.35, 0.35)
	_end_score.text = "FINAL SCORE: %06d\nPress [R] or click Restart" % GameState.score
	_end_panel.visible = true


func _on_victory() -> void:
	Audio.stop_music(true)
	Audio.play("victory")
	_end_title.text = "MISSION COMPLETE!"
	_end_title.modulate = Color(1.0, 0.88, 0.25)
	_end_score.text = "FINAL SCORE: %06d\nPress [R] or click Restart" % GameState.score
	_end_panel.visible = true


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()
