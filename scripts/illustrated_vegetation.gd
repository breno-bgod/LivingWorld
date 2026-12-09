extends RefCounted
# Optional local illustrated assets. Missing files leave the original geometry intact.
const DIR := "res://assets/vegetation_local/"
const SHADER = preload("res://shaders/illustrated_vegetation.gdshader")
static var textures: Dictionary = {}
static var meshes: Dictionary = {}
static var materials: Dictionary = {}
static var moving_materials: Array[ShaderMaterial] = []
static var wind := Vector2.ZERO
static var player := Vector3(-10000.0,0.0,-10000.0)
static var clock := 0.0

static func art(name: String) -> Texture2D:
	if textures.has(name):
		return textures[name] as Texture2D
	var path := DIR + name + ".png"
	var tex: Texture2D
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			image.fix_alpha_edges()
			image.generate_mipmaps()
			tex = ImageTexture.create_from_image(image)
	textures[name] = tex
	return tex

static func card(parent: Node3D, name: String, center: Vector3, height: float, width_factor: float, tint: Color, motion: bool, shadows: bool) -> MeshInstance3D:
	var tex := art(name)
	if tex == null:
		return null
	if not meshes.has(name):
		var quad := QuadMesh.new()
		quad.size = Vector2(float(tex.get_width()) / float(tex.get_height()), 1.0)
		meshes[name] = quad
	var key := name + str(tint.to_html()) + str(motion)
	if not materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("art_texture", tex)
		mat.set_shader_parameter("art_tint", tint)
		mat.set_shader_parameter("plant_motion", motion)
		if motion:
			mat.set_shader_parameter("wind",wind)
			mat.set_shader_parameter("player_position",player)
			mat.set_shader_parameter("world_time",clock)
			moving_materials.append(mat)
		materials[key] = mat
	var n := MeshInstance3D.new()
	n.mesh = meshes[name] as Mesh
	n.material_override = materials[key] as Material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_layer_mask_value(2,true)
	n.extra_cull_margin = height * .35
	parent.add_child(n)
	# Same fixed 45-degree view as world.gd. Do not billboard in the shadow pass.
	n.basis = Basis(Vector3.UP,PI*.25) * Basis(Vector3.RIGHT,-PI*.25)
	n.scale = Vector3(height*width_factor,height,height)
	n.position = center
	return n

static func crown(parent: Node3D, p: Vector3, height: float, width_factor: float, variation: int, tint: Color) -> bool:
	var name := "crown_%02d" % (posmod(variation,3)+1)
	return card(parent,name,p,height,width_factor,tint,false,true) != null

static func ground(parent: Node3D, name: String, height: float, width_factor: float, tint: Color, shadows: bool) -> bool:
	# Anchor the bottom edge on the ground. Art already includes its viewing angle.
	var offset := (Basis(Vector3.UP,PI*.25) * Basis(Vector3.RIGHT,-PI*.25)) * Vector3(0,height*.5,0)
	var n := card(parent,name,offset,height,width_factor,tint,true,shadows)
	if n == null:
		return false
	parent.rotation.y = 0.0
	return true

static func update_motion(position: Vector3, field: Vector2, world_time: float) -> void:
	wind = field
	player = position
	clock = world_time
	for mat in moving_materials:
		mat.set_shader_parameter("wind",wind)
		mat.set_shader_parameter("player_position",player)
		mat.set_shader_parameter("world_time",clock)
