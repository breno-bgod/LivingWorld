extends RefCounted

const Items = preload("res://scripts/inventory/item_catalog.gd")
const Geo = preload("res://scripts/geometry.gd")
const ASSETS := {
	"Machado de lenhador": preload("res://assets/third_party/quaternius_fantasy_props/Axe_Bronze.gltf"),
	"Picareta": preload("res://assets/third_party/quaternius_fantasy_props/Pickaxe_Bronze.gltf"),
	"Espada curta": preload("res://assets/third_party/quaternius_fantasy_props/Sword_Bronze.gltf"),
	"Escudo de madeira": preload("res://assets/third_party/quaternius_fantasy_props/Shield_Wooden.gltf"),
	"Mesa de madeira": preload("res://assets/third_party/quaternius_fantasy_props/Table_Large.gltf"),
	"Banco de madeira": preload("res://assets/third_party/quaternius_fantasy_props/Bench.gltf"),
	"Baú de madeira": preload("res://assets/third_party/quaternius_fantasy_props/Chest_Wood.gltf"),
}

static func model(item: String) -> Node3D:
	var scene: PackedScene = ASSETS.get(item)
	return scene.instantiate() as Node3D if scene != null else null

static func furniture(parent: Node3D, item: String) -> void:
	var visual := model(item)
	if visual == null:
		if item in ["Cama de madeira", "Barco de pesca"]:
			build_wooden_prop(parent, item)
		return
	var wanted: Vector3 = Items.FURNITURE[item]
	var bounds := combined_bounds(visual, Transform3D.IDENTITY)
	var dimensions := bounds.size.max(Vector3(.01, .01, .01))
	var base := bounds.get_center()
	base.y = bounds.position.y
	var scale_to := wanted / dimensions
	var fit := Node3D.new()
	parent.add_child(fit)
	fit.scale = scale_to
	fit.position = -base * scale_to
	fit.add_child(visual)
	Geo.box_collider(parent, Vector3.UP*wanted.y*.5, wanted)

static func build_wooden_prop(parent: Node3D, item: String) -> void:
	var wood := Color("#936948")
	var dims: Vector3 = Items.FURNITURE[item]
	Geo.box(parent, Vector3.UP*.12, Vector3(dims.x*.92,.19,dims.z*.94), wood)
	if item == "Cama de madeira":
		Geo.box(parent, Vector3(0,.26,0), Vector3(.70,.16,1.33), Color("#798758"))
		Geo.box(parent, Vector3(0,.34,-.48), Vector3(.58,.11,.29), Color("#e0c69e"))
	else:
		for side in [-1, 1]:
			Geo.box(parent, Vector3(float(side)*.49,.29,0), Vector3(.13,.24,2.11), wood.lightened(.10))
			Geo.box(parent, Vector3(0,.25,float(side)*.50), Vector3(.87,.09,.21), wood.darkened(.20))
	Geo.box_collider(parent, Vector3.UP*dims.y*.5, dims)

static func combined_bounds(node: Node3D, inherited: Transform3D) -> AABB:
	var pose := inherited * node.transform
	var bounds := AABB()
	if node is MeshInstance3D and node.mesh != null:
		bounds = pose * node.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var other := combined_bounds(child, pose)
			if other.has_surface():
				bounds = bounds.merge(other) if bounds.has_surface() else other
	return bounds
