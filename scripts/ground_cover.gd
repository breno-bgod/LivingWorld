extends Node3D

const GrassAtlas = preload("res://scripts/grass_atlas.gd")
const ForestDensity = preload("res://scripts/forest_density.gd")
const CAPACITY := 1600
# Fase 8 (Fase 6): capacidade real da grama. Com DENSE_FOREST_ENABLED
# desligado (padrão) vale 1600/25 m, igual a antes; ligado, 6000/40 m.
var grass_capacity: int = CAPACITY
var terrain
var seed_value: int
var grass: MultiMeshInstance3D
var grass_material: ShaderMaterial
var grass_radius := 25
var grass_budget := CAPACITY
var grass_cell := Vector2i(-999,-999)
var season := -1
var scattering_revision := -1
var last_scatter_update := 0
var offsets_by_radius: Dictionary = {}
var grass_trails: Array[Vector4] = []
var last_grass_step := Vector3(-10000.0,0.0,-10000.0)
var grass_step_time := -1000.0

func setup(ground: Node3D, seed_number: int) -> void:
	terrain = ground
	seed_value = seed_number
	# Fase 8 (Fase 6): grama densa só com a chave ligada; desligada,
	# grass_settings() devolve os valores atuais (1600, 25).
	var settings: Dictionary = ForestDensity.grass_settings()
	grass_capacity = int(settings.get("capacity", CAPACITY))
	grass_radius = int(settings.get("radius", 25))
	grass_budget = grass_capacity
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two crossed, subdivided cards; roots fixed and tips bend smoothly.
	for card in range(2):
		var axis = Vector3(1,0,0) if card==0 else Vector3(0,0,1)
		for i in range(3):
			var a=i/3.0
			var b=(i+1)/3.0
			for uv in [Vector2(0,a),Vector2(1,a),Vector2(0,b),Vector2(1,a),Vector2(1,b),Vector2(0,b)]:
				st.set_uv(uv)
				st.add_vertex(axis*((uv.x-.5)*.86)+Vector3.UP*(uv.y*.80))
	st.generate_normals()
	grass=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=st.commit()
	mm.instance_count=grass_capacity
	grass.multimesh=mm
	grass_material=ShaderMaterial.new()
	grass_material.shader=preload("res://shaders/grass.gdshader")
	grass_material.set_shader_parameter("main_texture",GrassAtlas.make_texture())
	grass_material.set_shader_parameter("texture_count",Vector2(4,4))
	grass_material.set_shader_parameter("tile_pixels",48.0)
	grass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.material_override=grass_material
	# Allow for shader-driven wind and trampling outside the unbent mesh.
	grass.extra_cull_margin=2.0
	add_child(grass)

func update_trails(old: Vector3, p: Vector3, world_time: float) -> void:
	var grounded: bool = terrain.depth(p.x,p.z)<.12
	var moved = Vector2(p.x-old.x,p.z-old.z).length()
	var step_dist = Vector2(p.x-last_grass_step.x,p.z-last_grass_step.z).length()
	if grounded and moved>.001 and step_dist>.40 and world_time-grass_step_time>.18:
		grass_trails.push_front(Vector4(p.x,p.z,terrain.height(p.x,p.z),world_time))
		if grass_trails.size()>4: grass_trails.pop_back()
		last_grass_step=p
		grass_step_time=world_time
	grass_material.set_shader_parameter("player_active",1.0 if grounded else 0.0)
	for i in range(4):
		var value = Vector4.ZERO
		if i<grass_trails.size():
			var trail: Vector4 = grass_trails[i]
			var strength = clampf(1.0-(world_time-trail.w)/3.0,0.0,1.0)
			value=Vector4(trail.x,trail.y,trail.z,strength)
		grass_material.set_shader_parameter("trail_%d" % i,value)

func refresh(position: Vector3, overview: bool, current_season: int) -> void:
	grass.visible=not overview
	if not grass.visible: return
	var c=Vector2i(floori(position.x/7),floori(position.z/7))
	var now := Time.get_ticks_msec()
	var revision: int = terrain.traffic.cover_revision
	if c == grass_cell and current_season == season and (revision == scattering_revision or now - last_scatter_update < 2200):
		return
	scattering_revision = revision
	last_scatter_update = now
	grass_cell=c
	season=current_season
	var mm=grass.multimesh
	var count=0
	# Select near cells first, not a truncated left-to-right strip.
	var cells: Array[Vector2i]=[]
	if not offsets_by_radius.has(grass_radius):
		for dz in range(-grass_radius,grass_radius+1):
			for dx in range(-grass_radius,grass_radius+1):
				if dx*dx+dz*dz<=grass_radius*grass_radius:
					cells.append(Vector2i(dx,dz))
		cells.sort_custom(func(a: Vector2i,b: Vector2i): return a.length_squared()<b.length_squared())
		offsets_by_radius[grass_radius]=cells
	else:
		cells=offsets_by_radius[grass_radius]
	for cell in cells:
		if count>=grass_budget: break
		var i=c.x*7+cell.x
		var j=c.y*7+cell.y
		var x=i+terrain.rand_at(i,j,seed_value+601)
		var z=j+terrain.rand_at(i,j,seed_value+602)
		if x<1 or z<1 or x>1023 or z>1023 or terrain.depth(x,z)>.05: continue
		var lane: float = terrain.village_path(x, z)
		if lane > .58: continue
		var verge: float = terrain.village_path(x, z, .89)
		var traffic: float = terrain.traffic.sample(x, z)
		var cover: float = terrain.ground_cover(x,z)*(1.0-smoothstep(-2.6,-.2,terrain.signed_depth(x,z)))
		var density := lerpf(.08, .94, smoothstep(.01, .58, cover))
		density *= (1.0 - smoothstep(.13, .77, traffic)) * (1.0 - smoothstep(.04, .61, lane))
		if terrain.rand_at(i,j,seed_value+603) > density: continue
		var r=terrain.rand_at(i,j,seed_value+604)
		var moisture: float = smoothstep(-5.0, -0.2, terrain.signed_depth(x,z))
		var biome: String = terrain.biome(x,z)
		var row := 2 if moisture > 0.55 or biome=="shore" else (1 if biome=="forest" else 0)
		if biome=="mountain" or (moisture < 0.28 and terrain.rand_at(i,j,seed_value+606) > 0.76): row = 3
		var height: float = (0.60+r*.60) * [1.0,0.68,1.55,1.15][row]
		height *= lerpf(.73, 1.08, cover) * lerpf(1.0, .66, verge)
		var width: float = 0.46+r*.57
		var basis=Basis(Vector3.UP,r*TAU).scaled(Vector3(width,height,width))
		mm.set_instance_transform(count,Transform3D(basis,Vector3(x,terrain.height(x,z),z)))
		var tint: Color = [Color("#719f46"),Color("#3d774a"),Color("#507d63"),Color("#a79153")][row]
		if season==2: tint=tint.lerp(Color("#b18d47"),.34)
		elif season==3: tint=tint.lerp(Color("#a49b79"),.52)
		tint = tint.lerp(Color("#566b40"), .25)
		mm.set_instance_color(count,tint * lerpf(.83,1.13,r))
		var col = mini(3,floori(terrain.rand_at(i,j,seed_value+605)*4.0))
		mm.set_instance_custom_data(count,Color((col+.5)/4.0,(row+.5)/4.0,r,1.0))
		count+=1
	mm.visible_instance_count=count

func invalidate() -> void:
	grass_cell=Vector2i(-999,-999)

func set_detail(fog: float, reduce: bool) -> void:
	var radius := clampi(roundi(lerpf(25.0,18.0,fog)),18,25) if reduce else 25
	var budget := mini(grass_capacity,roundi(lerpf(float(grass_capacity),850.0,fog)/100.0)*100) if reduce else grass_capacity
	if grass_radius!=radius or grass_budget!=budget:
		grass_radius=radius
		grass_budget=budget
		invalidate()

func update_motion(previous: Vector3, position: Vector3, time: float, wind: Vector2) -> void:
	grass_material.set_shader_parameter("world_time",time)
	grass_material.set_shader_parameter("vegetation_wind",wind)
	grass_material.set_shader_parameter("player_position",position)
	update_trails(previous,position,time)

func update_light(direction: Vector3, tint: Color, energy: float) -> void:
	grass_material.set_shader_parameter("leaf_light_direction",direction)
	grass_material.set_shader_parameter("leaf_light_color",tint)
	grass_material.set_shader_parameter("leaf_light_energy",energy)

func visible_blades() -> int:
	return grass.multimesh.visible_instance_count if grass.visible else 0
