extends Node3D
# Native heightfield, terrain and depth-clipped water. No external assets.
const SIZE = 1024.0
const GRID = 96
const STEP = SIZE / GRID
const VILLAGE = Vector2(512.0, 533.0)
var world_seed = 7241
var water_offset = 0.0
var tide_offset = 0.0
var water_revision = 0
var water_node: MeshInstance3D
var terrain_node: MeshInstance3D
var water_material: ShaderMaterial
var terrain_material: ShaderMaterial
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
			var village_distance := (p - VILLAGE).length()
			var terrace := (1.0-smoothstep(27.0, 60.0, village_distance)) * (1.0 - smoothstep(0.0, 0.45, factor))
			var grade: float = village_grade + (p.y - VILLAGE.y) * 0.018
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
	return sample(heights,x,z)

func village_path(x: float, z: float) -> float:
	var local := Vector2(x,z) - VILLAGE
	var avenue := (1.0 - smoothstep(1.25,2.1,absf(local.x))) * (1.0 - smoothstep(19.0,27.0,absf(local.y)))
	var side_lanes := 1.0 - smoothstep(0.85,1.65,absf(fposmod(local.y+5.0,10.0)-5.0))
	side_lanes *= (1.0 - smoothstep(7.5,12.5,absf(local.x))) * (1.0 - smoothstep(12.0,14.0,absf(local.y)))
	var square := 1.0 - smoothstep(3.2,4.5,local.length())
	return maxf(square, maxf(avenue, side_lanes))

func water_level(x: float,z: float) -> float:
	var factor = sample(factors,x,z)
	return sample(levels,x,z)+factor*water_offset+(1.0-factor)*tide_offset

func signed_depth(x: float,z: float) -> float:
	return water_level(x,z)-height(x,z)

# Approximate horizontal flow derived from the procedural river centerline.
# Ocean flow is oscillatory, rivers carry downstream, lakes remain calm.
func water_current(x: float,z: float,t: float,storm: float) -> Vector3:
	var d = depth(x,z)
	if d<.12: return Vector3.ZERO
	var factor = sample(factors,x,z)
	var river_mask = smoothstep(.35,.75,factor)*(1.0-smoothstep(.82,.98,factor))
	var sea = 1.0-smoothstep(.15,.65,factor)
	var along = clampf((z-lake.y)/(1000.0-lake.y),0.0,1.0)
	var derivative = 28.0*(sin(along*8.0)+8.0*along*cos(along*8.0))/(1000.0-lake.y)
	var downstream = Vector3(derivative,0,1).normalized()
	if lake_level<.8: downstream=-downstream
	# Steeper surface gradient gives more current near the cascade, with
	# capped velocity for stable character and debris movement.
	var gradient=absf(water_level(x,z+2.0)-water_level(x,z-2.0))/4.0
	var current = downstream*river_mask*(.30+maxf(water_offset,0.0)*.18+storm*.22+minf(1.1,gradient*2.8))
	var ocean_wave = sin((x*.866+z*.5)*.39-t*.95)
	current+=Vector3(.866,0,.5)*ocean_wave*sea*(.14+storm*.36)
	return current*smoothstep(.12,1.2,d)

func wave_lift(x: float,z: float,t: float,storm: float) -> float:
	var d = depth(x,z)
	var factor = sample(factors,x,z)
	var sea = 1.0-smoothstep(.15,.65,factor)
	var river_mask = smoothstep(.35,.75,factor)*(1.0-smoothstep(.82,.98,factor))
	var a=(x*.866+z*.5)*lerpf(1.1,.39,sea)-t*.95
	var b=(-x*.342+z*.940)*lerpf(1.9,.71,sea)-t*1.37
	var c=z*2.3-t*lerpf(1.0,2.4,river_mask)
	var sa=sin(a)
	var sb=sin(b)
	var sc=sin(c)
	var h=(sa+.22*sea*(sa*sa-.5))*lerpf(.025,.22,sea)
	h+=(sb+.16*sea*(sb*sb-.5))*lerpf(.018,.105,sea)
	h+=(sc+.06*(sc*sc-.5))*lerpf(.012,.045,river_mask)
	return clampf(h*(1.0+storm*1.9),-.28,.28)*smoothstep(0.0,lerpf(.65,2.1,sea),d)*.48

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
	var grass = Color(.37,.54,.31).lerp(Color(.64,.65,.35),1.0-smoothstep(.27,.48,wet(x,z)))
	grass = grass.lerp(Color(.49,.50,.46),smoothstep(95.,116.,y))
	return grass * (0.87+n*.23)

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

func build_terrain() -> void:
	if is_instance_valid(terrain_node):
		terrain_node.hide()
		terrain_node.queue_free()
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(GRID):
		for i in range(GRID):
			var a = Vector3(i*STEP,heights[idx(i,j)],j*STEP)
			var b = Vector3((i+1)*STEP,heights[idx(i+1,j)],j*STEP)
			var c = Vector3(i*STEP,heights[idx(i,j+1)],(j+1)*STEP)
			var d = Vector3((i+1)*STEP,heights[idx(i+1,j+1)],(j+1)*STEP)
			for p in [a,b,c,b,d,c]:
				st.set_color(ground_dry_color(p.x,p.z))
				st.set_uv(Vector2(ground_cover(p.x,p.z),sample(levels,p.x,p.z)-p.y))
				st.set_uv2(Vector2(sample(factors,p.x,p.z),puddle_basin(p.x,p.z)))
				st.add_vertex(p)
	st.generate_normals()
	var mesh = st.commit()
	terrain_node = MeshInstance3D.new()
	terrain_node.mesh = mesh
	if not terrain_material:
		terrain_material = ShaderMaterial.new()
		terrain_material.shader = preload("res://shaders/terrain_cover.gdshader")
	terrain_material.set_shader_parameter("seed_offset",Vector2(float(world_seed % 997)*.137,float(world_seed % 613)*.271))
	terrain_material.set_shader_parameter("water_offset",water_offset)
	terrain_material.set_shader_parameter("village_center", VILLAGE)
	terrain_node.material_override = terrain_material
	add_child(terrain_node)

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
	if terrain_material:
		terrain_material.set_shader_parameter("water_offset",water_offset)
		terrain_material.set_shader_parameter("tide_offset",tide_offset)
	water_revision+=1
	if is_instance_valid(water_node):
		water_node.hide()
		water_node.queue_free()
		water_node=null
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count = 0
	for j in range(GRID):
		for i in range(GRID):
			var q = []
			for k in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
				var ii = idx(k.x,k.y)
				var level = levels[ii]+factors[ii]*water_offset+(1.0-factors[ii])*tide_offset
				q.append(Vector4(k.x*STEP,level+.025,k.y*STEP,level-heights[ii]))
			for tri in [[q[0],q[1],q[2]],[q[1],q[3],q[2]]]:
				var p = clip_triangle(tri)
				for k in range(1,p.size()-1):
					for v in [p[0],p[k],p[k+1]]:
						# Separate marine water from lake/river using the existing
						# hydrology factor. UV2.x distinguishes river from lake.
						var factor = sample(factors,v.x,v.z)
						var sea = 1.0-smoothstep(.15,.65,factor)
						var river_mask = smoothstep(.35,.75,factor)*(1.0-smoothstep(.82,.98,factor))
						st.set_uv(Vector2(maxf(0,v.w),sea))
						st.set_uv2(Vector2(river_mask,0.0))
						st.add_vertex(Vector3(v.x,v.y,v.z))
						count += 1
	if count == 0: return
	st.generate_normals()
	water_node = MeshInstance3D.new()
	water_node.mesh = st.commit()
	if not water_material:
		water_material = ShaderMaterial.new()
		water_material.shader = preload("res://shaders/water.gdshader")
	water_node.material_override = water_material
	water_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water_node.extra_cull_margin = 1.0
	add_child(water_node)
