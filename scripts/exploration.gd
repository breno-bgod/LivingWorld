extends RefCounted

const CELLS := 512
const BYTES := (CELLS * CELLS) >> 3
const UNKNOWN := Color("#1b252a")
const RADIUS := 27.0
var terrain
var known := PackedByteArray()
var map := Image.create(CELLS, CELLS, false, Image.FORMAT_RGBA8)
var texture: ImageTexture
var visited := 0
var last_cell := Vector2i(-1, -1)
var revision := 0

func _init() -> void:
	known.resize(BYTES)
	map.fill(UNKNOWN)
	texture = ImageTexture.create_from_image(map)

func restore(ground: Node3D, discovered: PackedByteArray) -> void:
	terrain = ground
	last_cell = Vector2i(-1, -1)
	visited = 0
	map.fill(UNKNOWN)
	if discovered.is_empty():
		known.fill(0)
		upload()
		return
	known = discovered.duplicate()
	for i in known.size():
		var bits := known[i]
		for b in 8:
			if bits & (1 << b):
				var id := i * 8 + b
				paint(Vector2i(id % CELLS, id >> 9))
				visited += 1
	upload()

func explore(position: Vector3) -> void:
	var point := Vector2(position.x, position.z)
	var tile_size := float(terrain.SIZE) / CELLS
	var center := Vector2i((point / tile_size).floor())
	if center == last_cell:
		return
	last_cell = center
	var radius := ceili(RADIUS / tile_size)
	var before := visited
	for z in range(maxi(0, center.y - radius), mini(CELLS, center.y + radius + 1)):
		for x in range(maxi(0, center.x - radius), mini(CELLS, center.x + radius + 1)):
			var cell := Vector2i(x, z)
			if (Vector2(cell - center) * tile_size).length_squared() > RADIUS * RADIUS:
				continue
			var id := z * CELLS + x
			var mask := 1 << (id & 7)
			if known[id >> 3] & mask:
				continue
			known[id >> 3] |= mask
			paint(cell)
			visited += 1
	if visited != before:
		upload()

func paint(cell: Vector2i) -> void:
	var metre := float(terrain.SIZE) / CELLS
	var point := (Vector2(cell) + Vector2(.5, .5)) * metre
	var altitude: float = terrain.height(point.x, point.y)
	var depth: float = terrain.signed_depth(point.x, point.y)
	var color: Color
	if depth > .12:
		var river: float = terrain.sample(terrain.factors, point.x, point.y)
		color = Color("#5a8890").lerp(Color("#2e5165"), smoothstep(.1, 8.0, depth))
		color = color.lerp(Color("#597e79"), river * .27)
	else:
		var moisture: float = terrain.ground_cover(point.x, point.y)
		color = Color("#a4ab78").lerp(Color("#55765e"), smoothstep(.16, .82, moisture))
		color = color.lerp(Color("#b2ad98"), smoothstep(68.0, 128.0, altitude))
		var slope: float = terrain.height(point.x + metre, point.y - metre) - altitude
		color *= lerpf(.78, 1.13, smoothstep(-7.0, 7.0, slope))
		if depth > -1.35:
			color = color.lerp(Color("#bcb88a"), smoothstep(-1.35, .12, depth) * .82)
		color = color.lerp(Color("#c4ae7e"), terrain.village_path(point.x, point.y, .65) * .77)
	map.set_pixelv(cell, color)

func upload() -> void:
	texture.update(map)
	revision += 1

func contains(point: Vector2) -> bool:
	var cell := Vector2i((point / (float(terrain.SIZE) / CELLS)).floor())
	if not Rect2i(0, 0, CELLS, CELLS).has_point(cell):
		return false
	var id := cell.y * CELLS + cell.x
	return (known[id >> 3] & (1 << (id & 7))) != 0

func percent() -> float:
	return 100.0 * visited / (CELLS * CELLS)

static func valid(value: Variant) -> bool:
	return value is PackedByteArray and value.size() == BYTES
