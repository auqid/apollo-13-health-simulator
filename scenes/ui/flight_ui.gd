extends RefCounted
## Drawing primitives for the mission screens. Measurements use 1080p canvas units.
const Style := preload("res://scenes/ui/ui_style.gd")
const WHITE := Style.PLACARD_WHITE
const DIM := Style.TEXT_DIM
const ORANGE := Style.ORANGE
const TEAL := Style.SENSOR_TEAL
const INK := Style.INSTRUMENT_BLACK
const RULE := Color("#3a4752")
const BODY := Style.FONT_HUD_LIGHT
const MEDIUM := Style.FONT_HUD
const BOLD := Style.FONT_HUD_STRONG
const TALL := Style.FONT_TITLE
const NARROW := Style.FONT_CAPTION
const BASE := Vector2(1920, 1080)
static var _tracking: Dictionary = {}


static func typeface(font: String, spacing: int = 0) -> Font:
	if spacing == 0:
		return Style.font(font, true)
	var k: String = font + str(spacing)
	if not _tracking.has(k):
		var variant := FontVariation.new()
		variant.base_font = Style.font(font)
		variant.spacing_glyph = spacing
		_tracking[k] = variant
	return _tracking[k]


## Text is positioned by its left edge and vertical centre, including multiline blocks.
static func words(c: CanvasItem, at: Vector2, message: String, height: int = 24,
		color: Color = WHITE, font: String = MEDIUM, spacing: int = 0,
		width: float = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face := typeface(font, spacing)
	var y: float = at.y + (face.get_ascent(height) - face.get_descent(height)) * 0.5
	c.draw_string(face, Vector2(at.x, roundf(y)), message, align, width, height, color)


static func paragraph(c: CanvasItem, rect: Rect2, message: String, height: int = 28,
		color: Color = WHITE, font: String = BODY, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var face := typeface(font)
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var size: Vector2 = face.get_multiline_string_size(message, alignment, rect.size.x, height, -1, flags)
	var origin := Vector2(rect.position.x, roundf(rect.get_center().y - size.y * 0.5 + face.get_ascent(height)))
	c.draw_multiline_string(face, origin, message, alignment, rect.size.x, height, -1, color, flags)


static func rule(c: CanvasItem, x: float, y: float, length: float, color: Color = RULE) -> void:
	c.draw_rect(Rect2(x, y, length, 1.5), color)


static func keycap(c: CanvasItem, start: Vector2, key: String, width: int = 40, tint: Color = WHITE) -> void:
	c.draw_rect(Rect2(start, Vector2(width, 38)), Color(tint, 0.055))
	c.draw_rect(Rect2(start, Vector2(width, 38)), Color(tint, 0.42), false, 1.4)
	words(c, start + Vector2(0, 18), key, 20, tint, BOLD, 1, width, HORIZONTAL_ALIGNMENT_CENTER)


static func symbol(c: CanvasItem, name: String, pos: Vector2, tint: Color, s: float = 1.0) -> void:
	c.draw_set_transform(pos, 0, Vector2.ONE * s)
	match name:
		"next", "back":
			var d: int = 1 if name == "next" else -1
			c.draw_line(Vector2(-14*d, 0), Vector2(14*d, 0), tint, 2.6, true)
			c.draw_polyline([Vector2(4*d, -10), Vector2(14*d, 0), Vector2(4*d, 10)], tint, 2.6, true)
		"sound", "mute":
			c.draw_polyline([Vector2(0,-12),Vector2(-8,-5),Vector2(-14,-5),Vector2(-14,5),
				Vector2(-8,5),Vector2(0,12),Vector2(0,-12)],tint,2.2,true)
			if name == "mute":
				c.draw_line(Vector2(5,-5), Vector2(15,5),tint,2.2,true)
				c.draw_line(Vector2(5,5), Vector2(15,-5),tint,2.2,true)
			else:
				for r in [8, 14]:
					c.draw_arc(Vector2.ZERO, r, -0.82, 0.82, 18, tint, 2.2, true)
		"fullscreen":
			for i in 4:
				c.draw_set_transform(pos, i * PI * 0.5, Vector2.ONE * s)
				c.draw_polyline([Vector2(-13,-4),Vector2(-13,-12),Vector2(-5,-12)],tint,2.3,true)
		"brief":
			c.draw_polyline([Vector2(-10,-13),Vector2(4,-13),Vector2(10,-7),Vector2(10,13),
				Vector2(-10,13),Vector2(-10,-13)],tint,2.2,true)
			c.draw_polyline([Vector2(3,-13),Vector2(3,-6),Vector2(10,-6)],tint,1.8,true)
			for y in [-1,5]:
				c.draw_line(Vector2(-5,y),Vector2(5,y), tint,1.8,true)
		"controls":
			for i in 3:
				var y: float = (i - 1) * 10.0
				var x: float = -5.0 if i != 1 else 5.0
				c.draw_line(Vector2(-14,y),Vector2(x-3,y),tint,2.1,true)
				c.draw_line(Vector2(x+3,y),Vector2(14,y),tint,2.1,true)
				c.draw_circle(Vector2(x,y),3.5,tint,false,2.1,true)
		"play":
			c.draw_colored_polygon([Vector2(-7,-11),Vector2(11,0),Vector2(-7,11)],tint)
		"pause":
			for x in [-9, 3]:
				c.draw_rect(Rect2(x,-11,6,22),tint)
		"sight":
			c.draw_circle(Vector2.ZERO,11,tint,false,2.1,true)
			for i in 4:
				var arm := Vector2.RIGHT.rotated(i*PI*0.5)
				c.draw_line(arm*7,arm*16,tint,2.1,true)
			c.draw_circle(Vector2.ZERO,2.6,tint,true,-1,true)
		"map":
			c.draw_set_transform(pos,-0.52,Vector2(1.0,0.44)*s)
			c.draw_circle(Vector2.ZERO,17,tint,false,2.5,true)
			c.draw_set_transform(pos,0.0,Vector2.ONE*s)
			c.draw_circle(Vector2.ZERO,5,tint,true,-1,true)
			c.draw_circle(Vector2(14,-9),3,tint,true,-1,true)
		"camera":
			c.draw_rect(Rect2(-14,-8,28,19),tint,false,2.1)
			c.draw_polyline([Vector2(-7,-8),Vector2(-4,-13),Vector2(4,-13),Vector2(7,-8)],tint,2,true)
			c.draw_circle(Vector2(0,1),5.3,tint,false,2,true)
		"skip":
			c.draw_colored_polygon([Vector2(-10,-10),Vector2(5,0),Vector2(-10,10)],tint)
			c.draw_rect(Rect2(7,-10,4,20),tint)
		"plus", "minus":
			c.draw_line(Vector2(-9,0), Vector2(9,0), tint,2.5,true)
			if name == "plus":
				c.draw_line(Vector2(0,-9),Vector2(0,9),tint,2.5,true)
		"check":
			c.draw_polyline([Vector2(-10,0),Vector2(-3,7),Vector2(10,-7)],tint,2.8,true)
	c.draw_set_transform(Vector2.ZERO)
