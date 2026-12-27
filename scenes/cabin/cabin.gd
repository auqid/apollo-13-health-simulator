@tool
extends Node3D
## The LM cabin, Aquarius (SPEC.md section 8): matte grey-green panels with live instruments,
## two triangular front windows onto Earth or the Moon, dim warm lights scaled by
## set_light_level(), camera presets with a zero-g drift, and a few slowly tumbling loose objects.
## Built in code; as a tool script it also shows when cabin.tscn is opened in the editor.

const CabinMesh := preload("res://scenes/cabin/cabin_mesh.gd")
const PanelArt := preload("res://scenes/cabin/panel_art.gd")
const Hardware := preload("res://scenes/cabin/hardware.gd")
const Instruments := preload("res://scenes/cabin/instruments.gd")
const CabinCamera := preload("res://scenes/cabin/cabin_camera.gd")
const Floater := preload("res://scenes/cabin/floater.gd")
const UiStyle := preload("res://scenes/ui/ui_style.gd")
const Tuning := preload("res://sim/tuning.gd")
const Bodies := preload("res://scenes/space/bodies.gd")

const GROUP := "cabin"
const START_PRESET := "front_windows"
const OUTSIDE_VIEWS: Array[String] = ["earth", "moon"]

# --- Layout in metres: origin on the floor at the cabin centre, -Z forward, +X to the right ---
const HALF_WIDTH := 1.15
const HEIGHT := 2.2
const FRONT_Z := -0.85
const AFT_Z := 0.95
const SHELL := 0.06
const BULKHEAD := 0.08
## The bulkhead above the main console, with the two windows cut out of it as a V.
const BULKHEAD_BOTTOM := 1.26
const WINDOW_TOP := 2.02
const WINDOW_BOTTOM := 1.34
const WINDOW_INNER_X := 0.16
const WINDOW_OUTER_X := 0.9
const GLASS_INSET := 0.06
const GASKET := 0.018
## The trim sits on the cabin side of the wall. It does not share a face with the wall,
## the glass or the instrument panels, so the frame does not flicker as the camera drifts.
const FRAME_DEPTH := 0.008
const FRAME_GAP := 0.014
## The main console leans back from the bulkhead; its bottom edge comes toward the crew.
const CONSOLE_TILT_DEG := 20.0
const SIDE_CONSOLE_TOP := 1.05
const SIDE_CONSOLE_INNER_X := 0.91
const SIDE_CONSOLE_Z := Vector2(-0.6, 0.3)
const BREAKER_PANEL_Y := 1.5
const BREAKER_PANEL_Z := -0.17
const BREAKER_PANEL_YAW_DEG := 12.0
const ECS_PANEL_CENTER := Vector3(1.14, 1.27, 0.61)
const CANISTER_POSITION := Vector3(0.98, 0.62, 0.64)
const CANISTER_SIZE := Vector2(0.08, 0.26)
## The CO2 "mail box" (NASA photo AS13-62-8929): one of Odyssey's square canisters with its
## perforated face, taped into a plastic bag, with a suit hose running down from it. It hangs on
## the right wall below the breakers, in view of the CO2 panel camera, once it is built.
const MAILBOX_CENTER := Vector3(0.953, 1.22, 0.185)
## Depth from the wall, height, width.
const MAILBOX_SIZE := Vector3(0.22, 0.22, 0.24)
const MAILBOX_CANISTER := Color("#A9ACA6")
## The face is perforated metal: holes this far apart.
const MAILBOX_GRILLE_METAL := Color("#8A8D88")
const MAILBOX_PERFORATED := Color("#2E312E")
const MAILBOX_HOLE_PITCH_M := 0.0055
const MAILBOX_TAPE := Color("#d7d5ca")
const MAILBOX_BAG := Color(0.93, 0.95, 0.96, 0.32)
const MAILBOX_HOSE := Color("#E4E2DA")
const OVERHEAD_WINDOW := Rect2(-0.62, -0.62, 0.3, 0.24)
const HATCH_CENTER := Vector3(0.05, 0.0, 0.25)
const HATCH_DEPTH := 0.04
const SURFACE_OFFSET := 0.004

## Camera presets: where the camera sits and what it looks at.
const PRESETS: Dictionary = {
	"front_windows": {"title": "Front windows", "position": Vector3(-0.16, 1.51, 0.54), "target": Vector3(-0.07, 1.40, -0.85)},
	"co2_panel": {"title": "CO2 panel", "position": Vector3(0.29, 1.37, 0.24), "target": Vector3(1.15, 1.24, 0.63)},
	"overhead": {"title": "Overhead", "position": Vector3(0.19, 1.05, 0.73), "target": Vector3(-0.12, 2.2, 0.09)},
}
const CAMERA_FOV_DEG := 58.0
const CAMERA_NEAR := 0.02
const CAMERA_FAR := 400.0

# --- Look ---
# Warm task lighting, split with blue daylight spilling in through the window wells.
const LIGHTS: Array[Dictionary] = [
	{"position": Vector3(-0.58, 1.98, -0.14), "color": Color("#ffce95"), "energy": 0.47, "range": 1.86, "shadow": true},
	{"position": Vector3(0.76, 1.89, 0.43), "color": Color("#ffdcb0"), "energy": 0.25, "range": 1.59, "shadow": true},
	{"position": Vector3(0.42, 1.80, -0.67), "color": Color("#8cbeff"), "energy": 0.23, "range": 1.68},
	{"position": Vector3(-0.34, 1.77, -0.71), "color": Color("#a9cbff"), "energy": 0.037, "range": 0.88},
	{"position": Vector3(-0.23, 1.53, 0.31), "color": Color("#abcaff"), "energy": 0.18, "range": 2.2},
	{"position": Vector3(-0.1, 1.09, -0.42), "color": Color("#ffd599"), "energy": 0.082, "range": 0.85},
]
const AMBIENT_COLOR := Color("#91a9cc")
const AMBIENT_ENERGY := 0.115
const GLOW_INTENSITY := 0.48
const LAMP_ON_ENERGY := 5.5
const CABIN_LAYER := 1
const OUTSIDE_LAYER := 2
## Direction the sunlight travels for each outside view: Earth mostly lit, the Moon side-lit for relief.
const SUN_DIRECTIONS: Dictionary = {"earth": Vector3(-0.6, -0.2, -0.75), "moon": Vector3(-1.0, -0.15, -0.3)}
const SUN_ENERGY := 2.15
const EARTH_DISTANCE := 80.0
const EARTH_RADIUS := 7.5
const CLOUD_SCALE := 1.012
const ATMOSPHERE_SCALE := 1.04
const MOON_DISTANCE := 95.0
const MOON_RADIUS := 46.0
const CHECKLIST_COVER := Color("#D9D2BF")
const BAG_FABRIC := Color("#B8B2A4")
const HOSE_COLOR := Color("#7F94A3")

var _hardware := Hardware.new()
var _instruments := Instruments.new()
var _powder_coat: NoiseTexture2D
var _alarm_bounce: OmniLight3D
var camera: CabinCamera
var light_level: float = 1.0
var outside_view: String = "earth"
var _lights: Array[OmniLight3D] = []
var _base_energy: Dictionary = {}
var _environment: Environment
var _world: WorldEnvironment
## Lamp name -> StandardMaterial3D shared by every lamp with that name
var _lamps: Dictionary = {}
var _bodies: Dictionary = {}
var _sun: DirectionalLight3D
var _wall_material: StandardMaterial3D
var _dark_material: StandardMaterial3D
var _metal_material: StandardMaterial3D
var _mailbox: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	if get_child_count() == 0:
		build()
	if not Engine.is_editor_hint():
		var game := get_node_or_null("/root/Game")
		if game != null:
			game.connect("state_changed", _instruments.update)
			_instruments.update(game.get("state"))


func build() -> void:
	_make_materials()
	_build_environment()
	_build_shell()
	_build_bulkhead()
	_build_consoles()
	_build_side_panels()
	_build_mailbox()
	_build_overhead()
	_build_fittings()
	_hardware.mount(self)
	_build_outside()
	_build_lights()
	_build_floaters()
	_build_camera()
	set_outside_view(outside_view)
	set_light_level(light_level)


# --- Public ---

func preset_names() -> PackedStringArray:
	return PackedStringArray(PRESETS.keys())


func preset_title(preset_name: String) -> String:
	return PRESETS.get(preset_name, {}).get("title", preset_name)


func camera_go_to(preset_name: String, instant: bool = false) -> void:
	camera.go_to(preset_name, instant)


## Scales every cabin light and the ambient light. 1.0 is full power.
func set_light_level(level: float) -> void:
	light_level = level
	for light in _lights:
		light.light_energy = _base_energy[light] * level
	_environment.ambient_light_energy = AMBIENT_ENERGY * level


## Which body fills the front windows: "earth" or "moon".
func set_outside_view(body: String) -> void:
	if body not in OUTSIDE_VIEWS:
		push_warning("Unknown outside view '%s'" % body)
		return
	outside_view = body
	for body_name: String in _bodies:
		_bodies[body_name].visible = body_name == body
	_sun.basis = Basis.looking_at(SUN_DIRECTIONS[body], Vector3.UP)


func set_lamp(lamp: String, lit: bool) -> void:
	set_lamp_level(lamp, 1.0 if lit else 0.0)


## 0 is dark, 1 is fully lit; values in between let the effects fade a lamp.
## Shows the CO2 adapter once the crew has built it.
func set_mailbox(shown: bool) -> void:
	if _mailbox != null:
		_mailbox.visible = shown


func set_lamp_level(lamp: String, level: float) -> void:
	var material: StandardMaterial3D = _lamps.get(lamp)
	if lamp == "master_alarm" and _alarm_bounce != null:
		_alarm_bounce.light_energy = level * 0.36
	if material != null:
		material.emission_energy_multiplier = LAMP_ON_ENERGY * clampf(level, 0.0, 1.0)


func lamp_names() -> PackedStringArray:
	return PackedStringArray(_lamps.keys())


## Hides the cabin while an exterior or map shot uses the only camera.
func set_presented(shown: bool) -> void:
	visible = shown
	if camera != null:
		camera.current = shown
	if _world != null:
		_world.environment = _environment if shown else null


# --- Building ---

func _make_materials() -> void:
	# One seamless map drives the enamel's fine mottling. World triplanar UVs keep the
	# texture scale the same on the bulkhead, breakers, hatches and instrument faces.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.19
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.64
	_powder_coat = NoiseTexture2D.new()
	_powder_coat.noise = noise
	_powder_coat.seamless = true
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#a3a5a2"), Color("#ffffff")])
	_powder_coat.color_ramp = ramp
	_wall_material = StandardMaterial3D.new()
	_wall_material.albedo_texture = PanelArt.texture("wall", PanelArt.WALL_TILE_SIZE, PanelArt.WALL_TILE, PanelArt.WALL)
	_wall_material.uv1_triplanar = true
	_wall_material.uv1_world_triplanar = true
	_wall_material.uv1_scale = Vector3.ONE / PanelArt.WALL_TILE_SIZE.x
	_wall_material.roughness = 0.7
	_apply_paint(_wall_material)
	_dark_material = _plain_material(Hardware.RUBBER, 0.6)
	_metal_material = _plain_material(PanelArt.METAL_DARK, 0.5)


func _apply_paint(mat: StandardMaterial3D) -> void:
	mat.detail_enabled = true
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	mat.uv2_triplanar = true
	mat.uv2_world_triplanar = true
	mat.uv2_scale = Vector3.ONE * 2.4
	mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	mat.detail_albedo = _powder_coat


func _build_environment() -> void:
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = Bodies.star_panorama()
	sky_material.energy_multiplier = Bodies.STAR_BRIGHTNESS
	_environment.sky = Sky.new()
	_environment.sky.sky_material = sky_material
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = AMBIENT_COLOR
	_environment.ambient_light_energy = AMBIENT_ENERGY
	_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_environment.tonemap_exposure = 1.08
	_environment.ssao_enabled = true
	_environment.ssao_radius = 0.125
	_environment.ssao_intensity = 3.0
	_environment.ssao_light_affect = 0.8
	_environment.ssao_detail = 0.35
	_environment.glow_enabled = true
	_environment.glow_intensity = GLOW_INTENSITY
	_world = WorldEnvironment.new()
	_world.environment = _environment
	add_child(_world)


func _build_shell() -> void:
	var depth: float = AFT_Z - FRONT_Z
	var middle_z: float = (AFT_Z + FRONT_Z) * 0.5
	_box(Vector3(HALF_WIDTH * 2.0, SHELL, depth), Vector3(0.0, -SHELL * 0.5, middle_z), _wall_material)
	_box(Vector3(SHELL, HEIGHT, depth), Vector3(-HALF_WIDTH - SHELL * 0.5, HEIGHT * 0.5, middle_z), _wall_material)
	_box(Vector3(SHELL, HEIGHT, depth), Vector3(HALF_WIDTH + SHELL * 0.5, HEIGHT * 0.5, middle_z), _wall_material)
	_box(Vector3(HALF_WIDTH * 2.0, HEIGHT, SHELL), Vector3(0.0, HEIGHT * 0.5, AFT_Z + SHELL * 0.5), _wall_material)
	var lower_height: float = _console_bottom().x
	_box(Vector3(HALF_WIDTH * 2.0, lower_height, SHELL), Vector3(0.0, lower_height * 0.5, FRONT_Z - SHELL * 0.5), _wall_material)
	_panel("front_hatch", PanelArt.FRONT_HATCH_SIZE, PanelArt.FRONT_HATCH,
		_facing(Vector3(0.0, PanelArt.FRONT_HATCH_SIZE.y * 0.5, FRONT_Z + SURFACE_OFFSET), Vector3.BACK), PanelArt.WALL)


## The window bulkhead: four convex pieces around the two triangular openings.
func _build_bulkhead() -> void:
	var pieces: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-HALF_WIDTH, WINDOW_TOP), Vector2(HALF_WIDTH, WINDOW_TOP),
			Vector2(HALF_WIDTH, HEIGHT), Vector2(-HALF_WIDTH, HEIGHT)]),
		PackedVector2Array([Vector2(-WINDOW_INNER_X, BULKHEAD_BOTTOM), Vector2(WINDOW_INNER_X, BULKHEAD_BOTTOM),
			Vector2(WINDOW_INNER_X, WINDOW_TOP), Vector2(-WINDOW_INNER_X, WINDOW_TOP)]),
	]
	for side: float in [-1.0, 1.0]:
		pieces.append(PackedVector2Array([
			Vector2(side * HALF_WIDTH, BULKHEAD_BOTTOM), Vector2(side * WINDOW_INNER_X, BULKHEAD_BOTTOM),
			Vector2(side * WINDOW_INNER_X, WINDOW_BOTTOM), Vector2(side * WINDOW_OUTER_X, WINDOW_TOP),
			Vector2(side * HALF_WIDTH, WINDOW_TOP)]))
	for piece in pieces:
		var wall := MeshInstance3D.new()
		wall.mesh = CabinMesh.prism(piece, BULKHEAD)
		wall.material_override = _wall_material
		wall.position = Vector3(0.0, 0.0, FRONT_Z)
		add_child(wall)
	var pillar_center := Vector3(0.0, (WINDOW_BOTTOM + WINDOW_TOP) * 0.5, FRONT_Z + SURFACE_OFFSET)
	_panel("pillar", PanelArt.PILLAR_SIZE, PanelArt.PILLAR, _facing(pillar_center, Vector3.BACK))
	for side: float in [-1.0, 1.0]:
		_build_window([Vector2(side * WINDOW_OUTER_X, WINDOW_TOP), Vector2(side * WINDOW_INNER_X, WINDOW_TOP),
			Vector2(side * WINDOW_INNER_X, WINDOW_BOTTOM)])


func _build_window(corners: Array[Vector2]) -> void:
	var glass_z: float = FRONT_Z - GLASS_INSET
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner in corners:
		st.set_normal(Vector3.BACK)
		st.add_vertex(Vector3(corner.x, corner.y, glass_z))
	var glass := MeshInstance3D.new()
	glass.mesh = st.commit()
	glass.material_override = _glass_material()
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)
	# The commander's landing-point scale is etched into the left window.
	if corners[0].x < 0.0:
		var marks := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(0.045, 0.42)
		marks.mesh = plane
		var ink := _plain_material(Color(0.67, 0.8, 0.85, 0.37), 1.0)
		ink.albedo_texture = PanelArt.texture("window_scale", plane.size, [{"kind": "scale"}], Color.TRANSPARENT)
		ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.render_priority = 1
		marks.material_override = ink
		marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.position = Vector3(-0.225, 1.72, glass_z + 0.005)
		add_child(marks)
	var centroid := Vector2.ZERO
	for corner in corners:
		centroid += corner
	centroid /= corners.size()
	for i in corners.size():
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % corners.size()]
		var edge: Vector2 = b - a
		var mid: Vector2 = (a + b) * 0.5
		var outward: Vector2 = Vector2(edge.y, -edge.x).normalized()
		if outward.dot(mid - centroid) < 0.0:
			outward = -outward
		var place: Vector2 = mid + outward * (GASKET * 0.5)
		var length: float = maxf(edge.length() - 0.004, 0.01)
		var gasket := _box(Vector3(length, GASKET, FRAME_DEPTH),
			Vector3(place.x, place.y, FRONT_Z + FRAME_GAP + FRAME_DEPTH * 0.5), _dark_material)
		gasket.rotation.z = edge.angle()
		gasket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The compression ring is bolted to the outside of the seal.
		var n := Vector3(outward.x, outward.y, 0.0)
		var axis := Basis(Vector3.BACK, edge.angle())
		var anchor := Vector3(place.x, place.y, FRONT_Z + 0.015)
		_hardware.block(anchor, Vector3(length, 0.027, 0.038), Hardware.RUBBER,
			Hardware.Finish.PAINT, axis)
		var rim := anchor + n * 0.025
		_hardware.block(rim, Vector3(length, 0.026, 0.054), Hardware.ENAMEL, Hardware.Finish.ALLOY, axis)
		_hardware.block(anchor + n * 0.01 + Vector3.BACK * 0.02, Vector3(length, 0.007, 0.01),
			Hardware.STEEL, Hardware.Finish.ALLOY, axis)
		var count := ceili(length / 0.08)
		for j in count:
			var dist: float = length * ((j + 0.5) / count - 0.5)
			_hardware.screw(rim + axis.x * dist + Vector3.BACK * 0.027, 0.0055)


func _build_consoles() -> void:
	var size: Vector2 = PanelArt.CONSOLE_SIZE
	var top := Vector2(BULKHEAD_BOTTOM, FRONT_Z)
	var bottom: Vector2 = _console_bottom()
	var wedge := MeshInstance3D.new()
	wedge.mesh = CabinMesh.prism(PackedVector2Array([Vector2(top.y, top.x), Vector2(bottom.y, bottom.x),
		Vector2(FRONT_Z, bottom.x)]), HALF_WIDTH * 2.0)
	wedge.material_override = _wall_material
	wedge.transform = Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(-HALF_WIDTH, 0.0, 0.0))
	add_child(wedge)
	var tilt: float = deg_to_rad(CONSOLE_TILT_DEG)
	var normal := Vector3(0.0, sin(tilt), cos(tilt))
	var center := Vector3(0.0, (top.x + bottom.x) * 0.5, (top.y + bottom.y) * 0.5) + normal * SURFACE_OFFSET
	_panel("console", size, PanelArt.CONSOLE, _facing(center, normal, Vector3(0.0, cos(tilt), -sin(tilt))))

	var console_size: Vector2 = PanelArt.SIDE_CONSOLE_SIZE
	var length: float = SIDE_CONSOLE_Z.y - SIDE_CONSOLE_Z.x
	for side: float in [-1.0, 1.0]:
		var width: float = HALF_WIDTH - SIDE_CONSOLE_INNER_X
		var middle := Vector3(side * (SIDE_CONSOLE_INNER_X + width * 0.5), SIDE_CONSOLE_TOP * 0.5,
			(SIDE_CONSOLE_Z.x + SIDE_CONSOLE_Z.y) * 0.5)
		_box(Vector3(width, SIDE_CONSOLE_TOP, length), middle, _wall_material)
		var along := Vector3.FORWARD if side < 0.0 else Vector3.BACK
		var basis := Basis(along, Vector3.UP.cross(along), Vector3.UP)
		var top_center := Vector3(middle.x, SIDE_CONSOLE_TOP + SURFACE_OFFSET, middle.z)
		_panel("side_console", console_size, PanelArt.SIDE_CONSOLE, Transform3D(basis, top_center))


func _build_side_panels() -> void:
	var yaw: float = deg_to_rad(BREAKER_PANEL_YAW_DEG)
	var inset: float = PanelArt.BREAKERS_SIZE.x * 0.5 * sin(yaw) + SURFACE_OFFSET
	for side: float in [-1.0, 1.0]:
		var normal := Vector3(-side * cos(yaw), 0.0, sin(yaw))
		var center := Vector3(side * (HALF_WIDTH - inset), BREAKER_PANEL_Y, BREAKER_PANEL_Z)
		_panel("breakers", PanelArt.BREAKERS_SIZE, PanelArt.BREAKERS, _facing(center, normal))
	_panel("ecs", PanelArt.ECS_SIZE, PanelArt.ECS, _facing(ECS_PANEL_CENTER, Vector3.LEFT))
	var canister := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = CANISTER_SIZE.x
	cylinder.bottom_radius = CANISTER_SIZE.x
	cylinder.height = CANISTER_SIZE.y
	canister.mesh = cylinder
	canister.material_override = _metal_material
	canister.position = CANISTER_POSITION
	add_child(canister)


func _build_mailbox() -> void:
	_mailbox = Node3D.new()
	_mailbox.position = MAILBOX_CENTER
	_mailbox.visible = false
	add_child(_mailbox)
	var size: Vector3 = MAILBOX_SIZE
	var h := Hardware.new()
	h.block(Vector3.ZERO, size, MAILBOX_CANISTER)
	var face: float = -size.x * 0.5
	# Perforated grids and overlapping tape as seen in AS13-62-8929.
	var holes := _plain_material(Color.WHITE, 0.6)
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	image.fill(MAILBOX_GRILLE_METAL)
	image.fill_rect(Rect2i(1, 1, 6, 6), MAILBOX_PERFORATED)
	image.generate_mipmaps()
	holes.albedo_texture = ImageTexture.create_from_image(image)
	holes.uv1_triplanar = true
	holes.uv1_scale = Vector3.ONE / MAILBOX_HOLE_PITCH_M
	for row: float in [-1.0, 1.0]:
		for col: float in [-1.0, 1.0]:
			var center := Vector3(face - 0.001, row * size.y * 0.238, col * size.z * 0.238)
			h.block(center, Vector3(0.004, size.y * 0.46, size.z * 0.46), Hardware.STEEL)
			_box(Vector3(0.005, size.y * 0.43, size.z * 0.43), center + Vector3.LEFT * 0.001, holes, _mailbox)
		h.block(Vector3(face - 0.005, 0, row * 0.052), Vector3(0.003, size.y + 0.003, 0.018), MAILBOX_TAPE)
		h.block(Vector3(face - 0.008, row * 0.052, 0), Vector3(0.003, 0.018, size.z + 0.003), MAILBOX_TAPE)
		h.block(Vector3(0, row * size.y * 0.5, 0), Vector3(size.x, 0.004, size.z), Hardware.STEEL)
	h.block(Vector3(face - 0.011, 0, 0), Vector3(0.003, 0.056, 0.056), MAILBOX_TAPE,
		Hardware.Finish.PAINT, Basis(Vector3.RIGHT, PI / 4))
	var bag := _plain_material(MAILBOX_BAG, 0.25)
	bag.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bag.cull_mode = BaseMaterial3D.CULL_DISABLED
	_box(Vector3(size.x * 0.6, size.y + 0.024, size.z + 0.024), Vector3(size.x * 0.22, 0.0, 0.0), bag, _mailbox)
	# The hose clears the side table and bends toward the floor.
	var hose := MeshInstance3D.new()
	var a := Vector3(-0.089, -size.y * 0.5, 0.0)
	var b := Vector3(-0.24, -0.35, -0.03)
	var c := Vector3(-0.18, -0.68, -0.08)
	hose.mesh = CabinMesh.tube(a, b, c, 0.024, 14, 10)
	hose.material_override = _plain_material(MAILBOX_HOSE, 0.75)
	_mailbox.add_child(hose)
	for i in 46:
		var t: float = i / 45.0
		var point := a.lerp(b, t).lerp(b.lerp(c, t), t)
		var tangent := (b - a).lerp(c - b, t).normalized()
		h.frame = _facing(point, tangent)
		if i == 2 or i == 13:
			h.stud(Vector3.ZERO, 0.029, 0.026, Hardware.STEEL)
		elif i > 14:
			h.stud(Vector3.ZERO, 0.026, 0.006, MAILBOX_HOSE, Hardware.Finish.PAINT)
	h.mount(_mailbox)


func _build_overhead() -> void:
	var hole: Rect2 = OVERHEAD_WINDOW
	var y: float = HEIGHT + SHELL * 0.5
	var full_x := Vector2(-HALF_WIDTH, HALF_WIDTH)
	var strips: Array[Rect2] = [
		Rect2(full_x.x, FRONT_Z, full_x.y - full_x.x, hole.position.y - FRONT_Z),
		Rect2(full_x.x, hole.end.y, full_x.y - full_x.x, AFT_Z - hole.end.y),
		Rect2(full_x.x, hole.position.y, hole.position.x - full_x.x, hole.size.y),
		Rect2(hole.end.x, hole.position.y, full_x.y - hole.end.x, hole.size.y),
	]
	for strip in strips:
		_box(Vector3(strip.size.x, SHELL, strip.size.y), Vector3(strip.get_center().x, y, strip.get_center().y), _wall_material)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = hole.size
	glass.mesh = quad
	glass.material_override = _glass_material()
	glass.transform = _facing(Vector3(hole.get_center().x, HEIGHT + SHELL * 0.5, hole.get_center().y), Vector3.DOWN, Vector3.FORWARD)
	add_child(glass)
	var hatch_size: Vector2 = PanelArt.HATCH_SIZE
	var disc := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = hatch_size.x * 0.5
	cylinder.bottom_radius = hatch_size.x * 0.5
	cylinder.height = HATCH_DEPTH
	disc.mesh = cylinder
	disc.material_override = _metal_material
	disc.position = Vector3(HATCH_CENTER.x, HEIGHT - HATCH_DEPTH * 0.5, HATCH_CENTER.z)
	add_child(disc)
	var hatch_center := Vector3(HATCH_CENTER.x, HEIGHT - HATCH_DEPTH - SURFACE_OFFSET, HATCH_CENTER.z)
	_panel("hatch", hatch_size, PanelArt.HATCH, _facing(hatch_center, Vector3.DOWN, Vector3.FORWARD), Color(0.0, 0.0, 0.0, 0.0))


func _build_outside() -> void:
	_sun = DirectionalLight3D.new()
	_sun.light_energy = SUN_ENERGY
	_sun.light_cull_mask = OUTSIDE_LAYER
	add_child(_sun)
	var eye: Vector3 = PRESETS[START_PRESET]["position"]
	var left_window := Vector3((-WINDOW_OUTER_X - 2.0 * WINDOW_INNER_X) / 3.0, (2.0 * WINDOW_TOP + WINDOW_BOTTOM) / 3.0, FRONT_Z)
	var between_windows := Vector3(-0.28, 1.31, FRONT_Z)

	var earth := Node3D.new()
	earth.position = eye + (left_window - eye).normalized() * EARTH_DISTANCE
	earth.rotation = Vector3(-0.22, 1.46, -0.32)
	earth.add_child(_sphere(EARTH_RADIUS, Bodies.earth_material()))
	earth.add_child(_sphere(EARTH_RADIUS * CLOUD_SCALE, Bodies.cloud_material()))
	var atmosphere := Bodies.atmosphere_material()
	if atmosphere.shader != null:
		earth.add_child(_sphere(EARTH_RADIUS * ATMOSPHERE_SCALE, atmosphere))
	add_child(earth)
	_bodies["earth"] = earth

	var moon := Node3D.new()
	moon.position = eye + (between_windows - eye).normalized() * MOON_DISTANCE
	moon.add_child(_sphere(MOON_RADIUS, Bodies.moon_material()))
	add_child(moon)
	_bodies["moon"] = moon


func _build_lights() -> void:
	for spec: Dictionary in LIGHTS:
		var light := OmniLight3D.new()
		light.position = spec["position"]
		light.light_color = spec["color"]
		light.omni_range = spec["range"]
		light.shadow_enabled = spec.get("shadow", false)
		if light.shadow_enabled:
			light.shadow_bias = 0.035
			light.shadow_normal_bias = 1.2
			light.shadow_blur = 1.5
		light.light_cull_mask = CABIN_LAYER
		add_child(light)
		_lights.append(light)
		_base_energy[light] = spec["energy"]
	_alarm_bounce = OmniLight3D.new()
	_alarm_bounce.position = Vector3(-0.08, 1.21, -0.5)
	_alarm_bounce.light_color = Color("#ff381b")
	_alarm_bounce.light_energy = 0.0
	_alarm_bounce.omni_range = 1.9
	_alarm_bounce.light_cull_mask = CABIN_LAYER
	add_child(_alarm_bounce)


func _build_floaters() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Tuning.FLOAT_SEED
	var checklist := _floater(Vector3(-0.76, 1.39, -0.42))
	var book := Hardware.new()
	book.block(Vector3.ZERO, Vector3(0.158, 0.206, 0.014), CHECKLIST_COVER)
	for side: float in [-1.0, 1.0]:
		book.block(Vector3(0, 0, 0.008 * side), Vector3(0.16, 0.21, 0.002), CHECKLIST_COVER)
		var cover := MeshInstance3D.new()
		var face := QuadMesh.new()
		face.size = Vector2(0.16, 0.21)
		cover.mesh = face
		var cover_mat := _plain_material(Color.WHITE, 0.88)
		cover_mat.albedo_texture = PanelArt.texture("checklist", face.size,
			[{"kind": "checklist"}], CHECKLIST_COVER)
		cover.material_override = cover_mat
		cover.transform = _facing(Vector3.BACK * 0.0095 * side, Vector3.BACK * side)
		checklist.add_child(cover)
	for i in 14:
		book.frame = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.077, -0.094 + i * 0.0144, 0.0))
		book.ring(Vector3.ZERO, 0.014, Hardware.BLACK)
	book.frame = Transform3D.IDENTITY
	for i in 4:
		var tint: Color = Hardware.GOLD if i % 2 == 0 else Hardware.RED
		book.block(Vector3(0.08, 0.07 - i * 0.026, 0.0), Vector3(0.014, 0.022, 0.002), tint)
	book.mount(checklist)
	checklist.rotation = Vector3(0.12, 0.30, -0.28)

	# A folded stowage pouch, with webbing wrapped round it.
	var bag := _floater(Vector3(0.69, 1.51, -0.26))
	var straps := Hardware.new()
	straps.block(Vector3.ZERO, Vector3(0.187, 0.109, 0.076), BAG_FABRIC)
	for side: float in [-1.0, 1.0]:
		straps.block(Vector3(0.0, 0.027, side * 0.038), Vector3(0.177, 0.048, 0.007), BAG_FABRIC.darkened(0.14))
		straps.block(Vector3(side * 0.055, 0.0, 0.0), Vector3(0.016, 0.116, 0.089), Hardware.IVORY)
		straps.block(Vector3(side * 0.055, -0.008, 0.048), Vector3(0.022, 0.019, 0.009), Hardware.BLACK)
		straps.block(Vector3(0.0, -0.009, side * 0.043), Vector3(0.054, 0.026, 0.002), Hardware.RED)
	straps.guard(Vector3.UP * 0.042, 0.075, 0.06, 0.004, Hardware.STEEL)
	straps.mount(bag)
	bag.rotation = Vector3(0.22, -0.75, 0.6)

	var hose := _floater(Vector3(0.50, 0.88, -0.32))
	var tube := MeshInstance3D.new()
	var a := Vector3(-0.16, 0.0, 0.0)
	var b := Vector3(0.0, 0.13, 0.06)
	var c := Vector3(0.16, -0.03, 0.13)
	tube.mesh = CabinMesh.tube(a, b, c, 0.016, 16, 10)
	tube.material_override = _plain_material(HOSE_COLOR, 0.75)
	hose.add_child(tube)
	var collars := Hardware.new()
	for i in 33:
		var t: float = i / 32.0
		var p := a.lerp(b, t).lerp(b.lerp(c, t), t)
		var tangent := (b - a).lerp(c - b, t).normalized()
		collars.frame = _facing(p, tangent)
		if i == 0 or i == 32:
			collars.stud(Vector3.ZERO, 0.024, 0.035, Hardware.STEEL)
			collars.stud(Vector3.ZERO, 0.018, 0.037, Hardware.BLACK)
			collars.ring(Vector3.ZERO, 0.026, Hardware.RED)
		else:
			collars.stud(Vector3.ZERO, 0.018, 0.005, Hardware.IVORY, Hardware.Finish.PAINT)
	collars.mount(hose)
	for floater: Floater in [checklist, bag, hose]:
		floater.setup(rng)


func _build_camera() -> void:
	camera = CabinCamera.new()
	camera.fov = CAMERA_FOV_DEG
	camera.near = CAMERA_NEAR
	camera.far = CAMERA_FAR
	camera.current = true
	add_child(camera)
	var transforms: Dictionary = {}
	for preset_name: String in PRESETS:
		var spec: Dictionary = PRESETS[preset_name]
		var from: Vector3 = spec["position"]
		transforms[preset_name] = Transform3D(Basis.looking_at(spec["target"] - from, Vector3.UP), from)
	camera.setup(transforms, START_PRESET)


# --- Pieces ---

## The printed face, physical actuators and warning lamps share a layout.
func _panel(key: String, size: Vector2, layout: Array, where: Transform3D, background: Color = PanelArt.FACE) -> MeshInstance3D:
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	panel.mesh = quad
	var material := StandardMaterial3D.new()
	material.albedo_texture = PanelArt.texture(key, size, layout, background)
	material.roughness = 0.59
	_apply_paint(material)
	# Dim integral panel illumination keeps the scales visible during power-down.
	material.emission_enabled = true
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission = Color("#ffdbb0")
	material.emission_texture = material.albedo_texture
	material.emission_energy_multiplier = 0.075
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if background.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	panel.material_override = material
	panel.transform = where
	add_child(panel)
	for element: Dictionary in layout:
		_instruments.install(_hardware, panel, size, element)
		if element["kind"] == "lamp":
			_add_lamp(panel, size, element)
	return panel


func _add_lamp(panel: MeshInstance3D, size: Vector2, element: Dictionary) -> void:
	var lamp_name: String = element["name"]
	if not _lamps.has(lamp_name):
		var color: Color = PanelArt.lamp_color(element["color"])
		var lit := StandardMaterial3D.new()
		lit.albedo_color = PanelArt.RED_UNLIT if element["color"] == "red" else PanelArt.AMBER_UNLIT
		lit.emission_enabled = true
		lit.emission = color
		lit.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		lit.emission_texture = PanelArt.lamp_diffuser()
		lit.roughness = 0.26
		lit.emission_energy_multiplier = 0.0
		_lamps[lamp_name] = lit
	var w: float = element["w"]
	var h: float = element["h"]
	var lamp := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(w, h) * 0.86
	lamp.mesh = quad
	lamp.material_override = _lamps[lamp_name]
	lamp.position = _on_panel(size, float(element["x"]) + w * 0.5, float(element["y"]) + h * 0.5)
	panel.add_child(lamp)


## A point on a panel quad, from layout metres (origin top left, y down) to the quad's local space.
func _on_panel(size: Vector2, x: float, y: float) -> Vector3:
	return Vector3(x - size.x * 0.5, size.y * 0.5 - y, SURFACE_OFFSET)


func _floater(where: Vector3) -> Floater:
	var floater := Floater.new()
	floater.position = where
	add_child(floater)
	return floater


func _box(size: Vector3, where: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.material_override = material
	box.position = where
	(parent if parent != null else self).add_child(box)
	return box


func _sphere(radius: float, material: Material) -> MeshInstance3D:
	var sphere := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 64
	mesh.rings = 32
	sphere.mesh = mesh
	sphere.material_override = material
	sphere.layers = OUTSIDE_LAYER
	sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sphere


## A transform whose +Z faces along normal, with local +Y as close to up as possible.
func _facing(where: Vector3, normal: Vector3, up: Vector3 = Vector3.UP) -> Transform3D:
	return Transform3D(Basis.looking_at(-normal, up), where)


## (y, z) of the main console's bottom edge.
func _console_bottom() -> Vector2:
	var tilt: float = deg_to_rad(CONSOLE_TILT_DEG)
	var length: float = PanelArt.CONSOLE_SIZE.y
	return Vector2(BULKHEAD_BOTTOM - length * cos(tilt), FRONT_Z + length * sin(tilt))


func _plain_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _glass_material() -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.27, 0.40, 0.55, 0.038)
	glass.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return glass



## Bracing, instrument hoods, cabin lamps, sockets, and the cable runs that
## disappear into the side tables. Keep the window centre clear of the HUD.
func _build_fittings() -> void:
	var h := _hardware
	for side: float in [-1.0, 1.0]:
		_build_rail(side)
		h.frame = _facing(Vector3(side * 0.72, 1.39, FRONT_Z), Vector3.BACK)
		h.block(Vector3.ZERO, Vector3(0.42, 0.23, 0.052), Hardware.BLACK)
		h.block(Vector3.BACK * 0.029, Vector3(0.407, 0.215, 0.009), Hardware.ENAMEL)
		for j in 13:
			h.block(Vector3(-0.165 + j * 0.016, 0.01, 0.035), Vector3(0.009, 0.132, 0.004), Hardware.RUBBER)
		for row in 2:
			var socket := Vector3(0.116, 0.049 - row * 0.087, 0.035)
			h.stud(socket, 0.038, 0.02, Hardware.BLACK)
			h.ring(socket + Vector3.BACK * 0.017, 0.033, Hardware.STEEL)
			h.stud(socket + Vector3.BACK * 0.028, 0.025, 0.033, Hardware.ENAMEL)
			for rib in 5:
				h.stud(socket + Vector3.BACK * (0.026 + rib * 0.005), 0.027, 0.002,
					Hardware.STEEL if rib != 2 else Hardware.BLACK)
			h.stud(socket + Vector3.BACK * 0.054, 0.018, 0.018, Hardware.RUBBER)
			h.stud(socket + Vector3.BACK * 0.063, 0.016, 0.006, Hardware.GOLD if row == 0 else Hardware.RED)
			var start := h.frame * (socket + Vector3.BACK * 0.033)
			_cable(start, start + Vector3(0.0, -0.05, 0.28),
				Vector3(side * (1.06 - row * 0.04), SIDE_CONSOLE_TOP, -0.49), 0.012,
				Hardware.BLACK if row else Hardware.STEEL)
		for i: float in [-1.0, 1.0]:
			for j: float in [-1.0, 1.0]:
				h.screw(Vector3(i * 0.189, j * 0.095, 0.034))
		h.frame = _facing(Vector3(side * 0.546, 2.118, FRONT_Z), Vector3.BACK)
		h.block(Vector3.ZERO, Vector3(0.82, 0.126, 0.13), Hardware.BLACK)
		h.block(Vector3.BACK * 0.061, Vector3(0.799, 0.109, 0.017), Hardware.ENAMEL)
		h.guard(Vector3.BACK * 0.071, 0.48, 0.068, 0.014, Hardware.IVORY)
		for x: float in [-0.365, 0.365]:
			h.screw(Vector3(x, 0, 0.071), 0.01)
		h.frame = _facing(Vector3(side * 1.01, 1.72, FRONT_Z), Vector3.BACK)
		h.block(Vector3.ZERO, Vector3(0.116, 0.435, 0.107), Hardware.RUBBER)
		h.block(Vector3.BACK * 0.054, Vector3(0.102, 0.425, 0.018), Hardware.ENAMEL)
		h.guard(Vector3.BACK * 0.064, 0.272, 0.11, 0.014, Hardware.STEEL, PI / 2.0)
		h.frame = _facing(Vector3(side * 0.74, HEIGHT, -0.012), Vector3.DOWN, Vector3.FORWARD)
		h.block(Vector3.BACK * 0.011, Vector3(0.179, 0.461, 0.04), Hardware.RUBBER)
		h.block(Vector3.BACK * 0.033, Vector3(0.148, 0.444, 0.024), Hardware.STEEL)
		h.block(Vector3.BACK * 0.044, Vector3(0.092, 0.39, 0.018), Color("#ffdb9c"), Hardware.Finish.LUMINOUS)
		for i in 7:
			h.block(Vector3(0.0, -0.168 + i * 0.056, 0.056), Vector3(0.121, 0.005, 0.015), Hardware.RUBBER)
		for j in 4:
			var x: float = side * (0.901 + j * 0.034)
			var col: Color = Hardware.BLACK if j == 0 or j == 2 else Hardware.STEEL
			_cable(Vector3(x, HEIGHT, -0.77), Vector3(x, 1.973 - j * 0.016, -0.234),
				Vector3(x, 2.151, AFT_Z), 0.015, col)
		h.frame = _facing(Vector3(side * 0.86, 1.36, AFT_Z), Vector3.FORWARD)
		h.block(Vector3.ZERO, Vector3(0.46, 1.4, 0.065), Hardware.ENAMEL)
		for row in 4:
			var p := Vector3(0.0, 0.515 - row * 0.34, 0.037)
			h.block(p, Vector3(0.393, 0.312, 0.029), Hardware.RUBBER)
			h.block(p + Vector3.BACK * 0.018, Vector3(0.366, 0.291, 0.015), Hardware.ENAMEL)
			h.guard(p + Vector3(0.0, 0.074, 0.034), 0.134, 0.043, 0.009, Hardware.IVORY)
	h.frame = _facing(Vector3(0.0, 1.278, FRONT_Z), Vector3.BACK)
	h.block(Vector3.ZERO, Vector3(1.86, 0.042, 0.07), Hardware.BLACK)
	h.block(Vector3.BACK * 0.036, Vector3(1.86, 0.02, 0.011), Hardware.ENAMEL)
	for i in 21:
		h.screw(Vector3(-0.9 + i * 0.09, 0, 0.042))
	h.frame = _facing(Vector3(0.0, 1.3, AFT_Z), Vector3.FORWARD)
	h.block(Vector3.ZERO, Vector3(1.21, 1.44, 0.058), Hardware.RUBBER)
	for column in 2:
		for row in 5:
			var p := Vector3(-0.29 + column * 0.58, 0.56 - row * 0.28, 0.042)
			h.block(p, Vector3(0.555, 0.261, 0.088), Hardware.ENAMEL)
			h.guard(p + Vector3.BACK * 0.049, 0.168, 0.049, 0.008, Hardware.STEEL)
	h.frame = Transform3D.IDENTITY


## The rail under each window carries the equipment plate and fold-down
## shade latch. Keep the hardware on the metal side of the inclined gasket.
func _build_rail(side: float) -> void:
	var h := _hardware
	var origin := Vector3(side * 0.754, 1.606, FRONT_Z)
	var seat := _facing(origin, Vector3.BACK)
	h.frame = seat
	h.block(Vector3.ZERO, Vector3(0.34, 0.159, 0.017), Hardware.RUBBER)
	h.block(Vector3.BACK * 0.009, Vector3(0.331, 0.15, 0.007), Hardware.ENAMEL, Hardware.Finish.ALLOY)
	var nameplate := Transform3D(seat.basis, origin + Vector3(0.056 * -side, 0, 0.014))
	if side < 0:
		_panel("identity", PanelArt.PLATE_SIZE, PanelArt.IDENTITY, nameplate, PanelArt.BEZEL)
		h.frame = seat
		var patch_path := "res://assets/images/apollo_insignia.svg"
		if ResourceLoader.exists(patch_path):
			var insignia := MeshInstance3D.new()
			var mesh := QuadMesh.new()
			mesh.size = Vector2(0.112, 0.112)
			var mat := _plain_material(Color("#d8d4c5"), 0.67)
			# The title's SVG is imported for 2D use. Build mip levels here so
			# the much smaller physical patch stays steady during zero-g drift.
			var patch: Texture2D = load(patch_path)
			var surface := patch.get_image()
			if surface != null and not surface.is_compressed() and not surface.has_mipmaps():
				surface.generate_mipmaps()
				patch = ImageTexture.create_from_image(surface)
			mat.albedo_texture = patch
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			insignia.material_override = mat
			insignia.mesh = mesh
			insignia.transform = seat.translated_local(Vector3(-0.094, 0.0, 0.014))
			add_child(insignia)
	else:
		_panel("window", PanelArt.PLATE_SIZE, PanelArt.WINDOW, nameplate, PanelArt.BEZEL)
		h.frame = seat
		h.stud(Vector3(0.093, 0, 0.024), 0.043, 0.027, Hardware.RUBBER)
		h.ring(Vector3(0.093, 0, 0.037), 0.043, Hardware.STEEL)
		h.block(Vector3(0.093, 0, 0.05), Vector3(0.066, 0.018, 0.029), Hardware.RED,
			Hardware.Finish.PAINT, Basis(Vector3.BACK, 0.37))
	for u: float in [-0.152, 0.152]:
		for v: float in [-0.06, 0.06]:
			h.screw(Vector3(u, v, 0.013), 0.005)
	h.frame = _facing(Vector3(side * 0.406, 1.359, FRONT_Z), Vector3.BACK)
	h.block(Vector3.ZERO, Vector3(0.148, 0.064, 0.028), Hardware.BLACK)
	h.block(Vector3.BACK * 0.014, Vector3(0.130, 0.049, 0.011), Hardware.STEEL, Hardware.Finish.ALLOY)
	h.guard(Vector3.BACK * 0.019, 0.088, 0.051, 0.008, Hardware.IVORY)
	for x: float in [-0.055, 0.055]:
		h.screw(Vector3(x, -0.012, 0.020), 0.004)
	# Lock pins along the sloped sill.
	var a := Vector3(side * WINDOW_INNER_X, WINDOW_BOTTOM, FRONT_Z)
	var b := Vector3(side * WINDOW_OUTER_X, WINDOW_TOP, FRONT_Z)
	var along := (b - a).normalized()
	var outward := Vector3(side * along.y, -absf(along.x), 0)
	var angle: float = Vector2(along.x, along.y).angle()
	for t: float in [0.28, 0.74]:
		h.frame = Transform3D(Basis(Vector3.BACK, angle), a.lerp(b, t) + outward * 0.058)
		h.block(Vector3.BACK * 0.008, Vector3(0.10, 0.024, 0.021), Hardware.ENAMEL)
		h.stud(Vector3.BACK * 0.027, 0.009, 0.074, Hardware.STEEL,
			Hardware.Finish.ALLOY, Basis(Vector3.UP, PI * 0.5))
		for x: float in [-0.029, 0.029]:
			h.block(Vector3(x, 0, 0.023), Vector3(0.011, 0.023, 0.024), Hardware.STEEL)
			h.screw(Vector3(x, 0, 0.036), 0.0038)
	h.frame = Transform3D.IDENTITY


func _cable(start: Vector3, bend: Vector3, end: Vector3, radius: float, color: Color) -> void:
	var cable := MeshInstance3D.new()
	cable.mesh = CabinMesh.tube(start, bend, end, radius, 13, 9)
	cable.material_override = _plain_material(color, 0.55)
	add_child(cable)
	# Correctly orient ferrules and identification bands on the Bezier centreline.
	var saved := _hardware.frame
	for t: float in [0.17, 0.67]:
		var location := start.lerp(bend, t).lerp(bend.lerp(end, t), t)
		var tangent := (bend - start).lerp(end - bend, t).normalized()
		_hardware.frame = _facing(location, tangent)
		_hardware.stud(Vector3.ZERO, radius * 1.14, 0.021, Hardware.IVORY)
		for end_z: float in [-0.008, 0.008]:
			_hardware.stud(Vector3.BACK * end_z, radius * 1.18, 0.003, Hardware.BLACK)
	_hardware.frame = saved


## Optical reference for the manual midcourse correction. The pilot sits still while the
## outside sky and Sun turn together in the spacecraft frame.
var _reference: Vector3


func begin_sighting() -> void:
	camera_go_to("front_windows",true)
	set_outside_view("earth")
	camera.set_process(false)
	camera.fov = 34.0
	camera.position = PRESETS.front_windows.position
	camera.basis = Basis.looking_at(Vector3(0.018,0.157,-1.0),Vector3.UP)
	_reference = _bodies.earth.position


func set_attitude(error: Vector2) -> void:
	var rotation_frame := Basis.from_euler(Vector3(-error.y,-error.x,0))
	_bodies.earth.position = camera.position + rotation_frame*(_reference-camera.position)
	_sun.basis = rotation_frame * Basis.looking_at(Vector3(-1.0,0.0,-0.17),Vector3.UP)
	_environment.sky_rotation = rotation_frame.get_euler()


func sight_target() -> Vector2:
	return camera.unproject_position(_reference)


func sight_earth() -> Vector2:
	return camera.unproject_position(_bodies.earth.position)


func end_sighting() -> void:
	_bodies.earth.position = _reference
	_environment.sky_rotation = Vector3.ZERO
	set_outside_view("earth")
	camera.set_process(true)
	camera_go_to("front_windows",true)
