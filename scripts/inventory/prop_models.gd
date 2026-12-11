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
