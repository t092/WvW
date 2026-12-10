extends Node2D

## Lightweight procedural burst/explosion visual for impacts and deaths.

var radius: float = 24.0
var color: Color = Color(1.0, 0.7, 0.2)
var duration: float = 0.28
var _elapsed: float = 0.0


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / duration, 0.0, 1.0)
	var current_r := lerpf(radius * 0.25, radius, 1.0 - pow(1.0 - t, 2.0))
	var alpha := 1.0 - t
	draw_circle(Vector2.ZERO, current_r, Color(color.r, color.g, color.b, alpha * 0.65))
	draw_circle(Vector2.ZERO, current_r * 0.55, Color(1.0, 0.95, 0.75, alpha))
