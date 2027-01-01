extends Control
## Single-stroke symbols drawn on a 24-unit grid to stay sharp at screen-share sizes.

const STROKE := 2.0
var _symbol: String


func _init(symbol: String) -> void:
	_symbol = symbol
	custom_minimum_size = Vector2(24, 24)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	match _symbol:
		"cabin_temp":
			draw_arc(Vector2(12, 5), 3, PI, TAU, 16, Color.WHITE, STROKE, true)
			_line([Vector2(9, 5), Vector2(9, 13)])
			_line([Vector2(15, 5), Vector2(15, 13)])
			draw_arc(Vector2(12, 17), 5, -0.93, PI + 0.93, 24, Color.WHITE, STROKE, true)
			_line([Vector2(12, 9), Vector2(12, 17)])
			draw_circle(Vector2(12, 17), 2, Color.WHITE, true, -1, true)
		"pressure":
			draw_circle(Vector2(12, 12), 9, Color.WHITE, false, STROKE, true)
			_line([Vector2(12, 13), Vector2(17, 8)])
			draw_circle(Vector2(12, 13), 2, Color.WHITE, true, -1, true)
			for i in 3:
				var axis := Vector2.LEFT.rotated(i * PI * 0.25)
				_line([Vector2(12, 12) + axis * 6, Vector2(12, 12) + axis * 8])
		"water":
			_line([Vector2(5, 13), Vector2(6, 10), Vector2(12, 2), Vector2(18, 10), Vector2(19, 13)])
			draw_arc(Vector2(12, 14), 7, -0.18, PI + 0.18, 24, Color.WHITE, STROKE, true)
			draw_arc(Vector2(12, 14), 3.5, PI * 0.60, PI, 8, Color.WHITE, STROKE, true)
		"power":
			_line([Vector2(14, 2), Vector2(5, 13), Vector2(11, 13), Vector2(10, 22),
				Vector2(19, 10), Vector2(13, 10), Vector2(14, 2)])
		"clock":
			draw_circle(Vector2(12, 12), 9, Color.WHITE, false, STROKE, true)
			_line([Vector2(12, 6), Vector2(12, 12), Vector2(16, 15)])


func _line(points: PackedVector2Array) -> void:
	draw_polyline(points, Color.WHITE, STROKE, true)
