extends RefCounted
## The same orbital imagery is used for the cabin, flight cameras and trajectory plot.
## See assets/SPACE_SOURCES.md for NASA datasets and resolutions.

const PLANET_SHADER := "res://scenes/space/globe.gdshader"
const SKY_SHADER := "res://scenes/space/limb.gdshader"
const EARTH := "res://assets/space/earth.jpg"
const MOON := "res://assets/space/moon.jpg"
const TERRAIN := "res://assets/space/elevation.png"

const STAR_COUNT := 5600
const STAR_SEED := 1304
const STAR_MAP_SIZE := Vector2i(4096, 2048)
const STAR_BRIGHTNESS := 0.9

static var _stars: Texture2D
static var _earth: Material
static var _clouds: ShaderMaterial
static var _moon: Material
static var _atmosphere: ShaderMaterial


static func star_panorama() -> Texture2D:
	if _stars != null:
		return _stars
	var image := Image.create_empty(STAR_MAP_SIZE.x, STAR_MAP_SIZE.y, false, Image.FORMAT_RGB8)
	image.fill(Color("040611"))
	var rng := RandomNumberGenerator.new()
	rng.seed = STAR_SEED
	for _i in STAR_COUNT:
		# Equal density per solid angle. Keep a luminous core on only the brightest stars.
		var brightness: float = 0.13 + 0.83 * pow(rng.randf(), 4.0)
		var tint: Color = Color("b5cefb").lerp(Color("ffe9c5"), pow(rng.randf(), 1.6))
		var x: int = rng.randi_range(1, STAR_MAP_SIZE.x - 2)
		var y: int = clampi(floori(acos(rng.randf_range(-1.0, 1.0)) * STAR_MAP_SIZE.y / PI), 1, STAR_MAP_SIZE.y - 2)
		image.set_pixel(x, y, tint * brightness)
		if brightness > 0.82:
			for offset: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				image.set_pixel(x + offset.x, y + offset.y, tint * (brightness - 0.66))
	_stars = ImageTexture.create_from_image(image)
	return _stars


## Maps loaded from code may arrive without mip levels in a clean project.
## Generate them once to keep clouds and craters stable during camera moves.
static func _texture(path: String) -> Texture2D:
	var texture: Texture2D = load(path)
	var image := texture.get_image()
	if image == null or image.has_mipmaps() or image.is_compressed():
		return texture
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _globe(texture: String, lunar: bool) -> Material:
	if not ResourceLoader.exists(PLANET_SHADER) or not ResourceLoader.exists(texture):
		var fallback := StandardMaterial3D.new()
		fallback.albedo_color = Color("868689") if lunar else Color("284b88")
		return fallback
	var globe := ShaderMaterial.new()
	globe.shader = load(PLANET_SHADER)
	globe.set_shader_parameter("surface_map", _texture(texture))
	globe.set_shader_parameter("lunar", lunar)
	if lunar and ResourceLoader.exists(TERRAIN):
		globe.set_shader_parameter("elevation", _texture(TERRAIN))
	return globe


static func earth_material() -> Material:
	if _earth == null:
		_earth = _globe(EARTH, false)
	return _earth


static func moon_material() -> Material:
	if _moon == null:
		_moon = _globe(MOON, true)
	return _moon


## The NASA composite already includes clouds. The inner shell adds the blue haze above them.
static func cloud_material() -> ShaderMaterial:
	if _clouds == null:
		_clouds = _limb(0.154, 0.82)
	return _clouds


static func atmosphere_material() -> ShaderMaterial:
	if _atmosphere == null:
		_atmosphere = _limb(0.263, 0.35)
	return _atmosphere


static func _limb(radius_cos: float, intensity: float) -> ShaderMaterial:
	var air := ShaderMaterial.new()
	if ResourceLoader.exists(SKY_SHADER):
		air.shader = load(SKY_SHADER)
		air.set_shader_parameter("horizon", radius_cos)
		air.set_shader_parameter("intensity", intensity)
	return air


static func sphere(radius: float, material: Material, segments: int = 48) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = segments / 2
	body.mesh = mesh
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return body
