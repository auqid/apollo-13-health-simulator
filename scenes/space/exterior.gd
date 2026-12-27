extends Node3D
## The exterior shots and the mission map. The cabin hides while this camera is current.
## A shot is a camera move plus an action, both driven by t from 0 to 1 across the shot, so the
## same t always draws the same frame: the explosion, the move into the lifeboat, the PC+2 burn,
## the Service Module and Aquarius jettisons, the plasma of reentry, the parachutes and the splash.

const Tuning := preload("res://sim/tuning.gd")
const Bodies := preload("res://scenes/space/bodies.gd")
const MapPath := preload("res://scenes/space/map_path.gd")
const Spacecraft := preload("res://scenes/space/spacecraft.gd")
const SpaceMesh := preload("res://scenes/space/space_mesh.gd")
const PuffCloud := preload("res://fx/puff_cloud.gd")
const UiStyle := preload("res://scenes/ui/ui_style.gd")

const ENTRY_SHADER := "res://scenes/space/entry.gdshader"
const PLOT_SHADER := "res://scenes/space/plot.gdshader"
const CANOPY_SHADER := "res://scenes/space/canopy.gdshader"
const PACIFIC_SHADER := "res://scenes/space/pacific.gdshader"
const OCEAN_SHADER := "res://scenes/space/ocean.gdshader"
const GLOW_SHADER := "res://fx/soft_glow.gdshader"
const PLUME_SHADER := "res://fx/plume.gdshader"
const PLUME_LENGTH := 11.0
const DESCENT_PLUME_SHADER := "res://scenes/space/descent_plume.gdshader"
const EXHAUST_HALF_SIZE := Vector3(4.4, 4.4, 6.0)
const GROUP := "exterior"
const MOVES: Array[String] = ["orbit", "push_in", "pan", "bay"]
const DESCENT: Array[String] = ["plasma", "parachute", "splash"]
## The middle of the docked stack, which the wide shots circle.
const FOCUS := Vector3(0.0, 0.0, 2.8)
## When the oxygen tank bursts in the explosion shot, as a share of the shot.
const BURST_T := 0.12
## Where the Sector 4 panel ends up, and how far it has turned, by the end of the explosion shot.
const PANEL_FLIGHT := Vector3(15.0, 4.5, -7.0)
const PANEL_TUMBLE := Vector3(1.6, 0.7, 2.6)
const DEBRIS_COUNT := 37
## Parachutes at about real size: three 25 m mains on long lines, two small drogues.
const MAIN_RADIUS := 12.5
const MAIN_LINES := 34.0
const MAIN_SPLAY := 0.42
const DROGUE_RADIUS := 2.4
const DROGUE_LINES := 16.0
const RISER := 8.0
const CAPSULE_TOP := 3.45
## Height of the capsule's heat shield above the sea across the descent, then afloat with its
## base about a metre under the water.
const DESCENT_FROM_M := 140.0
const DESCENT_TO_M := 2.5
const FLOAT_HEIGHT := -0.9
const SPLASH_DIP := -1.7
## When Odyssey meets the water in the splash shot.
const SPLASH_T := 0.12
## After splashdown the crew lets the mains go. They slump downwind over this share of the shot,
## lose their splay, and lie flat on the sea side by side, a little crumpled.
const CHUTE_FALL_T := 0.45
const CHUTE_DOWNWIND := Vector3(-0.95, 0.0, -0.3)
const CHUTE_DRIFT_M := 22.0
const CHUTE_SPREAD_M := 9.0
const CHUTE_SINK_M := 2.20
const CHUTE_SLACK := 0.35
const CHUTE_FLAT := 0.06
const CHUTE_LYING_SCALE := 0.51
## A big sea that fades into haze, with a fine enough grid near the camera for the swell.
const OCEAN_SIZE_M := 4000.0
const OCEAN_GRID := 320
## Reentry: which way Odyssey is moving in the plasma shot (down and across the frame), and the
## size of the Earth beneath it.
const ENTRY_HEADING := Vector3(-0.8, -0.45, 0.4)
const PLASMA_EARTH_RADIUS := 260.0
const MAP_REVEAL_S := 1.6
const MAP_PULSE_HZ := 0.8
const SWAY_RAD := 0.0025
const SWAY_PERIODS_S := Vector3(7.3, 9.1, 11.7)

const MARKER := UiStyle.SENSOR_TEAL
const PATH_DIM := Color(0.85, 0.86, 0.84, 0.35)
const PATH_DONE := Color(0.92, 0.92, 0.9)
const OXYGEN := Color(0.93, 0.96, 1.0)
const PLASMA := Color(1.0, 0.5, 0.16)
const WAKE := Color(1.0, 0.38, 0.22)
const PLUME := Color(1.0, 0.78, 0.5)
const SPRAY := Color(0.94, 0.97, 1.0)
const SEA_HAZE := Color(0.7, 0.78, 0.87)
const CANOPY_ORANGE := Color(0.93, 0.36, 0.12)
const CANOPY_WHITE := Color(0.95, 0.94, 0.9)

var _camera: Camera3D
var _world: WorldEnvironment
var _space_env: Environment
var _day_env: Environment
var _sun: DirectionalLight3D
var _earthshine: DirectionalLight3D
var _stack: Node3D
var _craft: Spacecraft
var _scenic_earth: Node3D
var _scenic_moon: Node3D
var _earth_basis := Basis.IDENTITY
var _move: String = "orbit"
var _action: String = ""
var _showing: bool = false
var _sway_s: float = 0.0
# Explosion and lifeboat
var _flash: OmniLight3D
var _flash_glow: MeshInstance3D
var _o2_burst: PuffCloud
var _o2_vent: PuffCloud
var _o2_haze: PuffCloud
var _debris: Array[MeshInstance3D] = []
var _debris_dir: PackedVector3Array = []
var _debris_spin: PackedVector3Array = []
var _debris_speed: PackedFloat32Array = []
# Burn and jettisons
var _plume: MeshInstance3D
var _plume_material: ShaderMaterial
var _plume_glow: MeshInstance3D
var _exhaust: MeshInstance3D
var _exhaust_material: ShaderMaterial
var _engine_light: OmniLight3D
var _rcs_puffs: PuffCloud
var _tunnel_puff: PuffCloud
# Reentry, parachutes and splash
var _entry: Node3D
var _capsule: Node3D
var _heat_shield: StandardMaterial3D
var _capsule_windows: Array[StandardMaterial3D] = []
var _shock: MeshInstance3D
var _shock_material: ShaderMaterial
var _sheath: PuffCloud
var _wake: PuffCloud
var _bow_glow: MeshInstance3D
var _chutes: Node3D
var _mains: Array[Node3D] = []
var _main_leans: Array[Basis] = []
var _drogues: Array[Node3D] = []
var _riser: MeshInstance3D
var _silk: ShaderMaterial
var _ocean: MeshInstance3D
var _spray: PuffCloud
var _drops: MultiMeshInstance3D
var _drop_shader: ShaderMaterial
var _water: ShaderMaterial
# Map
var _map: Node3D
var _marker: MeshInstance3D
var _marker_halo: MeshInstance3D
var _path_full: MeshInstance3D
var _path_done: MeshInstance3D
var _path_next: MeshInstance3D
var _waypoint: MeshInstance3D
var _leader: MeshInstance3D
var _next_label: Label3D
var _next_points := PackedVector3Array()
var _map_t: float = 0.0
var _drawn_steps: int = 0


func _ready() -> void:
	add_to_group(GROUP)
	build()
	hide_view()


func _process(delta: float) -> void:
	if not _showing:
		return
	_sway_s += delta
	if _map.visible:
		_animate_map(delta)


func build() -> void:
	if _camera != null:
		return
	_build_environments()
	_build_scenery()
	_stack = Node3D.new()
	add_child(_stack)
	_craft = Spacecraft.new(_stack)
	_build_explosion()
	_build_burn_and_jettisons()
	_build_entry()
	_build_map()
	_camera = Camera3D.new()
	_camera.fov = 45.0
	_camera.near = 0.1
	_camera.far = OCEAN_SIZE_M
	add_child(_camera)


## gear_down: Aquarius's landing gear deployed, as it was from GET 061:00 on.
func show_exterior(move: String, body: String, action: String = "", gear_down: bool = true) -> void:
	build()
	_craft.set_landing_gear(gear_down)
	_showing = true
	visible = true
	_move = move if move in MOVES else "orbit"
	_action = action
	var day: bool = action == "parachute" or action == "splash"
	_world.environment = _day_env if day else _space_env
	_map.visible = false
	_place_scenery(body, action)
	_light_for(action)
	_camera.fov = 50.0 if day else 45.0
	_camera.current = true
	set_progress(0.0)


## The free-return loop with the ship at get_h. The leg up to next_get_h is drawn in, in teal,
## and next_label marks where it ends.
func show_map(get_h: float, splashdown_h: float, next_get_h: float = -1.0, next_label: String = "") -> void:
	build()
	_showing = true
	visible = true
	_stack.visible = false
	_entry.visible = false
	_ocean.visible = false
	_spray.hide_all()
	if _drops != null:
		_drops.visible = false
	_scenic_earth.visible = false
	_scenic_moon.visible = false
	_map.visible = true
	_world.environment = _space_env
	_light_for("map")
	_camera.fov = 45.0
	_rebuild_path(get_h, splashdown_h, next_get_h if next_get_h > get_h else get_h)
	_marker.position = _map_point(MapPath.position(get_h, splashdown_h))
	_marker_halo.position = _marker.position
	_marker_halo.visible = true
	_next_label.text = next_label
	_next_label.visible = not next_label.is_empty() and next_get_h > get_h
	_waypoint.visible = _next_label.visible
	_leader.visible = _next_label.visible
	if _next_label.visible:
		# Put the callout outside the loop and clear of the Earth label on final approach.
		var target := _map_point(MapPath.position(next_get_h, splashdown_h))
		_waypoint.position = target
		var endpoint := Vector3(clampf(target.x, -7.0, 10.5), target.y, -5.1 if target.z <= 0.0 else 4.5)
		_leader.mesh = _lines(PackedVector3Array([target, endpoint]))
		_next_label.position = endpoint + Vector3(0.0, 0.0, signf(endpoint.z) * 0.55)
	_map_t = 0.0
	_animate_map(0.0)
	_camera.current = true


func set_progress(t: float) -> void:
	if _camera == null:
		return
	var amount: float = clampf(t, 0.0, 1.0)
	var view: Transform3D = camera_transform(_move, amount, _action)
	_camera.global_transform = view * Transform3D(Basis.from_euler(_shake(amount) + _sway()), Vector3.ZERO)
	_apply_action(amount)


func hide_view() -> void:
	_showing = false
	visible = false
	if _camera != null:
		_camera.current = false
	if _world != null:
		_world.environment = null


func is_showing() -> bool:
	return _showing


## Camera framing for a move. t goes from 0 to 1 over the shot.
static func camera_transform(move: String, t: float, action: String = "") -> Transform3D:
	var amount: float = clampf(t, 0.0, 1.0)
	var eased: float = smoothstep(0.0, 1.0, amount)
	var from: Vector3
	var aim: Vector3 = FOCUS
	var roll: float = 0.0
	if action == "explosion" or (action.is_empty() and move == "bay"):
		from = Vector3(18.0, 3.8, 12.5).lerp(Vector3(12.5, 4.0, 6.8), eased)
		aim = Vector3(0.0, 0.0, 2.8).lerp(Vector3(1.4, 0.2, 1.4), eased)
		roll = lerpf(-0.16, -0.24, amount)
	elif action == "lifeboat":
		from = Vector3(14.0, 4.4, 6.5).lerp(Vector3(5.6, 1.4, 8.6), eased)
		roll = lerpf(-0.24, -0.04, amount)
		aim = Vector3(2.0, 0.0, 1.8).lerp(Vector3(1.2, 0.1, 6.8), eased)
	elif action == "burn":
		from = Vector3(14.0, 4.0, 14.0).lerp(Vector3(12.0, 2.0, 19.0), eased)
		aim = Vector3(0.0, 0.0, 5.5).lerp(Vector3(0.0, 0.0, 10.5), eased)
		roll = lerpf(0.30, 0.08, amount)
	elif action == "sm_jettison":
		roll = lerpf(0.22, 0.08, amount)
		from = Vector3(-15.0, 4.5, 7.0).lerp(Vector3(-17.0, 3.2, -1.0), eased)
		aim = Vector3(0.0, 0.0, 1.5).lerp(Vector3(0.0, 0.0, -4.5), eased)
	elif action == "lm_jettison":
		roll = lerpf(-0.12, -0.30, amount)
		from = Vector3(15.0, 4.0, 5.5).lerp(Vector3(16.5, 3.2, 8.5), eased)
		aim = Vector3(0.0, 0.0, 6.5).lerp(Vector3(0.0, 0.0, 9.5), eased)
	elif action == "plasma":
		from = Vector3(6.0, 2.4, 11.0).lerp(Vector3(0.4, 0.4, 9.4), eased)
		aim = Vector3(1.2, 1.0, 0.0)
	elif action == "parachute":
		# Close on the drogues, then wider as the three mains open above.
		var height: float = descent_height(amount)
		var wide: float = smoothstep(0.32, 0.68, amount)
		from = Vector3(67.0, 0.0, 65.0) * lerpf(0.48, 1.0, wide)
		from.y = maxf(height - lerpf(2.0, 6.0, wide), 6.0)
		aim = Vector3(0.0, height + lerpf(11.7, 24.0, wide), 0.0)
	elif action == "splash":
		from = Vector3(15.0, 4.9, 12.0).lerp(Vector3(9.0, 2.5, 8.5), eased)
		aim = Vector3(0.0, 1.4, 0.0)
	else:
		match move:
			"push_in":
				from = Vector3(9.0, 4.0, 24.0).lerp(Vector3(4.8, 1.9, 12.5), eased)
				aim = Vector3(0.5, 0.0, 6.0)
			"pan":
				from = Vector3(lerpf(-14.0, 14.0, amount), 3.0, 17.0)
				aim = Vector3(lerpf(-2.0, 2.0, amount), 0.0, 3.0)
			_:
				var angle: float = lerpf(1.93, 1.12, amount)
				var radius: float = lerpf(23.0, 18.5, eased)
				roll = lerpf(-0.26, -0.12, amount)
				from = FOCUS + Vector3(sin(angle) * radius, lerpf(2.8, 5.1, amount), cos(angle) * radius)
	return Transform3D(Basis.looking_at(aim - from, Vector3.UP) * Basis(Vector3.BACK, roll), from)


## 0 while the Sector 4 panel is on the hull, 1 once it has blown clear. After the explosion
## shot it is long gone.
static func panel_travel(action: String, t: float) -> float:
	if action != "explosion":
		return 1.0
	var since: float = clampf((t - BURST_T) / (1.0 - BURST_T), 0.0, 1.0)
	return 1.0 - pow(1.0 - since, 2.5)


## How strong the oxygen cloud is: nothing before the burst, then full. On the lifeboat shot it is
## still there, thinning.
static func cloud_alpha(action: String, t: float) -> float:
	var amount: float = clampf(t, 0.0, 1.0)
	if action == "explosion":
		return smoothstep(BURST_T, BURST_T + 0.03, amount)
	if action == "lifeboat":
		return lerpf(1.0, 0.35, amount)
	return 0.0


## Warm-window glow, x for Odyssey and y for Aquarius. Odyssey goes dark after the explosion and
## Aquarius carries the crew until they move back for the reentry.
static func window_glow(action: String, t: float) -> Vector2:
	if action == "explosion":
		return Vector2(1.0, 0.0)
	if action == "lifeboat":
		var swap: float = smoothstep(0.12, 0.88, clampf(t, 0.0, 1.0))
		return Vector2(1.0 - swap, swap)
	if action == "lm_jettison":
		return Vector2(1.0, 0.0)
	return Vector2(0.0, 0.6)


## 0 before the sheath forms, 1 when the heat shield is wrapped in plasma.
static func plasma_strength(t: float) -> float:
	return smoothstep(0.08, 0.82, clampf(t, 0.0, 1.0))


## x is the drogue scale, y the main-canopy scale.
static func parachute_open(t: float) -> Vector2:
	var amount: float = clampf(t, 0.0, 1.0)
	var drogue: float = smoothstep(0.04, 0.24, amount) * (1.0 - smoothstep(0.38, 0.5, amount))
	var mains: float = smoothstep(0.38, 0.72, amount)
	return Vector2(drogue, mains)


## Height of the capsule's heat shield above the sea during the parachute shot.
static func descent_height(t: float) -> float:
	return lerpf(DESCENT_FROM_M, DESCENT_TO_M, clampf(t, 0.0, 1.0))


## 0 as the capsule reaches the water, 1 once it is floating.
static func splash_float(t: float) -> float:
	return smoothstep(0.18, 0.62, clampf(t, 0.0, 1.0))


## How far Odyssey and Aquarius have moved off the Service Module.
static func sm_separation(t: float) -> float:
	return smoothstep(0.08, 0.9, clampf(t, 0.0, 1.0))


## How far Aquarius has drifted off Odyssey. The puff of tunnel air is strongest at the start.
static func lm_separation(t: float) -> float:
	return smoothstep(0.06, 0.88, clampf(t, 0.0, 1.0))


static func lm_puff(t: float) -> float:
	var amount: float = clampf(t, 0.0, 1.0)
	return smoothstep(0.0, 0.12, amount) * (1.0 - smoothstep(0.22, 0.55, amount))


# --- Applying a shot ---

func _apply_action(t: float) -> void:
	var descent: bool = _action in DESCENT
	_stack.visible = not descent
	_entry.visible = descent
	_ocean.visible = _action == "parachute" or _action == "splash"
	if descent:
		_apply_descent(t)
		return
	_spray.hide_all()
	if _drops != null:
		_drops.visible = false
	_restack()
	_apply_damage(t)
	_apply_separation(t)
	_apply_burn(t)
	var glow: Vector2 = window_glow(_action, t)
	for material: StandardMaterial3D in _craft.cm_windows:
		material.emission_energy_multiplier = glow.x * 1.15
	for material: StandardMaterial3D in _craft.lm_windows:
		material.emission_energy_multiplier = glow.y * 2.2


func _restack() -> void:
	for ship: Node3D in [_craft.sm, _craft.odyssey, _craft.aquarius]:
		ship.visible = true
		ship.position = Vector3.ZERO
		ship.rotation = Vector3.ZERO


func _apply_damage(t: float) -> void:
	var exploding: bool = _action == "explosion"
	var travel: float = panel_travel(_action, t)
	var burst: bool = exploding and t >= BURST_T
	_craft.panel.visible = exploding
	_craft.bay.visible = not exploding or burst
	if exploding:
		var since: float = maxf(t - BURST_T, 0.0)
		_craft.panel.position = _craft.bay_center + PANEL_FLIGHT * travel
		_craft.panel.rotation = PANEL_TUMBLE * since
	for i in _debris.size():
		var piece: MeshInstance3D = _debris[i]
		piece.visible = burst
		if not burst:
			continue
		var since: float = t - BURST_T
		piece.position = _craft.bay_center + _debris_dir[i] * _debris_speed[i] * since
		piece.rotation = _debris_spin[i] * since
	var flash: float = 0.0
	if burst:
		flash = 1.0 - smoothstep(0.0, 0.07, t - BURST_T)
	_flash.visible = flash > 0.0
	_flash.light_energy = flash * 9.0
	_flash_glow.visible = flash > 0.0
	_flash_glow.scale = Vector3.ONE * lerpf(2.0, 7.0, 1.0 - flash)
	_flash_glow.set_instance_shader_parameter("puff_color", Color(1.0, 0.96, 0.9, flash * 0.9))
	var strength: float = cloud_alpha(_action, t)
	if exploding:
		_o2_burst.set_time(t, strength)
		_o2_vent.set_time(t, strength)
		_o2_haze.hide_all()
	elif _action == "lifeboat":
		_o2_burst.hide_all()
		_o2_vent.set_time(0.55 + t * 0.45, strength * 0.6)
		_o2_haze.set_time(t, strength)
	else:
		_o2_burst.hide_all()
		_o2_vent.hide_all()
		_o2_haze.hide_all()


func _apply_separation(t: float) -> void:
	_rcs_puffs.hide_all()
	_tunnel_puff.hide_all()
	if _action == "sm_jettison":
		var apart: float = sm_separation(t)
		_craft.odyssey.position = Vector3(0.0, 0.0, 7.0) * apart
		_craft.aquarius.position = _craft.odyssey.position
		# The Service Module drifts back and rolls, turning the open bay toward the camera.
		_craft.sm.position = Vector3(-0.4, 0.3, -5.0) * apart
		_craft.sm.rotation = Vector3(0.18, -0.12, PI) * apart
		_rcs_puffs.set_time(t)
	elif _action == "lm_jettison":
		_craft.sm.visible = false
		var apart: float = lm_separation(t)
		_craft.aquarius.position = Vector3(0.35, 0.15, 6.0) * apart
		_craft.aquarius.rotation = Vector3(0.12, 0.05, 0.3) * apart
		_tunnel_puff.set_time(t)


func _apply_burn(t: float) -> void:
	_exhaust.visible = false
	_engine_light.visible = false
	var burning: bool = _action == "burn"
	_plume.visible = burning
	_plume_glow.visible = burning
	if not burning:
		return
	var strength: float = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.865, 0.9, t))
	_plume_material.set_shader_parameter("strength", 0.26 * strength)
	_plume_glow.set_instance_shader_parameter("puff_color", Color(PLUME, 0.6 * strength))


func _apply_descent(t: float) -> void:
	_heat_shield.emission_energy_multiplier = 0.0
	_shock.visible = false
	_sheath.hide_all()
	_wake.hide_all()
	_bow_glow.visible = false
	_chutes.visible = false
	_spray.hide_all()
	if _drops != null:
		_drops.visible = false
	for glass: StandardMaterial3D in _capsule_windows:
		glass.emission_energy_multiplier = 0.0
	match _action:
		"plasma":
			_apply_plasma(t)
		"parachute":
			_apply_parachutes(t)
		"splash":
			_apply_splash(t)


func _apply_plasma(t: float) -> void:
	var strength: float = plasma_strength(t)
	_entry.position = Vector3.ZERO
	# Heat shield first into the air, which streams back past the apex into a glowing wake.
	_capsule.transform = Transform3D(SpaceMesh.along_y(-ENTRY_HEADING), Vector3.ZERO)
	_heat_shield.emission_energy_multiplier = strength * 4.0
	_shock.visible = _shock_material.shader != null
	_shock_material.set_shader_parameter("strength", strength)
	_shock_material.set_shader_parameter("progress", t)
	_sheath.set_time(t, strength)
	_wake.set_time(t, strength)
	_bow_glow.visible = strength > 0.01
	_bow_glow.scale = Vector3.ONE * lerpf(3.5, 9.0, strength)
	_bow_glow.set_instance_shader_parameter("puff_color", Color(1.0, 0.72, 0.45, 0.85 * strength))
	# The ground slides by underneath.
	_scenic_earth.basis = _earth_basis * Basis(Vector3.UP, t * 0.04)
	_scenic_earth.scale = Vector3.ONE * PLASMA_EARTH_RADIUS


func _apply_parachutes(t: float) -> void:
	var open: Vector2 = parachute_open(t)
	var height: float = descent_height(t)
	_entry.position = Vector3(0.0, height, 0.0)
	_place_hanging_capsule(t)
	_hang_chutes()
	for rig: Node3D in _drogues:
		rig.visible = open.x > 0.02
		rig.scale = Vector3(maxf(open.x, 0.02), lerpf(0.45, 1.0, open.x), maxf(open.x, 0.02))
	for i in _mains.size():
		var rig := _mains[i]
		var inflation: float = smoothstep(0.375 + i * 0.021, 0.665 + i * 0.021, t)
		var wind: float = sin(t * TAU * 2.1 + i * 2.17)
		rig.visible = inflation > 0.02
		rig.basis = _main_leans[i] * Basis(Vector3.RIGHT, 0.023 * wind * inflation)
		rig.scale = Vector3(maxf(inflation, 0.02), lerpf(0.35, 1.0, inflation), maxf(inflation, 0.02))
		rig.get_child(1).visible = true
	if _silk != null:
		_silk.set_shader_parameter("collapse", 0.0)
		_silk.set_shader_parameter("elapsed", t * Tuning.REENTRY_PARACHUTE_S)
	if _water != null:
		_water.set_shader_parameter("elapsed", t * Tuning.REENTRY_PARACHUTE_S)
		_water.set_shader_parameter("splash", -1.0)


func _apply_splash(t: float) -> void:
	var height: float
	if t < SPLASH_T:
		height = lerpf(DESCENT_TO_M, 0.0, t / SPLASH_T)
	else:
		var settle: float = splash_float(t)
		var since: float = (t - SPLASH_T) / (1.0 - SPLASH_T)
		var plunge: float = smoothstep(SPLASH_T, SPLASH_T + 0.058, t)
		height = lerpf(SPLASH_DIP * plunge, FLOAT_HEIGHT, settle) + sin(since * TAU * 2.2) * 0.17 * settle
	_entry.position = Vector3(0.0, height, 0.0)
	_place_hanging_capsule(t)
	_hang_chutes()
	for rig: Node3D in _drogues:
		rig.visible = false
	# The mains are let go as Odyssey hits the water: they slump downwind and lie on the sea.
	var fall: float = smoothstep(SPLASH_T, SPLASH_T + CHUTE_FALL_T, t)
	var lying: Vector3 = CHUTE_DOWNWIND.normalized() * CHUTE_DRIFT_M - Vector3(0.0, height + CHUTE_SINK_M, 0.0)
	_chutes.position = _chutes.position.lerp(lying, fall)
	_riser.visible = fall <= 0.0
	# Falling, the lines go slack and the canopies crumple; on the water they flatten out.
	var slack: float = smoothstep(0.0, 0.5, fall)
	var flat: float = smoothstep(0.55, 1.0, fall)
	for i in _mains.size():
		var rig: Node3D = _mains[i]
		var around: float = TAU * float(i) / float(_mains.size())
		var spread: float = lerpf(1.0, CHUTE_LYING_SCALE, slack)
		rig.visible = true
		var tumble: float = sin(fall * PI) * (0.29 + 0.24 * i)
		rig.basis = Basis(Vector3.BACK, tumble) * _main_leans[i].slerp(Basis.IDENTITY, flat)
		rig.get_child(1).visible = slack < 0.84
		rig.scale = Vector3(spread, lerpf(lerpf(1.0, CHUTE_SLACK, slack), CHUTE_FLAT, flat), spread)
		rig.position = Vector3(cos(around), 0.0, sin(around)) * CHUTE_SPREAD_M * fall
	_spray.set_time(t)
	var since_contact: float = (t - SPLASH_T) / (1.0 - SPLASH_T)
	if _drops != null:
		_drops.visible = since_contact >= 0.0 and since_contact < 0.42
		_drop_shader.set_shader_parameter("splash", since_contact)
	if _silk != null:
		_silk.set_shader_parameter("elapsed", Tuning.REENTRY_PARACHUTE_S + t * Tuning.REENTRY_SPLASH_S)
		_silk.set_shader_parameter("collapse", slack)
	if _water != null:
		_water.set_shader_parameter("elapsed", Tuning.REENTRY_PARACHUTE_S + t * Tuning.REENTRY_SPLASH_S)
		_water.set_shader_parameter("splash", since_contact)


## The parachutes as they hang above the capsule, splayed, on the riser.
func _hang_chutes() -> void:
	_chutes.visible = true
	_chutes.position = _capsule.transform * (Vector3.UP * CAPSULE_TOP) + Vector3.UP * RISER
	_riser.visible = true
	for i in _mains.size():
		_mains[i].position = Vector3.ZERO
		_mains[i].basis = _main_leans[i]


## The capsule hangs under its risers, swinging gently; afloat it rocks upright.
func _place_hanging_capsule(t: float) -> void:
	var swing: float = sin(t * TAU * 1.4) * 0.05
	_capsule.position = Vector3.ZERO
	_capsule.rotation = Vector3(swing, -0.52, 0.28 + swing * 0.6)
	if _action == "splash" and t >= SPLASH_T:
		var settle: float = splash_float(t)
		_capsule.rotation = Vector3(swing * (1.0 - settle), -0.52 + settle * 0.38, lerpf(0.28, 0.05, settle) + sin(t * TAU * 2.0) * 0.04)


func _shake(t: float) -> Vector3:
	var amplitude: float = 0.0
	if _action == "explosion" and t > BURST_T:
		amplitude = 0.02 * exp(-(t - BURST_T) / 0.05)
	elif _action == "plasma":
		amplitude = 0.004 * plasma_strength(t)
	if amplitude <= 0.0:
		return Vector3.ZERO
	return Vector3(sin(t * 170.0), sin(t * 230.0 + 1.0), sin(t * 130.0 + 2.0)) * amplitude


## A slow, slight handheld sway so even a still frame breathes.
func _sway() -> Vector3:
	return Vector3(sin(TAU * _sway_s / SWAY_PERIODS_S.x), sin(TAU * _sway_s / SWAY_PERIODS_S.y + 1.0),
		sin(TAU * _sway_s / SWAY_PERIODS_S.z + 2.0)) * SWAY_RAD


## Puts the Earth or the Moon in the background of the shot, behind the ship as the camera sees it
## halfway through. Near the end of the trip the Earth fills the lower frame.
func _place_scenery(body: String, action: String) -> void:
	var view: Transform3D = camera_transform(_move, 0.5, action)
	var forward: Vector3 = -view.basis.z
	var backdrop: Vector3 = view.origin + forward * 150.0 - view.basis.x * 48.0 + view.basis.y * 26.0
	_scenic_earth.visible = true
	_scenic_moon.visible = false
	_earth_basis = view.basis * Basis.from_euler(Vector3(-0.2, -1.5, 0.25))
	_scenic_earth.basis = _earth_basis
	_scenic_moon.basis = view.basis * Basis.from_euler(Vector3(0.17, -0.4, -0.24))
	if action == "parachute" or action == "splash":
		_scenic_earth.visible = false
	elif action == "plasma":
		_scenic_earth.position = view.origin + forward * 200.0 - view.basis.y * (PLASMA_EARTH_RADIUS + 32.0)
		_scenic_earth.scale = Vector3.ONE * PLASMA_EARTH_RADIUS
	elif action == "lm_jettison":
		_scenic_earth.position = view.origin + forward * 170.0 - view.basis.y * 120.0
		_scenic_earth.scale = Vector3.ONE * 110.0
	elif body == "moon":
		_scenic_earth.visible = false
		_scenic_moon.visible = true
		_scenic_moon.position = view.origin + forward * 155.0 - view.basis.x * 75.0 - view.basis.y * 89.0
		_scenic_moon.scale = Vector3.ONE * 108.0
	else:
		_scenic_earth.position = backdrop
		_scenic_earth.scale = Vector3.ONE * 9.5


func _light_for(action: String) -> void:
	_earthshine.visible = true
	_sun.light_color = Color(1.0, 0.953, 0.883)
	_sun.light_energy = 1.85
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	match action:
		"parachute", "splash":
			_sun.rotation_degrees = Vector3(-39.0, -110.0, 0.0)
			_sun.light_energy = 1.35
			_sun.directional_shadow_max_distance = 180.0
			_earthshine.visible = false
		"sm_jettison":
			# Sunlight from the camera's side, so the open bay is lit as it turns.
			_sun.rotation_degrees = Vector3(-38.0, -126.0, 0.0)
		"plasma":
			_sun.rotation_degrees = Vector3(-15.0, 110.0, 0.0)
			_sun.light_energy = 0.55
		"map":
			_sun.rotation_degrees = Vector3(-27.0, 57.0, 0.0)
			_sun.shadow_enabled = false
		_:
			_sun.rotation_degrees = Vector3(-34.0, 137.0, 0.0)


# --- Building ---

func _build_environments() -> void:
	_space_env = Environment.new()
	_space_env.background_mode = Environment.BG_SKY
	var stars := PanoramaSkyMaterial.new()
	stars.panorama = Bodies.star_panorama()
	stars.energy_multiplier = Bodies.STAR_BRIGHTNESS
	_space_env.sky = Sky.new()
	_space_env.sky.sky_material = stars
	_space_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_space_env.ambient_light_color = Color(0.48, 0.60, 0.79)
	_space_env.ambient_light_energy = 0.105
	_space_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_space_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_space_env.glow_enabled = true
	_space_env.glow_intensity = 0.35
	_space_env.glow_bloom = 0.02
	_space_env.ssao_enabled = true
	_space_env.ssao_radius = 0.6
	_space_env.ssao_intensity = 2.1
	_space_env.ssao_light_affect = 0.38

	_day_env = Environment.new()
	_day_env.background_mode = Environment.BG_SKY
	_day_env.sky = Sky.new()
	if ResourceLoader.exists(PACIFIC_SHADER):
		var sky := ShaderMaterial.new()
		sky.shader = load(PACIFIC_SHADER)
		_day_env.sky.sky_material = sky
	else:
		_day_env.sky.sky_material = ProceduralSkyMaterial.new()
	_day_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_day_env.ambient_light_energy = 0.5
	_day_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_day_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_day_env.fog_enabled = true
	_day_env.fog_light_color = SEA_HAZE
	_day_env.fog_density = 0.0009
	_day_env.fog_sky_affect = 0.0

	_world = WorldEnvironment.new()
	add_child(_world)
	_sun = DirectionalLight3D.new()
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.shadow_bias = 0.025
	_sun.shadow_normal_bias = 0.65
	_sun.light_angular_distance = 0.5
	add_child(_sun)
	# Faint blue light from below, as if from the Earth.
	_earthshine = DirectionalLight3D.new()
	_earthshine.rotation_degrees = Vector3(42.0, 16.0, 0.0)
	_earthshine.light_color = Color(0.47, 0.66, 1.0)
	_earthshine.light_energy = 0.27
	_earthshine.light_cull_mask = 1
	add_child(_earthshine)


func _build_scenery() -> void:
	_scenic_earth = Node3D.new()
	_scenic_earth.add_child(Bodies.sphere(1.0, Bodies.earth_material(), 128))
	_scenic_earth.add_child(Bodies.sphere(1.012, Bodies.cloud_material(), 128))
	var air := Bodies.atmosphere_material()
	if air.shader != null:
		_scenic_earth.add_child(Bodies.sphere(1.035, air, 128))
	add_child(_scenic_earth)
	_scenic_moon = Node3D.new()
	_scenic_moon.add_child(Bodies.sphere(1.0, Bodies.moon_material(), 160))
	add_child(_scenic_moon)
	# Prevent the cool fill light on the craft from illuminating the night side.
	for globe: Node3D in [_scenic_earth, _scenic_moon]:
		for shell: MeshInstance3D in globe.get_children():
			shell.layers = 2


func _build_explosion() -> void:
	var bay: Vector3 = _craft.bay_center
	_flash = OmniLight3D.new()
	_flash.position = bay + Vector3(1.2, 0.0, 0.0)
	_flash.omni_range = 14.0
	_flash.light_color = Color(1.0, 0.95, 0.88)
	_flash.visible = false
	_craft.sm.add_child(_flash)
	_flash_glow = _glow_sprite(_craft.sm, bay + Vector3(0.8, 0.0, 0.0))
	_o2_burst = _cloud(_craft.sm, {"count": 40, "seed": 55, "origin": bay + Vector3(0.3, 0.0, 0.0),
		"axis": Vector3(1.0, 0.1, -0.3), "spread": 65.0, "speed": Vector2(9.0, 16.0), "drag": 2.2,
		"birth": Vector2(BURST_T, BURST_T + 0.04), "life": Vector2(0.5, 0.8), "size": Vector2(0.5, 4.5),
		"color": OXYGEN, "opacity": 0.14, "wisp": 0.34})
	_o2_vent = _cloud(_craft.sm, {"count": 70, "seed": 56, "origin": bay + Vector3(0.2, 0.0, 0.0),
		"jitter": Vector3(0.1, 0.5, 1.6), "axis": Vector3(1.0, 0.15, -0.35), "spread": 24.0,
		"speed": Vector2(7.0, 12.0), "drag": 1.0, "birth": Vector2(BURST_T + 0.02, 1.0),
		"life": Vector2(0.28, 0.5), "size": Vector2(0.3, 2.6), "color": OXYGEN, "opacity": 0.13, "wisp": 0.32})
	_o2_haze = _cloud(_craft.sm, {"count": 44, "seed": 57, "origin": bay + Vector3(6.0, 0.5, -2.0),
		"jitter": Vector3(5.0, 3.5, 6.0), "axis": Vector3.RIGHT, "spread": 180.0, "speed": Vector2(0.5, 2.0),
		"drag": 0.5, "birth": Vector2(-1.0, 0.0), "life": Vector2(1.6, 2.4), "size": Vector2(2.0, 5.0),
		"color": OXYGEN, "opacity": 0.08, "wisp": 0.34})
	var rng := RandomNumberGenerator.new()
	rng.seed = 413
	var white := Spacecraft.hull()
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shred := Spacecraft.foil(Color(0.8, 0.66, 0.42))
	shred.cull_mode = BaseMaterial3D.CULL_DISABLED
	var frame := Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	for i in DEBRIS_COUNT:
		var size := Vector3(rng.randf_range(0.03, 0.30), rng.randf_range(0.012, 0.025), rng.randf_range(0.04, 0.27))
		var chip := SpaceMesh.add_box(_craft.sm, size, bay, white if i % 3 != 0 else shred)
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.visible = false
		_debris.append(chip)
		var z: float = rng.randf_range(cos(deg_to_rad(60.0)), 1.0)
		var around: float = rng.randf_range(0.0, TAU)
		var ring: float = sqrt(1.0 - z * z)
		_debris_dir.append(frame * Vector3(ring * cos(around), ring * sin(around), -z))
		_debris_speed.append(rng.randf_range(7.0, 18.0))
		_debris_spin.append(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * rng.randf_range(6.0, 16.0))


func _build_burn_and_jettisons() -> void:
	var exit: Vector3 = _craft.lm_engine_exit
	# A faint cone of exhaust: the descent engine fired for the PC+2 burn.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.7
	cone.bottom_radius = 2.6
	cone.height = PLUME_LENGTH
	cone.radial_segments = 24
	cone.cap_top = false
	cone.cap_bottom = false
	_plume_material = ShaderMaterial.new()
	if ResourceLoader.exists(PLUME_SHADER):
		_plume_material.shader = load(PLUME_SHADER)
	_plume_material.set_shader_parameter("plume_color", PLUME)
	_plume = SpaceMesh.add_mesh(_craft.aquarius, cone, _plume_material,
		Transform3D(SpaceMesh.along_y(Vector3.FORWARD), exit + Vector3(0.0, 0.0, PLUME_LENGTH * 0.5)))
	_plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plume.visible = false
	_plume_glow = _glow_sprite(_craft.aquarius, exit + Vector3(0.0, 0.0, 0.4))
	_plume_glow.scale = Vector3.ONE * 3.5
	# The piloted exercise has its own variable-length exhaust and a local bounce light.
	_exhaust_material = ShaderMaterial.new()
	if ResourceLoader.exists(DESCENT_PLUME_SHADER):
		_exhaust_material.shader = load(DESCENT_PLUME_SHADER)
		_exhaust_material.set_shader_parameter("half_size", EXHAUST_HALF_SIZE)
	var bounds := BoxMesh.new()
	bounds.size = EXHAUST_HALF_SIZE * 2.0
	_exhaust = SpaceMesh.add_mesh(_craft.aquarius, bounds, _exhaust_material,
		Transform3D(Basis.IDENTITY, exit + Vector3.BACK * EXHAUST_HALF_SIZE.z))
	_exhaust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_exhaust.visible = false
	_engine_light = OmniLight3D.new()
	_engine_light.visible = false
	_engine_light.light_color = Color("ffb276")
	_engine_light.light_cull_mask = 1
	_engine_light.omni_range = 6.6
	_engine_light.position = exit + Vector3.BACK * 1.25
	_craft.aquarius.add_child(_engine_light)
	# Aquarius's thrusters push the stack clear of the Service Module.
	_rcs_puffs = _cloud(_craft.aquarius, {"count": 28, "seed": 58, "origin": Vector3(-0.4, 0.0, 7.0),
		"jitter": Vector3(1.0, 1.3, 0.1), "axis": Vector3.FORWARD, "spread": 18.0, "speed": Vector2(3.0, 6.0),
		"drag": 2.0, "birth": Vector2(0.04, 0.18), "life": Vector2(0.12, 0.25), "size": Vector2(0.15, 1.1),
		"color": OXYGEN, "opacity": 0.45})
	# The puff of tunnel air as Aquarius lets go of Odyssey.
	_tunnel_puff = _cloud(_stack, {"count": 30, "seed": 59, "origin": _craft.tunnel_center,
		"axis": Vector3.UP, "spread": 180.0, "speed": Vector2(1.5, 4.0), "drag": 3.0,
		"birth": Vector2(0.0, 0.08), "life": Vector2(0.3, 0.55), "size": Vector2(0.2, 1.6),
		"color": OXYGEN, "opacity": 0.5})


func _build_entry() -> void:
	_entry = Node3D.new()
	_entry.visible = false
	add_child(_entry)
	_capsule = Node3D.new()
	_entry.add_child(_capsule)
	_heat_shield = Spacecraft.build_capsule(_capsule, _capsule_windows, Spacecraft.SCORCHED)
	# Continuous shock front, with a second, softer layer of drifting plasma.
	_shock_material = ShaderMaterial.new()
	if ResourceLoader.exists(ENTRY_SHADER):
		_shock_material.shader = load(ENTRY_SHADER)
	var layer := SpaceMesh.lathe(PackedVector2Array([Vector2(0.0, -0.43), Vector2(1.1, -0.39),
		Vector2(1.86, -0.28), Vector2(2.09, -0.08), Vector2(2.21, 0.3), Vector2(2.3, 1.3),
		Vector2(2.54, 3.2), Vector2(3.6, 11.5)]), 64)
	_shock = SpaceMesh.add_mesh(_capsule, layer, _shock_material, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO))
	_shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shock.visible = false
	_sheath = _cloud(_capsule, {"count": 120, "seed": 60, "origin": Vector3(0.0, -0.3, 0.0),
		"jitter": Vector3(1.7, 0.1, 1.7), "axis": Vector3.UP, "spread": 40.0, "speed": Vector2(5.0, 9.0),
		"drag": 1.5, "birth": Vector2(0.0, 1.0), "life": Vector2(0.06, 0.12), "size": Vector2(1.0, 3.4),
		"color": PLASMA, "opacity": 0.25, "glow": true})
	_wake = _cloud(_capsule, {"count": 90, "seed": 61, "origin": Vector3(0.0, 3.0, 0.0),
		"jitter": Vector3(0.9, 0.5, 0.9), "axis": Vector3.UP, "spread": 12.0, "speed": Vector2(18.0, 30.0),
		"drag": 0.2, "birth": Vector2(0.0, 1.0), "life": Vector2(0.12, 0.2), "size": Vector2(1.4, 6.0),
		"color": WAKE, "opacity": 0.12, "glow": true})
	_bow_glow = _glow_sprite(_capsule, Vector3(0.0, -0.8, 0.0))
	_build_parachutes()
	_build_sea()


func _build_parachutes() -> void:
	_chutes = Node3D.new()
	_chutes.position = _capsule.transform * (Vector3.UP * CAPSULE_TOP) + Vector3.UP * RISER
	_entry.add_child(_chutes)
	var riser_material := _line_material(Color(0.4, 0.39, 0.38))
	_riser = MeshInstance3D.new()
	_riser.mesh = _lines(PackedVector3Array([Vector3.ZERO, Vector3(0.0, -RISER, 0.0)]))
	_riser.material_override = riser_material
	_riser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chutes.add_child(_riser)
	var stripes := _canopy_material()
	for slot in 3:
		var lean := Basis(Vector3.UP, TAU * float(slot) / 3.0) * Basis(Vector3.RIGHT, MAIN_SPLAY)
		_main_leans.append(lean)
		_mains.append(_canopy(MAIN_RADIUS, MAIN_LINES, stripes, riser_material, lean))
	for side: float in [-1.0, 1.0]:
		_drogues.append(_canopy(DROGUE_RADIUS, DROGUE_LINES, stripes, riser_material, Basis(Vector3.FORWARD, side * 0.16)))


## A canopy on its suspension lines, its lines meeting at the rig's origin.
func _canopy(radius: float, lines: float, cloth: Material, line_material: Material, lean: Basis) -> Node3D:
	var rig := Node3D.new()
	rig.basis = lean
	rig.visible = false
	_chutes.add_child(rig)
	var profile := PackedVector2Array()
	for i in 12:
		var angle: float = 1.51 * i / 11.0
		profile.append(Vector2(cos(angle), sin(angle) * 0.78) * radius)
	var dome := SpaceMesh.lathe(profile, 192)
	var canopy := SpaceMesh.add_mesh(rig, dome, cloth, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0.0, lines, 0.0)))
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var points := PackedVector3Array()
	for i in 16:
		var angle: float = TAU * float(i) / 16.0
		points.append(Vector3.ZERO)
		points.append(Vector3(cos(angle) * radius, lines, sin(angle) * radius))
	var cords := MeshInstance3D.new()
	cords.mesh = _lines(points)
	cords.material_override = line_material
	cords.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(cords)
	return rig


func _build_sea() -> void:
	_ocean = MeshInstance3D.new()
	var sea := PlaneMesh.new()
	sea.size = Vector2(OCEAN_SIZE_M, OCEAN_SIZE_M)
	sea.subdivide_width = OCEAN_GRID
	sea.subdivide_depth = OCEAN_GRID
	_ocean.mesh = sea
	_ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ResourceLoader.exists(OCEAN_SHADER):
		_water = ShaderMaterial.new()
		_water.shader = load(OCEAN_SHADER)
		_water.set_shader_parameter("cell_size", OCEAN_SIZE_M / (OCEAN_GRID + 1.0))
		var noise := FastNoiseLite.new()
		noise.seed = 132
		noise.frequency = 0.10
		noise.fractal_octaves = 4
		var wind := NoiseTexture2D.new()
		wind.noise = noise
		wind.seamless = true
		_water.set_shader_parameter("turbulence", wind)
		_build_drops()
		_ocean.material_override = _water
	else:
		_ocean.material_override = Spacecraft.paint(Color(0.04, 0.2, 0.28), 0.2)
	_ocean.visible = false
	add_child(_ocean)
	# Spray stays at the impact site as the capsule bobs in the swell.
	_spray = _cloud(self, {"count": 70, "seed": 63, "origin": Vector3(0.0, 0.4, 0.0),
		"jitter": Vector3(2.0, 0.2, 2.0), "axis": Vector3.UP, "spread": 60.0, "speed": Vector2(10.0, 22.0),
		"drag": 2.4, "drift": Vector3(0.0, -10.0, 0.0), "birth": Vector2(SPLASH_T, SPLASH_T + 0.06),
		"life": Vector2(0.15, 0.32), "size": Vector2(0.31, 1.19), "color": SPRAY, "opacity": 0.52})


## A single draw call for the impact spray. The shader advances each drop
## from its seeded launch parameters, so scrubbing never restarts a particle sim.
func _build_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 130417
	var drop := SphereMesh.new()
	drop.radius = 1.0
	drop.height = 2.0
	drop.radial_segments = 5
	drop.rings = 2
	var group := MultiMesh.new()
	group.mesh = drop
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.instance_count = 1140
	group.custom_aabb = AABB(Vector3(-15, -2, -15), Vector3(30, 8, 30))
	for i in group.instance_count:
		group.set_instance_transform(i, Transform3D.IDENTITY)
		group.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_drop_shader = ShaderMaterial.new()
	_drop_shader.shader = _water.shader
	_drop_shader.set_shader_parameter("spray", true)
	_drops = MultiMeshInstance3D.new()
	_drops.multimesh = group
	_drops.material_override = _drop_shader
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.visible = false
	add_child(_drops)


func _build_map() -> void:
	_map = Node3D.new()
	_map.visible = false
	add_child(_map)
	if ResourceLoader.exists(PLOT_SHADER):
		var chart := PlaneMesh.new()
		chart.size = Vector2(46.0, 24.0)
		var plot := ShaderMaterial.new()
		plot.shader = load(PLOT_SHADER)
		plot.set_shader_parameter("earth", MapPath.EARTH)
		plot.set_shader_parameter("moon", MapPath.MOON)
		SpaceMesh.add_mesh(_map, chart, plot, Transform3D(Basis.IDENTITY, Vector3.DOWN * 0.08))
	var earth := Node3D.new()
	earth.position = _map_point(MapPath.EARTH)
	earth.rotation = Vector3(-0.95, -1.55, -0.12)
	earth.add_child(Bodies.sphere(1.7, Bodies.earth_material(), 64))
	var air := Bodies.atmosphere_material()
	if air.shader != null:
		earth.add_child(Bodies.sphere(1.76, air, 64))
	_map.add_child(earth)
	var moon := Bodies.sphere(0.94, Bodies.moon_material(), 48)
	moon.position = _map_point(MapPath.MOON)
	moon.rotation = Vector3(-0.85, -1.25, 0.0)
	_map.add_child(moon)
	_path_full = _map_line(PATH_DIM)
	_path_done = _map_line(PATH_DONE)
	_path_next = _map_line(MARKER)
	_waypoint = Bodies.sphere(0.108, _glowing(MARKER, 0.9), 12)
	_map.add_child(_waypoint)
	_leader = MeshInstance3D.new()
	_leader.material_override = _line_material(MARKER)
	_map.add_child(_leader)
	_marker = Bodies.sphere(0.18, _glowing(MARKER, 1.4), 16)
	_map.add_child(_marker)
	_marker_halo = _glow_sprite(_map, Vector3.ZERO)
	_map.add_child(_map_label("EARTH", _map_point(MapPath.EARTH) + Vector3(0.5, 0.0, 2.95)))
	_map.add_child(_map_label("MOON", _map_point(MapPath.MOON) + Vector3(-0.25, 0.0, 2.0)))
	_next_label = _map_label("", Vector3.ZERO)
	_next_label.modulate = MARKER
	_map.add_child(_next_label)


func _rebuild_path(get_h: float, splashdown_h: float, next_get_h: float) -> void:
	_path_full.mesh = _ribbon(_path_points(0.0, splashdown_h, splashdown_h), 0.024)
	_path_done.mesh = _ribbon(_path_points(0.0, get_h, splashdown_h), 0.046)
	_next_points = _path_points(get_h, next_get_h, splashdown_h)
	_path_next.mesh = null
	_drawn_steps = 0


func _path_points(from_h: float, to_h: float, splashdown_h: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	if to_h <= from_h:
		return points
	var steps: int = maxi(ceili((to_h - from_h) / splashdown_h * 256.0), 2)
	for i in steps + 1:
		var get_h: float = lerpf(from_h, to_h, float(i) / steps)
		points.append(_map_point(MapPath.position(get_h, splashdown_h)))
	return points


## Draws the next leg in over MAP_REVEAL_S, pulses the ship marker and drifts the camera.
func _animate_map(delta: float) -> void:
	_map_t += delta
	var reveal: float = smoothstep(0.0, 1.0, _map_t / MAP_REVEAL_S)
	var shown: int = roundi(reveal * float(_next_points.size() - 1)) + 1
	if shown >= 2 and shown != _drawn_steps:
		_path_next.mesh = _ribbon(_next_points.slice(0, shown), 0.065)
		_drawn_steps = shown
	var pulse: float = 0.5 + 0.5 * sin(TAU * MAP_PULSE_HZ * _map_t)
	_marker_halo.scale = Vector3.ONE * lerpf(1.6, 2.4, pulse)
	_marker_halo.set_instance_shader_parameter("puff_color", Color(MARKER, lerpf(0.35, 0.6, pulse)))
	var from := Vector3(0.4 + sin(_map_t * 0.25) * 0.8, 21.5, 10.5)
	var aim := Vector3(0.4, 0.0, 0.35)
	_camera.global_transform = Transform3D(Basis.looking_at(aim - from, Vector3.UP), from)


func _map_point(flat: Vector2) -> Vector3:
	return Vector3(flat.x, 0.0, flat.y)


func _map_line(color: Color) -> MeshInstance3D:
	var line := MeshInstance3D.new()
	var material := _line_material(color)
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.material_override = material
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(line)
	return line


func _map_label(text: String, where: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = UiStyle.font(UiStyle.FONT_HUD_STRONG)
	label.font_size = 64
	label.pixel_size = 0.010
	label.outline_size = 12
	label.modulate = UiStyle.PLACARD_WHITE
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = where
	return label


func _ribbon(points: PackedVector3Array, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var dir: Vector3 = b - a
		if dir.length_squared() < 0.0001:
			continue
		var side: Vector3 = dir.normalized().cross(Vector3.UP).normalized() * width
		st.set_normal(Vector3.UP)
		st.add_vertex(a - side)
		st.add_vertex(a + side)
		st.add_vertex(b + side)
		st.add_vertex(a - side)
		st.add_vertex(b + side)
		st.add_vertex(b - side)
	return st.commit()


## A PuffCloud from a spec dictionary, built and added to parent.
func _cloud(parent: Node3D, spec: Dictionary) -> PuffCloud:
	var cloud := PuffCloud.new()
	cloud.count = spec.get("count", 24)
	cloud.seed_value = spec.get("seed", 1)
	cloud.origin = spec.get("origin", Vector3.ZERO)
	cloud.origin_jitter = spec.get("jitter", Vector3.ZERO)
	cloud.axis = spec.get("axis", Vector3.UP)
	cloud.spread_deg = spec.get("spread", 30.0)
	cloud.speed = spec.get("speed", Vector2(2.0, 4.0))
	cloud.drag = spec.get("drag", 3.0)
	cloud.drift = spec.get("drift", Vector3.ZERO)
	cloud.birth = spec.get("birth", Vector2(0.0, 0.5))
	cloud.life = spec.get("life", Vector2(0.3, 0.6))
	cloud.size = spec.get("size", Vector2(0.4, 2.0))
	cloud.color = spec.get("color", Color.WHITE)
	cloud.opacity = spec.get("opacity", 0.4)
	cloud.glow = spec.get("glow", false)
	cloud.wisp = spec.get("wisp", 0.35)
	parent.add_child(cloud)
	cloud.build()
	return cloud


## One soft glowing sprite, for flashes, the engine and the map marker.
func _glow_sprite(parent: Node3D, where: Vector3) -> MeshInstance3D:
	var sprite := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	sprite.mesh = quad
	var material := ShaderMaterial.new()
	if ResourceLoader.exists(GLOW_SHADER):
		material.shader = load(GLOW_SHADER)
	material.set_shader_parameter("wisp", 0.0)
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position = where
	sprite.visible = false
	sprite.set_instance_shader_parameter("puff_color", Color(1.0, 1.0, 1.0, 0.0))
	parent.add_child(sprite)
	return sprite


func _glowing(color: Color, energy: float) -> StandardMaterial3D:
	var material := Spacecraft.paint(color, 0.5)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _line_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _lines(points: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for point: Vector3 in points:
		st.add_vertex(point)
	return st.commit()


## Orange and white gores, like Odyssey's main parachutes.
func _canopy_material() -> Material:
	if not ResourceLoader.exists(CANOPY_SHADER):
		return Spacecraft.paint(CANOPY_ORANGE, 0.9)
	_silk = ShaderMaterial.new()
	_silk.shader = load(CANOPY_SHADER)
	_silk.set_shader_parameter("orange", CANOPY_ORANGE)
	_silk.set_shader_parameter("white", CANOPY_WHITE)
	return _silk


## Track the docking tunnel just left of centre, with room for the throttle console.
static func _burn_view(t: float) -> Transform3D:
	var origin := Vector3(25.5, 5.5, 13.2).lerp(Vector3(21.2, 7.2, 22.5), t)
	var aim := Vector3(0.0, -0.72, 6.4)
	var frame := Basis.looking_at(aim - origin, Vector3.UP)
	frame *= Basis(Vector3.BACK, lerpf(-0.46, -0.22, t)) * Basis(Vector3.UP, -0.245)
	return Transform3D(frame, origin)


## Live throttle feeds the exhaust, plume light and vibration. The cinematic camera
## and its fixed ignition / cutoff cues remain independent of this exercise.
func fly_burn(progress: float, level: float) -> void:
	var t := smoothstep(0.0, 1.0, progress)
	var throttle := clampf(level, 0.0, 1.0)
	var aspect: float = get_viewport().get_visible_rect().size.aspect()
	_camera.fov = rad_to_deg(2.0 * atan(tan(PI / 8.0) * maxf(1.0, (16.0 / 9.0) / aspect)))
	var view := _burn_view(t)
	var vibration := Vector3(sin(43.0 * _sway_s), sin(57.0 * _sway_s), cos(31.0 * _sway_s))
	var response := vibration * 0.0012 * throttle + Vector3(0.0, 0.009, 0.014) * throttle
	_camera.global_transform = view * Transform3D(Basis.from_euler(_sway() + response), Vector3.ZERO)
	# The lunar limb sweeps below the ship, leaving dark sky behind the hot nozzle.
	var middle := _burn_view(0.5)
	_scenic_moon.transform = middle * Transform3D(
		Basis.from_euler(Vector3(0.2, -0.4, -0.24)).scaled(Vector3.ONE * 118.0),
		Vector3(-6.0, -154.0, -164.0))
	var burning: bool = throttle > 0.005
	_exhaust.visible = burning and _exhaust_material.shader != null
	_engine_light.visible = burning
	_engine_light.light_energy = 12.0 * throttle
	_plume_glow.visible = burning
	_plume_glow.set_instance_shader_parameter("puff_color", Color(PLUME, 0.92 * sqrt(throttle)))
	_plume.visible = burning and not _exhaust.visible
	if _exhaust.visible:
		_exhaust_material.set_shader_parameter("throttle", throttle)
		_exhaust_material.set_shader_parameter("clock_s", _sway_s)
	elif _plume.visible:
		_plume_material.set_shader_parameter("strength", throttle * 0.58)


## Preserve the entry trajectory and bank the capsule around its heat-shield axis.
func fly_entry(progress: float, bank: float, offset: float) -> void:
	set_progress(progress)
	_camera.fov = 52.0
	_camera.position -= _camera.basis.y * 0.72
	var roll := clampf(bank, -1.0, 1.0)
	_capsule.basis *= Basis(Vector3.UP, deg_to_rad(65.0) * roll)
	_camera.basis *= Basis(Vector3.BACK, deg_to_rad(10.0) * roll)
	_entry.position = _camera.basis.x * (1.2 * clampf(offset, -1.0, 1.0))


func reveal_path() -> void:
	_animate_map(MAP_REVEAL_S)


## Orbit the damaged, docked spacecraft. Keep the camera clear of the stack even
## when the telephoto lens is tight on a particular module.
func survey(angles: Vector2, focus_z: float, lens: float, intact: bool) -> void:
	var aim := Vector3(0,0,focus_z)
	var eye := aim + Vector3(cos(angles.x)*cos(angles.y),sin(angles.y),sin(angles.x)*cos(angles.y))*22.0
	_camera.global_transform = Transform3D(Basis.looking_at(aim-eye,Vector3.UP)*Basis(Vector3.BACK,-0.08),eye)
	_camera.position -= _camera.basis.y*0.48
	_camera.fov = lens
	_craft.panel.visible = intact
	_craft.panel.position = _craft.bay_center
	_craft.panel.rotation = Vector3.ZERO
	_craft.bay.visible = not intact
	_scenic_moon.position = Vector3(-139.0,-148.0,24.0)
	_scenic_moon.scale = Vector3.ONE*102.0
