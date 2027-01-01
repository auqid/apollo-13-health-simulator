extends RefCounted
## The screen-printed layer of each instrument panel. The layout drives both the markings
## and the solid knobs, guards, lamps and bezels. All locations use metres from top left.

const Tuning := preload("res://sim/tuning.gd")
const UiStyle := preload("res://scenes/ui/ui_style.gd")

const PX_PER_M := 1150.0
const SUPERSAMPLE := 2

const FACE := Color("#343c3b")
const BLOCK := Color("#6b7370")
const SEAM := Color("#1a211f")
const BEZEL := Color("#12171a")
const METAL := Color("#B9BCB6")
const METAL_DARK := Color("#6E726E")
const FDAI_SKY := Color("#d3cfc0")
const FDAI_GROUND := Color("#1e2627")
const WALL := Color("#68706d")
const WALL_ALT := Color("#616865")
const WALL_SEAM := Color("#474D49")
## Unlit lamp windows: the palette's warning red and caution amber at about a quarter brightness.
const RED_UNLIT := Color("#370F0C")
const AMBER_UNLIT := Color("#3F2E10")

## Gauge proportions as fractions of the radius.
const GAUGE_FACE := 0.84
const GAUGE_TICK_IN := 0.62
const GAUGE_TICK_OUT := 0.78
const GAUGE_TICK_WIDTH := 0.035
const GAUGE_NEEDLE := 0.68
const GAUGE_NEEDLE_WIDTH := 0.07
const GAUGE_CAP := 0.1
const GAUGE_TICKS := 11
const GAUGE_START_DEG := 135.0
const GAUGE_SWEEP_DEG := 270.0
const FDAI_BALL := 0.82
const LINE_M := 0.003
const INK := Color("#ede8d5")
const NEEDLE := Color("#e58e4b")
const LEGENDS := [
	"ASC", "DESC", "CABIN", "SUIT", "AC", "DC BUS", "RCS", "GLYCOL",
	"O2 QTY", "ECS", "HEAT", "TEMP", "WATER", "COMM", "RADAR", "RATE",
	"BAT", "INVERT", "FAN", "PRESS",
]

const CONSOLE_SIZE := Vector2(1.9, 0.72)
const CONSOLE: Array = [
	{"kind": "block", "x": 0.03, "y": 0.03, "w": 0.76, "h": 0.66},
	{"kind": "block", "x": 0.82, "y": 0.03, "w": 0.26, "h": 0.66},
	{"kind": "block", "x": 1.11, "y": 0.03, "w": 0.76, "h": 0.66},
	{"kind": "toggles", "x": 0.09, "y": 0.09, "count": 9, "dx": 0.06, "size": 0.022},
	{"kind": "placard", "text": "ENGINE CONTROL", "x": 0.33, "y": 0.17},
	{"kind": "placard", "text": "ALT", "x": 0.4175, "y": 0.205},
	{"kind": "placard", "text": "RATE", "x": 0.4675, "y": 0.205},
	{"kind": "placard", "text": "THRUST", "x": 0.62, "y": 0.209},
	{"kind": "toggles", "x": 0.551, "y": 0.475, "count": 4, "dx": 0.059, "size": 0.019},
	{"kind": "fdai", "x": 0.2, "y": 0.38, "r": 0.15},
	{"kind": "tape", "x": 0.4, "y": 0.22, "w": 0.035, "h": 0.3},
	{"kind": "tape", "x": 0.45, "y": 0.22, "w": 0.035, "h": 0.3},
	{"kind": "gauge", "x": 0.62, "y": 0.31, "r": 0.075, "value": 0.35},
	{"kind": "gauge", "x": 0.42, "y": 0.61, "r": 0.045, "value": 0.6},
	{"kind": "gauge", "x": 0.53, "y": 0.61, "r": 0.045, "value": 0.2},
	{"kind": "gauge", "x": 0.64, "y": 0.61, "r": 0.045, "value": 0.8},
	{"kind": "button", "x": 0.07, "y": 0.58, "w": 0.08, "h": 0.06},
	{"kind": "button", "x": 0.18, "y": 0.58, "w": 0.08, "h": 0.06},
	{"kind": "placard", "text": "ABORT", "x": 0.11, "y": 0.665},
	{"kind": "placard", "text": "ABORT STAGE", "x": 0.22, "y": 0.665},
	{"kind": "lamp", "name": "master_alarm", "color": "red", "x": 0.7, "y": 0.1, "w": 0.07, "h": 0.05},
	{"kind": "placard", "text": "MASTER ALARM", "x": 0.735, "y": 0.175},
	{"kind": "display", "x": 0.843, "y": 0.077, "w": 0.214, "h": 0.055},
	{"kind": "placard", "text": "MISSION TIMER", "x": 0.95, "y": 0.057},
	{"kind": "placard", "text": "CAUTION / WARNING", "x": 0.95, "y": 0.17},
	{"kind": "lamps", "x": 0.845, "y": 0.2, "cols": 4, "rows": 5, "dx": 0.055, "dy": 0.045, "w": 0.045, "h": 0.03},
	{"kind": "lamp", "name": "co2", "color": "amber", "x": 0.845, "y": 0.425, "w": 0.045, "h": 0.03},
	{"kind": "placard", "text": "CO2", "x": 0.8675, "y": 0.475},
	{"kind": "toggles", "x": 0.87, "y": 0.6, "count": 3, "dx": 0.07, "size": 0.022},
	{"kind": "placard", "text": "ATTITUDE CONTROL", "x": 1.425, "y": 0.17},
	{"kind": "placard", "text": "RATE", "x": 1.4475, "y": 0.205},
	{"kind": "placard", "text": "ALT", "x": 1.4975, "y": 0.205},
	{"kind": "toggles", "x": 1.17, "y": 0.09, "count": 9, "dx": 0.06, "size": 0.022},
	{"kind": "lamp", "name": "master_alarm", "color": "red", "x": 1.13, "y": 0.18, "w": 0.07, "h": 0.05},
	{"kind": "placard", "text": "MASTER ALARM", "x": 1.165, "y": 0.255},
	{"kind": "fdai", "x": 1.7, "y": 0.38, "r": 0.15},
	{"kind": "tape", "x": 1.43, "y": 0.22, "w": 0.035, "h": 0.3},
	{"kind": "tape", "x": 1.48, "y": 0.22, "w": 0.035, "h": 0.3},
	{"kind": "gauge", "x": 1.3, "y": 0.34, "r": 0.088, "value": 0.38},
	{"kind": "toggles", "x": 1.156, "y": 0.49, "count": 4, "dx": 0.065, "size": 0.019},
	{"kind": "gauge", "x": 1.24, "y": 0.61, "r": 0.045, "value": 0.45},
	{"kind": "gauge", "x": 1.35, "y": 0.61, "r": 0.045, "value": 0.3},
	{"kind": "gauge", "x": 1.46, "y": 0.61, "r": 0.045, "value": 0.7},
	{"kind": "gauge", "x": 1.57, "y": 0.61, "r": 0.045, "value": 0.5},
	{"kind": "placard", "text": "CABIN", "x": 1.24, "y": 0.675},
	{"kind": "placard", "text": "SUIT", "x": 1.35, "y": 0.675},
	{"kind": "placard", "text": "GLYCOL", "x": 1.46, "y": 0.675},
	{"kind": "placard", "text": "O2", "x": 1.57, "y": 0.675},
	{"kind": "knob", "x": 1.72, "y": 0.62, "r": 0.03},
	{"kind": "knob", "x": 1.81, "y": 0.62, "r": 0.03},
]

const PLATE_SIZE := Vector2(0.17, 0.104)
const IDENTITY: Array = [
	{"kind": "frame", "x": 0.004, "y": 0.004, "w": 0.162, "h": 0.096},
	{"kind": "placard", "text": "AQUARIUS", "x": 0.085, "y": 0.03, "size": 0.030},
	{"kind": "placard", "text": "LUNAR MODULE", "x": 0.085, "y": 0.06, "size": 0.015},
	{"kind": "placard", "text": "LM - 7", "x": 0.085, "y": 0.081, "size": 0.017},
]
const WINDOW: Array = [
	{"kind": "frame", "x": 0.004, "y": 0.004, "w": 0.162, "h": 0.096},
	{"kind": "placard", "text": "WINDOW", "x": 0.085, "y": 0.03, "size": 0.026},
	{"kind": "placard", "text": "SHADE LOCK", "x": 0.085, "y": 0.06, "size": 0.018},
	{"kind": "placard", "text": "OPEN    /    CLOSE", "x": 0.085, "y": 0.081, "size": 0.013},
]

const PILLAR_SIZE := Vector2(0.3, 0.68)
const PILLAR: Array = [
	{"kind": "block", "x": 0.02, "y": 0.02, "w": 0.26, "h": 0.64},
	{"kind": "placard", "text": "WATER QTY", "x": 0.15, "y": 0.048, "size": 0.02},
	{"kind": "placard", "text": "PART PRESS CO2", "x": 0.15, "y": 0.235},
	{"kind": "placard", "text": "CABIN TEMP", "x": 0.15, "y": 0.425},
	{"kind": "gauge", "x": 0.15, "y": 0.14, "r": 0.07, "field": "water_pct", "max": 100, "unit": "%"},
	{"kind": "gauge", "x": 0.15, "y": 0.33, "r": 0.07, "field": "co2_mmhg", "max": 20, "unit": "MM HG"},
	{"kind": "gauge", "x": 0.15, "y": 0.52, "r": 0.06, "field": "cabin_temp_c", "max": 100, "unit": "DEG F"},
	{"kind": "toggles", "x": 0.1, "y": 0.63, "count": 2, "dx": 0.1, "size": 0.018},
]

const BREAKERS_SIZE := Vector2(0.9, 0.7)
const BREAKERS: Array = [
	{"kind": "block", "x": 0.02, "y": 0.02, "w": 0.86, "h": 0.66},
	{"kind": "breakers", "x": 0.065, "y": 0.08, "cols": 15, "rows": 9, "dx": 0.055, "dy": 0.068, "r": 0.011},
	{"kind": "frame", "x": 0.035, "y": 0.045, "w": 0.2725, "h": 0.61},
	{"kind": "frame", "x": 0.3075, "y": 0.045, "w": 0.275, "h": 0.61},
	{"kind": "frame", "x": 0.5825, "y": 0.045, "w": 0.2775, "h": 0.61},
]

const ECS_SIZE := Vector2(0.62, 0.85)
const ECS: Array = [
	{"kind": "block", "x": 0.02, "y": 0.02, "w": 0.58, "h": 0.81},
	{"kind": "placard", "text": "ENVIRONMENTAL CONTROL", "x": 0.31, "y": 0.043, "size": 0.019},
	{"kind": "gauge", "x": 0.17, "y": 0.17, "r": 0.11, "field": "co2_mmhg", "max": 20, "unit": "MM HG"},
	{"kind": "placard", "text": "PART PRESS CO2", "x": 0.17, "y": 0.31},
	{"kind": "gauge", "x": 0.45, "y": 0.17, "r": 0.09, "field": "pressure_psi", "max": 10, "unit": "PSIA"},
	{"kind": "placard", "text": "CABIN PRESS", "x": 0.45, "y": 0.29},
	{"kind": "gauge", "x": 0.45, "y": 0.43, "r": 0.09, "field": "cabin_temp_c", "max": 100, "unit": "DEG F"},
	{"kind": "placard", "text": "CABIN TEMP", "x": 0.45, "y": 0.55},
	{"kind": "lamp", "name": "co2", "color": "amber", "x": 0.09, "y": 0.37, "w": 0.16, "h": 0.06},
	{"kind": "placard", "text": "HIGH CO2", "x": 0.17, "y": 0.457},
	{"kind": "placard", "text": "ECS CONTROL", "x": 0.322, "y": 0.615},
	{"kind": "placard", "text": "SUIT FAN     CABIN FAN     GLYCOL     WATER     OXYGEN", "x": 0.3, "y": 0.775, "size": 0.02},
	{"kind": "knob", "x": 0.17, "y": 0.56, "r": 0.05},
	{"kind": "toggles", "x": 0.1, "y": 0.7, "count": 5, "dx": 0.1, "size": 0.022},
]

const SIDE_CONSOLE_SIZE := Vector2(0.9, 0.24)
const SIDE_CONSOLE: Array = [
	{"kind": "block", "x": 0.02, "y": 0.02, "w": 0.86, "h": 0.2},
	{"kind": "toggles", "x": 0.08, "y": 0.09, "count": 7, "dx": 0.08, "size": 0.02},
	{"kind": "knob", "x": 0.72, "y": 0.12, "r": 0.035},
	{"kind": "knob", "x": 0.81, "y": 0.12, "r": 0.035},
]

const HATCH_SIZE := Vector2(0.84, 0.84)
const HATCH: Array = [
	{"kind": "hatch_disc", "x": 0.42, "y": 0.42, "r": 0.41},
	{"kind": "placard", "text": "DOCKING HATCH", "x": 0.42, "y": 0.297, "size": 0.025},
	{"kind": "placard", "text": "LM - 7", "x": 0.42, "y": 0.537, "size": 0.02},
]

const FRONT_HATCH_SIZE := Vector2(0.9, 0.58)
const FRONT_HATCH: Array = [{"kind": "hatch_door", "x": 0.03, "y": 0.03, "w": 0.84, "h": 0.52}]

const WALL_TILE_SIZE := Vector2(1.2, 1.2)
const WALL_TILE: Array = [{"kind": "wall"}]

static var _cache: Dictionary = {}


## The texture for a layout, painted once and shared.
static func texture(key: String, size_m: Vector2, layout: Array, background: Color = FACE) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var painter := Painter.new(size_m, PX_PER_M * SUPERSAMPLE, background)
	for element: Dictionary in layout:
		painter.draw(element)
	var image: Image = painter.image
	image.resize(ceili(size_m.x * PX_PER_M), ceili(size_m.y * PX_PER_M), Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	_cache[key] = result
	return result


static func lamp_color(name: String) -> Color:
	return UiStyle.WARNING_RED if name == "red" else UiStyle.CAUTION_AMBER


## A small prismatic diffuser with two pools of light from the paired bulbs.
static func lamp_diffuser() -> Texture2D:
	if _cache.has("diffuser"):
		return _cache["diffuser"]
	var image := Image.create_empty(128, 64, false, Image.FORMAT_RGB8)
	for row in image.get_height():
		var y: float = (row + 0.5) / 32.0 - 1.0
		for col in image.get_width():
			var x: float = (col + 0.5) / 64.0 - 1.0
			var dist := Vector2((absf(x) - 0.4) * 1.6, y)
			var light: float = 0.72 + 0.28 * exp(-dist.length_squared() * 1.65)
			var edge: float = 1.0 - 0.55 * smoothstep(0.87, 1.0, maxf(absf(x), absf(y)))
			var prism: float = 0.94 + cos(TAU * col / 9.0) * cos(TAU * row / 9.0) * 0.06
			image.set_pixel(col, row, Color.WHITE * (light * edge * prism))
	image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	_cache["diffuser"] = result
	return result


class Painter extends RefCounted:
	var image: Image
	var px_per_m: float
	var _font: FontFile
	var _glyphs: Dictionary = {}

	func _init(size_m: Vector2, pixels_per_m: float, background: Color) -> void:
		px_per_m = pixels_per_m
		image = Image.create_empty(ceili(size_m.x * px_per_m), ceili(size_m.y * px_per_m), false, Image.FORMAT_RGBA8)
		image.fill(background)
		_font = UiStyle.font(UiStyle.FONT_TITLE) as FontFile

	func draw(e: Dictionary) -> void:
		var x: float = e.get("x", 0.0)
		var y: float = e.get("y", 0.0)
		match str(e["kind"]):
			"block":
				rect(x, y, e["w"], e["h"], BLOCK)
				frame(x, y, e["w"], e["h"], LINE_M, SEAM)
			"frame":
				frame(x, y, e["w"], e["h"], LINE_M * 0.6, UiStyle.PLACARD_WHITE)
			"gauge":
				gauge(x, y, e["r"], e)
			"placard":
				text(x, y, e["text"], e.get("size", 0.016), INK)
			"fdai":
				fdai(x, y, e["r"])
			"tape":
				tape(x, y, e["w"], e["h"])
			"toggles":
				for i in int(e["count"]):
					toggle(x + i * float(e["dx"]), y, e["size"])
			"breakers":
				for row in int(e["rows"]):
					for col in int(e["cols"]):
						var cx: float = x + col * float(e["dx"])
						var cy: float = y + row * float(e["dy"])
						circle(cx, cy, float(e["r"]) * 1.5, BEZEL)
						var tags: Array[String] = ["AC", "DC", "ECS", "RCS", "INST", "HEAT", "CAB", "COMM", "VHF"]
						text(cx, cy - 0.024, tags[(row + col / 3) % tags.size()] + " " + str(col % 5 + 1), 0.011, INK)
			"lamps":
				for row in int(e["rows"]):
					for col in int(e["cols"]):
						var tint: String = "red" if row < 2 else "amber"
						var left: float = x + col * float(e["dx"])
						var top: float = y + row * float(e["dy"])
						lamp(left, top, e["w"], e["h"], tint)
						text(left + float(e["w"]) * 0.5, top + float(e["h"]) * 0.5,
							LEGENDS[row * int(e["cols"]) + col], 0.0115, Color("#957a64"))
			"lamp":
				lamp(x, y, e["w"], e["h"], e["color"])
			"button":
				rect(x, y, e["w"], e["h"], BEZEL)
				rect(x + LINE_M, y + LINE_M, float(e["w"]) - 2 * LINE_M, float(e["h"]) - 2 * LINE_M, METAL_DARK)
			"display":
				rect(x, y, e["w"], e["h"], UiStyle.INSTRUMENT_BLACK)
				frame(x, y, e["w"], e["h"], LINE_M, BEZEL)
			"knob":
				circle(x, y, e["r"], UiStyle.INSTRUMENT_BLACK)
				line(x, y, x, y - float(e["r"]) * 0.85, float(e["r"]) * 0.2, UiStyle.PLACARD_WHITE)
			"hatch_disc":
				hatch_disc(x, y, e["r"])
			"hatch_door":
				hatch_door(x, y, e["w"], e["h"])
			"scale":
				for i in 41:
					var len_m: float = 0.023 if i % 5 == 0 else 0.009
					var tick_y: float = 0.01 + i * 0.01
					rect(0.042 - len_m, tick_y, len_m, 0.0013, INK)
					if i % 10 == 0:
						text(0.012, tick_y, str(60 - i), 0.012, INK)
				rect(0.042, 0.01, 0.0012, 0.4, INK)
			"checklist":
				frame(0.014, 0.012, 0.136, 0.186, 0.001, BEZEL)
				text(0.082, 0.031, "APOLLO 13", 0.023, BEZEL)
				rect(0.019, 0.047, 0.126, 0.022, BEZEL)
				text(0.082, 0.058, "LM CHECKLIST", 0.015, INK)
				for i in 12:
					var line_y: float = 0.08 + i * 0.0085
					frame(0.023, line_y, 0.005, 0.005, 0.00065, SEAM)
					for j in 4:
						var width: float = 0.016 + 0.003 * cos(i * 3.0 + j)
						rect(0.035 + j * 0.027, line_y, width, 0.0014, SEAM)
				text(0.082, 0.19, "AQUARIUS", 0.009, BEZEL)
			"wall":
				wall()

	## Stamp the bundled font into the baked albedo. Text and dials use the same
	## mip levels, so even hundreds of legends remain steady during a camera move.
	func text(x: float, y: float, words: String, height: float, ink: Color) -> void:
		if _font == null:
			return
		var em: int = maxi(8, roundi(height * px_per_m))
		var px := Vector2i(em, 0)
		var width: float = 0
		var glyphs: Array[int] = []
		for char: String in words:
			var g: int = _font.get_glyph_index(em, char.unicode_at(0), 0)
			glyphs.append(g)
			width += _font.get_glyph_advance(0, em, g).x
		var pen := Vector2(x * px_per_m - width * 0.5, y * px_per_m + em * 0.35)
		for g: int in glyphs:
			var key := Vector3i(em, g, int(ink.to_rgba32()))
			if not _glyphs.has(key):
				_font.render_glyph(0, px, g)
				var index := _font.get_glyph_texture_idx(0, px, g)
				if index < 0:
					pen.x += _font.get_glyph_advance(0, em, g).x
					continue
				var atlas: Image = _font.get_texture_image(0, px, index)
				var crop := Rect2i(_font.get_glyph_uv_rect(0, px, g))
				var glyph := atlas.get_region(crop)
				glyph.convert(Image.FORMAT_RGBA8)
				# Small, fixed alphabet. Reuse each coloured stamp across the panel.
				for row in glyph.get_height():
					for col in glyph.get_width():
						glyph.set_pixel(col, row, Color(ink, glyph.get_pixel(col, row).a))
				_glyphs[key] = glyph
			var stamp: Image = _glyphs[key]
			var offset: Vector2 = _font.get_glyph_offset(0, px, g)
			image.blend_rect(stamp, Rect2i(Vector2i.ZERO, stamp.get_size()), Vector2i((pen + offset).round()))
			pen.x += _font.get_glyph_advance(0, em, g).x

	func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
		var rx: int = roundi(x * px_per_m)
		var ry: int = roundi(y * px_per_m)
		var rw: int = maxi(roundi((x + w) * px_per_m) - rx, 1)
		var rh: int = maxi(roundi((y + h) * px_per_m) - ry, 1)
		image.fill_rect(Rect2i(rx, ry, rw, rh), color)

	func frame(x: float, y: float, w: float, h: float, t: float, color: Color) -> void:
		rect(x, y, w, t, color)
		rect(x, y + h - t, w, t, color)
		rect(x, y, t, h, color)
		rect(x + w - t, y, t, h, color)

	func circle(cx: float, cy: float, r: float, color: Color) -> void:
		ring(cx, cy, r, r, color)

	## Fills the band between radius r and r - thickness.
	func ring(cx: float, cy: float, r: float, thickness: float, color: Color) -> void:
		var pcx: float = cx * px_per_m
		var pcy: float = cy * px_per_m
		var outer: float = r * px_per_m
		var inner: float = maxf(r - thickness, 0.0) * px_per_m
		for row in range(floori(pcy - outer), ceili(pcy + outer) + 1):
			var dy: float = row + 0.5 - pcy
			if absf(dy) > outer:
				continue
			var half_outer: float = sqrt(outer * outer - dy * dy)
			if absf(dy) >= inner:
				_span(pcx - half_outer, pcx + half_outer, row, color)
			else:
				var half_inner: float = sqrt(inner * inner - dy * dy)
				_span(pcx - half_outer, pcx - half_inner, row, color)
				_span(pcx + half_inner, pcx + half_outer, row, color)

	func line(x0: float, y0: float, x1: float, y1: float, width: float, color: Color) -> void:
		var length_px: float = Vector2(x1 - x0, y1 - y0).length() * px_per_m
		var steps: int = maxi(ceili(length_px / maxf(width * px_per_m * 0.5, 1.0)), 1)
		for i in steps + 1:
			var t: float = float(i) / steps
			circle(lerpf(x0, x1, t), lerpf(y0, y1, t), width * 0.5, color)

	func gauge(cx: float, cy: float, r: float, spec: Dictionary) -> void:
		circle(cx, cy, r * 1.05, SEAM)
		circle(cx, cy, r, BEZEL)
		circle(cx, cy, r * GAUGE_FACE, UiStyle.INSTRUMENT_BLACK)
		ring(cx, cy, r * 0.82, r * 0.013, METAL_DARK)
		var steps: int = (GAUGE_TICKS - 1) * 4
		var maximum: int = spec.get("max", 100)
		for i in steps + 1:
			var angle: float = deg_to_rad(GAUGE_START_DEG + GAUGE_SWEEP_DEG * i / steps)
			var direction := Vector2(cos(angle), sin(angle))
			var major: bool = i % 4 == 0
			var a: float = GAUGE_TICK_IN if major else 0.715
			var caution: bool = spec.get("field", "") == "co2_mmhg" and float(maximum) * i / steps >= Tuning.CO2_ALARM_MMHG
			var tint: Color = NEEDLE if caution else INK
			line(cx + direction.x * r * a, cy + direction.y * r * a,
				cx + direction.x * r * GAUGE_TICK_OUT, cy + direction.y * r * GAUGE_TICK_OUT,
				r * GAUGE_TICK_WIDTH * (1.0 if major else 0.43), tint)
			if i % 8 == 0:
				text(cx + direction.x * r * 0.48, cy + direction.y * r * 0.48,
					str(roundi(float(maximum) * i / steps)), r * 0.16, INK)
		text(cx, cy + 0.37 * r, spec.get("unit", "%"), 0.145 * r, METAL)
		if spec.has("value"):
			var needle: float = deg_to_rad(GAUGE_START_DEG + GAUGE_SWEEP_DEG * float(spec["value"]))
			line(cx, cy, cx + cos(needle) * r * GAUGE_NEEDLE, cy + sin(needle) * r * GAUGE_NEEDLE,
				r * GAUGE_NEEDLE_WIDTH, INK)
		circle(cx, cy, r * GAUGE_CAP, METAL_DARK)

	## Attitude ball with longitude meridians, pitch ladder, fixed index and bank scale.
	func fdai(cx: float, cy: float, r: float) -> void:
		circle(cx, cy, r * 1.04, SEAM)
		circle(cx, cy, r, BEZEL)
		var ball: float = r * FDAI_BALL
		circle(cx, cy, ball, FDAI_GROUND)
		var pcx: float = cx * px_per_m
		var pcy: float = cy * px_per_m
		var pball: float = ball * px_per_m
		for row in range(floori(pcy - pball), ceili(pcy + pball)):
			var dy: float = row + 0.5 - pcy
			if absf(dy) > pball:
				continue
			var half: float = sqrt(pball * pball - dy * dy)
			var ink: Color = FDAI_GROUND if dy < 0.0 else FDAI_SKY
			if dy < 0:
				_span(pcx - half, pcx + half, row, FDAI_SKY)
			for m in range(-5, 6):
				var col: float = pcx + sin(deg_to_rad(m * 15.0)) * half
				_span(col - 0.65, col + 0.65, row, ink)
		for i in range(-8, 9):
			var y: float = sin(deg_to_rad(i * 10.0)) * ball
			var w: float = sqrt(ball * ball - y * y)
			var ink: Color = FDAI_GROUND if i < 0 else FDAI_SKY
			rect(cx - w, cy + y - 0.0006, 2.0 * w, 0.0012, ink)
			if i % 2 == 0 and absi(i) < 7 and i != 0:
				for side: float in [-1.0, 1.0]:
					var tx: float = cx + side * w * 0.49
					rect(tx - 0.009, cy + y - 0.008, 0.018, 0.016, ink)
					text(tx, cy + y, str(absi(i) * 10), 0.014, FDAI_SKY if i < 0 else FDAI_GROUND)
		for i in 72:
			var d := Vector2.from_angle(TAU * i / 72.0) * r
			var from: float = 0.83 if i % 3 == 0 else 0.875
			line(cx + from * d.x, cy + from * d.y, cx + 0.92 * d.x, cy + 0.92 * d.y, 0.002, INK)
		for side: float in [-1.0, 1.0]:
			rect(cx + ball * side * 0.38 - ball * 0.18, cy - LINE_M, ball * 0.36, LINE_M * 2, NEEDLE)
		ring(cx, cy, ball * 0.1, LINE_M, NEEDLE)

	func tape(x: float, y: float, w: float, h: float) -> void:
		rect(x, y, w, h, UiStyle.INSTRUMENT_BLACK)
		var ticks: int = 40
		for i in ticks + 1:
			var long_tick: bool = i % 5 == 0
			rect(x, y + h * i / ticks - LINE_M * 0.3, w * (0.45 if long_tick else 0.21), LINE_M * 0.48, INK)
			if long_tick:
				text(x + w * 0.7, y + h * i / ticks, str((ticks - i) / 5 * 10), 0.013, INK)
		rect(x + w * 0.55, y + h * 0.42, w * 0.45, h * 0.023, NEEDLE)

	func toggle(cx: float, cy: float, size: float) -> void:
		circle(cx, cy, size * 0.72, BEZEL)
		text(cx, cy - size * 1.53, "ON", 0.011, INK)
		text(cx, cy + size * 1.65, "OFF", 0.011, INK)

	## An unlit caution or warning lamp window; the cabin adds the glow on top when it's lit.
	func lamp(x: float, y: float, w: float, h: float, tint: String) -> void:
		rect(x, y, w, h, BEZEL)
		rect(x + LINE_M, y + LINE_M, w - 2 * LINE_M, h - 2 * LINE_M, RED_UNLIT if tint == "red" else AMBER_UNLIT)

	## The overhead docking hatch: a dished door inside a latch ring, with a central handle.
	func hatch_disc(cx: float, cy: float, r: float) -> void:
		circle(cx, cy, r, BEZEL)
		circle(cx, cy, r * 0.9, WALL_ALT)
		ring(cx, cy, r * 0.9, r * 0.025, SEAM)
		ring(cx, cy, r * 0.55, r * 0.02, WALL_SEAM)
		for i in 12:
			var angle: float = TAU * (i + 0.5) / 12.0
			var latch := Vector2(cx + cos(angle) * r * 0.95, cy + sin(angle) * r * 0.95)
			circle(latch.x, latch.y, r * 0.04, METAL_DARK)
		circle(cx, cy, r * 0.16, BEZEL)
		rect(cx - r * 0.42, cy - r * 0.045, r * 0.84, r * 0.09, METAL_DARK)
		circle(cx - r * 0.42, cy, r * 0.06, METAL_DARK)
		circle(cx + r * 0.42, cy, r * 0.06, METAL_DARK)

	func hatch_door(x: float, y: float, w: float, h: float) -> void:
		rect(x, y, w, h, WALL_ALT)
		frame(x, y, w, h, LINE_M * 2.0, SEAM)
		frame(x + w * 0.04, y + h * 0.06, w * 0.92, h * 0.88, LINE_M, SEAM)
		rect(x + w * 0.42, y + h * 0.44, w * 0.16, h * 0.08, METAL)
		rect(x + w * 0.02, y + h * 0.2, w * 0.03, h * 0.12, METAL_DARK)
		rect(x + w * 0.02, y + h * 0.68, w * 0.03, h * 0.12, METAL_DARK)

	## Grey-green wall in large panels with offset seams, so it doesn't read as tiles. Tiles seamlessly.
	func wall() -> void:
		var tile: Vector2 = Vector2(image.get_width(), image.get_height()) / px_per_m
		var half_x: float = tile.x * 0.5
		var left_split: float = tile.y * 0.4
		var right_split: float = tile.y * 0.75
		rect(0.0, left_split, half_x, tile.y - left_split, WALL_ALT)
		rect(half_x, 0.0, half_x, right_split, WALL_ALT)
		for seam_x: float in [0.0, half_x]:
			rect(seam_x - LINE_M * 0.5, 0.0, LINE_M, tile.y, WALL_SEAM)
		rect(0.0, left_split - LINE_M * 0.5, half_x, LINE_M, WALL_SEAM)
		rect(half_x, right_split - LINE_M * 0.5, half_x, LINE_M, WALL_SEAM)
		rect(0.0, -LINE_M * 0.5, tile.x, LINE_M, WALL_SEAM)
		for i in 8:
			var along: float = (i + 0.5) * tile.y / 8.0
			circle(LINE_M * 3.0, along, LINE_M * 0.8, WALL_SEAM)
			circle(half_x + LINE_M * 3.0, along, LINE_M * 0.8, WALL_SEAM)

	func _span(x0: float, x1: float, row: int, color: Color) -> void:
		var a: int = roundi(x0)
		var b: int = roundi(x1)
		if b > a and row >= 0 and row < image.get_height():
			image.fill_rect(Rect2i(a, row, b - a, 1), color)
