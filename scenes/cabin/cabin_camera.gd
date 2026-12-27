extends Camera3D
## First-person cabin camera: eases between named presets and adds a gentle zero-g drift.
## The effects add shivering on top through shake_rotation.

const Tuning := preload("res://sim/tuning.gd")
const MIN_FOV := 25.0
const WHEEL_STEP_DEG := 5.0
const PAN_LIMIT_RAD := Vector2(1.3, 1.0)
const RESPONSE_S := 0.085

## Extra rotation in radians (pitch, yaw, roll), set by the effects every frame.
var shake_rotation := Vector3.ZERO
## How far the camera has eased forward from its preset, for a slow push-in during cutscenes.
var dolly_m: float = 0.0
## Seconds since the last jolt, or below 0 when there is none.
var _jolt_s: float = -1.0
var preset: String = ""
## Preset name -> Transform3D
var _presets: Dictionary = {}
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _blend: float = 1.0
var _time_s: float = 0.0
var _dragging: bool = false
var _pan := Vector2.ZERO
var _pan_target := Vector2.ZERO
var _default_fov: float = 60.0
var _lens: float = 60.0


func setup(presets: Dictionary, start: String) -> void:
	_default_fov = fov
	_presets = presets
	go_to(start, true)


func preset_names() -> PackedStringArray:
	return PackedStringArray(_presets.keys())


## Moves to a preset over Tuning.CAMERA_MOVE_S, or at once.
func go_to(preset_name: String, instant: bool = false) -> void:
	if not _presets.has(preset_name):
		push_warning("No camera preset '%s'" % preset_name)
		return
	preset = preset_name
	reset_look(instant)
	_from = _base()
	_to = _presets[preset_name]
	_blend = 0.0
	if instant:
		_from = _to
		_blend = 1.0
	_apply()


func reset_look(instant: bool = false) -> void:
	_dragging = false
	_pan_target = Vector2.ZERO
	_lens = _default_fov
	if instant:
		_pan = _pan_target
		fov = _lens


## Only unclaimed mouse input reaches the cabin. Moving the camera never locks
## the pointer, so the player can reach the toolbar without a mode switch.
func _unhandled_input(event: InputEvent) -> void:
	if not current or Engine.is_editor_hint() or get_tree().paused:
		return
	var director := get_node_or_null("/root/Director")
	if director == null or director.get("phase") != "timeskip" or director.get("debug_visible"):
		_dragging = false
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = event.pressed
				if event.double_click:
					reset_look()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if not event.pressed:
					return
				var direction: float = -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				_lens = clampf(_lens + direction * WHEEL_STEP_DEG * event.factor, MIN_FOV, _default_fov)
			_:
				return
	elif event is InputEventMouseMotion and _dragging:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_dragging = false
			return
		var radians_per_pixel: float = deg_to_rad(fov) / get_viewport().get_visible_rect().size.y
		_pan_target = (_pan_target + event.relative * radians_per_pixel).clamp(-PAN_LIMIT_RAD, PAN_LIMIT_RAD)
	elif event is InputEventMagnifyGesture and event.factor > 0.0:
		_lens = clampf(_lens / event.factor, MIN_FOV, _default_fov)
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_dragging = false


## A single hard knock that dies away, like the bang of the oxygen tank.
func jolt() -> void:
	_jolt_s = 0.0


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time_s += delta
	var ease_weight: float = 1.0 - exp(-delta / RESPONSE_S)
	_pan = _pan.lerp(_pan_target, ease_weight)
	if not is_equal_approx(fov, _lens):
		fov = lerpf(fov, _lens, ease_weight)
	_blend = minf(_blend + delta / Tuning.CAMERA_MOVE_S, 1.0)
	if _jolt_s >= 0.0:
		_jolt_s += delta
		if _jolt_s > Tuning.CAMERA_JOLT_S:
			_jolt_s = -1.0
	_apply()


func _base() -> Transform3D:
	return _from.interpolate_with(_to, smoothstep(0.0, 1.0, _blend))


func _apply() -> void:
	var drift_position := Vector3(_wave(0), _wave(1), _wave(2)) * Tuning.CAMERA_DRIFT_M
	var drift_rotation := Vector3(_wave(3), _wave(4), _wave(5)) * deg_to_rad(Tuning.CAMERA_DRIFT_DEG)
	var push := Vector3(0.0, 0.0, -dolly_m)
	var look := Basis.from_euler(Vector3(_pan.y, _pan.x, 0.0))
	transform = _base() * Transform3D(look * Basis.from_euler(drift_rotation + shake_rotation + _jolt()), drift_position + push)


## The jolt's rotation: a quick swing on each axis that fades over CAMERA_JOLT_S.
func _jolt() -> Vector3:
	if _jolt_s < 0.0:
		return Vector3.ZERO
	var fade: float = exp(-_jolt_s / (Tuning.CAMERA_JOLT_S * 0.25))
	var swing := Vector3(sin(_jolt_s * 31.0), sin(_jolt_s * 23.0 + 1.3), sin(_jolt_s * 17.0 + 2.1))
	return swing * fade * Tuning.CAMERA_JOLT_RAD


## One slow sine per drift channel, each with its own period and phase.
func _wave(channel: int) -> float:
	var period_s: float = Tuning.CAMERA_DRIFT_PERIODS_S[channel]
	return sin(TAU * _time_s / period_s + channel)
