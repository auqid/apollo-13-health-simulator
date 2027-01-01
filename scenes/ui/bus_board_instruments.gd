extends RefCounted
## Electrical panel hardware drawn in canvas coordinates. Current, needle
## position and trip progress are kept separate so readouts stay instantaneous.

const UI := preload("res://scenes/ui/flight_ui.gd")
const AMBER := Color("#ffc372")
const RED := Color("#ff7267")
const BUS_B := Color("#94c2ff")
const GUNMETAL := Color("#2c3b4b")
const GLASS := Color("#070d15")
const ZERO_ANGLE := 2.64
const RANGE := 4.15


static func source_color(source: int) -> Color:
	return UI.TEAL if source == -1 else BUS_B if source == 1 else UI.DIM


static func lamp(c: CanvasItem, p: Vector2, color: Color, on: bool) -> void:
	c.draw_circle(p, 12, GLASS, true, -1, true)
	c.draw_circle(p, 11.5, Color("#5a6874"), false, 1.6, true)
	if on:
		for i in 5:
			c.draw_circle(p, 9 + i * 3.4, Color(color, 0.07), true, -1, true)
	c.draw_circle(p, 7.5, color if on else GUNMETAL, true, -1, true)
	c.draw_circle(p + Vector2(-1.6, -2.3), 3.1, Color(UI.WHITE, 0.93 if on else 0.14), true, -1, true)


static func _bolt(c: CanvasItem, p: Vector2) -> void:
	c.draw_circle(p + Vector2.DOWN * 1.5, 6.7, GLASS, true, -1, true)
	c.draw_circle(p, 5.5, Color("#5b6874"), true, -1, true)
	c.draw_line(p + Vector2(-3, 2.5), p + Vector2(3, -2.5), GLASS, 2.4, true)


static func _dial(c: CanvasItem, origin: Vector2, limit: int, needle: float, tint: Color) -> void:
	c.draw_circle(origin + Vector2(0, 7), 147, Color("#050a12"), true, -1, true)
	c.draw_circle(origin, 147, Color("#435466"), true, -1, true)
	c.draw_circle(origin, 144, GUNMETAL, true, -1, true)
	c.draw_circle(origin, 135, GLASS, true, -1, true)
	c.draw_arc(origin, 139, PI * 1.06, PI * 1.72, 65, Color("#687787"), 2.8, true)
	c.draw_arc(origin, 132, 0, TAU, 112, Color("#151e29"), 4.0, true)
	# Each full amp is a long tick, half an amp a short tick. The red sector
	# and the stop at +25% remain visible even if the needle hits the stop.
	var threshold: float = ZERO_ANGLE + RANGE * 0.8
	c.draw_arc(origin, 116, ZERO_ANGLE, threshold, 72, Color(tint, 0.6), 5, true)
	c.draw_arc(origin, 116, threshold, ZERO_ANGLE + RANGE, 21, RED, 7, true)
	var full_scale: float = limit * 1.25
	for i in range(floori(2 * full_scale) + 1):
		var amps: float = i * 0.5
		var angle: float = ZERO_ANGLE + RANGE * amps / full_scale
		var d := Vector2.from_angle(angle)
		var ink := UI.WHITE if amps <= limit else RED
		var major: bool = i % 2 == 0
		c.draw_line(origin + d * (94 if major else 101), origin + d * 110, ink, 2.5 if major else 1.2, true)
		if major and (i == limit * 2 or (i % 4 == 0 and amps < limit - 1)):
			var anchor := origin + d * 75 - Vector2(19, 0)
			UI.words(c, anchor, str(int(amps)), 20, ink, UI.BOLD, 0, 38, HORIZONTAL_ALIGNMENT_CENTER)
	UI.words(c, origin + Vector2(-60, 49), "DC", 20, UI.DIM, UI.BOLD, 2, 120, HORIZONTAL_ALIGNMENT_CENTER)
	UI.words(c, origin + Vector2(-75, 77), "AMPERES", 17, UI.DIM, UI.MEDIUM, 2, 150, HORIZONTAL_ALIGNMENT_CENTER)
	var direction := Vector2.from_angle(ZERO_ANGLE + RANGE * needle * 0.8)
	var tangent := direction.orthogonal()
	var tip := origin + direction * 110
	c.draw_line(origin + Vector2(3, 6), tip + Vector2(3, 6), Color.BLACK, 4, true)
	c.draw_colored_polygon([origin - direction * 22 - tangent * 4.5, tip - tangent * 1.4,
			tip + tangent * 1.4, origin - direction * 22 + tangent * 4.5], RED if needle > 1 else UI.ORANGE)
	c.draw_circle(origin, 15, GLASS, true, -1, true)
	c.draw_circle(origin, 12, Color("#7c8a94"), true, -1, true)
	c.draw_circle(origin, 9, GUNMETAL, true, -1, true)
	c.draw_arc(origin, 9, PI, TAU, 21, Color("#c7ced2"), 1.1, true)


static func meter(c: CanvasItem, bus: int, current: int, limit: int, needle: float,
		heat: float, delay: float, elapsed: float) -> void:
	var x: float = 100 if bus == 0 else 1474
	var bounds := Rect2(x, 243, 346, 650)
	var active: bool = current > limit
	var tint: Color = RED if active else source_color(-1 if bus == 0 else 1)
	var center: float = bounds.get_center().x
	var trunk: float = 478 if bus == 0 else 1442
	var sign_x: int = 1 if bus == 0 else -1
	var lead := Vector2(trunk, 593)
	c.draw_line(lead, lead - Vector2(34 * sign_x, 0), tint, 3, true)
	c.draw_line(Vector2(trunk, 341), Vector2(trunk, 845), Color(tint, 0.46), 3)
	if current > 0:
		for i in 3:
			var y: float = fposmod(elapsed * 62 + i * 83, 250)
			for side in [-1, 1]:
				var a := Vector2(trunk, 593 + y * side)
				c.draw_line(a, a + Vector2(0, 12 * side), tint, 3, true)
	c.draw_rect(bounds, Color("#14202d"))
	c.draw_rect(bounds, RED if active else Color("#405164"), false, 2)
	for dx: float in [17, 329]:
		for y: float in [260, 876]:
			_bolt(c, Vector2(x + dx, y))
	UI.words(c, Vector2(x, 295), "BATTERY A" if bus == 0 else "BATTERY B", 26,
		tint, UI.BOLD, 3, 346, HORIZONTAL_ALIGNMENT_CENTER)
	UI.rule(c, x + 30, 333, 286, UI.RULE)
	_dial(c, Vector2(center, 511), limit, needle, tint)
	var load_text := "%d / %d A" % [current, limit]
	UI.words(c, Vector2(x, 710), load_text, 52, UI.WHITE, UI.TALL, 0, 346, HORIZONTAL_ALIGNMENT_CENTER)
	var label: String = "%d A available" % (limit - current)
	if current == limit:
		label = "At capacity"
	elif active:
		label = "%d A over limit" % (current - limit)
	UI.words(c, Vector2(x, 766), label, 25, tint, UI.MEDIUM, 0, 346, HORIZONTAL_ALIGNMENT_CENTER)
	if active:
		var countdown: String = "TRIP IN %.1f s" % ((1.0 - heat) * delay)
		UI.words(c, Vector2(x, 820), countdown, 22, RED, UI.BOLD, 2, 346, HORIZONTAL_ALIGNMENT_CENTER)
		c.draw_rect(Rect2(x + 35, 846, 276, 6), GLASS)
		c.draw_rect(Rect2(x + 35, 846, 276 * (1.0 - heat), 6), RED)
	else:
		lamp(c, Vector2(x + 100, 828), tint, current > 0)
		UI.words(c, Vector2(x + 126, 828), "STABLE" if current > 0 else "IDLE", 21,
			tint if current > 0 else UI.DIM, UI.BOLD, 2)


static func selector(c: CanvasItem, p: Vector2, spacing: float, lever: float, tint: Color, hovered: int) -> void:
	var slot := Rect2(p.x - spacing - 46, p.y - 26, spacing * 2 + 92, 52)
	c.draw_rect(slot, GLASS)
	c.draw_rect(slot, Color("#364556"), false, 1.6)
	c.draw_line(slot.position, slot.position + Vector2(slot.size.x, 0), Color("#080b11"), 2)
	for i in [-1, 0, 1]:
		var detent := p + Vector2(spacing * i, 0)
		var active: bool = absf(lever - i) < 0.3
		var ink: Color = tint if active else source_color(i)
		var well := Rect2(detent - Vector2(44, 23), Vector2(88, 46))
		if hovered == i or active:
			c.draw_rect(well, Color(ink, 0.19 if active else 0.12))
			c.draw_rect(well, Color(ink, 0.85 if hovered == i else 0.4), false, 1.3)
		if not active:
			UI.words(c, detent - Vector2(44, 0), ["A", "OFF", "B"][i + 1],
				20, ink, UI.BOLD, 1, 88, HORIZONTAL_ALIGNMENT_CENTER)
	var at := p + Vector2(spacing * lever, 0)
	# Knurled slide cap with a source legend and illuminated index stripe.
	c.draw_rect(Rect2(at + Vector2(-37, -17), Vector2(76, 43)), Color("#000000b0"))
	c.draw_rect(Rect2(at + Vector2(-37, -21), Vector2(74, 42)), Color("#617382"))
	c.draw_rect(Rect2(at + Vector2(-36, -21), Vector2(72, 37)), Color("#bec9ce"))
	c.draw_rect(Rect2(at + Vector2(-36, -20), Vector2(72, 3)), Color("#e3e9e9"))
	c.draw_rect(Rect2(at + Vector2(-34, 1), Vector2(68, 14)), Color("#aab7bd"))
	for side in [-1, 1]:
		for i in 3:
			var x: float = at.x + side * (22 + 4 * i)
			c.draw_line(Vector2(x, at.y - 11), Vector2(x, at.y + 9), Color("#6e7d87"), 2)
			c.draw_line(Vector2(x + 2, at.y - 11), Vector2(x + 2, at.y + 9), Color("#dae2e4"), 1)
	var selection: int = roundi(lever) + 1
	UI.words(c, at - Vector2(22, 4), ["A", "OFF", "B"][selection], 19, GLASS, UI.BOLD, 0, 44, HORIZONTAL_ALIGNMENT_CENTER)
	c.draw_rect(Rect2(at.x - 15, at.y + 7, 30, 7), GLASS)
	c.draw_rect(Rect2(at.x - 13, at.y + 8, 26, 4), tint if selection != 1 else GUNMETAL)
