extends Node2D

## Single-stage sunny daytime city warzone with varied-height buildings, street props, and Gatling Boss.

const BG_PATH := "res://assets/sprites/bg_city_sky.png"
const TILE_PATH := "res://assets/sprites/ground_city.png"
const BUILDING_PATHS := {
	"low": "res://assets/sprites/building_low.png",
	"mid": "res://assets/sprites/building_mid.png",
	"tall": "res://assets/sprites/building_tall.png",
}
const PROP_PATHS := {
	"streetlight": "res://assets/sprites/prop_streetlight.png",
	"trashcan": "res://assets/sprites/prop_trashcan.png",
	"pole": "res://assets/sprites/prop_utility_pole.png",
}

@onready var _bg_layer: Node2D = $BackgroundLayer
@onready var _buildings_layer: Node2D = $BuildingsLayer
@onready var _props_layer: Node2D = $PropsLayer
@onready var _ground_visuals: Node2D = $GroundVisuals
@onready var _boss_trigger: Area2D = $BossTrigger
@onready var _boss: CharacterBody2D = $Boss
@onready var _arena_wall_shape: CollisionShape2D = $ArenaLeftWall/CollisionShape2D


func _ready() -> void:
	GameState.reset()
	_arena_wall_shape.set_deferred("disabled", true)
	_build_sky_and_ground()
	_build_city_buildings()
	_build_street_props()
	_boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	Audio.play_music("stage")


func _build_sky_and_ground() -> void:
	if ResourceLoader.exists(BG_PATH):
		var bg_tex: Texture2D = load(BG_PATH)
		for i in 5:
			var sp := Sprite2D.new()
			sp.texture = bg_tex
			sp.centered = false
			sp.position = Vector2(i * 640.0, 0.0)
			_bg_layer.add_child(sp)

	if ResourceLoader.exists(TILE_PATH):
		var tile_tex: Texture2D = load(TILE_PATH)
		for i in 45:
			var sp := Sprite2D.new()
			sp.texture = tile_tex
			sp.centered = false
			sp.position = Vector2(i * 64.0, 320.0)
			_ground_visuals.add_child(sp)


func _build_city_buildings() -> void:
	# Varied-height city buildings drawn at 1:1 pixel scale, aligned with rooftop platforms.
	# Heights: low = 72px (roof y=248), mid = 120px (roof y=200), tall = 168px (roof y=152).
	var layout := [
		["low", 230.0, 248.0],
		["mid", 470.0, 200.0],
		["tall", 760.0, 152.0],
		["low", 980.0, 248.0],
		["mid", 1260.0, 200.0],
		["tall", 1520.0, 152.0],
		["low", 1760.0, 248.0],
		["mid", 1980.0, 200.0],
		["low", 2360.0, 248.0],
		["mid", 2680.0, 200.0],
	]
	for item in layout:
		var kind: String = item[0]
		var x_pos: float = item[1]
		var _roof_y: float = item[2]
		var path: String = BUILDING_PATHS.get(kind, "")
		if path != "" and ResourceLoader.exists(path):
			var tex: Texture2D = load(path)
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = false
			var h := float(tex.get_height())
			var w := float(tex.get_width())
			sp.position = Vector2(x_pos - w * 0.5, 320.0 - h)
			_buildings_layer.add_child(sp)


func _build_street_props() -> void:
	var pole_xs := [140.0, 580.0, 1080.0, 1620.0, 2120.0]
	var light_xs := [320.0, 860.0, 1380.0, 1860.0, 2460.0]
	var trash_xs := [185.0, 410.0, 700.0, 1025.0, 1440.0, 1810.0, 2260.0]

	if ResourceLoader.exists(PROP_PATHS["pole"]):
		var pole_tex: Texture2D = load(PROP_PATHS["pole"])
		var prev_top := Vector2.ZERO
		for i in pole_xs.size():
			var x_pos: float = pole_xs[i]
			var sp := Sprite2D.new()
			sp.texture = pole_tex
			sp.centered = false
			sp.position = Vector2(x_pos - pole_tex.get_width() * 0.5, 320.0 - pole_tex.get_height())
			_props_layer.add_child(sp)

			var wire_top := Vector2(x_pos, 320.0 - pole_tex.get_height() + 14.0)
			if i > 0:
				var wire := Line2D.new()
				wire.width = 1.5
				wire.default_color = Color(0.12, 0.14, 0.18, 0.85)
				var mid := (prev_top + wire_top) * 0.5 + Vector2(0, 14.0)
				wire.points = PackedVector2Array([prev_top, mid, wire_top])
				_props_layer.add_child(wire)
			prev_top = wire_top

	if ResourceLoader.exists(PROP_PATHS["streetlight"]):
		var light_tex: Texture2D = load(PROP_PATHS["streetlight"])
		for x_pos in light_xs:
			var sp := Sprite2D.new()
			sp.texture = light_tex
			sp.centered = false
			sp.position = Vector2(x_pos - light_tex.get_width() * 0.5, 320.0 - light_tex.get_height())
			_props_layer.add_child(sp)

	if ResourceLoader.exists(PROP_PATHS["trashcan"]):
		var trash_tex: Texture2D = load(PROP_PATHS["trashcan"])
		for x_pos in trash_xs:
			var sp := Sprite2D.new()
			sp.texture = trash_tex
			sp.centered = false
			sp.position = Vector2(x_pos - trash_tex.get_width() * 0.5, 320.0 - trash_tex.get_height())
			_props_layer.add_child(sp)


func _on_boss_trigger_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_boss_trigger.set_deferred("monitoring", false)
		_arena_wall_shape.set_deferred("disabled", false)
		if _boss and is_instance_valid(_boss) and _boss.has_method("activate"):
			_boss.activate()
