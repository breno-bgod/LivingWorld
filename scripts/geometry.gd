extends RefCounted
const CelStyle=preload("res://scripts/cel_style.gd")
# All meshes created in code. A shared material cache avoids duplicate resources.
static var materials: Dictionary = {}
static var foliage_materials: Dictionary={}
static var leaf_transmission=true
static func material(c: Color) -> StandardMaterial3D:
	if not materials.has(c):
		var m = StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = .92
		CelStyle.apply_standard(m)
		materials[c] = m
	return materials[c]

static func refresh_cel_materials() -> void:
	for mat in materials.values():
		CelStyle.apply_standard(mat)
	for mat in foliage_materials.values():
		CelStyle.apply_standard(mat)

static func set_leaf_transmission(enabled: bool) -> void:
	leaf_transmission=enabled
	for mat in foliage_materials.values():
		mat.backlight_enabled=enabled

static func foliage(parent: Node3D,p: Vector3,r: float,c: Color) -> MeshInstance3D:
	var n=ball(parent,p,r,c,6)
	if not foliage_materials.has(c):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=c
		mat.roughness=.92
		mat.backlight=Color(c.r*.48,c.g*.62,c.b*.35,1.0)
		mat.backlight_enabled=leaf_transmission
		CelStyle.apply_standard(mat)
		foliage_materials[c]=mat
	n.material_override=foliage_materials[c]
	return n

static func mesh(parent: Node3D, shape: Mesh, p: Vector3, c: Color) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.mesh = shape
	# Layer 2 is the optional object-reflection camera; main camera sees both.
	n.set_layer_mask_value(2,true)
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n

static func box(parent: Node3D,p: Vector3,s: Vector3,c: Color) -> MeshInstance3D:
	var m = BoxMesh.new()
	m.size = s
	return mesh(parent,m,p,c)

static func ball(parent: Node3D,p: Vector3,r: float,c: Color, detail: int = 6) -> MeshInstance3D:
	var m = SphereMesh.new()
	m.radius = r
	m.height = r*2
	m.radial_segments = detail
	m.rings = 3
	return mesh(parent,m,p,c)

static func limb(parent: Node3D,a: Vector3,b: Vector3,r: float,rt: float,c: Color,collider: bool = false) -> MeshInstance3D:
	var v = b-a
	var m = CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = rt
	m.height = maxf(.01,v.length())
	m.radial_segments = 6
	m.rings = 0
	var n = mesh(parent,m,(a+b)*.5,c)
	if v.length()>.001:
		n.quaternion = Quaternion(Vector3.UP,v.normalized())
	if collider:
		var col = CollisionShape3D.new()
		var cap = CapsuleShape3D.new()
		cap.radius = maxf(.02,r)
		cap.height = maxf(2*r,v.length()+2*r)
		col.shape = cap
		parent.add_child(col)
		col.position = n.position
		col.quaternion = n.quaternion
	return n

static func house(parent: Node3D,p: Vector3) -> Node3D:
	var root = Node3D.new()
	parent.add_child(root)
	root.position = p
	# Hollow shell with open doorway and window. Existing houses had a solid box.
	var wall=Color(.53,.36,.21)
	box(root,Vector3(0,.06,0),Vector3(4,.12,3.5),Color(.34,.24,.16))
	box(root,Vector3(0,1.36,-1.67),Vector3(4,2.6,.16),wall)
	box(root,Vector3(-1.92,1.36,0),Vector3(.16,2.6,3.34),wall)
	for z in [-1.12,1.12]:
		box(root,Vector3(1.92,1.36,z),Vector3(.16,2.6,1.10),wall)
	box(root,Vector3(1.92,.54,0),Vector3(.16,.96,1.14),wall)
	box(root,Vector3(1.92,2.27,0),Vector3(.16,.78,1.14),wall)
	for side in [-1,1]:
		box(root,Vector3(side*1.22,1.36,1.67),Vector3(1.55,2.6,.16),wall)
	box(root,Vector3(0,2.25,1.67),Vector3(.90,.82,.16),wall)
	for side in [-1,1]:
		var roof = box(root,Vector3(side*1.08,3.0,0),Vector3(2.7,.18,4.0),Color(.30,.20,.16))
		roof.rotation.z = side*-.42
		roof.set_meta("roof",true)
	return root
