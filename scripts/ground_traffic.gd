extends RefCounted

# One texel per metre. Movement paints a soft local footprint and unused cells regrow.
const SIDE := 1024
const MIN_VISIBLE := 1.0 / 255.0
const REGROWTH := .0025
var map := Image.create(SIDE, SIDE, false, Image.FORMAT_R8)
var texture := ImageTexture.create_from_image(map)
var active: Dictionary = {}
var clock := 0.0
var refresh_left := 0.0
var growth_left := 9.0
var dirty := false
var cover_changed := false
var cover_revision := 0

func clear() -> void:
	map.fill(Color.BLACK)
	active.clear()
	clock = 0.0
	refresh_left = 0.0
	growth_left = 9.0
	dirty = true
	cover_changed = true

func record(previous: Vector3, current: Vector3, ground_height: float) -> void:
	var delta := Vector2(current.x - previous.x, current.z - previous.z)
	var distance := delta.length()
	if distance < .003 or distance > 2.5 or absf(current.y - ground_height) > .34:
		return
	var samples := maxi(1, ceili(distance * 2.0))
	for i in range(samples):
		var point := Vector2(previous.x, previous.z) + delta * ((i + .5) / samples) - Vector2(.5, .5)
		var cell := Vector2i(point.floor())
		if cell.x < 0 or cell.y < 0 or cell.x >= SIDE - 1 or cell.y >= SIDE - 1:
			continue
		var fraction := point - Vector2(cell)
		var amount := distance * .52 / samples
		for dz in 2:
			for dx in 2:
				var weight := (fraction.x if dx else 1.0 - fraction.x) * (fraction.y if dz else 1.0 - fraction.y)
				var pixel := cell + Vector2i(dx, dz)
				if weight > .001:
					var strength := minf(1.0, cover_at(pixel) + weight * amount)
					active[pixel] = Vector2(strength, clock)
					write(pixel, strength)

func cover_at(cell: Vector2i) -> float:
	var stamp: Vector2 = active.get(cell, Vector2.ZERO)
	return maxf(0.0, stamp.x - (clock - stamp.y) * REGROWTH)

func sample(x: float, z: float) -> float:
	var point := Vector2(x - .5, z - .5)
	var cell := Vector2i(point.floor())
	var fraction := point - Vector2(cell)
	var a := lerpf(cover_at(cell), cover_at(cell + Vector2i.RIGHT), fraction.x)
	var b := lerpf(cover_at(cell + Vector2i.DOWN), cover_at(cell + Vector2i.ONE), fraction.x)
	return lerpf(a, b, fraction.y)

func tick(dt: float, simulation_minutes: float) -> void:
	clock += simulation_minutes
	growth_left -= simulation_minutes
	if growth_left <= 0.0:
		growth_left = 9.0
		for cell: Vector2i in active.keys():
			var wear := cover_at(cell)
			if wear < MIN_VISIBLE:
				wear = 0.0
				active.erase(cell)
			write(cell, wear)
	refresh_left -= dt
	if dirty and refresh_left <= 0.0:
		texture.update(map)
		if cover_changed:
			cover_revision += 1
			cover_changed = false
		dirty = false
		refresh_left = .45

func write(cell: Vector2i, amount: float) -> void:
	var before := roundi(map.get_pixelv(cell).r * 255.0)
	var after := roundi(amount * 255.0)
	if before == after:
		return
	cover_changed = cover_changed or (before >> 6) != (after >> 6)
	map.set_pixelv(cell, Color(amount, 0, 0))
	dirty = true

func snapshot() -> PackedInt32Array:
	var result := PackedInt32Array()
	for cell: Vector2i in active:
		var wear := roundi(cover_at(cell) * 255.0)
		if wear > 0:
			result.append(((cell.y * SIDE + cell.x) << 8) | wear)
	return result

static func valid_snapshot(values: Variant) -> bool:
	if not values is PackedInt32Array or values.size() > SIDE * SIDE:
		return false
	for key in values:
		if key < 0 or (key >> 8) >= SIDE * SIDE or (key & 255) == 0:
			return false
	return true

func restore(values: PackedInt32Array) -> void:
	clear()
	for key in values:
		var index := key >> 8
		var cell := Vector2i(index % SIDE, index >> 10)
		var amount := float(key & 255) / 255.0
		active[cell] = Vector2(amount, clock)
		write(cell, amount)
	tick(0.0, 0.0)
