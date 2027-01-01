extends RefCounted
## The Apollo 13 spacecraft for the exterior shots, from simple shapes at about real size in
## metres: the Service Module with the Sector 4 panel that blew off and the bay behind it, the
## Command Module Odyssey, and the Lunar Module Aquarius docked roof first to Odyssey's nose.
## Stack axis: -Z is the Service Module engine, +Z is Aquarius's footpads. Sector 4 faces +X.
## Construct with a parent node; the fields below are what the exterior shots animate.
## Finishes follow the 1970 photos: a polished aluminium Service Module with white radiator
## bands, Aquarius's ascent stage mostly aluminized with dark panels, and gold foil below it.

const SpaceMesh := preload("res://scenes/space/space_mesh.gd")
const CLADDING_SHADER := "res://scenes/space/cladding.gdshader"
const CabinMesh := preload("res://scenes/cabin/cabin_mesh.gd")

# --- Service Module ---
const SM_RADIUS := 1.96
const SM_AFT_Z := -3.0
const SM_FORE_Z := 2.0
## Sector 4: the panel covers this angle either side of +X, from BAY_AFT_Z to BAY_FORE_Z.
const BAY_HALF_ANGLE := 0.52
const BAY_AFT_Z := -2.7
const BAY_FORE_Z := 1.75
const NOZZLE_EXIT_Z := -6.0
## The white band of power system radiators round the forward end, and the two environmental
## control radiators lower down, each this wide.
const EPS_BAND_AFT_Z := 0.95
const ECS_PANEL_HALF_ANGLE := 0.35
const ECS_PANEL_ANGLES: Array[float] = [2.1, 4.2]
const RADIATOR_RIBS := 14.0
# --- Command Module, built with its base at z = 0 ---
const CM_BASE_Z := 2.1
const CM_TOP := 3.45
## Where the cone's surface is at a height: radius from 1.98 at the base to 0.56 at 3.0 m.
const CM_CONE_BASE := Vector2(1.98, 0.12)
const CM_CONE_TOP := Vector2(0.56, 3.0)
# --- Lunar Module, built upright (+Y toward Odyssey, +X its front), tunnel top at the origin ---
const LM_DOCK_Z := 5.6
const LM_ENGINE_EXIT_Y := -5.1
const LM_WINDOW_Y := -1.2
## Landing gear: each leg hinges on the descent stage at LEG_HINGE, its footpad is LEG_FOOT
## further out and down when deployed, and stowed it hangs folded by LEG_STOW_RAD. The front
## leg (+X) carries the ladder; the other three trail contact probes once deployed.
const LEG_DIRECTIONS: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
const LEG_HINGE := Vector2(2.1, -2.75)
const LEG_FOOT := Vector2(2.0, -2.7)
const LEG_STOW_RAD := -0.567
const PROBE_LENGTH := 1.6
const LADDER_RUNG_STEP := 0.3

const WHITE := Color(0.86, 0.86, 0.84)
const SILVER := Color(0.6, 0.62, 0.65)
## Odyssey's skin after reentry: the heat browned and streaked it.
const SCORCHED := Color(0.4, 0.36, 0.31)
const SM_HULL := Color(0.74, 0.75, 0.77)
const RADIATOR := Color(0.9, 0.9, 0.88)
const RADIATOR_RIB := Color(0.66, 0.67, 0.69)
const DARK := Color(0.1, 0.1, 0.11)
const ENGINE := Color(0.26, 0.25, 0.24)
const ENGINE_BELL := Color(0.55, 0.55, 0.56)
const THRUSTER := Color(0.3, 0.29, 0.28)
const HEAT_SHIELD := Color(0.2, 0.16, 0.13)
const LM_ALUMINIZED := Color(0.7, 0.7, 0.68)
const LM_GREY := Color(0.44, 0.44, 0.45)
const LM_BLACK := Color(0.07, 0.07, 0.08)
const FOIL_GOLD := Color(0.81, 0.48, 0.16)
const FOIL_SILVER := Color(0.82, 0.82, 0.8)
const STRUT := Color(0.7, 0.7, 0.72)
const TANK := Color(0.82, 0.82, 0.8)
const FUEL_CELL := Color(0.6, 0.6, 0.62)
const WINDOW_GLASS := Color(0.05, 0.06, 0.07)
const WINDOW_GLOW := Color(1.0, 0.8, 0.5)
## Aquarius's cabin was powered down to the minimum, so its windows glow dimmer than Odyssey's.
const LM_WINDOW_GLOW := Color(0.12, 0.13, 0.14)

static var _foil_bumps: NoiseTexture2D
static var _scorch_streaks: NoiseTexture2D
static var _radiator_ribs: GradientTexture2D
static var _bell: ArrayMesh

var sm: Node3D
var odyssey: Node3D
var aquarius: Node3D
## The Sector 4 panel. Its origin is the middle of the panel, so it can tumble about it.
var panel: Node3D
## What the open bay shows once the panel is gone: tanks, fuel cells and torn insulation.
var bay: Node3D
var cm_windows: Array[StandardMaterial3D] = []
var lm_windows: Array[StandardMaterial3D] = []
var heat_shield: StandardMaterial3D
## Points the shots aim at or emit from, in the stack's space.
var bay_center := Vector3(SM_RADIUS, 0.0, (BAY_AFT_Z + BAY_FORE_Z) * 0.5)
var tunnel_center := Vector3(0.0, 0.0, LM_DOCK_Z)
var lm_engine_exit := Vector3(0.0, 0.0, LM_DOCK_Z - LM_ENGINE_EXIT_Y)
var lm_front := Vector3(1.3, 0.0, LM_DOCK_Z - LM_WINDOW_Y)
## The four legs (each pivots at its hinge), and the parts that only show stowed or deployed.
var _legs: Array[Node3D] = []
var _gear_deployed: Node3D
var _gear_stowed: Node3D


## Combine the small, rigid fittings on each moving assembly into two draw calls.
## The unit meshes keep their original normals under nonuniform instance scaling.
class Fittings:
	var _rods: Array[Transform3D] = []
	var _plates: Array[Transform3D] = []
	var _rod_colors: PackedColorArray = []
	var _plate_colors: PackedColorArray = []

	func rod(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
		var axes := SpaceMesh.along_y(b - a) * Basis.from_scale(Vector3(radius, a.distance_to(b), radius))
		_rods.append(Transform3D(axes, a.lerp(b, 0.5)))
		_rod_colors.append(color.srgb_to_linear())

	func plate(center: Vector3, size: Vector3, color: Color, axes: Basis = Basis.IDENTITY) -> void:
		_plates.append(Transform3D(axes * Basis.from_scale(size), center))
		_plate_colors.append(color.srgb_to_linear())

	func build(parent: Node3D) -> void:
		var metal := StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo = true
		metal.metallic = 0.58
		metal.roughness = 0.39
		var tube := CylinderMesh.new()
		tube.height = 1.0
		tube.bottom_radius = 1.0
		tube.top_radius = 1.0
		tube.rings = 1
		tube.radial_segments = 10
		_batch(parent, tube, _rods, _rod_colors, metal)
		_batch(parent, BoxMesh.new(), _plates, _plate_colors, metal)

	func _batch(parent: Node3D, mesh: Mesh, parts: Array[Transform3D], colors: PackedColorArray, metal: Material) -> void:
		if parts.is_empty():
			return
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = parts.size()
		for i in parts.size():
			batch.set_instance_transform(i, parts[i])
			batch.set_instance_color(i, colors[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = metal
		parent.add_child(node)


func _init(parent: Node3D) -> void:
	sm = Node3D.new()
	odyssey = Node3D.new()
	aquarius = Node3D.new()
	parent.add_child(sm)
	parent.add_child(odyssey)
	parent.add_child(aquarius)
	_build_service_module()
	var cm := Node3D.new()
	cm.position = Vector3(0.0, 0.0, CM_BASE_Z)
	odyssey.add_child(cm)
	heat_shield = build_command_module(cm, cm_windows)
	var lm := Node3D.new()
	# Upright Aquarius: +Y toward Odyssey (stack -Z), +X its front (stack +X).
	lm.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0.0, 0.0, LM_DOCK_Z))
	aquarius.add_child(lm)
	_build_lunar_module(lm)
	set_landing_gear(true)


## Aquarius's legs: folded as launched, or down and locked (Haise, GET 061:00:10).
func set_landing_gear(deployed: bool) -> void:
	for i in _legs.size():
		var side: Vector3 = LEG_DIRECTIONS[i].cross(Vector3.UP).normalized()
		_legs[i].basis = Basis.IDENTITY if deployed else Basis(side, LEG_STOW_RAD)
	_gear_deployed.visible = deployed
	_gear_stowed.visible = not deployed


## Odyssey alone, apex up (+Y), for the reentry and splashdown. Returns the heat shield material.
static func build_capsule(parent: Node3D, windows: Array[StandardMaterial3D], skin_color: Color = SILVER) -> StandardMaterial3D:
	var cm := Node3D.new()
	cm.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3.ZERO)
	parent.add_child(cm)
	return build_command_module(cm, windows, skin_color)


## The Command Module along +Z with its heat shield at z = 0. Returns the heat shield material.
## A SCORCHED skin is the ablator after reentry, rough and streaked; otherwise it is the
## reflective tape the capsule flew in.
static func build_command_module(cm: Node3D, windows: Array[StandardMaterial3D], skin_color: Color = SILVER) -> StandardMaterial3D:
	var scorched: bool = skin_color == SCORCHED
	var skin := paint(skin_color, 0.85 if scorched else 0.34, 0.1 if scorched else 0.7)
	if scorched:
		skin.albedo_texture = _scorch()
		skin.uv1_scale = Vector3(10.0, 1.0, 1.0)
	var shield := paint(HEAT_SHIELD, 0.9)
	shield.emission_enabled = true
	shield.emission = Color(1.0, 0.45, 0.12)
	shield.emission_energy_multiplier = 0.0
	var casing: Material = _cladding(3 if scorched else 1, skin)
	SpaceMesh.add_mesh(cm, SpaceMesh.lathe(PackedVector2Array([Vector2(1.96, 0.0), Vector2(1.986, 0.045),
		CM_CONE_BASE, Vector2(_cone_radius(0.18), 0.18), Vector2(_cone_radius(2.94), 2.94),
		CM_CONE_TOP, Vector2(0.42, 3.2), Vector2(0.0, 3.26)]), 112), casing)
	SpaceMesh.add_mesh(cm, SpaceMesh.lathe(PackedVector2Array([Vector2(0.0, -0.14), Vector2(1.1, -0.09),
		Vector2(1.96, 0.0)]), 32), shield)
	var dark := paint(DARK, 0.6)
	SpaceMesh.add_rod(cm, Vector3(0.0, 0.0, 3.2), Vector3(0.0, 0.0, CM_TOP), 0.42, dark, 16)
	var rim := paint(STRUT.darkened(0.28) if scorched else FOIL_SILVER, 0.35, 0.58)
	_ring(cm, 1.967, 0.14, 0.035, dark)
	_ring(cm, 1.97, 0.19, 0.009, rim)
	_ring(cm, _cone_radius(2.98), 2.98, 0.025, dark)
	_ring(cm, 0.42, 3.32, 0.018, rim)
	# The arched hatch and pressure seals stand proud of the thermal blanket.
	var detail := Fittings.new()
	var gasket := paint(Color("#13151b"),0.77)
	var alloy := paint(Color("#9d927d") if scorched else Color("#d0cacf"),0.32,0.61)
	var frame_color := Color("#6d5944") if scorched else Color("#bbb8aa")
	SpaceMesh.add_mesh(cm, _cone_patch(-0.265,0.265,0.96,2.33,0.013),gasket)
	SpaceMesh.add_mesh(cm, _cone_patch(-0.251,0.251,0.98,2.31,0.023),rim)
	SpaceMesh.add_mesh(cm, _cone_patch(-0.24,0.24,1.01,2.29,0.032),casing)
	for side in [-1,1]:
		for j in 13:
			var at := _on_cone(side*0.243,1.05+j*0.099,0.035)
			detail.rod(at.origin,at.origin+at.basis.z*0.016,0.013,frame_color)
	for z: float in [1.17, 1.60, 2.15]:
		var hinge := _on_cone(-0.25,z,0.046)
		detail.plate(hinge.origin,Vector3(0.14,0.087,0.054),frame_color,hinge.basis)
		detail.rod(hinge*Vector3(0,-0.07,0.027),hinge*Vector3(0,0.07,0.027),0.022,DARK)
	var release := _on_cone(0.086,1.30,0.05)
	detail.plate(release.origin,Vector3(0.29,0.117,0.031),DARK,release.basis)
	detail.plate(release*Vector3(0,0,0.03),Vector3(0.22,0.036,0.04),Color("#c0703e"),release.basis)
	# Bevelled multilayer ports. The forward pair tapers towards the tunnel.
	for spot: Vector3 in [Vector3(0.70,1.72,0.385),Vector3(-0.70,1.72,0.385),
			Vector3(0.40,2.51,0.32),Vector3(-0.40,2.51,0.32),Vector3(0,1.81,0.255)]:
		var glass := paint(Color("#172333"),0.09,0.48)
		glass.emission_enabled = true
		glass.emission = WINDOW_GLOW
		glass.emission_energy_multiplier = 0.0
		windows.append(glass)
		var mount := _on_cone(spot.x,spot.y,0.045 if spot.x==0 else 0.014)
		var forward: bool = spot.y>2.4
		var outline: PackedVector2Array = [Vector2(-0.5,-0.32),Vector2(-0.37,-0.46),Vector2(0.37,-0.46),
			Vector2(0.5,-0.32),Vector2(0.5,0.32),Vector2(0.36,0.46),Vector2(-0.36,0.46),Vector2(-0.5,0.32)]
		if forward:
			outline = [Vector2(-0.51,-0.51),Vector2(-0.39,-0.63),Vector2(0.46,-0.63),
				Vector2(0.49,-0.49),Vector2(-0.13,0.58),Vector2(-0.31,0.58)]
			if spot.x < 0:
				for k in outline.size():
					outline[k].x *= -1.0
		var layers: Array[Material] = [gasket,alloy,dark,glass]
		for layer in 4:
			var scale: float = spot.z * (1.32-0.145*layer)
			var at := mount.translated_local(Vector3(0,0,0.0035*layer))
			at.basis *= Basis.from_scale(Vector3(scale,scale,1.0))
			SpaceMesh.add_mesh(cm,SpaceMesh.plate(outline),layers[layer],at)
		for k in outline.size():
			var v: Vector2 = outline[k]*spot.z*1.115
			var bolt: Vector3 = mount*Vector3(v.x,v.y,0.006)
			detail.rod(bolt,bolt+mount.basis.z*0.006,0.009,DARK)
	# Panel locks, the docking collar, pressure equalization lines and radiating
	# steel ribs around the forward compartment stay readable when the capsule rolls.
	for i in 32:
		var angle: float = i*TAU/32
		var radial := Vector3(cos(angle),sin(angle),0.0)
		var lip: Vector3 = radial*0.423 + Vector3.BACK*3.37
		detail.rod(lip,lip+radial*0.018,0.016,frame_color)
		if i%2==0:
			var at := _on_cone(angle,2.88,0.016)
			detail.plate(at.origin,Vector3(0.07,0.14,0.022),frame_color,at.basis)
			detail.rod(radial*0.573+Vector3.BACK*3.0,radial*0.433+Vector3.BACK*3.205,0.013,frame_color)
	for a: float in [-1.52,1.52,-2.44,2.44]:
		for j in 2:
			var lower := _on_cone(a+j*0.032,0.27,0.023)
			var upper := _on_cone(a+j*0.032,2.24,0.023)
			detail.rod(lower.origin,upper.origin,0.012,frame_color)
		for j in 7:
			var clamp_at := _on_cone(a+0.016,0.31+j*0.31,0.035)
			detail.plate(clamp_at.origin,Vector3(0.12,0.032,0.02),DARK,clamp_at.basis)
	_ring(cm,0.427,3.22,0.024,alloy)
	_ring(cm,0.427,3.435,0.014,alloy)
	_ring(cm,_cone_radius(2.78),2.78,0.013,gasket)
	detail.build(cm)
	# Reaction control ports in pairs round the cone: pitch and yaw near the top, roll lower down.
	for port: Vector2 in [Vector2(PI * 0.5, 2.55), Vector2(-PI * 0.5, 2.55), Vector2(PI, 2.55),
			Vector2(PI * 0.75, 1.55), Vector2(-PI * 0.75, 1.55)]:
		for offset: float in [-0.09, 0.09]:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.1, 0.07, 0.02)
			SpaceMesh.add_mesh(cm, mesh, dark, _on_cone(port.x + offset / _cone_radius(port.y), port.y, 0.016))
	# Small tapered ports near the base, with dark throats.
	for angle: float in [-1.65, -0.79, -0.36, 0.36, 0.79, 1.65]:
		var mount := _on_cone(angle, 0.46, 0.005)
		var tip := mount.origin + mount.basis.z * 0.07
		SpaceMesh.add_rod(cm, mount.origin, tip, 0.086, rim, 12, 0.062)
		SpaceMesh.add_rod(cm, tip, tip + mount.basis.z * 0.008, 0.047, dark, 12)
	return shield


static func _ring(parent: Node3D, radius: float, z: float, thickness: float, surface: Material) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 64
	mesh.ring_segments = 6
	SpaceMesh.add_mesh(parent, mesh, surface, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.BACK * z))


static func _cladding(section: int, fallback: Material) -> Material:
	if not ResourceLoader.exists(CLADDING_SHADER):
		return fallback
	var material := ShaderMaterial.new()
	material.shader = load(CLADDING_SHADER)
	material.set_shader_parameter("section", section)
	return material


static func paint(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


## Crinkled gold foil, like the blankets on Aquarius's descent stage.
static func foil(color: Color = FOIL_GOLD) -> StandardMaterial3D:
	var material := paint(color, 0.30, 0.78)
	if _foil_bumps == null:
		var noise := FastNoiseLite.new()
		noise.seed = 1304
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.frequency = 0.033
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		_foil_bumps = NoiseTexture2D.new()
		_foil_bumps.width = 256
		_foil_bumps.height = 256
		_foil_bumps.seamless = true
		_foil_bumps.noise = noise
		_foil_bumps.as_normal_map = true
		_foil_bumps.bump_strength = 9.0
		_foil_bumps.generate_mipmaps = true
	material.normal_enabled = true
	material.normal_texture = _foil_bumps
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.6
	return material


## The Service Module's polished aluminium skin.
static func hull() -> StandardMaterial3D:
	return paint(SM_HULL, 0.32, 0.6)


## Streaks running from the heat shield to the apex, light and dark, for the scorched skin.
static func _scorch() -> NoiseTexture2D:
	if _scorch_streaks == null:
		var noise := FastNoiseLite.new()
		noise.seed = 1704
		noise.frequency = 0.02
		noise.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.5, 0.46, 0.42))
		ramp.set_color(1, Color(1.0, 0.97, 0.92))
		_scorch_streaks = NoiseTexture2D.new()
		_scorch_streaks.width = 256
		_scorch_streaks.height = 256
		_scorch_streaks.seamless = true
		_scorch_streaks.noise = noise
		_scorch_streaks.color_ramp = ramp
	return _scorch_streaks


## Ribbed radiator panels: white with grey tube lines along the length.
static func _radiator() -> StandardMaterial3D:
	if _radiator_ribs == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.32, 1.0])
		ramp.colors = PackedColorArray([RADIATOR_RIB, RADIATOR, RADIATOR, RADIATOR])
		_radiator_ribs = GradientTexture2D.new()
		_radiator_ribs.gradient = ramp
		_radiator_ribs.width = 64
		_radiator_ribs.height = 4
	var material := paint(Color.WHITE, 0.55, 0.05)
	material.albedo_texture = _radiator_ribs
	return material


## A small rocket bell, open end along +Z.
static func _thruster_bell() -> ArrayMesh:
	if _bell == null:
		_bell = SpaceMesh.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.042, 0.09), Vector2(0.075, 0.2)]), 10)
	return _bell


static func _cone_radius(height: float) -> float:
	return lerpf(CM_CONE_BASE.x, CM_CONE_TOP.x, (height - CM_CONE_BASE.y) / (CM_CONE_TOP.y - CM_CONE_BASE.y))


## A flat part lying on the cone's surface at an angle round the axis and a height, lifted off it.
static func _on_cone(angle: float, height: float, lift: float) -> Transform3D:
	var slope: Vector2 = CM_CONE_TOP - CM_CONE_BASE
	var outward := Vector3(cos(angle) * slope.y, sin(angle) * slope.y, -slope.x).normalized()
	var radius: float = _cone_radius(height)
	var where := Vector3(cos(angle) * radius, sin(angle) * radius, height) + outward * lift
	return Transform3D(Basis.looking_at(-outward, Vector3.BACK), where)


## A patch of the cone between two angles and two heights, lifted off the surface.
static func _cone_patch(angle_from: float, angle_to: float, from_height: float, to_height: float, lift: float) -> ArrayMesh:
	return SpaceMesh.lathe(PackedVector2Array([Vector2(_cone_radius(from_height) + lift, from_height),
		Vector2(_cone_radius(to_height) + lift, to_height)]), 20, angle_from, angle_to)


func _build_service_module() -> void:
	var skin := _cladding(0, hull())
	var radiator := _radiator()
	var dark := paint(DARK, 0.7)
	# Hull: closed rings fore and aft, and the middle open where Sector 4 is.
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(SM_RADIUS, SM_AFT_Z), Vector2(SM_RADIUS, BAY_AFT_Z)]), 36), skin)
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(SM_RADIUS, BAY_FORE_Z), Vector2(SM_RADIUS, SM_FORE_Z)]), 36), skin)
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(SM_RADIUS, BAY_AFT_Z), Vector2(SM_RADIUS, BAY_FORE_Z)]),
		30, BAY_HALF_ANGLE, TAU - BAY_HALF_ANGLE), skin)
	# The radiator band round the forward end (not over Sector 4), and the two lower panels.
	var band := radiator.duplicate() as StandardMaterial3D
	band.uv1_scale = Vector3(RADIATOR_RIBS * 6.0, 1.0, 1.0)
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(SM_RADIUS + 0.012, EPS_BAND_AFT_Z),
		Vector2(SM_RADIUS + 0.012, SM_FORE_Z - 0.06)]), 30, BAY_HALF_ANGLE, TAU - BAY_HALF_ANGLE), band)
	var panels := radiator.duplicate() as StandardMaterial3D
	panels.uv1_scale = Vector3(RADIATOR_RIBS, 1.0, 1.0)
	for middle: float in ECS_PANEL_ANGLES:
		SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(SM_RADIUS + 0.015, -2.2), Vector2(SM_RADIUS + 0.015, 0.6)]),
			6, middle - ECS_PANEL_HALF_ANGLE, middle + ECS_PANEL_HALF_ANGLE), panels)
	# The aft radiator is visible just above the exposed compartment in AS13-59-8500.
	for side: float in [-1.0, 1.0]:
		var low: float = BAY_HALF_ANGLE if side > 0.0 else -1.65
		var high: float = 1.65 if side > 0.0 else -BAY_HALF_ANGLE
		SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(1.978, -2.68),
			Vector2(1.978, -1.53)]), 12, low, high), panels)
	# Aft bulkhead, the main engine and its bell.
	var bulkhead := CylinderMesh.new()
	bulkhead.top_radius = SM_RADIUS
	bulkhead.bottom_radius = SM_RADIUS
	bulkhead.height = 0.06
	bulkhead.radial_segments = 36
	SpaceMesh.add_mesh(sm, bulkhead, dark, Transform3D(SpaceMesh.along_y(Vector3.BACK), Vector3(0.0, 0.0, SM_AFT_Z)))
	SpaceMesh.add_mesh(sm, bulkhead, dark, Transform3D(SpaceMesh.along_y(Vector3.BACK), Vector3(0.0, 0.0, SM_FORE_Z)))
	var engine := paint(ENGINE, 0.45, 0.5)
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(0.5, -3.55), Vector2(0.62, -3.25), Vector2(0.62, SM_AFT_Z)]), 20), engine)
	var bell := paint(ENGINE_BELL, 0.35, 0.7)
	bell.cull_mode = BaseMaterial3D.CULL_DISABLED
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(1.22, NOZZLE_EXIT_Z), Vector2(1.0, -5.1),
		Vector2(0.75, -4.3), Vector2(0.5, -3.55)]), 48), _cladding(2, bell))
	for point: Vector2 in [Vector2(1.22, NOZZLE_EXIT_Z), Vector2(1.0, -5.1), Vector2(0.75, -4.3), Vector2(0.53, -3.61)]:
		_ring(sm, point.x, point.y, 0.029, engine)
	_ring(sm, SM_RADIUS, SM_AFT_Z, 0.037, dark)
	_ring(sm, SM_RADIUS, SM_FORE_Z, 0.026, dark)
	_ring(sm, SM_RADIUS, BAY_AFT_Z, 0.02, engine)
	# A darker band where the bell's cooled throat ends.
	SpaceMesh.add_mesh(sm, SpaceMesh.lathe(PackedVector2Array([Vector2(0.66, -4.05), Vector2(0.76, -4.3)]), 28), engine)
	# Reaction control quads at the four corners, and the high-gain antenna next to Sector 4.
	var bells := paint(THRUSTER, 0.4, 0.6)
	bells.cull_mode = BaseMaterial3D.CULL_DISABLED
	for corner: float in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var outward := Vector3(cos(corner), sin(corner), 0.0)
		var sideways := outward.cross(Vector3.BACK).normalized()
		_thruster_quad(sm, outward * SM_RADIUS + Vector3(0.0, 0.0, 1.25), outward, Vector3(0.42, 0.62, 0.22),
			[Vector3.BACK, Vector3.FORWARD, sideways, -sideways], skin, bells)
	var fittings := Fittings.new()
	_service_fittings(fittings)
	_high_gain_antenna(dark, fittings)
	fittings.build(sm)
	_build_panel(skin)
	_build_bay(dark)


func _service_fittings(parts: Fittings) -> void:
	for i in 6:
		var axes := Basis(Vector3.BACK, i * TAU / 6.0)
		var out := axes.x
		# Ribbed aft bulkhead, radial engine mount and the gimbal actuators.
		parts.plate(out * 1.23 + Vector3.FORWARD * 3.061, Vector3(1.36, 0.058, 0.088), ENGINE_BELL, axes)
		parts.rod(out * 1.38 + Vector3.FORWARD * 3.05, out * 0.55 + Vector3.FORWARD * 3.51, 0.044, STRUT)
		parts.rod(out * 1.38 + Vector3.FORWARD * 3.05, out * 1.04 + Vector3.FORWARD * 3.24, 0.078, ENGINE)
		if i == 0:
			continue
		# Recessed inspection ports and quarter-turn fasteners on each sector.
		for z: float in [0.72, -1.25]:
			var base := out * SM_RADIUS + Vector3.BACK * z
			parts.rod(base, base + out * 0.035, 0.125, ENGINE)
			parts.rod(base + out * 0.035, base + out * 0.046, 0.101, FOIL_SILVER)
			parts.plate(base + out * 0.055, Vector3(0.017, 0.064, 0.018), DARK, axes)
		for rib: float in [-0.48, 0.48]:
			var radial := Basis(Vector3.BACK, rib) * out
			parts.rod(radial * 1.971 + Vector3.BACK * 0.96, radial * 1.971 + Vector3.BACK * 1.94, 0.016, STRUT)
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(cos(BAY_HALF_ANGLE), side * sin(BAY_HALF_ANGLE), 0.0)
		for i in 19:
			var seat := edge * SM_RADIUS + Vector3.BACK * lerpf(BAY_AFT_Z, BAY_FORE_Z, i / 18.0)
			parts.rod(seat, seat + edge * 0.042, 0.03, ENGINE)
		# Reinforcing hoops and close-spaced tubing on the aft radiators.
		for j in 6:
			var z: float = -2.67 + 0.225 * j
			for step in 10:
				var a: float = side * lerpf(BAY_HALF_ANGLE, 1.65, step / 10.0)
				var b: float = side * lerpf(BAY_HALF_ANGLE, 1.65, (step + 1) / 10.0)
				parts.rod(Vector3(1.985 * cos(a), 1.985 * sin(a), z), Vector3(1.985 * cos(b), 1.985 * sin(b), z), 0.012, RADIATOR_RIB)


## A thruster cluster: a housing standing out from the hull along outward, with a bell pointing
## each way in directions.
func _thruster_quad(parent: Node3D, base: Vector3, outward: Vector3, size: Vector3, directions: Array,
		housing: Material, bells: Material) -> void:
	var up: Vector3 = Vector3.BACK if absf(outward.dot(Vector3.BACK)) < 0.9 else Vector3.UP
	SpaceMesh.add_mesh(parent, _box_mesh(size), housing, Transform3D(Basis.looking_at(-outward, up), base + outward * size.z * 0.5))
	var tip: Vector3 = base + outward * size.z
	for direction: Vector3 in directions:
		var helper: Vector3 = outward if absf(direction.dot(outward)) < 0.9 else up
		SpaceMesh.add_mesh(parent, _thruster_bell(), bells, Transform3D(Basis.looking_at(-direction, helper), tip + direction * 0.06))


## The high-gain antenna on its boom off the aft end: four dishes in a square round a horn.
func _high_gain_antenna(dark: Material, parts: Fittings) -> void:
	var angle: float = -0.95
	var outward := Vector3(cos(angle), sin(angle), 0.0)
	var root := Vector3(cos(angle) * SM_RADIUS, sin(angle) * SM_RADIUS, SM_AFT_Z + 0.35)
	var elbow: Vector3 = root + outward * 0.9 + Vector3(0.0, 0.0, -0.3)
	var head: Vector3 = elbow + outward * 0.75 + Vector3(0.0, 0.0, -0.55)
	SpaceMesh.add_rod(sm, root, elbow, 0.06, dark, 8)
	SpaceMesh.add_rod(sm, elbow, head, 0.05, dark, 8)
	SpaceMesh.add_box(sm, Vector3(0.22, 0.22, 0.22), elbow, dark)
	for sign_y: float in [-1.0, 1.0]:
		var foot := root + Vector3.BACK * 0.24 * sign_y
		var joint := elbow + Vector3.BACK * 0.09 * sign_y
		parts.rod(foot, joint, 0.022, STRUT)
		parts.rod(joint, head, 0.018, STRUT)
		parts.rod(foot, elbow, 0.013, ENGINE_BELL)
	var aim: Vector3 = (outward + Vector3(0.0, 0.0, -0.5)).normalized()
	var facing := Basis.looking_at(-aim, Vector3.BACK)
	var dish_material := paint(Color(0.88, 0.88, 0.86), 0.5)
	dish_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dish := SpaceMesh.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.2, 0.03), Vector2(0.38, 0.11)]), 16)
	for offset: Vector2 in [Vector2(0.41, 0.41), Vector2(-0.41, 0.41), Vector2(0.41, -0.41), Vector2(-0.41, -0.41)]:
		var middle: Vector3 = head + facing * Vector3(offset.x, offset.y, 0.0)
		SpaceMesh.add_mesh(sm, dish, dish_material, Transform3D(facing, middle))
		SpaceMesh.add_rod(sm, head, middle, 0.025, dark, 6)
		var receiver := middle + aim * 0.25
		parts.rod(receiver, receiver + aim * 0.065, 0.042, ENGINE)
		for i in 3:
			var theta: float = TAU * i / 3.0
			parts.rod(middle + facing * Vector3(cos(theta) * 0.32, sin(theta) * 0.32, 0.085), receiver, 0.009, DARK)
	SpaceMesh.add_rod(sm, head - aim * 0.1, head + aim * 0.35, 0.08, dark, 10, 0.12)


func _build_panel(skin: Material) -> void:
	panel = Node3D.new()
	panel.position = bay_center
	sm.add_child(panel)
	var outer := skin.duplicate() as Material
	if outer is StandardMaterial3D:
		outer.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell := SpaceMesh.lathe(PackedVector2Array([Vector2(SM_RADIUS + 0.01, BAY_AFT_Z), Vector2(SM_RADIUS + 0.01, BAY_FORE_Z)]),
		8, -BAY_HALF_ANGLE, BAY_HALF_ANGLE)
	SpaceMesh.add_mesh(panel, shell, outer, Transform3D(Basis.IDENTITY, -bay_center))


## The blankets are laced down along their perimeter. Between the seams the foil
## tents and creases. The fine-scale crinkling comes from the shared normal map.
static func _blanket(width: float, height: float, variation: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19700413 + variation
	var points := PackedVector3Array()
	var cells := Vector2i(12, 8)
	var row: int = cells.x + 1
	for y in cells.y + 1:
		for x in cells.x + 1:
			var u: float = float(x) / cells.x
			var v: float = float(y) / cells.y
			var bulge: float = sin(PI * u) * sin(PI * v)
			var crease: float = sin(16.0 * u + 5.0 * v) * 0.017 + rng.randf_range(-0.014, 0.014)
			points.append(Vector3(width * (u - 0.5), height * (v - 0.5), bulge * (0.051 + crease)))
	for y in cells.y:
		for x in cells.x:
			var j: int = y * row + x
			for index: int in [j, j + row, j + row + 1, j, j + row + 1, j + 1]:
				var point := points[index]
				surface.set_uv(Vector2(point.x, point.y))
				surface.add_vertex(point)
	surface.generate_normals()
	surface.generate_tangents()
	return surface.commit()


func _build_bay(dark: Material) -> void:
	bay = Node3D.new()
	sm.add_child(bay)
	var cavity := paint(Color(0.05, 0.05, 0.05), 0.9)
	cavity.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Back wall and the two radial walls of the sector.
	SpaceMesh.add_mesh(bay, SpaceMesh.lathe(PackedVector2Array([Vector2(0.6, BAY_AFT_Z), Vector2(0.6, BAY_FORE_Z)]),
		6, -BAY_HALF_ANGLE, BAY_HALF_ANGLE), cavity)
	for side: float in [-1.0, 1.0]:
		var wall := Node3D.new()
		wall.rotation.z = side * BAY_HALF_ANGLE
		bay.add_child(wall)
		SpaceMesh.add_box(wall, Vector3(SM_RADIUS - 0.6, 0.03, BAY_FORE_Z - BAY_AFT_Z), Vector3((SM_RADIUS + 0.6) * 0.5, 0.0, (BAY_AFT_Z + BAY_FORE_Z) * 0.5), cavity)
	# Shelves, then three fuel cells on top, two oxygen tanks and two hydrogen tanks below.
	var shelf := paint(Color(0.3, 0.3, 0.3), 0.8)
	shelf.cull_mode = BaseMaterial3D.CULL_DISABLED
	for shelf_z: float in [0.55, -0.85]:
		SpaceMesh.add_mesh(bay, SpaceMesh.lathe(PackedVector2Array([Vector2(0.6, shelf_z), Vector2(SM_RADIUS - 0.05, shelf_z)]),
			6, -BAY_HALF_ANGLE, BAY_HALF_ANGLE, false), shelf)
	var cell := paint(FUEL_CELL, 0.35, 0.6)
	var tubing := paint(Color("947157"), 0.32, 0.72)
	var brace := paint(STRUT, 0.32, 0.5)
	for offset: float in [-0.42, 0.0, 0.42]:
		var base := Vector3(1.35, offset, 0.62)
		var top := Vector3(1.45, offset + 0.085, 1.6)
		SpaceMesh.add_rod(bay, base, top, 0.19, cell, 16)
		for joint: float in [0.06, 0.48, 0.88]:
			SpaceMesh.add_rod(bay, base.lerp(top, joint), base.lerp(top, joint + 0.055), 0.2, dark, 16)
		SpaceMesh.add_mesh(bay, CabinMesh.tube(top, top + Vector3(0.42, 0.03, 0.25), base + Vector3(0.3, 0.03, 0.1), 0.026, 10, 6), tubing)
	var tank := paint(TANK.darkened(0.34), 0.28, 0.74)
	var hardware := Fittings.new()
	for offset: float in [-0.36, 0.36]:
		for vessel: Vector3 in [Vector3(1.35, offset, -0.2), Vector3(1.3, offset * 1.1, -1.75)]:
			var radius: float = 0.32 if vessel.z > -1.0 else 0.4
			# A dark open collar in the ruptured oxygen tank position.
			if offset < 0.0 and vessel.z > -1.0:
				var ring := SpaceMesh.lathe(PackedVector2Array([Vector2(0.12, -0.28),
					Vector2(0.30, -0.02), Vector2(0.28, 0.14), Vector2(0.20, 0.13)]), 18)
				SpaceMesh.add_mesh(bay, ring, tank, Transform3D(Basis(Vector3.UP, 1.34), vessel))
			else:
				SpaceMesh.add_sphere(bay, radius, vessel, tank, 24)
			SpaceMesh.add_rod(bay, vessel - Vector3.BACK * 0.026, vessel + Vector3.BACK * 0.026, radius + 0.008, dark, 20)
			var port := vessel + Vector3.RIGHT * radius
			SpaceMesh.add_rod(bay, port, port + Vector3.RIGHT * 0.07, 0.055, brace)
			SpaceMesh.add_mesh(bay, CabinMesh.tube(port, port + Vector3(0.25, 0.18, 0.4), port + Vector3(-0.25, 0.18, 0.76), 0.025, 8, 6), tubing)
			var manifold := port + Vector3(0.1, 0.05, -0.30)
			hardware.plate(manifold, Vector3(0.11, 0.31, 0.105), ENGINE)
			for line: float in [-0.1, 0.0, 0.1]:
				var valve := manifold + Vector3.UP * line
				hardware.rod(valve, valve + Vector3.RIGHT * 0.103, 0.035, STRUT)
				hardware.rod(valve, vessel + Vector3(0.26, line, -0.45), 0.019, Color("a9896c"))
	# Torn frame, distorted pipework and wiring in the exposed sector.
	for side: float in [-1.0, 1.0]:
		var end := Vector3(1.76, side * 0.85, BAY_AFT_Z)
		var start := Vector3(1.76, side * 0.85, BAY_FORE_Z)
		SpaceMesh.add_rod(bay, start, end, 0.042, brace)
		SpaceMesh.add_mesh(bay, CabinMesh.tube(start, Vector3(2.3, side * 0.5, -0.4), end, 0.04, 14, 6), dark)
		SpaceMesh.add_mesh(bay, CabinMesh.tube(start, Vector3(2.55, side * 0.13, 0.35), Vector3(1.68, side * 0.58, -1.24), 0.021, 14, 6), brace)
		for j in 3:
			var elbow := Vector3(1.95 + 0.05 * j, side * (0.66 + 0.04 * j), -1.68)
			var mount := Vector3(1.68, side * 0.79, -1.12 + j * 0.065)
			hardware.rod(end, elbow, 0.018, ENGINE_BELL)
			hardware.rod(elbow, mount, 0.018, ENGINE_BELL)
			hardware.rod(elbow, elbow.lerp(mount, 0.12), 0.032, WHITE)
	hardware.build(bay)
	for z: float in [1.62, 0.59, -0.89, -2.62]:
		SpaceMesh.add_rod(bay, Vector3(1.72, -0.9, z), Vector3(1.72, 0.9, z), 0.043, brace)
	# Shreds of insulation along the torn edges.
	var shreds := foil(Color(0.75, 0.6, 0.35))
	shreds.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rng := RandomNumberGenerator.new()
	rng.seed = 1970
	for i in 29:
		var along: float = rng.randf_range(BAY_AFT_Z + 0.2, BAY_FORE_Z - 0.2)
		var side: float = BAY_HALF_ANGLE * (1.0 if i % 2 == 0 else -1.0)
		var where := Vector3(cos(side) * SM_RADIUS, sin(side) * SM_RADIUS, along)
		var torn := PackedVector2Array([Vector2(0.0, -0.13), Vector2(rng.randf_range(0.12, 0.29), -0.073),
			Vector2(rng.randf_range(0.14, 0.52), rng.randf_range(0.0, 0.13)), Vector2(0.0, 0.14)])
		var orientation := Basis.from_euler(Vector3(rng.randf_range(-0.38, 0.38), -PI / 2.0,
			side - signf(side) * rng.randf_range(0.6, 1.5)))
		SpaceMesh.add_mesh(bay, SpaceMesh.plate(torn), shreds if i % 3 == 0 else brace, Transform3D(orientation, where))
	SpaceMesh.add_rod(bay, Vector3(0.6, 0.0, BAY_FORE_Z), Vector3(0.6, 0.0, BAY_AFT_Z), 0.03, dark)


func _build_lunar_module(lm: Node3D) -> void:
	var parts := Fittings.new()
	var alu := paint(LM_ALUMINIZED, 0.4, 0.7)
	var grey := paint(LM_GREY, 0.55, 0.35)
	var black := paint(LM_BLACK, 0.8)
	var gold := foil()
	var silver_foil := foil(FOIL_SILVER)
	var dark := paint(DARK, 0.6, 0.3)
	var strut := paint(STRUT, 0.35, 0.7)
	var bells := paint(THRUSTER, 0.4, 0.6)
	bells.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Docking tunnel with the drogue's ring, on the roof.
	SpaceMesh.add_rod(lm, Vector3.ZERO, Vector3(0.0, -0.75, 0.0), 0.42, dark, 20)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.38
	ring.outer_radius = 0.48
	SpaceMesh.add_mesh(lm, ring, strut, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, 0.0)))
	SpaceMesh.add_rod(lm, Vector3.DOWN * 0.62, Vector3.DOWN * 0.41, 0.48, silver_foil, 32)
	for i in 12:
		var axis := Basis(Vector3.UP, TAU * i / 12.0)
		parts.plate(axis.z * 0.433 + Vector3.DOWN * 0.215, Vector3(0.065, 0.28, 0.083), STRUT, axis)
		parts.plate(axis.z * 0.45 + Vector3.DOWN * 0.082, Vector3(0.075, 0.085, 0.118), LM_GREY, axis)
	SpaceMesh.add_box(lm, Vector3(1.9, 0.22, 1.5), Vector3(-0.25, -0.75, 0.0), alu)
	# The front cabin with its angled upper corners, the midsection and the aft equipment bay.
	var front := PackedVector2Array([Vector2(-1.15, -2.55), Vector2(1.15, -2.55), Vector2(1.15, -1.45),
		Vector2(0.72, -0.82), Vector2(-0.72, -0.82), Vector2(-1.15, -1.45)])
	var cabin_frame := Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT)
	SpaceMesh.add_mesh(lm, CabinMesh.prism(front, 1.3), alu, Transform3D(cabin_frame, Vector3(1.2, 0.0, 0.0)))
	SpaceMesh.add_box(lm, Vector3(1.15, 1.75, 2.0), Vector3(-0.45, -1.65, 0.0), grey)
	# Dark panels on the midsection's upper sides, where the thrusters' plumes would scorch.
	for side: float in [-1.0, 1.0]:
		SpaceMesh.add_box(lm, Vector3(0.9, 0.7, 0.02), Vector3(-0.45, -1.15, side * 1.005), black)
	SpaceMesh.add_box(lm, Vector3(0.95, 1.25, 1.7), Vector3(-1.45, -1.55, 0.0), alu)
	SpaceMesh.add_box(lm, Vector3(0.02, 1.0, 1.4), Vector3(-1.935, -1.55, 0.0), black)
	# The bulges of the ascent fuel and oxidizer tanks, one each side behind the cabin.
	var tank := CapsuleMesh.new()
	tank.radius = 0.5
	tank.height = 1.4
	tank.radial_segments = 16
	tank.rings = 6
	for side: float in [-1.0, 1.0]:
		SpaceMesh.add_mesh(lm, tank, alu, Transform3D(SpaceMesh.along_y(Vector3.RIGHT), Vector3(-0.6, -1.95, side * 0.95)))
	# The two triangular front windows in dark frames, and the hatch with its handle below them.
	for side: float in [-1.0, 1.0]:
		var bezel := PackedVector2Array([Vector2(side * 1.02, -1.52), Vector2(side * 0.26, -0.88), Vector2(side * 0.26, -1.52)])
		SpaceMesh.add_mesh(lm, SpaceMesh.plate(bezel), black, Transform3D(cabin_frame, Vector3(1.204, 0.0, 0.0)))
		var glass := paint(WINDOW_GLASS, 0.15, 0.2)
		glass.emission_enabled = true
		glass.emission = LM_WINDOW_GLOW
		glass.emission_energy_multiplier = 0.0
		lm_windows.append(glass)
		var triangle := PackedVector2Array([Vector2(side * 0.9, -1.47), Vector2(side * 0.33, -0.98), Vector2(side * 0.33, -1.47)])
		SpaceMesh.add_mesh(lm, SpaceMesh.plate(triangle), glass, Transform3D(cabin_frame, Vector3(1.208, 0.0, 0.0)))
	SpaceMesh.add_box(lm, Vector3(0.02, 0.86, 0.86), Vector3(1.206, -2.0, 0.0), grey)
	SpaceMesh.add_box(lm, Vector3(0.02, 0.76, 0.76), Vector3(1.212, -2.0, 0.0), dark)
	SpaceMesh.add_rod(lm, Vector3(1.24, -2.2, -0.2), Vector3(1.24, -2.2, 0.2), 0.02, strut, 6)
	SpaceMesh.add_box(lm, Vector3(0.03, 0.51, 0.54), Vector3(1.23, -1.93, 0.0), alu)
	SpaceMesh.add_box(lm, Vector3(0.04, 0.72, 0.22), Vector3(1.23, -1.19, 0.0), silver_foil)
	SpaceMesh.add_box(lm, Vector3(0.045, 0.59, 0.09), Vector3(1.24, -1.19, 0.0), black)
	# Split handle, hinges and dogging points along the bevel of the front hatch.
	parts.plate(Vector3(1.257, -1.91, 0.0), Vector3(0.03, 0.29, 0.37), LM_GREY)
	parts.rod(Vector3(1.27, -1.91, 0.0), Vector3(1.32, -1.91, 0.0), 0.075, DARK)
	parts.rod(Vector3(1.327, -1.91, -0.142), Vector3(1.327, -1.91, 0.142), 0.024, WHITE)
	for i in 7:
		parts.plate(Vector3(1.32 + i * 0.086, -2.5, 0.0), Vector3(0.025, 0.024, 0.74), DARK)
	for side: float in [-1.0, 1.0]:
		parts.plate(Vector3(1.26, -1.23, side * 0.255), Vector3(0.104, 0.68, 0.048), LM_GREY)
		parts.plate(Vector3(1.27, -1.522, side * 0.65), Vector3(0.145, 0.05, 0.81), STRUT)
		for i in 7:
			parts.rod(Vector3(1.24, -1.64 - 0.11 * i, side * 0.312),
				Vector3(1.275, -1.64 - 0.11 * i, side * 0.312), 0.018, FOIL_SILVER)
		# Faceted side shoulders between the front windows and thruster outriggers.
		var cheek := PackedVector2Array([Vector2(1.14, -1.45), Vector2(0.54, -1.02),
			Vector2(-0.07, -1.47), Vector2(-0.07, -2.51), Vector2(1.14, -2.51)])
		var shoulder := Basis(Vector3.RIGHT * side, Vector3.UP, Vector3.BACK * side)
		SpaceMesh.add_mesh(lm, CabinMesh.prism(cheek, 0.11), grey,
			Transform3D(shoulder, Vector3(0.54 * (1.0 - side), 0.0, side * 1.205)))
		parts.plate(Vector3(0.55, -2.12, side * 1.213), Vector3(1.04, 0.59, 0.04), LM_BLACK)
		parts.plate(Vector3(0.57, -2.12, side * 1.234), Vector3(0.92, 0.48, 0.028), LM_ALUMINIZED)
		for j in 4:
			parts.plate(Vector3(0.57, -2.25 + j * 0.09, side * 1.259), Vector3(0.79, 0.033, 0.029), LM_GREY)
		var truss_base := Vector3(0.54, -2.48, side * 1.31)
		parts.rod(Vector3(-0.57, -1.88, side * 1.44), truss_base, 0.026, LM_BLACK)
		parts.rod(Vector3(-0.57, -2.05, side * 1.44), truss_base, 0.017, WHITE)
		parts.plate(Vector3(-0.47, -1.115, side * 1.033), Vector3(0.55, 0.48, 0.059), STRUT)
		var frame := Node3D.new()
		frame.position = Vector3(1.17, -2.03, side * 0.79)
		frame.rotation.y = side * 0.22
		lm.add_child(frame)
		SpaceMesh.add_box(frame, Vector3(0.1, 0.93, 0.62), Vector3.ZERO, silver_foil)
		SpaceMesh.add_box(frame, Vector3(0.06, 0.65, 0.5), Vector3(0.055, 0.0, 0.0), black)
		SpaceMesh.add_box(frame, Vector3(0.065, 0.07, 0.36), Vector3(0.075, -0.2, 0.0), strut)
		SpaceMesh.add_rod(lm, Vector3(1.23, -1.55, side * 0.27), Vector3(1.23, -1.55, side * 1.07), 0.03, grey)
		SpaceMesh.add_rod(lm, Vector3(1.22, -0.88, side * 0.25), Vector3(1.22, -1.53, side * 1.05), 0.03, dark)
		SpaceMesh.add_rod(lm, Vector3(1.23, -1.68, side * 0.48), Vector3(1.44, -2.49, side * 0.48), 0.023, strut)
		for height: float in [-1.68, -2.25]:
			SpaceMesh.add_box(lm, Vector3(0.08, 0.11, 0.18), Vector3(1.25, height, side * 0.35), strut)
	# Thruster quads on outriggers at the four corners: up, down, fore or aft, and outward.
	for corner: Vector2 in [Vector2(0.55, 1.0), Vector2(0.55, -1.0), Vector2(-1.3, 1.0), Vector2(-1.3, -1.0)]:
		var outward := Vector3(0.0, 0.0, corner.y)
		var fore_aft := Vector3(signf(corner.x), 0.0, 0.0)
		var base := Vector3(corner.x, -1.55, corner.y * 1.49)
		for sign_x: float in [-1.0, 1.0]:
			var support := Vector3(corner.x + sign_x * 0.34, -1.82, corner.y * 0.76)
			parts.rod(support, base, 0.052, STRUT)
			parts.rod(support + Vector3.UP * 0.6, base, 0.033, DARK)
		SpaceMesh.add_rod(lm, base - outward * 0.78, base, 0.097, silver_foil, 10)
		_thruster_quad(lm, base, outward, Vector3(0.26, 0.26, 0.26),
			[Vector3.UP, Vector3.DOWN, fore_aft, outward], black, bells)
	# Rendezvous radar on the front of the roof, the steerable S-band dish, and two VHF antennas.
	var radar_dish := SpaceMesh.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.25, 0.04), Vector2(0.48, 0.15)]), 18)
	var radar_at := Vector3(0.75, -0.5, 0.55)
	SpaceMesh.add_rod(lm, Vector3(0.75, -0.75, 0.55), radar_at, 0.06, dark)
	SpaceMesh.add_box(lm, Vector3(0.22, 0.16, 0.22), radar_at, black)
	var radar_material := silver_foil.duplicate() as StandardMaterial3D
	radar_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dish_pose := Transform3D(Basis.looking_at(-Vector3(1.0, 1.0, 0.2), Vector3.UP), radar_at + Vector3(0.1, 0.08, 0.0))
	SpaceMesh.add_mesh(lm, radar_dish, radar_material, dish_pose)
	for i in 4:
		var angle: float = TAU * i / 4.0
		parts.rod(dish_pose * Vector3(cos(angle) * 0.455, sin(angle) * 0.455, 0.142),
			dish_pose * Vector3.BACK * 0.31, 0.012, ENGINE)
	parts.rod(dish_pose * Vector3.BACK * 0.28, dish_pose * Vector3.BACK * 0.37, 0.049, DARK)
	var antenna_dish := SpaceMesh.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.18, 0.03), Vector2(0.33, 0.11)]), 16)
	var antenna_at := Vector3(-0.9, -0.2, -1.05)
	SpaceMesh.add_rod(lm, Vector3(-0.9, -0.95, -0.85), antenna_at, 0.04, dark)
	SpaceMesh.add_mesh(lm, antenna_dish, radar_material, Transform3D(Basis.looking_at(-Vector3(-0.3, 1.0, -0.4), Vector3.UP), antenna_at))
	SpaceMesh.add_rod(lm, Vector3(0.95, -0.86, -0.55), Vector3(1.35, -0.1, -0.75), 0.015, strut, 4)
	SpaceMesh.add_rod(lm, Vector3(-1.75, -0.92, 0.55), Vector3(-2.2, -0.2, 0.75), 0.015, strut, 4)
	# Descent stage: a gold octagon, a dark band round its top, its black base, the engine bell.
	var octagon := CylinderMesh.new()
	octagon.top_radius = 2.25
	octagon.bottom_radius = 2.25
	octagon.height = 1.65
	octagon.radial_segments = 8
	octagon.rings = 1
	SpaceMesh.add_mesh(lm, octagon, gold, Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0.0, -3.4, 0.0)))
	var band := CylinderMesh.new()
	band.top_radius = 2.27
	band.bottom_radius = 2.27
	band.height = 0.14
	band.radial_segments = 8
	band.rings = 1
	SpaceMesh.add_mesh(lm, band, black, Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0.0, -2.64, 0.0)))
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 2.0
	base_mesh.bottom_radius = 1.85
	base_mesh.height = 0.2
	base_mesh.radial_segments = 8
	SpaceMesh.add_mesh(lm, base_mesh, black, Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0.0, -4.32, 0.0)))
	# Blanket seams and equipment bays divide the descent stage into eight facets.
	var bronze := foil(Color("9c5327"))
	for i in 8:
		var face := Node3D.new()
		face.rotation.y = i * PI / 4.0
		face.position = face.basis.z * 2.08 + Vector3.DOWN * 3.45
		lm.add_child(face)
		SpaceMesh.add_box(face, Vector3(0.05, 1.5, 0.054), Vector3(-0.846, 0.0, 0.0), bronze)
		SpaceMesh.add_box(face, Vector3(1.69, 0.075, 0.06), Vector3(0.0, -0.68, 0.0), dark)
		# Insulated equipment above the descent stage and reinforcing ribs
		# between each sector of the engine's heat shield.
		var frame := face.transform
		var axis := frame.basis
		parts.plate(frame * Vector3(0.0, 0.96, -0.22), Vector3(1.42, 0.056, 0.41), ENGINE, axis)
		parts.plate(frame * Vector3(0.0, -0.98, -0.86), Vector3(0.055, 0.047, 1.24), STRUT, axis)
		parts.plate(frame * Vector3(0.0, -0.99, -0.55), Vector3(0.94, 0.042, 0.23), ENGINE, axis)
		parts.rod(frame * Vector3(-0.56, -0.99, -0.54), frame * Vector3(-0.18, -1.09, -1.62), 0.024, ENGINE_BELL)
		for j in 4:
			parts.plate(frame * Vector3(-0.74, 0.54 - j * 0.34, 0.046), Vector3(0.1, 0.05, 0.038), STRUT, axis)
		if i % 2 == 1:
			SpaceMesh.add_box(face, Vector3(1.35, 0.95, 0.12), Vector3(0.04, -0.02, 0.0), bronze)
			SpaceMesh.add_mesh(face, _blanket(1.28, 0.87, i), gold,
				Transform3D(Basis.IDENTITY, Vector3(0.04, -0.02, 0.062)))
			SpaceMesh.add_box(face, Vector3(0.38, 0.24, 0.08), Vector3(-0.29, 0.12, 0.108), black)
			parts.plate(frame * Vector3(-0.29, 0.13, 0.155), Vector3(0.29, 0.14, 0.028), LM_GREY, axis)
			parts.plate(frame * Vector3(0.45, -0.33, 0.108), Vector3(0.28, 0.05, 0.035), ENGINE, axis)
			SpaceMesh.add_box(face, Vector3(1.14, 0.24, 0.56), Vector3(0.02, 1.03, -0.45), bronze)
		else:
			SpaceMesh.add_box(face, Vector3(0.54, 0.36, 0.12), Vector3(0.0, 0.6, 0.0), dark)
			SpaceMesh.add_box(face, Vector3(0.24, 0.18, 0.16), Vector3(0.0, 0.6, 0.02), silver_foil)
			for side: float in [-1.0, 1.0]:
				SpaceMesh.add_rod(face, Vector3(0.0, 0.63, 0.06), Vector3(side * 0.76, -0.64, 0.06), 0.033, bronze)
				SpaceMesh.add_box(face, Vector3(0.41, 0.54, 0.12), Vector3(side * 0.55, 0.42, 0.0), gold)
				parts.rod(frame * Vector3(side * 0.72, 0.72, 0.02), frame * Vector3(0.0, 0.64, 0.21), 0.046, DARK)
				parts.rod(frame * Vector3(side * 0.61, -0.55, 0.08), frame * Vector3(0.0, 0.64, 0.21), 0.022, STRUT)
				parts.plate(frame * Vector3(side * 0.72, -0.59, 0.058), Vector3(0.21, 0.17, 0.097), DARK, axis)
	var nozzle := paint(ENGINE, 0.4, 0.5)
	nozzle.cull_mode = BaseMaterial3D.CULL_DISABLED
	SpaceMesh.add_mesh(lm, SpaceMesh.lathe(PackedVector2Array([Vector2(0.35, 0.0), Vector2(0.43, 0.11),
		Vector2(0.64, 0.4), Vector2(0.78, 0.68), Vector2(0.78, 0.70), Vector2(0.754, 0.70)]), 40),
		nozzle, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0.0, -4.4, 0.0)))
	for rim: Vector2 in [Vector2(0.78, -5.08), Vector2(0.64, -4.8), Vector2(0.52, -4.63), Vector2(0.49, -4.46)]:
		var lip := TorusMesh.new()
		lip.inner_radius = rim.x - 0.024
		lip.outer_radius = rim.x + 0.024
		lip.rings = 40
		lip.ring_segments = 6
		SpaceMesh.add_mesh(lm, lip, strut, Transform3D(Basis.IDENTITY, Vector3.UP * rim.y))
	parts.build(lm)
	# The porch in front of the hatch, with its handrails, where the ladder starts.
	SpaceMesh.add_box(lm, Vector3(0.75, 0.04, 0.85), Vector3(1.6, -2.53, 0.0), strut)
	for side: float in [-1.0, 1.0]:
		SpaceMesh.add_rod(lm, Vector3(1.25, -2.28, side * 0.4), Vector3(1.95, -2.28, side * 0.4), 0.015, strut, 4)
		SpaceMesh.add_rod(lm, Vector3(1.95, -2.53, side * 0.4), Vector3(1.95, -2.28, side * 0.4), 0.015, strut, 4)
	_build_landing_gear(lm, gold, strut, silver_foil)


## Four legs, each a pivot at its hinge holding the primary strut, the footpad and (front leg)
## the ladder or (others) a contact probe. The bracing struts are built twice, deployed and
## stowed, and set_landing_gear shows one set.
func _build_landing_gear(lm: Node3D, gold: Material, strut: Material, pad_material: Material) -> void:
	_gear_deployed = Node3D.new()
	_gear_stowed = Node3D.new()
	lm.add_child(_gear_deployed)
	lm.add_child(_gear_stowed)
	var pad_skin := (pad_material as StandardMaterial3D).duplicate() as StandardMaterial3D
	pad_skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pad := SpaceMesh.lathe(PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.36, -0.06), Vector2(0.46, 0.04),
		Vector2(0.47, 0.1)]), 16)
	var pad_frame := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	for out: Vector3 in LEG_DIRECTIONS:
		var side: Vector3 = out.cross(Vector3.UP).normalized()
		var hinge: Vector3 = out * LEG_HINGE.x + Vector3(0.0, LEG_HINGE.y, 0.0)
		var leg := Node3D.new()
		leg.position = hinge
		lm.add_child(leg)
		_legs.append(leg)
		var foot: Vector3 = out * LEG_FOOT.x + Vector3(0.0, LEG_FOOT.y, 0.0)
		var along: Vector3 = foot.normalized()
		SpaceMesh.add_rod(leg, Vector3.ZERO, foot, 0.075, gold, 10)
		SpaceMesh.add_rod(leg, along * 1.78, along * 2.15, 0.108, strut, 10)
		SpaceMesh.add_rod(leg, along * 2.93, foot, 0.098, pad_material, 10)
		SpaceMesh.add_sphere(leg, 0.132, foot, strut, 10)
		SpaceMesh.add_mesh(leg, pad, pad_skin, Transform3D(pad_frame, foot + Vector3(0.0, -0.06, 0.0)))
		if out == Vector3.RIGHT:
			# The ladder down the front leg, on the strut's outer face.
			var face: Vector3 = side.cross(along).normalized()
			var rails: Array[Vector3] = [side * 0.2 + face * 0.1, -side * 0.2 + face * 0.1]
			for rail: Vector3 in rails:
				SpaceMesh.add_rod(leg, along * 0.45 + rail, along * 2.9 + rail, 0.018, strut, 4)
			var rung: float = 0.6
			while rung < 2.85:
				SpaceMesh.add_rod(leg, along * rung + rails[0], along * rung + rails[1], 0.014, strut, 4)
				rung += LADDER_RUNG_STEP
		else:
			var probe := SpaceMesh.add_rod(_gear_deployed, hinge + foot + Vector3(0.0, -0.08, 0.0),
				hinge + foot + out * 0.25 + Vector3(0.0, -PROBE_LENGTH, 0.0), 0.012, strut, 4)
			probe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Bracing: two struts from the base of the stage to the primary strut's knee.
		var knee: Vector3 = hinge + along * 1.95
		var stowed_knee: Vector3 = hinge + Basis(side, LEG_STOW_RAD) * (along * 2.3)
		for lean: float in [-1.0, 1.0]:
			var anchor: Vector3 = out * 1.85 + side * lean * 0.85 + Vector3(0.0, -4.15, 0.0)
			SpaceMesh.add_rod(_gear_deployed, anchor, knee, 0.045, strut, 6)
			SpaceMesh.add_rod(_gear_stowed, anchor, stowed_knee, 0.045, strut, 6)


static func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh
