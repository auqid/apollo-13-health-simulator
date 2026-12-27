extends RefCounted
## Physical controls and live instruments. Most parts are static and share
## draw calls. Only the pointers and mission clock need to change.

const Hardware := preload("res://scenes/cabin/hardware.gd")
const PanelArt := preload("res://scenes/cabin/panel_art.gd")
const SimState := preload("res://sim/sim_state.gd")
const UiStyle := preload("res://scenes/ui/ui_style.gd")

var _clock: Label3D
var _pointers: Array[Meter] = []


class Meter extends RefCounted:
	var pivot: Node3D
	var field: String
	var maximum: float


func update(state: SimState) -> void:
	if state == null:
		return
	if _clock != null:
		var reading: String = UiStyle.format_get(state.time.current_get)
		if _clock.text != reading:
			_clock.text = reading
	for meter in _pointers:
		var value: float = state.env.get(meter.field)
		if meter.field == "cabin_temp_c":
			value = value * 1.8 + 32.0
		var fraction: float = clampf(value / meter.maximum, 0.0, 1.0)
		var angle: float = PanelArt.GAUGE_START_DEG + fraction * PanelArt.GAUGE_SWEEP_DEG
		meter.pivot.rotation.z = -deg_to_rad(angle)


func install(parts: Hardware, panel: MeshInstance3D, size: Vector2, element: Dictionary) -> void:
	var pos := Vector3(float(element["x"]) - size.x * 0.5, size.y * 0.5 - float(element["y"]), 0.0)
	var kind: String = element["kind"]
	var w: float = element.get("w", 0.0)
	var h: float = element.get("h", 0.0)
	var r: float = element.get("r", 0.0)
	parts.frame = panel.transform.translated_local(pos)
	match kind:
		"gauge", "fdai":
			parts.ring(Vector3.BACK * 0.004, r * 1.03, Hardware.BLACK, kind == "fdai")
			parts.ring(Vector3.BACK * 0.007, r * (0.955 if kind == "fdai" else 0.883), Hardware.STEEL, true)
			parts.lens(Vector3.BACK * 0.009, r * (0.93 if kind == "fdai" else 0.85))
			if kind == "gauge":
				parts.stud(Vector3.BACK * 0.005, r * 0.09, 0.012, Hardware.STEEL)
			for side: float in [-1.0, 1.0]:
				for top: float in [-1.0, 1.0]:
					parts.screw(Vector3(0.8 * side, top * 0.8, 0.0) * r, minf(0.006, r * 0.06))
			if element.has("field"):
				_pointer(panel, pos, r, element["field"], element["max"])
		"block":
			_border(parts, w, h, 0.004, 0.006, Hardware.BLACK)
			for x: float in [0.012, w - 0.012]:
				for y: float in [0.012, h - 0.012]:
					parts.screw(Vector3(x, -y, 0.0))
		"display":
			_border(parts, w, h, 0.007, 0.018, Hardware.BLACK)
			_clock = Label3D.new()
			_clock.text = "000:00:00"
			_clock.font = UiStyle.font(UiStyle.FONT_TITLE, true)
			_clock.font_size = 64
			_clock.pixel_size = 0.00076
			_clock.modulate = Color(1.6, 0.82, 0.42)
			_clock.outline_size = 0
			_clock.position = pos + Vector3(w * 0.5, -h * 0.5, 0.003)
			_clock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			panel.add_child(_clock)
		"tape", "lamp":
			_border(parts, w, h, 0.004, 0.012, Hardware.BLACK)
		"lamps":
			for row in int(element["rows"]):
				for col in int(element["cols"]):
					var offset := Vector3(col * float(element["dx"]), -row * float(element["dy"]), 0.0)
					parts.frame = panel.transform.translated_local(pos + offset)
					_border(parts, w, h, 0.004, 0.009, Hardware.BLACK)
		"button":
			_border(parts, w, h, 0.006, 0.018, Hardware.BLACK)
			parts.block(Vector3(w / 2.0, -h / 2.0, 0.006), Vector3(w - 0.014, h - 0.014, 0.013), Hardware.RED)
		"knob":
			parts.stud(Vector3.BACK * 0.015, r, 0.03, Hardware.BLACK, Hardware.Finish.PAINT)
			parts.ring(Vector3.BACK * 0.028, r, Hardware.BLACK)
			for i in 24:
				var radial := Basis(Vector3.BACK, TAU * i / 24)
				parts.block(radial.x * r * 0.96 + Vector3.BACK * 0.019, Vector3(r * 0.11, 0.0024, 0.022),
					Hardware.ENAMEL, Hardware.Finish.ALLOY, radial)
			parts.block(Vector3(0.0, r * 0.39, 0.031), Vector3(r * 0.13, r * 0.8, 0.003), Hardware.IVORY)
		"toggles":
			_toggle_row(parts, element)
		"breakers":
			_breakers(parts, element)
		"hatch_disc":
			_hatch(parts, r)
	parts.frame = Transform3D.IDENTITY


func _pointer(panel: MeshInstance3D, pos: Vector3, r: float, key: String, maximum: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos + Vector3.BACK * 0.005
	panel.add_child(pivot)
	var needle := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(r * 0.8, r * 0.05, 0.003)
	needle.mesh = mesh
	needle.position.x = r * 0.31
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Hardware.IVORY
	mat.emission_enabled = true
	mat.emission = Hardware.IVORY
	mat.emission_energy_multiplier = 0.25
	needle.material_override = mat
	pivot.add_child(needle)
	var meter := Meter.new()
	meter.pivot = pivot
	meter.field = key
	meter.maximum = maximum
	_pointers.append(meter)


func _toggle_row(parts: Hardware, e: Dictionary) -> void:
	var dx: float = e["dx"]
	var size: float = e["size"]
	for col in int(e["count"]):
		var at := Vector3(col * dx, 0, 0.005)
		var sign_y: float = 1.0 if col % 3 == 1 else -1.0
		var tilt := Basis(Vector3.RIGHT, sign_y * 0.58)
		parts.stud(at, size * 0.55, 0.01, Hardware.STEEL, Hardware.Finish.ALLOY, Basis.IDENTITY, Hardware.Shape.SCREW)
		parts.stud(at + Vector3.BACK * 0.004, size * 0.37, 0.005, Hardware.BLACK)
		parts.stud(at + tilt.z * size, size * 0.15, size * 1.9, Hardware.IVORY, Hardware.Finish.ALLOY, tilt)
		parts.stud(at + tilt.z * size * 1.7, size * 0.21, size * 0.61, Hardware.STEEL, Hardware.Finish.ALLOY, tilt)
		parts.stud(at + tilt.z * size * 1.97, size * 0.22, size * 0.12, Hardware.IVORY, Hardware.Finish.PAINT, tilt)
		if col % 3 == 0:
			parts.guard(at - Vector3(dx * 0.48, 0.0, 0.005), size * 2.7, 0.043, 0.0035, Hardware.STEEL, PI / 2)


func _breakers(parts: Hardware, e: Dictionary) -> void:
	var r: float = e["r"]
	for row in int(e["rows"]):
		for col in int(e["cols"]):
			var at := Vector3(col * float(e["dx"]), -row * float(e["dy"]), 0)
			var pulled: bool = (row * 7 + col * 3) % 10 < 2
			var height: float = 0.025 if pulled else 0.014
			parts.stud(at + Vector3.BACK * 0.003, r * 1.22, 0.006, Hardware.STEEL,
				Hardware.Finish.ALLOY, Basis.IDENTITY, Hardware.Shape.SCREW)
			if pulled:
				parts.stud(at + Vector3.BACK * 0.01, r * 0.85, 0.015, Hardware.IVORY)
			parts.stud(at + Vector3.BACK * height, r, 0.018, Hardware.BLACK,
				Hardware.Finish.PAINT, Basis.IDENTITY, Hardware.Shape.SCREW)


func _border(parts: Hardware, w: float, h: float, t: float, d: float, color: Color) -> void:
	for x: float in [0.0, w]:
		parts.block(Vector3(x, -h * 0.5, d * 0.5), Vector3(t, h, d), color)
	for y: float in [0.0, h]:
		parts.block(Vector3(w * 0.5, -y, d * 0.5), Vector3(w + t, t, d), color)


func _hatch(parts: Hardware, r: float) -> void:
	parts.ring(Vector3.BACK * 0.012, r, Hardware.BLACK, true)
	parts.ring(Vector3.BACK * 0.01, r * 0.88, Hardware.STEEL, true)
	parts.ring(Vector3.BACK * 0.009, r * 0.54, Hardware.ENAMEL, true)
	for i in 12:
		var angle: float = TAU * (i + 0.5) / 12.0
		var radial := Basis(Vector3.BACK, angle)
		var point := radial.x * r * 0.94
		parts.block(point + Vector3.BACK * 0.025, Vector3(0.073, 0.044, 0.04),
			Hardware.STEEL, Hardware.Finish.ALLOY, radial)
		parts.screw(point + Vector3.BACK * 0.045, 0.012)
		parts.block(radial.x * r * 0.707 + Vector3.BACK * 0.004,
			Vector3(0.125, 0.022, 0.014), Hardware.ENAMEL, Hardware.Finish.ALLOY, radial)
	parts.stud(Vector3.BACK * 0.014, 0.075, 0.03, Hardware.BLACK)
	parts.guard(Vector3.ZERO, 0.337, 0.073, 0.018, Hardware.RED)
	parts.guard(Vector3(0.0, -0.278, 0.0), 0.128, 0.046, 0.008, Hardware.IVORY)
