extends RefCounted
## Repeated solid parts of a cabin assembly. Store transforms in local panel space,
## then draw one MultiMesh per shape and finish, including all the breaker rows.

enum Finish { PAINT, ALLOY, LUMINOUS, GLASS }
enum Shape { BLOCK, STUD, SCREW, RING, LIP, COVER }

const BLACK := Color("#151a1c")
const ENAMEL := Color("#4c5451")
const STEEL := Color("#94988d")
const IVORY := Color("#e9e0ca")
const RED := Color("#af3525")
const GOLD := Color("#e8a44c")
const RUBBER := Color("#202523")

var frame := Transform3D.IDENTITY
var _groups: Dictionary = {}


func _part(shape: Shape, size: Vector3, at: Vector3, tint: Color, finish: Finish, basis: Basis) -> void:
	var key := Vector2i(shape, finish)
	if not _groups.has(key):
		_groups[key] = []
	var local := Transform3D(basis * Basis.from_scale(size), at)
	_groups[key].append([frame * local, tint])


func block(at: Vector3, size: Vector3, tint: Color, finish: Finish = Finish.PAINT,
		basis: Basis = Basis.IDENTITY) -> void:
	_part(Shape.BLOCK, size, at, tint, finish, basis)


## Cylinder with its axis along local Z, ready to mount on a panel.
func stud(at: Vector3, radius: float, depth: float, tint: Color, finish: Finish = Finish.ALLOY,
		basis: Basis = Basis.IDENTITY, shape: Shape = Shape.STUD) -> void:
	_part(shape, Vector3(radius, depth, radius), at, tint, finish, basis * Basis(Vector3.RIGHT, PI / 2))


func ring(at: Vector3, radius: float, tint: Color, thin: bool = false) -> void:
	stud(at, radius, radius, tint, Finish.ALLOY, Basis.IDENTITY, Shape.LIP if thin else Shape.RING)


func lens(at: Vector3, radius: float) -> void:
	_part(Shape.COVER, Vector3(radius * 2.0, radius * 2.0, 1.0), at, Color.WHITE, Finish.GLASS, Basis.IDENTITY)


func screw(at: Vector3, radius: float = 0.005) -> void:
	stud(at, radius * 1.3, radius * 0.4, BLACK, Finish.PAINT, Basis.IDENTITY, Shape.SCREW)
	stud(at + Vector3.BACK * radius * 0.25, radius, radius * 0.6, STEEL, Finish.ALLOY, Basis.IDENTITY, Shape.SCREW)
	var angle: float = sin(at.x * 30.0 + at.y * 15.0) * PI
	block(at + Vector3.BACK * radius * 0.57, Vector3(1.6, 0.23, 0.1) * radius, BLACK,
		Finish.PAINT, Basis(Vector3.BACK, angle))


func guard(at: Vector3, width: float, height: float, radius: float, color: Color,
		angle: float = 0.0) -> void:
	var saved := frame
	frame = frame * Transform3D(Basis(Vector3.BACK, angle), at)
	for side: float in [-1.0, 1.0]:
		var offset := Vector3(side * width * 0.5, 0, 0)
		stud(offset, radius * 1.8, radius * 1.4, BLACK)
		stud(offset + Vector3.BACK * height * 0.5, radius, height, color)
	stud(Vector3.BACK * (height - radius), radius, width + radius * 2.0, color,
		Finish.ALLOY, Basis(Vector3.UP, PI / 2))
	frame = saved


func mount(parent: Node3D) -> void:
	var meshes: Dictionary = {}
	var finishes: Dictionary = {}
	for key: Vector2i in _groups:
		if not meshes.has(key.x):
			meshes[key.x] = _unit_mesh(key.x)
		if not finishes.has(key.y):
			finishes[key.y] = _material(key.y)
		var parts: Array = _groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = meshes[key.x]
		batch.instance_count = parts.size()
		for i in parts.size():
			batch.set_instance_transform(i, parts[i][0])
			batch.set_instance_color(i, parts[i][1])
		var assembly := MultiMeshInstance3D.new()
		assembly.multimesh = batch
		assembly.material_override = finishes[key.y]
		if key.y == Finish.GLASS or key.y == Finish.LUMINOUS:
			assembly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(assembly)
	_groups.clear()


static func _unit_mesh(shape: Shape) -> Mesh:
	if shape == Shape.COVER:
		return QuadMesh.new()
	if shape == Shape.BLOCK:
		return BoxMesh.new()
	if shape == Shape.RING or shape == Shape.LIP:
		var torus := TorusMesh.new()
		torus.outer_radius = 1.0
		torus.inner_radius = 0.96 if shape == Shape.LIP else 0.87
		torus.rings = 56
		torus.ring_segments = 8
		return torus
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = 1.0
	cylinder.top_radius = 1.0
	cylinder.height = 1.0
	cylinder.radial_segments = 8 if shape == Shape.SCREW else 24
	cylinder.rings = 1
	return cylinder


static func _material(finish: Finish) -> Material:
	if finish == Finish.GLASS:
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://scenes/cabin/dial_glass.gdshader")
		return glass
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	match finish:
		Finish.ALLOY:
			mat.roughness = 0.29
			mat.metallic = 0.44
		Finish.LUMINOUS:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_:
			mat.roughness = 0.67
	return mat
