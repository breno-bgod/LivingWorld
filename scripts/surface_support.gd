extends RefCounted

static func sprite_lift(terrain, texture: Texture2D, pose: Transform3D, dimensions: Vector2, padding: float = .018) -> float:
	if texture == null:
		return 0.0
	if not texture.has_meta("ground_profile"):
		texture.set_meta("ground_profile", make_profile(texture.get_image()))
	var profile: PackedVector2Array = texture.get_meta("ground_profile")
	var lift := 0.0
	for point in profile:
		var offset := (point - Vector2(.5, .5)) * dimensions
		var position := pose * Vector3(offset.x, -offset.y, 0)
		lift = maxf(lift, terrain.height(position.x, position.z) - position.y + padding)
	return lift

static func make_profile(image: Image) -> PackedVector2Array:
	var points := PackedVector2Array()
	if image == null or image.is_empty():
		return points
	if image.is_compressed():
		if image.decompress() != OK:
			return points
	var bounds := image.get_used_rect()
	var x_step := maxi(1, ceili(float(bounds.size.x) / 16.0))
	var size := Vector2(image.get_size())
	for x in range(bounds.position.x, bounds.end.x, x_step):
		var top := -1
		var bottom := -1
		for y in range(bounds.position.y, bounds.end.y):
			if image.get_pixel(x, y).a > .43:
				if top == -1:
					top = y
				bottom = y
		if bottom >= 0:
			points.append(Vector2(x + .5, bottom + .5) / size)
			if bottom - top > 2:
				points.append(Vector2(x + .5, top + .5) / size)
				if bottom - top > 12:
					points.append(Vector2(x + .5, (top + bottom) * .5) / size)
	return points

static func area(terrain, center: Vector2, half: Vector2, yaw: float = 0.0) -> float:
	var high: float = terrain.height(center.x, center.y)
	var x_steps := maxi(2, ceili(half.x * 3.0))
	var z_steps := maxi(2, ceili(half.y * 3.0))
	for j in range(z_steps + 1):
		for i in range(x_steps + 1):
			var offset := Vector2(lerpf(-half.x, half.x, float(i) / x_steps), lerpf(-half.y, half.y, float(j) / z_steps))
			var p := center + offset.rotated(-yaw)
			high = maxf(high, terrain.height(p.x, p.y))
	return high


# Fit a tangent frame over the object's footprint while retaining its heading.
static func ground_basis(terrain, center: Vector2, half: Vector2, yaw: float, max_tilt: float = PI * .49) -> Basis:
	var east := Vector2.RIGHT.rotated(-yaw)
	var south := Vector2.DOWN.rotated(-yaw)
	var span := Vector2(maxf(.18, half.x), maxf(.18, half.y))
	var left := center - east * span.x
	var right := center + east * span.x
	var front := center - south * span.y
	var back := center + south * span.y
	var slope := Vector2(
		(terrain.height(right.x, right.y) - terrain.height(left.x, left.y)) / (2.0 * span.x),
		(terrain.height(back.x, back.y) - terrain.height(front.x, front.y)) / (2.0 * span.y)
	).limit_length(tan(max_tilt))
	var x_axis := Vector3(east.x, slope.x, east.y).normalized()
	var z_slope := Vector3(south.x, slope.y, south.y)
	var normal := z_slope.cross(x_axis).normalized()
	return Basis(x_axis, normal, x_axis.cross(normal).normalized())

static func ground_pose(terrain, point: Vector2, half: Vector2, yaw: float = 0.0,
		max_tilt: float = PI * .49) -> Transform3D:
	var basis := ground_basis(terrain, point, half, yaw, max_tilt)
	var level := -INF
	for u in [-1.0, 0.0, 1.0]:
		for v in [-1.0, 0.0, 1.0]:
			var offset := basis * Vector3(half.x * u, 0.0, half.y * v)
			level = maxf(level, terrain.height(point.x + offset.x, point.y + offset.z) - offset.y)
	return Transform3D(basis, Vector3(point.x, level + .008, point.y))

static func axis_floor(terrain, center: Vector3, basis: Basis, length: float, radius: float, extra_floor: Callable = Callable()) -> float:
	var samples := maxi(3, ceili(length * 3.0))
	var level := -INF
	for i in range(samples + 1):
		var along := lerpf(-length * .5, length * .5, float(i) / samples)
		for angle in range(8):
			var arc := float(angle) * TAU / 8.0
			var offset := basis * Vector3(along, radius * sin(arc), radius * cos(arc))
			var point := center + offset
			var height: float = extra_floor.call(point.x,point.z) if extra_floor.is_valid() else terrain.height(point.x,point.z)
			level = maxf(level, height - offset.y)
	return level + .008

static func rest_mesh(terrain, mesh: MeshInstance3D) -> void:
	var bounds := mesh.mesh.get_aabb()
	var lift := 0.0
	var middle := bounds.get_center()
	for z in [bounds.position.z, middle.z, bounds.end.z]:
		for x in [bounds.position.x, middle.x, bounds.end.x]:
			for y in [bounds.position.y, bounds.end.y]:
				var point := mesh.to_global(Vector3(x, y, z))
				lift = maxf(lift, terrain.height(point.x, point.z) - point.y + .012)
	mesh.global_position.y += lift

static func rest_card(terrain, card: MeshInstance3D) -> void:
	if card == null:
		return
	var quad := card.mesh as QuadMesh
	var material := card.material_override as ShaderMaterial
	if quad != null and material != null:
		var artwork := material.get_shader_parameter("art_texture") as Texture2D
		card.global_position.y += sprite_lift(terrain, artwork, card.global_transform, quad.size)
