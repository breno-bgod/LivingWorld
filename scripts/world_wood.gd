extends RefCounted

const Geo = preload("res://scripts/geometry.gd")
const Support = preload("res://scripts/surface_support.gd")
const Bark = preload("res://shaders/tree_bark.gdshader")
const HORIZONTAL := Basis(Vector3.BACK, -PI * .5)
static var materials: Dictionary = {}

static func cylinder(parent: Node3D, point: Vector3, length: float, radius: float, color: Color,
		basis: Basis = Basis.IDENTITY, taper: float = .92) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.height = length
	mesh.bottom_radius = radius
	mesh.top_radius = radius * taper
	mesh.radial_segments = 12
	mesh.rings = 0
	var piece := Geo.mesh(parent, mesh, point, color)
	piece.basis = basis
	if not materials.has(color):
		var material := ShaderMaterial.new()
		material.shader = Bark
		material.set_shader_parameter("bark_color", color)
		material.set_shader_parameter("cut_ends", true)
		materials[color] = material
	piece.material_override = materials[color]
	return piece

static func collider(parent: Node3D, length: float, radius: float, basis: Basis, point: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var shape := CylinderShape3D.new()
	shape.height = length
	shape.radius = radius
	var collision := CollisionShape3D.new()
	collision.shape = shape
	parent.add_child(collision)
	collision.transform = Transform3D(basis, point)
	return collision

static func resting_pose(body: StaticBody3D, terrain, center: Vector3, length: float,
		radius: float, yaw: float, exclusions: Array[RID] = []) -> Transform3D:
	var point := Vector2(center.x, center.z)
	var frame := Support.ground_basis(terrain, point, Vector2(length * .5,radius), yaw)
	if not body.is_inside_tree():
		center.y = Support.axis_floor(terrain, center, frame, length, radius)
		return Transform3D(frame, center)

	var exclude := exclusions.duplicate()
	exclude.append(body.get_rid())
	var space := body.get_world_3d().direct_space_state
	var floor_at := func(x: float, z: float) -> float:
		var floor_height: float = terrain.height(x,z)
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(x,floor_height+.78,z), Vector3(x,floor_height-.015,z), Geo.STRUCTURE_LAYER, exclude)
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y > .35:
			return maxf(floor_height, hit.position.y)
		return floor_height

	# A rock near one end turns the log around its ground contact.
	var rise := Vector2.ZERO
	for end in [-1.0,1.0]:
		for along in [.26,.38,.48]:
			for across in [-.65,0.0,.65]:
				var p: Vector3 = center + frame * Vector3(end*along*length, 0.0, across*radius)
				var extra := float(floor_at.call(p.x,p.z)) - float(terrain.height(p.x,p.z))
				var side := 0 if end < 0.0 else 1
				rise[side] = maxf(rise[side], extra * smoothstep(.20,.46,along))
	var axis := (frame.x + Vector3.UP * ((rise.y - rise.x) / maxf(length,.20))).normalized()
	var across := axis.cross(frame.y).normalized()
	frame = Basis(axis, across.cross(axis).normalized(), across)
	center.y = Support.axis_floor(terrain, center, frame, length, radius, floor_at)
	return Transform3D(frame, center)

static func grounded_log(body: StaticBody3D, terrain, center: Vector3, length: float,
		radius: float, heading: Vector2, color: Color, exclusions: Array[RID] = []) -> MeshInstance3D:
	body.global_transform = resting_pose(body, terrain, center, length, radius, atan2(-heading.y,heading.x), exclusions)
	body.collision_layer = Geo.STRUCTURE_LAYER
	body.collision_mask = 0
	collider(body, length, radius, HORIZONTAL)
	return cylinder(body, Vector3.ZERO, length, radius, color, HORIZONTAL)
