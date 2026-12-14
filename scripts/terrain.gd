extends Node3D
# Native heightfield, terrain and depth-clipped water.
const WaterMotion = preload("res://scripts/water_motion.gd")
const SIZE = 1024.0
const GroundTraffic = preload("res://scripts/ground_traffic.gd")
const DENSE_GRASS = preload("res://assets/ground/meadow-dense.jpg")
const PAVING_GRASS = preload("res://assets/ground/grass-old-paving.jpg")
const DUSTY_PAVING = preload("res://assets/ground/grass-dusty-paving.jpg")
const GRID = 96
const STEP = SIZE / GRID
const VILLAGE = Vector2(512.0, 533.0)
var world_seed = 7241
var from_zero := false
var campaign_routes: Array[Dictionary] = []
var water_offset = 0.0
var tide_offset = 0.0
var water_revision = 0
# Shared heightfield; only the render meshes are sectorized.
const SECTOR_CELLS: int=12
const SECTOR_COUNT: int=8
const SECTOR_SIZE: float=128.0
const STREAM_RING: int=2
var water_node: Node3D
var terrain_node: Node3D
var ground_sectors: Dictionary={}
var water_sectors: Dictionary={}
var resident_sectors: Dictionary={}
var stream_cell:=Vector2i(-1,-1)
var stream_overview:=false
var sector_loads:=0
var sector_unloads:=0
var water_material: ShaderMaterial
var terrain_material: ShaderMaterial
var traffic := GroundTraffic.new()
var heights = PackedFloat32Array()
var levels = PackedFloat32Array()
var factors = PackedFloat32Array()
var lake = Vector2(540, 470)
var lake_level = 0.0
var river = PackedVector2Array()
var river_levels = PackedFloat32Array()
var cascade_start = Vector2.ZERO
var cascade_end = Vector2.ZERO
var original_heights = PackedFloat32Array()
var bed_pending = PackedFloat32Array()
var erosion_sites = PackedInt32Array()
var sediment_moved = 0.0
var sediment_load = 0.0
# Local grading overlays are persisted separately from the coarse river bed.
const LOT_SUBDIV := 8
var lot_pads: Array = []
var lot_cells: Dictionary = {}
var lot_dirty := false
var defer_lot_rebuild := true
# A5: anime ground splat atlas (2048², 2 px/m). Tiles of 256² per sector,
# generated lazily from the world fields; deterministic from seed+pads, never
# saved. R=terra G=areia B=ladrilho A=rocha; grama is the base remainder.
var anime_ground := true
const SPLAT_TILE := 256
var splat_image: Image
var splat_texture: ImageTexture
var splat_ready: Dictionary = {}
var splat_dirty: Dictionary = {}
var splat_upload_pending := false
var splat_last_ms := 0.0

func rand_at(x: int, z: int, s: int) -> float:
	var n = (x * 374761393 + z * 668265263 + s * 1446648777) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
	return float((n ^ (n >> 16)) & 0xffffffff) / 4294967295.0

func noise_at(x: float, z: float, s: int) -> float:
	var i = floori(x)
	var j = floori(z)
	var u = x - i
	var v = z - j
	u = u*u*(3-2*u)
	v = v*v*(3-2*v)
	return lerpf(lerpf(rand_at(i,j,s),rand_at(i+1,j,s),u),lerpf(rand_at(i,j+1,s),rand_at(i+1,j+1,s),u),v)

func raw_height(x: float, z: float) -> float:
	var nx = x/SIZE
	var nz = z/SIZE
	var edge = Vector2((nx-.5)*1.35,(nz-.5)*1.35).length()
	var f = 0.0
	var amp = .55
	var freq = 3.0
	for i in range(5):
		f += amp*noise_at(nx*freq,nz*freq,world_seed+i*29)
		amp *= .5
		freq *= 2.0
	return (f-.37)*340+42-140*pow(edge,2.1)

func idx(x: int, z: int) -> int:
	return z*(GRID+1)+x

func generate(seed_value: int) -> void:
	traffic.clear()
	campaign_routes.clear()
	lot_pads.clear()
	lot_cells.clear()
	lot_dirty=false
	splat_ready.clear()
	splat_dirty.clear()
	world_seed = seed_value
	# Approximate watershed: downhill-oriented channel from interior lake to coast.
	lake_level = raw_height(lake.x,lake.y)-1.5
	river.clear()
	river_levels.clear()
	for j in range(41):
		var t = j/40.0
		var p = Vector2(lake.x + sin(t*8.0)*28.0*t, lerpf(lake.y, 1000.0, t))
		river.append(p)
		# Concentrate a portion of the downhill gradient into a steep cascade.
		var fall = smoothstep(.425,.45,t)
		var progress = t*.68+fall*.32 if lake_level>8.0 else t
		river_levels.append(lerpf(lake_level,.8,progress))
	if lake_level>8.0:
		cascade_start=river[16]
		cascade_end=river[19]
	else:
		cascade_start=Vector2.ZERO
		cascade_end=Vector2.ZERO
	var village_grade := maxf(4.0, raw_height(VILLAGE.x, VILLAGE.y))
	heights.resize((GRID+1)*(GRID+1))
	levels.resize(heights.size())
	factors.resize(heights.size())
	for j in range(GRID+1):
		for i in range(GRID+1):
			var p = Vector2(i*STEP,j*STEP)
			var h = raw_height(p.x,p.y)
			var d = p.distance_to(lake)
			var near = INF
			var ri = 0
			for k in range(river.size()):
				var dd = p.distance_to(river[k])
				if dd < near:
					near = dd
					ri = k
			var level = .8
			var factor = 0.0
			if d < 68:
				level = lake_level
				factor = 1.0
				var bed = lake_level - 5.2 + 7.2*pow(d/56.0,2.0)
				h = lerpf(minf(h,bed),h,smoothstep(52.0,68.0,d))
			elif near < 32:
				level = river_levels[ri]
				factor = 0.8
				var bed = level-2.0+4.0*pow(near/23.0,2.0)
				h = lerpf(minf(h,bed),h,smoothstep(19.0,32.0,near))
			# Grade the dry hillside around the settlement, preserving shaped channels.
			# A5.1: the old factor term zeroed this terrace exactly at the
			# village (river factor 0.8 at the centre), leaving the settlement
			# on a 39° slope. Guard by channel geometry instead: never grade
			# the lake bed or the carved river channel, bench everything else.
			var village_distance := (p - VILLAGE).length()
			# Guarda estreita: o leito do lago (d<~48, onde bed<=nível) e o
			# canal do rio (near<~7) ficam intactos; a margem seca entra no
			# bench. Com a guarda larga anterior, a faceta norte/leste da
			# vila ficava com declive 1,3 e nenhuma rua sustentava 0,20.
			var channel_guard := smoothstep(38.0, 52.0, d) * smoothstep(7.0, 14.0, near)
			# Bench largo o bastante para praça + anel de ruas + lotes dos
			# dois lados (34 m planos, transição suave até 64 m).
			var terrace := (1.0-smoothstep(34.0, 64.0, village_distance)) * channel_guard
			var grade: float = village_grade + (p.y - VILLAGE.y) * 0.02
			if not from_zero:
				h = lerpf(h, grade, terrace)
			var k = idx(i,j)
			heights[k] = h
			levels[k] = level
			factors[k] = factor
	original_heights=heights.duplicate()
	bed_pending.resize(heights.size())
	bed_pending.fill(0.0)
	erosion_sites.clear()
	sediment_moved=0.0
	sediment_load=0.0
	for j in range(1,GRID-1):
		for i in range(1,GRID):
			var k=idx(i,j)
			if factors[k]>.45 and factors[k]<.94:
				erosion_sites.append(k)
	build_terrain()
	build_water()

func sample(data: PackedFloat32Array,x: float,z: float) -> float:
	var gx = clampf(x/STEP,0,GRID-.00001)
	var gz = clampf(z/STEP,0,GRID-.00001)
	var i = floori(gx)
	var j = floori(gz)
	var u = gx-i
	var v = gz-j
	var a = data[idx(i,j)]
	var b = data[idx(i+1,j)]
	var c = data[idx(i,j+1)]
	var d = data[idx(i+1,j+1)]
	if u+v <= 1:
		return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1-u)+(b-d)*(1-v)

func height(x: float,z: float) -> float:
	var gx := clampf(x/STEP,0.0,GRID-.00001)
	var gz := clampf(z/STEP,0.0,GRID-.00001)
	var cell := Vector2i(floori(gx),floori(gz))
	if not lot_cells.has(cell): return sample(heights,x,z)
	var values: PackedFloat32Array=lot_cells[cell]
	var u := clampf((gx-float(cell.x))*LOT_SUBDIV,0.0,LOT_SUBDIV-.00001)
	var v := clampf((gz-float(cell.y))*LOT_SUBDIV,0.0,LOT_SUBDIV-.00001)
	var i := floori(u)
	var j := floori(v)
	u-=i
	v-=j
	var stride := LOT_SUBDIV+1
	var a: float=values[j*stride+i]
	var b: float=values[j*stride+i+1]
	var c: float=values[(j+1)*stride+i]
	var d: float=values[(j+1)*stride+i+1]
	return a+(b-a)*u+(c-a)*v if u+v<=1.0 else d+(c-d)*(1.0-u)+(b-d)*(1.0-v)

func pad_height(x: float,z: float) -> float:
	var h: float=sample(heights,x,z)
	for pad in lot_pads:
		var p: Vector2=pad.center
		var q := (Vector2(x,z)-p).rotated(float(pad.yaw))
		var half: Vector2=pad.half
		var outside := maxf(absf(q.x)-half.x,absf(q.y)-half.y)
		if outside>=float(pad.margin): continue
		var weight := 1.0-smoothstep(0.0,float(pad.margin),outside)
		h=lerpf(h,float(pad.level)+q.x*float(pad.get("grade",0.0)),weight)
	return h

func rebuild_lot_cells() -> void:
	lot_cells.clear()
	for pad in lot_pads:
		var center: Vector2=pad.center
		var half: Vector2=pad.half
		var radius: float=half.length()+float(pad.margin)+.05
		for z in range(clampi(floori((center.y-radius)/STEP),0,GRID-1),clampi(floori((center.y+radius)/STEP),0,GRID-1)+1):
			for x in range(clampi(floori((center.x-radius)/STEP),0,GRID-1),clampi(floori((center.x+radius)/STEP),0,GRID-1)+1):
				lot_cells[Vector2i(x,z)]=PackedFloat32Array()
	for cell in lot_cells:
		var values := PackedFloat32Array()
		values.resize((LOT_SUBDIV+1)*(LOT_SUBDIV+1))
		for j in range(LOT_SUBDIV+1):
			for i in range(LOT_SUBDIV+1):
				values[j*(LOT_SUBDIV+1)+i]=pad_height((float(cell.x)+float(i)/LOT_SUBDIV)*STEP,(float(cell.y)+float(j)/LOT_SUBDIV)*STEP)
		lot_cells[cell]=values

func channel_distance(x: float, z: float) -> Vector2:
	# (distance to lake centre, distance to river centreline). Used to keep
	# lot grading and the village bench out of the carved channels.
	var point := Vector2(x, z)
	var near := INF
	# Distância aos segmentos da polilinha do rio (pontos isolados
	# deixavam vãos entre vértices por onde rua/lote atravessava).
	for k in range(river.size() - 1):
		near = minf(near, point.distance_to(Geometry2D.get_closest_point_to_segment(point, river[k], river[k + 1])))
	if river.size() == 1:
		near = point.distance_to(river[0])
	return Vector2(point.distance_to(lake), near)

func lot_viable(pos: Vector3, yaw: float, size: Vector2) -> bool:
	# A5.1: viability shared by prepare_lot and the settlement planner.
	# The old factor>.25 rejection also banned dry bench ground inside the
	# river's influence radius (factor 0.8 at the village centre, height
	# still raw); guard by actual channel geometry + water instead.
	var center := Vector2(pos.x, pos.z)
	var half := size * .5 + Vector2.ONE * 1.4
	var margin := 2.0
	var target: float = sample(heights, pos.x, pos.z)
	for j in range(-4, 5):
		for i in range(-4, 5):
			var local := Vector2(float(i) * ((half.x + margin) / 4.0), float(j) * ((half.y + margin) / 4.0))
			var p := center + local.rotated(-yaw)
			if p.x < 2.0 or p.y < 2.0 or p.x > SIZE - 2.0 or p.y > SIZE - 2.0: return false
			var raw: float = sample(heights, p.x, p.y)
			var ch := channel_distance(p.x, p.y)
			if ch.x < 50.0 or ch.y < 10.0 or water_level(p.x, p.y) > raw - .15: return false
			if absf(raw - target) > 2.4: return false
	return true

func prepare_lot(pos: Vector3,yaw: float,size: Vector2) -> bool:
	var center := Vector2(pos.x,pos.z)
	for pad in lot_pads:
		var old: Vector2=pad.center
		if center.distance_squared_to(old)<.01: return true
	# A wide pad contains the footprint and one refined grid interval so
	# mesh interpolation is flat under walls. Blend outside the building.
	var half := size*.5+Vector2.ONE*1.4
	var margin := 2.0
	var target: float=sample(heights,pos.x,pos.z)
	for pad in lot_pads:
		var old: Vector2=pad.center
		var other_half: Vector2=pad.half
		if center.distance_to(old)<maxf(6.0,half.length()+other_half.length()-1.5): return false
	if not lot_viable(pos, yaw, size): return false
	lot_pads.append({"center":center,"yaw":yaw,"half":half,"margin":margin,"level":target})
	mark_splat_dirty(center, half.length()+margin+2.0)
	rebuild_lot_cells()
	lot_dirty=true
	return true

func flush_lots() -> void:
	if not lot_dirty: return
	lot_dirty=false
	build_terrain()
	build_water()

func cell_points(i: int,j: int,sub_x: int,sub_z: int,divisions: int) -> Array[Vector3]:
	if divisions==1:
		return [Vector3(i*STEP,heights[idx(i,j)],j*STEP),Vector3((i+1)*STEP,heights[idx(i+1,j)],j*STEP),Vector3(i*STEP,heights[idx(i,j+1)],(j+1)*STEP),Vector3((i+1)*STEP,heights[idx(i+1,j+1)],(j+1)*STEP)]
	var step := STEP/float(divisions)
	var x := float(i)*STEP+float(sub_x)*step
	var z := float(j)*STEP+float(sub_z)*step
	return [Vector3(x,height(x,z),z),Vector3(x+step,height(x+step,z),z),Vector3(x,height(x,z+step),z+step),Vector3(x+step,height(x+step,z+step),z+step)]

func grade_road(a: Vector2, b: Vector2) -> bool:
	var length := a.distance_to(b)
	if length < 3.0 or length > 18.0:
		return false
	var start := height(a.x,a.y)
	var finish := height(b.x,b.y)
	var rise := (finish-start)/length
	if absf(rise) > .20:
		return false
	for i in range(13):
		var p := a.lerp(b,float(i)/12.0)
		if depth(p.x,p.y) > .09:
			return false
	var count := ceili(length/6.0)
	if lot_pads.size() + count > 64:
		return false
	for i in range(count):
		var offset := (float(i)+.5)/count
		lot_pads.append({"center":a.lerp(b,offset), "yaw":-(b-a).angle(),
			"half":Vector2(length/(2.0*count)+.12,1.02), "margin":1.35,
			"level":lerpf(start,finish,offset), "grade":rise})
		mark_splat_dirty(a.lerp(b,offset), 5.0)
	rebuild_lot_cells()
	lot_dirty = true
	if not defer_lot_rebuild:
		flush_lots()
	return true

func bridge_height(x: float, z: float) -> float:
	var point := Vector2(x,z)
	for route in campaign_routes:
		if route.kind != "bridge":
			continue
		var a: Vector2 = route.a
		var b: Vector2 = route.b
		var axis := b-a
		var fraction := (point-a).dot(axis)/axis.length_squared()
		if fraction < -.011 or fraction > 1.011:
			continue
		if point.distance_squared_to(a.lerp(b,fraction)) > .90*.90:
			continue
		var deck := lerpf(route.low,route.high,clampf(fraction,0,1))
		if deck >= water_level(x,z)+.018:
			return deck
	return -INF

func walking_depth(x: float, z: float) -> float:
	return 0.0 if bridge_height(x,z) > -INF else depth(x,z)

func survey_path(x: float, z: float, verge_extra: float) -> float:
	var result := 0.0
	var point := Vector2(x,z)
	for route in campaign_routes:
		var a: Vector2 = route.a
		var b: Vector2 = route.b
		var nearest := Geometry2D.get_closest_point_to_segment(point,a,b)
		result = maxf(result, 1.0-smoothstep(.80+verge_extra,1.42+verge_extra,point.distance_to(nearest)))
	return result

func slope_at(x: float, z: float) -> float:
	# A5.1: terrain grade (rise/run) from central differences over 2 m.
	var e := 2.0
	var gx := (height(x + e, z) - height(x - e, z)) / (2.0 * e)
	var gz := (height(x, z + e) - height(x, z - e)) / (2.0 * e)
	return sqrt(gx * gx + gz * gz)

func grade_between(a: Vector2, b: Vector2) -> float:
	var d := a.distance_to(b)
	if d < .001: return 0.0
	return absf(height(b.x, b.y) - height(a.x, a.y)) / d

# --- A5.1 settlement network -------------------------------------------------
# Derived from seed+terrain by scripts/settlement.gd; never saved. Holds the
# plaza, street/spur/route segments and fence segments that village_path,
# village_tile_mask, NPC pathing and the splat read. Empty = legacy analytic
# lanes (frontier mode and bare test terrains).
var settlement: Dictionary = {}
var fence_segments: Array = []
var _seg_buckets: Dictionary = {}
var _fence_buckets: Dictionary = {}
const SEG_BUCKET := 16.0

func set_settlement(plan: Dictionary) -> void:
	settlement = plan
	_seg_buckets.clear()
	for seg in settlement.get("segments", []):
		_bucket_add(_seg_buckets, seg)
	# Streets/routes changed: regenerate splat tiles they touch.
	for seg in settlement.get("segments", []):
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		mark_splat_dirty(a.lerp(b, .5), a.distance_to(b) * .5 + 3.0)
	if settlement.has("plaza_center"):
		mark_splat_dirty(settlement.plaza_center, 12.0)

func set_fences(segments: Array) -> void:
	fence_segments = segments
	_fence_buckets.clear()
	for seg in fence_segments:
		_bucket_add(_fence_buckets, seg)

func _bucket_add(buckets: Dictionary, seg: Dictionary) -> void:
	var a: Vector2 = seg.a
	var b: Vector2 = seg.b
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * 3.0
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * 3.0
	for by in range(floori(lo.y / SEG_BUCKET), floori(hi.y / SEG_BUCKET) + 1):
		for bx in range(floori(lo.x / SEG_BUCKET), floori(hi.x / SEG_BUCKET) + 1):
			var key := Vector2i(bx, by)
			if not buckets.has(key): buckets[key] = []
			buckets[key].append(seg)

func _bucket_segments(buckets: Dictionary, x: float, z: float) -> Array:
	var key := Vector2i(floori(x / SEG_BUCKET), floori(z / SEG_BUCKET))
	return buckets.get(key, [])

func segment_distance(x: float, z: float, kinds: Array) -> float:
	var point := Vector2(x, z)
	var best := INF
	for seg in _bucket_segments(_seg_buckets, x, z):
		if not kinds.is_empty() and not kinds.has(seg.kind): continue
		var near := Geometry2D.get_closest_point_to_segment(point, seg.a, seg.b)
		best = minf(best, point.distance_to(near))
	return best

func plaza_outside(x: float, z: float) -> float:
	if not settlement.has("plaza_center"): return INF
	var local := (Vector2(x, z) - Vector2(settlement.plaza_center)).rotated(float(settlement.get("plaza_yaw", 0.0)))
	var half: float = float(settlement.get("plaza_half", 6.0))
	return maxf(absf(local.x) - half, absf(local.y) - half)

func fence_blocks(a: Vector2, b: Vector2) -> bool:
	if fence_segments.is_empty(): return false
	var mid := a.lerp(b, .5)
	for seg in _bucket_segments(_fence_buckets, mid.x, mid.y):
		if Geometry2D.segment_intersects_segment(a, b, seg.a, seg.b) != null:
			return true
	return false

func fence_distance(x: float, z: float) -> float:
	if fence_segments.is_empty(): return INF
	var point := Vector2(x, z)
	var best := INF
	for seg in _bucket_segments(_fence_buckets, x, z):
		var near := Geometry2D.get_closest_point_to_segment(point, seg.a, seg.b)
		best = minf(best, point.distance_to(near))
	return best

func village_path(x: float, z: float, verge_extra: float = 0.0) -> float:
	var route := survey_path(x,z,verge_extra) if not campaign_routes.is_empty() else 0.0
	if from_zero:
		return route
	if not settlement.is_empty():
		var value := route
		value = maxf(value, 1.0 - smoothstep(1.5 + verge_extra, 2.3 + verge_extra, segment_distance(x, z, ["street"])))
		value = maxf(value, 1.0 - smoothstep(1.1 + verge_extra, 1.8 + verge_extra, segment_distance(x, z, ["lane"])))
		value = maxf(value, 1.0 - smoothstep(.75 + verge_extra, 1.25 + verge_extra, segment_distance(x, z, ["spur"])))
		value = maxf(value, 1.0 - smoothstep(.95 + verge_extra, 1.6 + verge_extra, segment_distance(x, z, ["route"])))
		value = maxf(value, 1.0 - smoothstep(0.0, 1.2 + verge_extra, plaza_outside(x, z)))
		return value
	var local := Vector2(x,z) - VILLAGE
	var avenue := (1.0 - smoothstep(1.25+verge_extra,2.1+verge_extra,absf(local.x))) * (1.0 - smoothstep(19.0,27.0+verge_extra,absf(local.y)))
	var side_lanes := 1.0 - smoothstep(0.85+verge_extra,1.65+verge_extra,absf(fposmod(local.y+5.0,10.0)-5.0))
	side_lanes *= (1.0 - smoothstep(7.5,12.5+verge_extra,absf(local.x))) * (1.0 - smoothstep(12.0,14.0+verge_extra,absf(local.y)))
	var square := 1.0 - smoothstep(3.2+verge_extra,4.5+verge_extra,local.length())
	return maxf(route, maxf(square, maxf(avenue, side_lanes)))

func record_foot_traffic(previous: Vector3, current: Vector3) -> void:
	if previous.distance_squared_to(current) > 6.25:
		return
	var level := height(current.x, current.z)
	if water_level(current.x, current.z) <= level + .04:
		traffic.record(previous, current, level)

func water_level(x: float,z: float) -> float:
	var factor = sample(factors,x,z)
	return sample(levels,x,z)+factor*water_offset+(1.0-factor)*tide_offset

func signed_depth(x: float,z: float) -> float:
	return water_level(x,z)-height(x,z)

func water_current(x: float,z: float,t: float,storm: float) -> Vector3:
	return WaterMotion.current(Vector2(x,z),depth(x,z),sample(factors,x,z),self,t,storm)

func wave_lift(x: float,z: float,t: float,storm: float) -> float:
	return WaterMotion.lift(Vector2(x,z),depth(x,z),sample(factors,x,z),t,storm)

func depth(x: float,z: float) -> float:
	return maxf(0,signed_depth(x,z))

func wet(x: float,z: float) -> float:
	return clampf(noise_at(x/180,z/180,world_seed+15)*.85+.10-height(x,z)/850,0,1)

func biome(x: float,z: float) -> String:
	if depth(x,z)>.04: return "water"
	if signed_depth(x,z)>-1.5: return "shore"
	if height(x,z)>105: return "mountain"
	return "field" if wet(x,z)<.37 else "forest"

# Shared broad vegetation potential for the ground material and grass placement.
# Water coverage is applied separately so flood/drought can update the shoreline.
func ground_cover(x: float,z: float) -> float:
	var moisture = wet(x,z)
	var patch = noise_at(x/19.0,z/19.0,world_seed+849)
	var alpine = 1.0-smoothstep(95.0,116.0,height(x,z))
	return smoothstep(.22,.80,moisture*.70+patch*.45)*alpine

func ground_dry_color(x: float,z: float) -> Color:
	var y = height(x,z)
	var n = noise_at(x/19,z/19,world_seed+49)
	var grass = Color("#557650").lerp(Color("#889761"),1.0-smoothstep(.27,.48,wet(x,z)))
	grass = grass.lerp(Color("#85897a"),smoothstep(95.,116.,y))
	return grass * (0.94 + n * .12)

func ground_color(x: float,z: float) -> Color:
	var sand = Color(.66,.65,.47).lerp(Color(.45,.49,.35),smoothstep(0.,3.,depth(x,z)))
	return ground_dry_color(x,z).lerp(sand,smoothstep(-2.2,0.1,signed_depth(x,z)))

# Estimate broad depressions from the existing heightfield. No extra mesh,
# collision objects or water simulation are required for the visual puddles.
func puddle_basin(x: float,z: float) -> float:
	var y = height(x,z)
	var neighbors = (height(x-STEP,z)+height(x+STEP,z)+height(x,z-STEP)+height(x,z+STEP))*.25
	return clampf((neighbors-y)/1.8,0.0,1.0)

# Downstream erosion and deposition on wet riverbed vertices. Each transfer
# removes and adds the same height-equivalent quantity on this regular grid.
# Restrict modifications to submerged terrain and bound cumulative deformation.
func simulate_sediment(dt: float,rain: float,storm: float) -> void:
	var moved=0.0
	for k in erosion_sites:
		var j=floori(float(k)/(GRID+1))
		var i=k%(GRID+1)
		var next=idx(i,j+(1 if lake_level>.8 else -1))
		if factors[next]<.35: continue
		var src_depth=levels[k]+factors[k]*water_offset+(1.0-factors[k])*tide_offset-heights[k]-bed_pending[k]
		var dst_depth=levels[next]+factors[next]*water_offset+(1.0-factors[next])*tide_offset-heights[next]-bed_pending[next]
		if src_depth<.65 or dst_depth<.65: continue
		var slope=absf(levels[k]-levels[next])/STEP
		var capacity=(.20+rain*.65+storm*.45)*smoothstep(.001,.10,slope)
		var available=maxf(0.0,heights[k]+bed_pending[k]-(original_heights[k]-.65))
		var room=maxf(0.0,minf(original_heights[next]+.65-heights[next]-bed_pending[next],dst_depth-.55))
		var transfer=minf(minf(available,room),dt*.0005*capacity)
		if transfer<=0.0: continue
		bed_pending[k]-=transfer
		bed_pending[next]+=transfer
		moved+=transfer
	sediment_moved+=moved*STEP*STEP
	sediment_load=lerpf(sediment_load,clampf(moved/maxf(dt,.001)*28.0+rain*.28,0.0,1.0),1.0-exp(-dt*.025))

func apply_sediment() -> bool:
	var peak=0.0
	for k in bed_pending: peak=maxf(peak,absf(k))
	if peak<.055: return false
	# Recheck the whole pending transfer before applying it. If a modified bed
	# has dried out, defer the batch; never move land beneath existing buildings.
	for k in range(bed_pending.size()):
		if absf(bed_pending[k])<.000001: continue
		var d=levels[k]+factors[k]*water_offset+(1.0-factors[k])*tide_offset-heights[k]
		if d<.55 or d-bed_pending[k]<.50: return false
	for k in range(bed_pending.size()):
		heights[k]+=bed_pending[k]
	bed_pending.fill(0.0)
	build_terrain()
	build_water()
	return true

func sector_at(point: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(point.x/SECTOR_SIZE),0,SECTOR_COUNT-1),clampi(floori(point.y/SECTOR_SIZE),0,SECTOR_COUNT-1))

func desired_sectors(cell: Vector2i,overview: bool) -> Dictionary:
	var result: Dictionary={}
	var lo:=Vector2i.ZERO if overview else Vector2i(maxi(0,cell.x-STREAM_RING),maxi(0,cell.y-STREAM_RING))
	var hi:=Vector2i(SECTOR_COUNT-1,SECTOR_COUNT-1) if overview else Vector2i(mini(SECTOR_COUNT-1,cell.x+STREAM_RING),mini(SECTOR_COUNT-1,cell.y+STREAM_RING))
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1): result[Vector2i(x,z)]=true
	return result

# --- A5 anime ground splat -------------------------------------------------
func ensure_splat() -> void:
	if splat_image == null:
		splat_image = Image.create(SPLAT_TILE*SECTOR_COUNT, SPLAT_TILE*SECTOR_COUNT, false, Image.FORMAT_RGBA8)
		splat_image.fill(Color(0,0,0,0))
		splat_texture = ImageTexture.create_from_image(splat_image)

func mark_splat_dirty(center: Vector2, radius: float) -> void:
	var lo := sector_at(center-Vector2(radius,radius))
	var hi := sector_at(center+Vector2(radius,radius))
	for sy in range(lo.y, hi.y+1):
		for sx in range(lo.x, hi.x+1):
			splat_dirty[Vector2i(sx,sy)] = true

func ensure_splat_tile(key: Vector2i) -> void:
	if splat_ready.has(key) and not splat_dirty.has(key): return
	ensure_splat()
	generate_splat_tile(key)
	splat_ready[key] = true
	splat_dirty.erase(key)
	splat_upload_pending = true

func flush_splat_upload() -> void:
	if splat_upload_pending and splat_texture != null:
		splat_texture.update(splat_image)
		splat_upload_pending = false

func village_tile_mask(x: float, z: float) -> float:
	if from_zero: return 0.0
	if not settlement.is_empty():
		var plaza := 1.0 - smoothstep(0.0, 0.7, plaza_outside(x, z))
		var streets := 1.0 - smoothstep(1.0, 1.45, segment_distance(x, z, ["street"]))
		return maxf(plaza, streets)
	var lx := x-VILLAGE.x
	var lz := z-VILLAGE.y
	var plaza := 1.0-smoothstep(6.0, 6.7, maxf(absf(lx), absf(lz)))
	var avenue := (1.0-smoothstep(1.05, 1.55, absf(lx)))*(1.0-smoothstep(19.0, 20.0, absf(lz)))
	var lane_d := absf(fposmod(lz+6.0, 12.0)-6.0)
	var lanes := (1.0-smoothstep(0.85, 1.3, lane_d))*(1.0-smoothstep(8.0, 8.8, absf(lx)))*(1.0-smoothstep(21.5, 22.5, absf(lz)))
	return maxf(plaza, maxf(avenue, lanes))

func generate_splat_tile(key: Vector2i) -> void:
	var t0 := Time.get_ticks_msec()
	var origin := Vector2(key.x*SECTOR_SIZE, key.y*SECTOR_SIZE)
	var px_m := SECTOR_SIZE/float(SPLAT_TILE)
	# Coarse fields at 2 m spacing, bilinearly sampled per pixel; paths and
	# tile mask stay analytic per pixel so road edges remain crisp.
	const CG := 65
	var ch := PackedFloat32Array(); ch.resize(CG*CG)
	var cd := PackedFloat32Array(); cd.resize(CG*CG)
	var cs := PackedFloat32Array(); cs.resize(CG*CG)
	# A5.1: street/path fields sampled on the same coarse grid (the segment
	# distance query is too costly per pixel); bilinear edges are softened
	# ~1 m, which the shader height-blend already masks.
	var cp := PackedFloat32Array(); cp.resize(CG*CG)
	var cb := PackedFloat32Array(); cb.resize(CG*CG)
	for j in range(CG):
		for i in range(CG):
			var x := origin.x+float(i)*2.0
			var z := origin.y+float(j)*2.0
			var h := height(x,z)
			ch[j*CG+i] = h
			cd[j*CG+i] = sample(levels,x,z)-h
			cp[j*CG+i] = village_path(x, z, 0.0)
			cb[j*CG+i] = village_tile_mask(x, z)
	for j in range(CG):
		for i in range(CG):
			# Slope from global height samples so tile borders stay continuous.
			var x := origin.x+float(i)*2.0
			var z := origin.y+float(j)*2.0
			var gx := (height(x+2.0,z)-height(x-2.0,z))/4.0
			var gz := (height(x,z+2.0)-height(x,z-2.0))/4.0
			cs[j*CG+i] = 1.0-1.0/sqrt(1.0+gx*gx+gz*gz)
	var sector_pads: Array = []
	for pad in lot_pads:
		var c: Vector2 = pad.center
		if c.x > origin.x-14.0 and c.x < origin.x+SECTOR_SIZE+14.0 and c.y > origin.y-14.0 and c.y < origin.y+SECTOR_SIZE+14.0:
			sector_pads.append(pad)
	for py in range(SPLAT_TILE):
		var z := origin.y+(float(py)+0.5)*px_m
		var cz := clampf((z-origin.y)/2.0, 0.0, float(CG-1)-0.001)
		var j0 := floori(cz)
		var v := cz-float(j0)
		for px in range(SPLAT_TILE):
			var x := origin.x+(float(px)+0.5)*px_m
			var cx := clampf((x-origin.x)/2.0, 0.0, float(CG-1)-0.001)
			var i0 := floori(cx)
			var u := cx-float(i0)
			var h := lerpf(lerpf(ch[j0*CG+i0],ch[j0*CG+i0+1],u), lerpf(ch[(j0+1)*CG+i0],ch[(j0+1)*CG+i0+1],u), v)
			var d0 := lerpf(lerpf(cd[j0*CG+i0],cd[j0*CG+i0+1],u), lerpf(cd[(j0+1)*CG+i0],cd[(j0+1)*CG+i0+1],u), v)
			var slope := lerpf(lerpf(cs[j0*CG+i0],cs[j0*CG+i0+1],u), lerpf(cs[(j0+1)*CG+i0],cs[(j0+1)*CG+i0+1],u), v)
			var path := lerpf(lerpf(cp[j0*CG+i0],cp[j0*CG+i0+1],u), lerpf(cp[(j0+1)*CG+i0],cp[(j0+1)*CG+i0+1],u), v)
			var r := smoothstep(0.35, 0.8, path)
			var b := lerpf(lerpf(cb[j0*CG+i0],cb[j0*CG+i0+1],u), lerpf(cb[(j0+1)*CG+i0],cb[(j0+1)*CG+i0+1],u), v)
			for pad in sector_pads:
				var c: Vector2 = pad.center
				var q := (Vector2(x,z)-c).rotated(float(pad.yaw))
				var half: Vector2 = pad.half
				var outside := maxf(absf(q.x)-half.x, absf(q.y)-half.y)
				var apron := (1.0-smoothstep(0.0, float(pad.margin)+1.6, outside))*(0.35 if pad.has("grade") else 0.55)
				r = maxf(r, apron)
			r *= 1.0-b
			var g := smoothstep(-0.85, -0.12, d0)
			var a := maxf(smoothstep(0.20, 0.45, slope), smoothstep(92.0, 112.0, h)*0.75)
			splat_image.set_pixel(key.x*SPLAT_TILE+px, key.y*SPLAT_TILE+py, Color(r,g,b,a))
	splat_last_ms = float(Time.get_ticks_msec()-t0)

func ensure_render_roots() -> void:
	if not is_instance_valid(terrain_node):
		terrain_node=Node3D.new()
		terrain_node.name="TerrainSectors"
		add_child(terrain_node)
	if not is_instance_valid(water_node):
		water_node=Node3D.new()
		water_node.name="WaterSectors"
		add_child(water_node)
	if not terrain_material:
		terrain_material=ShaderMaterial.new()
		if anime_ground:
			terrain_material.shader=preload("res://shaders/terrain_anime.gdshader")
			ensure_splat()
			terrain_material.set_shader_parameter("splat_atlas", splat_texture)
			for set_name in ["grama","terra","areia","ladrilho_velho","rocha"]:
				var prefix: String = "ladrilho" if set_name=="ladrilho_velho" else set_name
				for map_name in ["albedo","normal","height","ao"]:
					var path := "res://assets/biblioteca_3d/materiais/%s/%s_%s.png" % [set_name,set_name,map_name]
					terrain_material.set_shader_parameter(prefix+"_"+map_name, load(path))
		else:
			terrain_material.shader=preload("res://shaders/terrain_cover.gdshader")
			terrain_material.set_shader_parameter("grass_dense", DENSE_GRASS)
			terrain_material.set_shader_parameter("grass_old_paving", PAVING_GRASS)
			terrain_material.set_shader_parameter("grass_dusty_paving", DUSTY_PAVING)
		terrain_material.set_shader_parameter("ground_traffic", traffic.texture)
		terrain_material.set_shader_parameter("ground_extent", SIZE)
	if not water_material:
		water_material=ShaderMaterial.new()
		water_material.shader=preload("res://shaders/water.gdshader")
		WaterMotion.apply_profile(water_material)
	terrain_material.set_shader_parameter("seed_offset",Vector2(float(world_seed % 997)*.137,float(world_seed % 613)*.271))
	terrain_material.set_shader_parameter("water_offset",water_offset)
	terrain_material.set_shader_parameter("tide_offset",tide_offset)
	terrain_material.set_shader_parameter("village_center",VILLAGE)
	terrain_material.set_shader_parameter("inherited_village_lanes",not from_zero)

func release_sector(table: Dictionary,key: Vector2i) -> void:
	if not table.has(key): return
	var node: Variant=table[key]
	if is_instance_valid(node):
		node.hide()
		node.queue_free()
	table.erase(key)

func refresh_sectors(position: Vector3,overview: bool=false) -> void:
	var cell:=sector_at(Vector2(position.x,position.z))
	if cell==stream_cell and overview==stream_overview and not resident_sectors.is_empty(): return
	stream_cell=cell
	stream_overview=overview
	var wanted:=desired_sectors(cell,overview)
	ensure_render_roots()
	for key in resident_sectors.keys():
		if wanted.has(key): continue
		release_sector(ground_sectors,key)
		release_sector(water_sectors,key)
		resident_sectors.erase(key)
		sector_unloads+=1
	for key in wanted:
		if resident_sectors.has(key): continue
		build_ground_sector(key)
		build_water_sector(key)
		resident_sectors[key]=true
		sector_loads+=1
	flush_splat_upload()

func build_terrain() -> void:
	rebuild_lot_cells()
	ensure_render_roots()
	if resident_sectors.is_empty():
		stream_cell=sector_at(VILLAGE)
		resident_sectors=desired_sectors(stream_cell,false)
	for key in resident_sectors:
		release_sector(ground_sectors,key)
		build_ground_sector(key)
	flush_splat_upload()

func build_ground_sector(key: Vector2i) -> void:
	if anime_ground: ensure_splat_tile(key)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(key.y*SECTOR_CELLS,mini(GRID,(key.y+1)*SECTOR_CELLS)):
		for i in range(key.x*SECTOR_CELLS,mini(GRID,(key.x+1)*SECTOR_CELLS)):
			var divisions := LOT_SUBDIV if lot_cells.has(Vector2i(i,j)) else 1
			for sz in range(divisions):
				for sx in range(divisions):
					var points := cell_points(i,j,sx,sz,divisions)
					for k in [0,1,2,1,3,2]:
						var p: Vector3=points[k]
						st.set_color(ground_dry_color(p.x,p.z))
						st.set_uv(Vector2(ground_cover(p.x,p.z),sample(levels,p.x,p.z)-p.y))
						st.set_uv2(Vector2(sample(factors,p.x,p.z),puddle_basin(p.x,p.z)))
						# Analytic heightfield normal: smooth shading across coarse facets.
						var e := 2.0
						var gx := (height(p.x+e,p.z)-height(p.x-e,p.z))/(2.0*e)
						var gz := (height(p.x,p.z+e)-height(p.x,p.z-e))/(2.0*e)
						st.set_normal(Vector3(-gx,1.0,-gz).normalized())
						st.add_vertex(p)
	var node:=MeshInstance3D.new()
	node.name="Ground_%d_%d" % [key.x,key.y]
	node.mesh=st.commit()
	node.material_override=terrain_material
	terrain_node.add_child(node)
	ground_sectors[key]=node

func clip_triangle(points: Array) -> Array:
	var out = []
	for i in range(3):
		var a: Vector4 = points[i]
		var b: Vector4 = points[(i+1)%3]
		if a.w >= 0: out.append(a)
		if (a.w>=0)!=(b.w>=0):
			out.append(a.lerp(b,a.w/(a.w-b.w)))
	return out

func build_water() -> void:
	ensure_render_roots()
	# Hydrology revision changes only for changed world data, not streaming.
	water_revision+=1
	for key in resident_sectors:
		release_sector(water_sectors,key)
		build_water_sector(key)

func build_water_sector(key: Vector2i) -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count = 0
	for j in range(key.y*SECTOR_CELLS,mini(GRID,(key.y+1)*SECTOR_CELLS)):
		for i in range(key.x*SECTOR_CELLS,mini(GRID,(key.x+1)*SECTOR_CELLS)):
			var divisions := LOT_SUBDIV if lot_cells.has(Vector2i(i,j)) else 1
			for sz in range(divisions):
				for sx in range(divisions):
					var q: Array[Vector4]=[]
					for point in cell_points(i,j,sx,sz,divisions):
						var level := water_level(point.x,point.z)
						q.append(Vector4(point.x,level+.025,point.z,level-point.y))
					for tri in [[q[0],q[1],q[2]],[q[1],q[3],q[2]]]:
						var p = clip_triangle(tri)
						for k in range(1,p.size()-1):
							for v in [p[0],p[k],p[k+1]]:
								var factor = sample(factors,v.x,v.z)
								var zones := WaterMotion.zones(factor)
								st.set_uv(Vector2(maxf(0,v.w),zones.x))
								st.set_uv2(Vector2(zones.y,0.0))
								st.add_vertex(Vector3(v.x,v.y,v.z))
								count+=1
	if count==0:
		water_sectors[key]=null
		return
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.name="Water_%d_%d" % [key.x,key.y]
	node.mesh=st.commit()
	node.material_override=water_material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=1.0
	water_node.add_child(node)
	water_sectors[key]=node
