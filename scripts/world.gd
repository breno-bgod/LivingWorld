extends Node3D
const Terrain = preload("res://scripts/terrain.gd")
const Forest = preload("res://scripts/trees.gd")
const Actor = preload("res://scripts/actor.gd")
const Society = preload("res://scripts/society.gd")
const Geo = preload("res://scripts/geometry.gd")
const GrassAtlas = preload("res://scripts/grass_atlas.gd")
const AquaticPlants = preload("res://scripts/aquatic_plants.gd")
const Cascade = preload("res://scripts/cascade.gd")
const FloatingDebris = preload("res://scripts/floating_debris.gd")
const WaterReflection = preload("res://scripts/water_reflection.gd")
const FishEcology = preload("res://scripts/fish_ecology.gd")
const LeafDrift = preload("res://scripts/leaf_drift.gd")
const CelStyle=preload("res://scripts/cel_style.gd")
const SunShafts=preload("res://scripts/sun_shafts.gd")
const LocalLights=preload("res://scripts/local_lights.gd")
const ContactAO=preload("res://scripts/contact_ao.gd")
@export var use_npc_vat: bool = true
var terrain
var forest
var player
var society
var camera: Camera3D
var sun: DirectionalLight3D
var atmosphere: Environment
var water_quality = 1
var shadow_mode=1
var shaft_mode=0
var sun_shafts: SunShafts
var solar_direction=Vector3.UP
var solar_energy=0.0
var moon_enabled=true
var moon_energy=0.0
var moon_direction=Vector3.UP
var moon_phase=0.0
var local_light_mode=1
var local_lights: LocalLights
var torch_enabled=false
var contact_ao_enabled=true
var contact_ao=ContactAO.new()
var indirect_enabled=true
var leaf_transmission=true
var water_shadows=false
var water_base_shader: Shader
var water_lit_shader: Shader
var fog_mode=1 # 0 off, 1 natural, 2 dense
var fog_strength=0.0
var fog_culling=true
var detail_radius=65.0
var grass_radius=25
var grass_budget=1600
var fog_update_clock=0.0
var leaf_mode=0 # Optional, disabled at startup for stability/performance.
var leaf_drift: LeafDrift
var cel_mode=0 # Natural by default; optional anime lighting.
var outline_mode=0 # off by default, then light/detailed
var outline_thickness=1.5
var outline_intensity=.72
var outline_quad: MeshInstance3D
var outline_material: ShaderMaterial
var grass: MultiMeshInstance3D
var grass_material: ShaderMaterial
var grass_cell = Vector2i(-999,-999)
var grass_count = 1600
var grass_trails: Array[Vector4] = []
var last_grass_step = Vector3(-10000.0,0.0,-10000.0)
var grass_step_time = -1000.0
var clock = 420.0
var day = 0
var world_time = 0.0
var rate = 1.0
var paused = false
var menu_open = false
var climate = 0
var storm = 0.0
var rain_amount = 0.0
var soil_wetness = 0.0
var puddle_storage = 0.0
var puddles_enabled = true
var rain_quality = 1
var character_wet_detail = true
var hydro_clock = 0.0
var inland_target = 0.0
var tide_target = 0.0
var tides_enabled = true
var water_motion_enabled = true
var aquatic_enabled = true
var aquatic: AquaticPlants
var cascade: Cascade
var debris: FloatingDebris
var reflection: WaterReflection
var cascades_enabled = true
var reflections_enabled = false
var fish_ecology: FishEcology
var fish_visuals_enabled=true
var erosion_enabled=true
var erosion_elapsed=0.0
var erosion_real_clock=0.0
var fish_refresh_clock=0.0
var wake_strength=0.0
var input_vector = Vector2.ZERO
var touch_id = -1
var joystick: Control
var knob: ColorRect
var hud: Label
var status: Label
var inventory_label: Label
var panel: PanelContainer
var rotate_prompt: ColorRect
var running = false
var action = ""
var action_timer = 0.0
var action_target: Dictionary = {}
var bag: Dictionary = {}
var ui_timer = 0.0
var camera_overview = false
var seed_value = 7241
var rng = RandomNumberGenerator.new()
var zoom = 18.0

var landscape_effects = preload("res://scripts/landscape_effects.gd").new()
var village_panel: PanelContainer
var village_actions: VBoxContainer
var village_description: Label
var village_result := ""
var discoveries: Array[String] = []

func _ready() -> void:
	CelStyle.mode=0
	Geo.refresh_cel_materials()
	rng.seed=seed_value
	var env=WorldEnvironment.new()
	var e=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color(.55,.68,.70)
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(.80,.86,.84)
	e.ambient_light_energy=.65
	env.environment=e
	atmosphere=e
	add_child(env)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-50,-35,0)
	sun.light_energy=1.0
	sun.shadow_enabled=false
	sun.light_bake_mode=Light3D.BAKE_DISABLED
	add_child(sun)
	configure_shadows()
	terrain=Terrain.new()
	add_child(terrain)
	terrain.generate(seed_value)
	aquatic=AquaticPlants.new()
	add_child(aquatic)
	aquatic.setup(terrain,seed_value)
	cascade=Cascade.new()
	add_child(cascade)
	cascade.setup(terrain)
	debris=FloatingDebris.new()
	add_child(debris)
	debris.setup(terrain)
	fish_ecology=FishEcology.new()
	add_child(fish_ecology)
	fish_ecology.setup(terrain,seed_value)
	forest=Forest.new()
	add_child(forest)
	forest.setup(terrain,seed_value)
	sun_shafts=SunShafts.new()
	add_child(sun_shafts)
	sun_shafts.setup(terrain,forest)
	leaf_drift=LeafDrift.new()
	add_child(leaf_drift)
	leaf_drift.setup(terrain,forest,seed_value)
	player=Actor.new()
	add_child(player)
	var start: Vector2 = Terrain.VILLAGE
	player.position=Vector3(start.x,terrain.height(start.x,start.y),start.y)
	player.setup(true,25.,Color(.20,.43,.72))
	player.enable_wet_visual()
	player.orient(Vector3(1,0,1))
	society=Society.new()
	add_child(society)
	society.setup(terrain,forest,player.position,seed_value,use_npc_vat)
	society.fish_ecology=fish_ecology
	add_child(landscape_effects)
	landscape_effects.setup(terrain, society.center, seed_value)
	local_lights=LocalLights.new()
	add_child(local_lights)
	local_lights.setup(terrain,society,forest)
	configure_shadows()
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=zoom
	camera.far=1500.
	add_child(camera)
	camera.current=true
	create_outline()
	update_camera(1.)
	update_fog(0.0,true)
	update_atmosphere()
	reflection=WaterReflection.new()
	add_child(reflection)
	reflection.setup(terrain,atmosphere)
	society.sync_visuals(player.position,npc_visual_radius(),camera_overview)
	create_grass()
	create_ui()
	forest.update_visible(player.position)
	update_grass()
	contact_ao.sync(0.0,contact_ao_enabled,player.position,terrain,forest,society)
	aquatic.refresh(player.position,false,true,detail_radius)

func create_grass() -> void:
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
	mm.instance_count=grass_count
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

func update_grass_trails(old: Vector3) -> void:
	var p: Vector3 = player.position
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

func update_grass() -> void:
	grass.visible=not camera_overview
	if not grass.visible: return
	var c=Vector2i(floori(player.position.x/7),floori(player.position.z/7))
	if c==grass_cell: return
	grass_cell=c
	var mm=grass.multimesh
	var count=0
	# Select near cells first, not a truncated left-to-right strip.
	var cells: Array[Vector2i]=[]
	for dz in range(-grass_radius,grass_radius+1):
		for dx in range(-grass_radius,grass_radius+1):
			if dx*dx+dz*dz>grass_radius*grass_radius: continue
			cells.append(Vector2i(dx,dz))
	cells.sort_custom(func(a: Vector2i,b: Vector2i): return a.length_squared()<b.length_squared())
	for cell in cells:
		if count>=grass_budget: break
		var i=c.x*7+cell.x
		var j=c.y*7+cell.y
		var x=i+terrain.rand_at(i,j,seed_value+601)
		var z=j+terrain.rand_at(i,j,seed_value+602)
		if x<1 or z<1 or x>1023 or z>1023 or terrain.depth(x,z)>.05: continue
		if terrain.village_path(x,z) > 0.24: continue
		var cover: float = terrain.ground_cover(x,z)*(1.0-smoothstep(-2.6,-.2,terrain.signed_depth(x,z)))
		if terrain.rand_at(i,j,seed_value+603)>lerpf(.02,.82,cover): continue
		var r=terrain.rand_at(i,j,seed_value+604)
		var moisture: float = smoothstep(-5.0, -0.2, terrain.signed_depth(x,z))
		var row := 2 if moisture > 0.55 else (1 if cover < 0.50 else 0)
		if moisture < 0.28 and terrain.rand_at(i,j,seed_value+606) > 0.76: row = 3
		var height: float = (0.60+r*.60) * [1.0,0.68,1.55,1.15][row]
		var width: float = 0.46+r*.57
		var basis=Basis(Vector3.UP,r*TAU).scaled(Vector3(width,height,width))
		mm.set_instance_transform(count,Transform3D(basis,Vector3(x,terrain.height(x,z),z)))
		var tint: Color = [Color("#639147"),Color("#7d9a4e"),Color("#568b64"),Color("#a79153")][row]
		mm.set_instance_color(count,tint * lerpf(.78,1.18,r))
		var col = mini(3,floori(terrain.rand_at(i,j,seed_value+605)*4.0))
		mm.set_instance_custom_data(count,Color((col+.5)/4.0,(row+.5)/4.0,r,1.0))
		count+=1
	mm.visible_instance_count=count

func screen_direction(v: Vector2) -> Vector3:
	# Camera x right=(X-Z)/sqrt(2), screen down=(X+Z)/2-Y/sqrt(2).
	var p=player.position
	var eps=.2
	var gx=(base_height(p.x+eps,p.z)-base_height(p.x-eps,p.z))/(2*eps)
	var gz=(base_height(p.x,p.z+eps)-base_height(p.x,p.z-eps))/(2*eps)
	var a=.5-.70710678*gx
	var b=.5-.70710678*gz
	if a+b>.20:
		var wx=(v.y+b*v.x/.70710678)/(a+b)
		return Vector3(wx,0,wx-v.x/.70710678).normalized()
	return Vector3(v.x+v.y,0,-v.x+v.y).normalized()

func base_height(x: float,z: float) -> float:
	var h=terrain.height(x,z)
	var d=terrain.depth(x,z)
	return society.walk_height(x,z,h+maxf(0,d-.95)) if is_instance_valid(society) else h+maxf(0,d-.95)

func set_cel_style(index: int) -> void:
	cel_mode=clampi(index,0,2)
	CelStyle.mode=cel_mode
	Geo.refresh_cel_materials()
	var ok=true
	# These are existing material objects, so all gameplay uniforms and
	# MultiMesh instance data continue to use the same resources.
	for mat in player.wet_materials:
		if not CelStyle.apply_shader(mat,.48,.18): ok=false
	if society.vat_enabled and is_instance_valid(society.vat):
		if not CelStyle.apply_shader(society.vat.material,.48,.18): ok=false
	else:
		for person in society.people:
			if not person.alive or not is_instance_valid(person.actor): continue
			for mat in person.actor.wet_materials:
				if not CelStyle.apply_shader(mat,.48,.18): ok=false
	if not CelStyle.apply_shader(terrain.terrain_material,.24,0.0): ok=false
	if not CelStyle.apply_shader(grass_material,0.0,0.0): ok=false
	if not CelStyle.apply_shader(aquatic.material,0.0,0.0): ok=false
	if not CelStyle.apply_shader(fish_ecology.visual_material,.26,.06): ok=false
	if is_instance_valid(leaf_drift.batch):
		CelStyle.apply_standard(leaf_drift.batch.material_override as StandardMaterial3D)
	if is_instance_valid(status):
		if ok:
			status.text=["Iluminação natural","Anime suave","Anime marcado"][cel_mode]
		else:
			status.text="Alguns materiais mantiveram a iluminação anterior. Confira o depurador."

func create_outline() -> void:
	outline_quad=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(2.0,2.0)
	outline_quad.mesh=quad
	outline_quad.extra_cull_margin=16384.0
	outline_quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Main camera layer only; reflection viewport uses layer 2.
	outline_quad.layers=1
	outline_material=ShaderMaterial.new()
	outline_material.shader=preload("res://shaders/screen_outline.gdshader")
	outline_material.render_priority=100
	outline_quad.material_override=outline_material
	camera.add_child(outline_quad)
	outline_quad.position=Vector3(0.0,0.0,-1.0)
	outline_quad.hide()

func update_outline() -> void:
	if not is_instance_valid(outline_quad): return
	outline_quad.visible=outline_mode>0 and not camera_overview
	if not outline_quad.visible: return
	# Keep threshold in world meters, with a small zoom correction.
	outline_material.set_shader_parameter("quality",outline_mode)
	outline_material.set_shader_parameter("thickness",outline_thickness)
	outline_material.set_shader_parameter("intensity",outline_intensity)
	outline_material.set_shader_parameter("edge_threshold",maxf(.065,zoom*.0055))
	outline_material.set_shader_parameter("fog_amount",fog_strength if atmosphere.fog_enabled else 0.0)
	outline_material.set_shader_parameter("fog_start",atmosphere.fog_depth_begin)
	outline_material.set_shader_parameter("fog_end",atmosphere.fog_depth_end)
	outline_material.set_shader_parameter("mist_color",atmosphere.fog_light_color)

func update_camera(dt: float) -> void:
	var target=player.position+Vector3(0,.9,0)
	if camera_overview:
		target=Vector3(512,0,512)
		camera.size=1100.
		camera.far=1500.0
	else:
		camera.size=zoom
		camera.far=maxf(215.0,165.0+zoom*2.5)
	var off=Vector3(1,1.41421356,1).normalized()*120.
	if camera_overview: off*=4.
	camera.position=camera.position.lerp(target+off,minf(1.,dt*12.))
	camera.look_at(camera.position-off,Vector3.UP)

func _physics_process(dt: float) -> void:
	var window_size=DisplayServer.window_get_size()
	var portrait=window_size.y>window_size.x
	rotate_prompt.visible=portrait
	if portrait or paused or village_panel.visible: return
	var v=input_vector
	if not menu_open:
		var keyboard=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if keyboard.length()>0: v=keyboard.normalized()
	else: v=Vector2.ZERO
	var sim_dt=dt*rate
	world_time+=sim_dt
	clock+=sim_dt
	while clock>=1440.:
		clock-=1440.
		advance_day()
	update_hydrology(sim_dt)
	society.update_house_floods(sim_dt)
	for origin in society.flood_debris: debris.spawn_near(origin)
	society.flood_debris.clear()
	var old=player.position
	var depth: float=terrain.depth(old.x,old.z)
	var run=running or Input.is_physical_key_pressed(KEY_SHIFT)
	var desired=Vector3.ZERO
	if v.length()>.1 and not menu_open and action=="":
		var angle=snappedf(atan2(v.y,v.x),PI/4)
		var precise=Vector2(cos(angle),sin(angle))
		var direction=screen_direction(precise)
		# Facing comes from the intended camera-relative direction, not slope correction.
		player.orient(Vector3(precise.x+precise.y,0,-precise.x+precise.y))
		var speed=(4.6 if run else 2.0)*minf(v.length(),1.)*(.65 if depth>1.1 else (.82 if depth>.12 else 1.))
		desired=direction*speed
	if water_motion_enabled:
		desired+=terrain.water_current(old.x,old.z,world_time,storm)
	player.velocity=desired*rate
	if desired.length_squared()>.000001: player.move_and_slide()
	player.position.x=clampf(player.position.x,2,1022)
	player.position.z=clampf(player.position.z,2,1022)
	var now_depth: float=terrain.depth(player.position.x,player.position.z)
	player.position.y=base_height(player.position.x,player.position.z)
	if water_motion_enabled and now_depth>1.1:
		player.position.y+=terrain.wave_lift(player.position.x,player.position.z,world_time,storm)
	if action=="": player.activity="swim" if now_depth>1.1 else "idle"
	var traveled=Vector2(player.position.x-old.x,player.position.z-old.z).length()
	wake_strength=lerpf(wake_strength,clampf(traveled/maxf(sim_dt,.001),0.0,1.0)*smoothstep(.12,.7,now_depth),1.0-exp(-sim_dt*6.0))
	player.animate(sim_dt,traveled,run)
	update_action(sim_dt)
	forest.simulate(sim_dt)
	society.simulate(sim_dt,clock/60.,player.position)
	storm=lerpf(storm,1.0 if climate==3 else 0.0,minf(1.,sim_dt*.5))
	update_ground_rain(sim_dt)
	update_fog(dt)
	update_aquatic_ecosystem(sim_dt,dt)

	update_atmosphere()
	update_character_weather(sim_dt,clampf(solar_energy,.12,1.0))
	landscape_effects.sync(dt, world_time, player.position, solar_energy, rain_amount, storm, temperature(), clock / 60.0, camera_overview)
	grass_material.set_shader_parameter("world_time",world_time)
	grass_material.set_shader_parameter("storm",storm)
	grass_material.set_shader_parameter("player_position",player.position)
	update_grass_trails(old)
	forest.update_visible(player.position)
	sun_shafts.sync(dt,world_time,player.position,solar_direction,sun.light_color,solar_energy,fog_strength,storm,shaft_mode,camera_overview,detail_radius)
	local_lights.sync(dt,world_time,player.position,player.facing,solar_energy,rain_amount,storm,local_light_mode,torch_enabled,camera_overview,shadow_mode==2)
	contact_ao.sync(dt,contact_ao_enabled and not camera_overview,player.position,terrain,forest,society)
	grass_material.set_shader_parameter("leaf_light_direction",solar_direction if solar_energy>moon_energy else moon_direction)
	grass_material.set_shader_parameter("leaf_light_color",sun.light_color)
	grass_material.set_shader_parameter("leaf_light_energy",maxf(solar_energy,moon_energy) if leaf_transmission else 0.0)
	update_grass()
	leaf_drift.simulate(dt,sim_dt,world_time,storm,rain_amount,forest.season,player.position,leaf_mode,camera_overview,detail_radius)
	aquatic.refresh(player.position,camera_overview,aquatic_enabled,detail_radius)
	aquatic.set_weather(world_time,storm)
	cascade.simulate(world_time,storm,player.position,cascades_enabled,camera_overview,clampf(sun.light_energy,.12,1.0),water_quality)
	debris.simulate(sim_dt,world_time,storm,player.position,camera_overview)
	fish_ecology.render_near(player.position,dt,world_time,fish_visuals_enabled,camera_overview,detail_radius)
	update_camera(dt)
	update_outline()
	reflection.sync(camera,player.position,dt,reflections_enabled and not (fog_culling and fog_strength>.72),camera_overview,atmosphere)
	society.sync_visuals(player.position,npc_visual_radius(),camera_overview)
	ui_timer+=dt
	if ui_timer>.25:
		ui_timer=0.
		update_discoveries()
		update_hud()

# Visual rain episodes use seasonal rainfall as a probability; the original
# averaged hydrology/agriculture rainfall is left unchanged.
func target_rain() -> float:
	if climate==1: return 0.0
	if climate==2: return .72
	if climate==3: return 1.0
	var slot = floori(clock/180.0)
	var chance: float = terrain.rand_at(day,slot,seed_value+923)
	if chance>=rainfall(): return 0.0
	var phase = fmod(clock,180.0)
	return (.35+chance*.55)*smoothstep(0.0,8.0,phase)*(1.0-smoothstep(130.0,175.0,phase))

func update_ground_rain(dt: float) -> void:
	var target = target_rain()
	rain_amount=lerpf(rain_amount,target,1.0-exp(-dt*.85))
	# Ground gets wet gradually and dries more slowly; heat speeds evaporation.
	var dry_rate = .012+maxf(0.0,temperature()-15.0)*.0015
	soil_wetness=clampf(soil_wetness+dt*(rain_amount*.23*(1.0-soil_wetness)-dry_rate*(1.0-rain_amount)*soil_wetness),0.0,1.0)
	# Once soil is saturated, excess rainfall gradually forms surface pools.
	# A separate reservoir lets pools persist after the rainfall stops.
	var saturation = smoothstep(.42,.82,soil_wetness)
	var inflow = rain_amount*saturation*.12
	var evaporation = (.004+maxf(0.0,temperature()-15.0)*.0007)*(1.0-rain_amount)
	var drainage = .004*(1.0-saturation)
	puddle_storage=clampf(puddle_storage+dt*(inflow*(1.0-puddle_storage)-(evaporation+drainage)*puddle_storage),0.0,1.0)
	if terrain.terrain_material:
		terrain.terrain_material.set_shader_parameter("puddle_storage",puddle_storage)
		terrain.terrain_material.set_shader_parameter("puddle_enabled",1.0 if puddles_enabled else 0.0)
		terrain.terrain_material.set_shader_parameter("puddle_daylight",clampf(minf((clock/60.0-5.0)/2.0,(20.0-clock/60.0)/2.0),.12,1.0)*(1.0-storm*.45))
		terrain.terrain_material.set_shader_parameter("rain_amount",rain_amount)
		terrain.terrain_material.set_shader_parameter("soil_wetness",soil_wetness)
		terrain.terrain_material.set_shader_parameter("rain_time",fmod(world_time,4096.0))
		terrain.terrain_material.set_shader_parameter("rain_center",Vector2(player.position.x,player.position.z))
		terrain.terrain_material.set_shader_parameter("rain_visible",0.0 if camera_overview else 1.0)
		terrain.terrain_material.set_shader_parameter("rain_quality",rain_quality)

func update_character_weather(dt: float,daylight: float) -> void:
	var t=fmod(world_time,4096.0)
	var temp=temperature()
	var pos: Vector3=player.global_position
	var detail=character_wet_detail and not camera_overview
	player.update_wetness(dt,rain_amount,temp,society.sheltered_at(pos,1.8),terrain.depth(pos.x,pos.z))
	player.apply_wet_visual(rain_amount,t,1.0 if detail else 0.0,daylight)
	society.update_character_weather(dt,rain_amount,temp,t,pos,detail,daylight)

# Approximate atmosphere shared by the background, light and water reflections.
# No cubemap generation, no screen sampling and no optical-depth marching.
# The source shader uses optical depth. Here native depth fog avoids a
# fullscreen depth-buffer copy and also affects transparent world materials.
# The orthographic camera sits about 120 m away from its target, so the
# depth range must be centered around that distance, not around zero.
func update_fog(dt: float,immediate: bool=false) -> void:
	var hour=clock/60.0
	var morning=1.0-smoothstep(.0,3.0,absf(hour-5.5))
	var lowland=1.0-smoothstep(25.0,115.0,player.position.y)
	var target=clampf(.08+morning*(.24+soil_wetness*.25)*lowland+rain_amount*.24+storm*.25,0.0,.85)
	if climate==1: target*=.35
	if fog_mode==0: target=0.0
	if fog_mode==2: target=maxf(target,.82)
	fog_strength=target if immediate else lerpf(fog_strength,target,1.0-exp(-dt*.85))
	var active=fog_mode!=0 and fog_strength>.005 and not camera_overview
	atmosphere.fog_enabled=active
	atmosphere.fog_mode=Environment.FOG_MODE_DEPTH
	atmosphere.fog_density=clampf(fog_strength,0.0,.90)
	# Depth fog varies along the view direction, not horizontal distance.
	atmosphere.fog_depth_begin=120.0-maxf(3.0,zoom*.18)
	atmosphere.fog_depth_end=120.0+maxf(13.0,zoom*.58)
	atmosphere.fog_depth_curve=1.2
	atmosphere.fog_height_density=0.0
	atmosphere.fog_sky_affect=0.0
	fog_update_clock+=dt
	if not immediate and fog_update_clock<.5: return
	fog_update_clock=0.0
	# Keep a conservative radius at the current orthographic zoom/aspect
	# so nearby objects and tree collisions are not removed in the view.
	var screen=Vector2(get_viewport().get_visible_rect().size)
	var aspect=maxf(1.0,screen.x/maxf(screen.y,1.0))
	var ground_extent=zoom*.5*sqrt(aspect*aspect+2.0)
	var minimum=maxf(30.0,ground_extent+14.0)
	var target_radius=65.0
	if fog_culling and not camera_overview:
		target_radius=lerpf(65.0,34.0,fog_strength)
	detail_radius=maxf(minimum,roundf(target_radius/5.0)*5.0)
	var tree_radius=maxf(detail_radius,65.0 if not fog_culling else 0.0)
	forest.set_detail_range(tree_radius,mini(6,maxi(3,ceili(detail_radius/11.0))))
	var new_grass_radius=25
	var new_budget=grass_count
	if fog_culling and not camera_overview:
		new_grass_radius=clampi(roundi(lerpf(25.0,18.0,fog_strength)),18,25)
		new_budget=mini(grass_count,roundi(lerpf(float(grass_count),850.0,fog_strength)/100.0)*100)
	if new_grass_radius!=grass_radius or new_budget!=grass_budget:
		grass_radius=new_grass_radius
		grass_budget=new_budget
		grass_cell=Vector2i(-999,-999)

func npc_visual_radius() -> float:
	return maxf(45.0,zoom*2.5+8.0) if not fog_culling else minf(maxf(45.0,zoom*2.5+8.0),detail_radius)

func set_water_shadows(enabled: bool) -> void:
	if not terrain.water_material: return
	var mat: ShaderMaterial=terrain.water_material
	if water_base_shader==null: water_base_shader=mat.shader
	if enabled and water_lit_shader==null:
		water_lit_shader=load("res://shaders/water_shadow.gdshader") as Shader
		if water_lit_shader==null or water_lit_shader.get_shader_uniform_list().is_empty():
			water_lit_shader=null
			water_shadows=false
			if is_instance_valid(status): status.text="Variante de sombras na água indisponível."
			return
	var target: Shader=water_lit_shader if enabled else water_base_shader
	if target==null: return
	if mat.shader!=target:
		var saved: Dictionary={}
		for info in water_base_shader.get_shader_uniform_list():
			var key: StringName=info.get("name","")
			var value=mat.get_shader_parameter(key)
			if value!=null: saved[key]=value
		mat.shader=target
		for key in saved: mat.set_shader_parameter(key,saved[key])
	water_shadows=enabled

func configure_shadows() -> void:
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if shadow_mode==2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=260.0
	sun.directional_shadow_fade_start=.90
	sun.directional_shadow_split_1=.58
	sun.directional_shadow_blend_splits=false
	sun.shadow_bias=.08
	sun.shadow_normal_bias=.7
	sun.shadow_enabled=shadow_mode>0 and not camera_overview and maxf(solar_energy,moon_energy)>.035
	if is_instance_valid(society) and society.vat_enabled and is_instance_valid(society.vat):
		society.vat.set_shadow_mode(shadow_mode==2)

func update_atmosphere() -> void:
	var hour=clock/60.0
	var angle=(hour-6.0)/12.0*PI
	var altitude=sin(angle)
	var solar=Vector3(cos(angle)*.85,altitude,sin(angle)*.53).normalized()
	var day_light=smoothstep(-.16,.22,altitude)
	var twilight=(1.0-smoothstep(.02,.34,absf(altitude)))*smoothstep(-.22,-.02,altitude)
	var horizon=Color(.075,.095,.16).lerp(Color(.56,.70,.77),day_light)
	horizon=horizon.lerp(Color(.86,.49,.32),twilight*.70)
	var zenith=Color(.025,.04,.10).lerp(Color(.17,.39,.70),day_light)
	var sunlight=Color(1.0,.94,.84).lerp(Color(1.0,.60,.31),twilight*.75)
	horizon=horizon.lerp(Color(.37,.43,.49),storm*.55)
	zenith=zenith.lerp(Color(.24,.30,.36),storm*.65)
	if atmosphere:
		atmosphere.background_color=horizon
		var ambient=Color(.36,.43,.62).lerp(Color(.80,.86,.84),day_light).lerp(Color(.58,.63,.70),storm*.45)
		if indirect_enabled:
			var ground: Color=terrain.ground_color(player.position.x,player.position.z)
			ambient=ambient.lerp(ground.lerp(ambient,.45),day_light*.30*(1.0-storm*.55))
		atmosphere.ambient_light_color=ambient
		atmosphere.ambient_light_energy=lerpf(.23,.53 if shadow_mode>0 and not camera_overview else .65,day_light)
		atmosphere.fog_light_color=horizon.lerp(Color(.68,.75,.80)*lerpf(.27,1.0,day_light),.38)
	# Direct solar light fades to zero below the horizon. Night uses ambient light.
	solar_direction=Vector3(solar.x,maxf(solar.y,.025),solar.z).normalized()
	if absf(solar_direction.dot(Vector3.UP))>.999:
		solar_direction=(solar_direction+Vector3(.01,0.0,0.0)).normalized()
	var light_vector=solar_direction
	solar_energy=smoothstep(0.0,.19,altitude)*(1.0-storm*.76)
	# Approximate 28-day lunar orbit: phase controls both rise time and brightness.
	var lunar_angle=(float(day%28)+clock/1440.0)/28.0*TAU
	moon_phase=.5-.5*cos(lunar_angle)
	var lunar_orbit=angle-lunar_angle
	var lunar_alt=sin(lunar_orbit)
	moon_direction=Vector3(cos(lunar_orbit)*.85,maxf(lunar_alt,.025),sin(lunar_orbit)*.53).normalized()
	if absf(moon_direction.dot(Vector3.UP))>.999: moon_direction=(moon_direction+Vector3(.01,0,0)).normalized()
	moon_energy=.24*moon_phase*smoothstep(.02,.25,lunar_alt)*(1.0-smoothstep(-.15,.08,altitude))*(1.0-storm*.85) if moon_enabled else 0.0
	# Reuse one directional light: one set of shadow maps, no simultaneous
	# sun and moon shadow passes.
	var moon_active=moon_energy>solar_energy
	var active_direction=moon_direction if moon_active else light_vector
	sun.look_at(sun.global_position-active_direction,Vector3.UP)
	sun.light_color=Color(.55,.70,1.0) if moon_active else sunlight
	sun.light_energy=moon_energy if moon_active else solar_energy
	sun.shadow_enabled=shadow_mode>0 and not camera_overview and maxf(solar_energy,moon_energy)>.035
	sun.shadow_opacity=lerpf(.88,.34,storm)
	sun.shadow_blur=lerpf(1.0,1.7,storm)
	if terrain.water_material:
		var mat: ShaderMaterial=terrain.water_material
		mat.set_shader_parameter("world_time",fmod(world_time,8192.0))
		mat.set_shader_parameter("storm",storm)
		mat.set_shader_parameter("rain_amount",rain_amount)
		mat.set_shader_parameter("sediment_load",terrain.sediment_load)
		mat.set_shader_parameter("wake_position",player.position)
		mat.set_shader_parameter("wake_strength",wake_strength)
		mat.set_shader_parameter("daylight",day_light)
		mat.set_shader_parameter("sun_direction",light_vector)
		mat.set_shader_parameter("solar_visibility",solar_energy)
		mat.set_shader_parameter("moon_direction",moon_direction)
		mat.set_shader_parameter("moon_visibility",moon_energy)
		mat.set_shader_parameter("horizon_color",horizon)
		mat.set_shader_parameter("zenith_color",zenith)
		mat.set_shader_parameter("sun_color",sunlight)
		mat.set_shader_parameter("water_quality",mini(water_quality,1) if fog_culling and fog_strength>.72 and not camera_overview else water_quality)
		mat.set_shader_parameter("water_observer",Vector2(player.position.x,player.position.z))
		mat.set_shader_parameter("overview",1.0 if camera_overview else 0.0)

# Quantize changes before rebuilding the coarse shoreline mesh. Gameplay and
# the shader use the same applied offsets, not a continuously divergent target.
func update_hydrology(dt: float) -> void:
	var rain_in=rain_amount*.009
	var evaporation=(.0015+maxf(0.0,temperature()-15.0)*.00015)*(2.4 if climate==1 else 1.0)
	inland_target=clampf(inland_target+dt*(rain_in-evaporation-maxf(0.0,inland_target)*.0012),-4.0,4.0)
	var lunar_phase=(float(day%28)+clock/1440.0)/28.0*TAU
	var tidal_range=lerpf(.38,.82,absf(cos(lunar_phase)))
	tide_target=tidal_range*sin((clock/720.0)*TAU+lunar_phase) if tides_enabled else 0.0
	# Limit the rebuild rate in real time even at accelerated simulation speed.
	hydro_clock+=dt/maxf(rate,1.0)
	if hydro_clock>=2.0 and (absf(inland_target-terrain.water_offset)>.16 or absf(tide_target-terrain.tide_offset)>.16):
		hydro_clock=0.0
		terrain.water_offset=inland_target
		terrain.tide_offset=tide_target
		terrain.build_water()
		grass_cell=Vector2i(-999,-999)

func update_aquatic_ecosystem(sim_dt: float,real_dt: float) -> void:
	# Slow ecological jobs are amortized; never remesh on every frame.
	erosion_elapsed+=sim_dt
	erosion_real_clock+=real_dt
	fish_refresh_clock+=real_dt
	if erosion_elapsed>=3.0:
		if erosion_enabled:
			terrain.simulate_sediment(erosion_elapsed,rain_amount,storm)
		else:
			terrain.sediment_load=lerpf(terrain.sediment_load,0.0,1.0-exp(-erosion_elapsed*.025))
		erosion_elapsed=0.0
	if erosion_enabled and erosion_real_clock>=18.0:
		erosion_real_clock=0.0
		if terrain.apply_sediment():
			grass_cell=Vector2i(-999,-999)
			forest.last_cell=Vector2i(-999,-999)
	if fish_refresh_clock>=5.0 and fish_ecology.habitat_revision!=terrain.water_revision and fish_ecology.habitat_refresh_row<0:
		fish_refresh_clock=0.0
		fish_ecology.begin_habitat_refresh()
	fish_ecology.step_habitat_refresh()

func rainfall() -> float:
	return .015 if climate==1 else (.92 if climate in [2,3] else [.68,.27,.52,.42][floori(day/90.)%4])
func temperature() -> float:
	return [22.,34.,19.,7.][floori(day/90.)%4]+(8. if climate==1 else (-3. if climate in [2,3] else 0.))

func begin_action(kind: String) -> void:
	if action==kind:
		action=""
		player.activity="idle"
		return
	action_target={}
	if terrain.depth(player.position.x,player.position.z)>.45:
		status.text="Volte à terra firme."
		return
	if village_panel.visible or menu_open:
		return
	if kind=="gather":
		var log_record: Dictionary = forest.nearest(player.position, 3.0, "fallen")
		if not log_record.is_empty():
			var collected: int = forest.take_log(log_record)
			action_target = {}
			action = ""
			player.activity = "idle"
			bag["Madeira"] = int(bag.get("Madeira", 0)) + collected
			status.text = "+%d Madeira" % collected
			return
	if kind=="chop":
		action_target=forest.nearest(player.position,3.0)
		if action_target.is_empty(): status.text="Aproxime-se de uma árvore."; return
		player.orient(Vector3(action_target.x-player.position.x,0,action_target.z-player.position.z))
		action_timer=clampf(forest.tree_height(action_target)*.9,5.,22.)
	elif kind=="fish":
		var found=false
		for i in range(16):
			var q=player.position+Vector3(cos(i*TAU/16.),0,sin(i*TAU/16.))*3.5
			if terrain.depth(q.x,q.z)>.35:
				found=true
				action_target={"water":Vector2(q.x,q.z)}
				player.orient(q-player.position)
				break
		if not found: status.text="Aproxime-se da margem."; return
		action_timer=8.
	else:
		var closest: Node3D=null
		var d=2.8
		for node in forest.prop_cells.values():
			if not is_instance_valid(node) or not node.visible: continue
			var dd=player.position.distance_to(node.global_position)
			if dd<d: d=dd; closest=node
		if not closest: status.text="Aproxime-se de uma planta ou pedra."; return
		action_target={"node":closest,"resource":closest.get_meta("resource","Erva")}
		player.orient(closest.global_position-player.position)
		action_timer=1.1
	action=kind
	player.activity=kind
	status.text={"chop":"Cortando...","fish":"Pescando...","gather":"Coletando..."}[kind]

func update_action(dt: float) -> void:
	if action=="": return
	if terrain.depth(player.position.x,player.position.z)>.45:
		action=""
		player.activity="idle"
		status.text="Ação interrompida pela água."
		return
	action_timer-=dt
	if action_timer>0: return
	if action=="chop": forest.cut(action_target,player.position); status.text="Árvore cortada."
	elif action=="fish":
		var species: String=fish_ecology.catch_at(action_target.get("water",Vector2(player.position.x,player.position.z)))
		if species!="":
			add_item(species)
		else:
			status.text="Nenhum peixe fisgado. Tente outra margem."
	elif action=="gather":
		if is_instance_valid(action_target.node): action_target.node.hide()
		add_item(action_target.resource)
	action=""
	player.activity="idle"

func advance_day() -> void:
	day += 1
	forest.daily(day, rainfall(), temperature())
	fish_ecology.daily(day, temperature(), rainfall(), terrain.sediment_load)
	society.daily(day, rainfall(), temperature())

func rest_at_home(house: Node3D) -> String:
	if house.get_meta("ruined", false) or terrain.depth(house.position.x, house.position.z) > 0.18:
		return "A casa precisa estar seca e habitável."
	world_time += 1440.0 - clock + 420.0
	clock = 420.0
	advance_day()
	update_hud()
	return "Você descansou. Um novo dia começou na vila."

func update_discoveries() -> void:
	var location := Vector2(player.position.x, player.position.z)
	var place := ""
	if player.position.distance_to(society.center) < 30.0:
		place = "Vila"
	elif terrain.cascade_start != Vector2.ZERO and location.distance_to(terrain.cascade_start) < 28.0:
		place = "Cachoeira"
	elif location.distance_to(terrain.lake) < 62.0:
		place = "Lago"
	elif player.position.z > 960:
		place = "Costa"
	if not place.is_empty() and not discoveries.has(place):
		discoveries.append(place)

func create_village_panel(root: Control) -> void:
	village_panel = PanelContainer.new()
	root.add_child(village_panel)
	village_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	village_panel.offset_left = -270
	village_panel.offset_right = 270
	village_panel.offset_top = -270
	village_panel.offset_bottom = 270
	var body := VBoxContainer.new()
	village_panel.add_child(body)
	button(body, "Voltar ao mundo [V]", toggle_village)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	village_actions = VBoxContainer.new()
	village_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(village_actions)
	village_description = Label.new()
	village_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	village_actions.add_child(village_description)
	village_panel.hide()

func toggle_village() -> void:
	if village_panel.visible:
		village_panel.hide()
		return
	if menu_open:
		toggle_menu()
	input_vector = Vector2.ZERO
	village_result = ""
	village_panel.show()
	update_discoveries()
	refresh_village()

func village_button(title: String, perform: Callable) -> void:
	button(village_actions, title, func():
		village_result = perform.call()
		refresh_village()
	)

func refresh_village() -> void:
	for child in village_actions.get_children():
		if child != village_description:
			village_actions.remove_child(child)
			child.queue_free()
	var village = society.sandbox
	var person: Dictionary = village.nearest_person(player.position)
	var house: Node3D = village.nearest_house(player.position)
	var lines: Array[String] = [
		"Vila · %d moedas · %d madeiras na mochila" % [village.coins, bag.get("Madeira", 0)],
		"Reputação · Ajuda %d · Intimidação %d" % [village.generosity, village.intimidation],
		village.news,
		"Lugares descobertos: " + ", ".join(discoveries),
	]
	if village.leader >= 0:
		lines.append("Liderança: " + society.people[village.leader].name)
	if village.rival >= 0:
		lines.append("Rival da vila: " + society.people[village.rival].name)
	if village.partner >= 0:
		lines.append("Seu par: " + society.people[village.partner].name)
	if not village_result.is_empty():
		lines.append(village_result)
	if person.is_empty():
		lines.append("
Aproxime-se de um morador para interagir.")
	else:
		lines.append("
%s · %d anos · %s · confiança %d" % [person.name, floori(person.age), person.career, person.get("player_trust", 0)])
		if person.partner >= 0:
			lines.append("Par: " + society.people[person.partner].name)
		var relatives: Array[String] = []
		for parent in person.parents:
			if parent >= 0:
				relatives.append(society.people[parent].name)
		if not relatives.is_empty():
			lines.append("Pais: " + ", ".join(relatives))
		for memory in person.memory.slice(-4):
			lines.append("  • " + memory)
		village_button("Conversar", village.talk.bind(person))
		if person.age >= 18:
			village_button("Convidar para um encontro", village.flirt.bind(person))
			village_button("Ameaçar", village.threaten.bind(person))
		if person.career == "desempregado":
			village_button("Oferecer emprego · 8 moedas", village.hire.bind(person))
	if is_instance_valid(house):
		lines.append("Casa próxima · %s" % ("sua propriedade" if house.get_meta("player_owned", false) else "à venda"))
		lines.append(str(house.get_meta("style", "Casa")))
		if house.get_meta("player_owned", false):
			village_button("Morar nesta casa", village.settle.bind(house))
			if not person.is_empty():
				village_button("Alugar à família próxima", village.rent.bind(house, person))
			if house.get_meta("player_home", false):
				village_button("Descansar até amanhã", rest_at_home.bind(house))
				if village.partner >= 0:
					village_button("Adotar uma criança", village.adopt.bind(house))
		else:
			village_button("Comprar casa · %d moedas" % village.HOUSE_PRICE, village.buy.bind(house))
	if player.position.distance_to(society.center) <= 24.0:
		village_button("Entregar madeira à vila", deliver_wood)
	for style in Geo.HOUSE_STYLES.size():
		village_button("Construir %s · %d madeiras" % [Geo.HOUSE_STYLES[style], village.BUILD_WOOD], village.build.bind(player.position, bag, style))
	village_description.text = "
".join(lines)

func deliver_wood() -> String:
	if int(bag.get("Madeira", 0)) < 1:
		return "Corte uma árvore com C, espere cair e recolha a madeira com E."
	bag["Madeira"] -= 1
	society.timber += 1
	society.sandbox.coins += 4
	var observed: int = society.sandbox.spread(player.position, "ajuda", "O jogador entregou madeira à vila.", 16.0)
	return "A vila recebeu madeira. Você ganhou 4 moedas. Testemunhas: %d." % observed

func add_item(item: String) -> void:
	bag[item]=int(bag.get(item,0))+1
	status.text="+1 "+item

func update_hud() -> void:
	var live=0
	for p in society.people:
		if p.alive: live+=1
	hud.text="Ano %d · Dia %d · %s  %02d:%02d\n%d°C · Habitantes %d · Cortes %d" % [floori(day/360.)+1,day%360+1,["Primavera","Verão","Outono","Inverno"][floori(day/90.)%4],floori(clock/60.),floori(fmod(clock,60.)),int(temperature()),live,forest.harvested]
	var weather_label := "Sem precipitação"
	if rain_amount > 0.12:
		weather_label = "Neve" if landscape_effects.snowfall >= 0.5 else "Chuva"
	hud.text += "\n" + weather_label + " · Solo %d%% úmido" % roundi(soil_wetness * 100.0)
	hud.text+=" · Acúmulo %d%%" % roundi(puddle_storage*100.0)
	hud.text+="\nJogador %d%% molhado" % roundi(player.wetness*100.0)
	hud.text+=" · Maré %+.2f m · Água interior %+.2f m" % [terrain.tide_offset,terrain.water_offset]
	hud.text+="\nCasas alagadas %d · Ruínas %d · Troncos %d" % [society.flooded_houses,society.ruined_houses,debris.records.size()]
	hud.text+="\nPeixes ~%d · Capturas %d · Turbidez %d%%" % [fish_ecology.total_population,fish_ecology.total_caught,roundi(terrain.sediment_load*100.0)]
	hud.text+="\nNeblina %d%% · Alcance %.0f m · Grama %d · Árvores %d" % [roundi(fog_strength*100.0),detail_radius,grass.multimesh.visible_instance_count if grass.visible else 0,forest.shown.size()]
	hud.text+=" · Folhas %d · %d FPS" % [leaf_drift.visible_count,Engine.get_frames_per_second()]
	hud.text+="\nSol %d%% · Lua %d%% · Sombras %s · Feixes %d" % [roundi(solar_energy*100.0),roundi(moon_energy*100.0),"ativas" if sun.shadow_enabled else "off",sun_shafts.visible_count]
	hud.text+=" · Luzes locais %d" % local_lights.active_count
	if not society.sites.is_empty():
		var site: Dictionary = society.sites[0]
		hud.text += "\nObra · " + site.marker.text
		var workers: Array[String] = []
		for i in site.crew.size():
			if site.crew[i]>=0:
				workers.append("%s: %s" % [society.BUILD_ROLES[i],society.people[site.crew[i]].name])
		if not workers.is_empty(): hud.text += "\n" + " · ".join(workers)
	if society.vat_enabled:
		hud.text+=" · VAT %d/%d lotes" % [society.vat.visible_count,society.vat.draw_batches]
	var items=[]
	for k in bag: items.append(str(k)+": "+str(bag[k]))
	inventory_label.text="Mochila: "+(", ".join(items) if not items.is_empty() else "vazia")+"\nComida %.0f · Água %.0f · Madeira %d\nNascimentos %d · Falecimentos %d" % [society.food,society.water,society.timber,society.births,society.deaths]
	inventory_label.text+="\nPesca da comunidade: %d · Oxigênio %.0f%%" % [society.community_fish,fish_ecology.oxygen_index*100.0]

func button(parent: Control,title: String,callback: Callable) -> Button:
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(104,46)
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func create_ui() -> void:
	var canvas=CanvasLayer.new()
	add_child(canvas)
	var root=Control.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud=Label.new()
	root.add_child(hud)
	hud.position=Vector2(18,14)
	hud.add_theme_font_size_override("font_size",20)
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x",2)
	hud.add_theme_constant_override("shadow_offset_y",2)
	var right=VBoxContainer.new()
	root.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	right.offset_left=-124
	right.offset_right=-12
	right.offset_top=12
	button(right,"⚙ Menu",toggle_menu)
	button(right,"Correr",func(): running=not running)
	button(right,"Cortar",func(): begin_action("chop"))
	button(right,"Coletar",func(): begin_action("gather"))
	button(right,"Pescar",func(): begin_action("fish"))
	button(right,"Vila [V]",toggle_village)
	joystick=ColorRect.new()
	root.add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left=24
	joystick.offset_top=-190
	joystick.offset_right=194
	joystick.offset_bottom=-20
	joystick.color=Color(.08,.14,.12,.55)
	joystick.mouse_filter=Control.MOUSE_FILTER_STOP
	joystick.gui_input.connect(joystick_event)
	knob=ColorRect.new()
	joystick.add_child(knob)
	knob.size=Vector2(50,50)
	knob.position=Vector2(60,60)
	knob.color=Color(.76,.85,.73,.85)
	knob.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status=Label.new()
	root.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	status.offset_left=-220
	status.offset_right=220
	status.offset_top=-60
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	panel=PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_left=-385
	panel.offset_right=-130
	panel.offset_top=-250
	panel.offset_bottom=250
	var scroll=ScrollContainer.new()
	panel.add_child(scroll)
	var box=VBoxContainer.new()
	scroll.add_child(box)
	button(box,"Fechar",toggle_menu)
	button(box,"Pausar / retomar",func(): paused=not paused)
	button(box,"Tempo 1× / 2× / 4× / 8×",func(): rate=1. if rate>=8. else rate*2.)
	button(box,"Explorar / mapa",func(): camera_overview=not camera_overview)
	button(box,"Zoom +",func(): zoom=maxf(8.,zoom-2.))
	button(box,"Zoom −",func(): zoom=minf(45.,zoom+2.))
	button(box,"Clima natural",func(): climate=0)
	button(box,"Seca",func(): climate=1)
	button(box,"Chuva",func(): climate=2)
	button(box,"Tempestade",func(): climate=3)
	var landscape_toggle := CheckButton.new()
	landscape_toggle.text = "Clima e fauna visuais"
	landscape_toggle.button_pressed = landscape_effects.enabled
	landscape_toggle.toggled.connect(func(active: bool): landscape_effects.enabled = active)
	box.add_child(landscape_toggle)
	var rain_option=OptionButton.new()
	rain_option.add_item("Ondulações: desligadas",0)
	rain_option.add_item("Ondulações: leve",1)
	rain_option.add_item("Ondulações: detalhadas",2)
	rain_option.select(rain_quality)
	rain_option.item_selected.connect(func(index: int): rain_quality=index)
	box.add_child(rain_option)
	var puddle_toggle=CheckButton.new()
	puddle_toggle.text="Poças no terreno"
	puddle_toggle.button_pressed=puddles_enabled
	puddle_toggle.toggled.connect(func(enabled: bool):
		puddles_enabled=enabled
		if terrain.terrain_material:
			terrain.terrain_material.set_shader_parameter("puddle_enabled",1.0 if enabled else 0.0)
	)
	box.add_child(puddle_toggle)
	var wet_toggle=CheckButton.new()
	wet_toggle.text="Gotas nos personagens"
	wet_toggle.button_pressed=character_wet_detail
	wet_toggle.toggled.connect(func(enabled: bool): character_wet_detail=enabled)
	box.add_child(wet_toggle)
	var water_option=OptionButton.new()
	water_option.add_item("Água: leve",0)
	water_option.add_item("Água: equilibrada",1)
	water_option.add_item("Água: detalhada",2)
	water_option.select(water_quality)
	water_option.item_selected.connect(func(index: int): water_quality=index)
	box.add_child(water_option)
	var fog_option=OptionButton.new()
	fog_option.add_item("Neblina: desligada",0)
	fog_option.add_item("Neblina: natural",1)
	fog_option.add_item("Neblina: densa",2)
	fog_option.select(fog_mode)
	fog_option.item_selected.connect(func(index: int): fog_mode=index)
	box.add_child(fog_option)
	var fog_opt=CheckButton.new()
	fog_opt.text="Otimizar alcance na neblina"
	fog_opt.button_pressed=fog_culling
	fog_opt.toggled.connect(func(enabled: bool): fog_culling=enabled)
	box.add_child(fog_opt)
	var leaf_option=OptionButton.new()
	leaf_option.add_item("Folhas ao vento: desligadas",0)
	leaf_option.add_item("Folhas ao vento: leve",1)
	leaf_option.add_item("Folhas ao vento: detalhado",2)
	leaf_option.select(leaf_mode)
	leaf_option.item_selected.connect(func(index: int):
		leaf_mode=index
		if index==0: leaf_drift.clear_effect()
	)
	box.add_child(leaf_option)
	var cel_option=OptionButton.new()
	cel_option.add_item("Iluminação: natural",0)
	cel_option.add_item("Iluminação: anime suave",1)
	cel_option.add_item("Iluminação: anime marcada",2)
	cel_option.select(cel_mode)
	cel_option.item_selected.connect(set_cel_style)
	box.add_child(cel_option)
	var shadow_option=OptionButton.new()
	shadow_option.add_item("Sombras solares: desligadas",0)
	shadow_option.add_item("Sombras solares: leves",1)
	shadow_option.add_item("Sombras solares: detalhadas",2)
	shadow_option.select(shadow_mode)
	shadow_option.item_selected.connect(func(index: int):
		shadow_mode=index
		configure_shadows()
	)
	box.add_child(shadow_option)
	var shaft_option=OptionButton.new()
	shaft_option.add_item("Raios solares: desligados",0)
	shaft_option.add_item("Raios solares: leves",1)
	shaft_option.add_item("Raios solares: detalhados",2)
	shaft_option.select(shaft_mode)
	shaft_option.item_selected.connect(func(index: int):
		shaft_mode=index
		if index==0: sun_shafts.disable()
	)
	box.add_child(shaft_option)
	var moon_toggle=CheckButton.new()
	moon_toggle.text="Luz lunar"
	moon_toggle.button_pressed=moon_enabled
	moon_toggle.toggled.connect(func(enabled: bool): moon_enabled=enabled)
	box.add_child(moon_toggle)
	var local_option=OptionButton.new()
	local_option.add_item("Luzes locais: desligadas",0)
	local_option.add_item("Luzes locais: leves",1)
	local_option.add_item("Luzes locais: detalhadas",2)
	local_option.select(local_light_mode)
	local_option.item_selected.connect(func(index: int):
		local_light_mode=index
		if index==0: local_lights.disable()
	)
	box.add_child(local_option)
	var torch_toggle=CheckButton.new()
	torch_toggle.text="Tocha do jogador"
	torch_toggle.button_pressed=torch_enabled
	torch_toggle.toggled.connect(func(enabled: bool): torch_enabled=enabled)
	box.add_child(torch_toggle)
	var ao_toggle=CheckButton.new()
	ao_toggle.text="Sombras de contato"
	ao_toggle.button_pressed=contact_ao_enabled
	ao_toggle.toggled.connect(func(enabled: bool):
		contact_ao_enabled=enabled
		if not enabled: contact_ao.sync(0.0,false,player.position,terrain,forest,society)
	)
	box.add_child(ao_toggle)
	var bounce_toggle=CheckButton.new()
	bounce_toggle.text="Luz indireta aproximada"
	bounce_toggle.button_pressed=indirect_enabled
	bounce_toggle.toggled.connect(func(enabled: bool): indirect_enabled=enabled)
	box.add_child(bounce_toggle)
	var foliage_toggle=CheckButton.new()
	foliage_toggle.text="Translucidez das folhas"
	foliage_toggle.button_pressed=leaf_transmission
	foliage_toggle.toggled.connect(func(enabled: bool):
		leaf_transmission=enabled
		Geo.set_leaf_transmission(enabled)
	)
	box.add_child(foliage_toggle)
	var water_shadow_toggle=CheckButton.new()
	water_shadow_toggle.text="Sombras na água (experimental)"
	water_shadow_toggle.button_pressed=water_shadows
	water_shadow_toggle.toggled.connect(func(enabled: bool): set_water_shadows(enabled))
	box.add_child(water_shadow_toggle)
	button(box,"Horário + 6 horas",func():
		# Advance through the actual clock rollover on the next simulation step.
		clock+=360.0
	)
	var outline_option=OptionButton.new()
	outline_option.add_item("Contorno: desligado",0)
	outline_option.add_item("Contorno: leve",1)
	outline_option.add_item("Contorno: detalhado",2)
	outline_option.select(outline_mode)
	outline_option.item_selected.connect(func(index: int):
		outline_mode=index
		update_outline()
	)
	box.add_child(outline_option)
	var thickness_label=Label.new()
	thickness_label.text="Espessura do contorno"
	box.add_child(thickness_label)
	var thickness_slider=HSlider.new()
	thickness_slider.min_value=1.0
	thickness_slider.max_value=4.0
	thickness_slider.step=.5
	thickness_slider.value=outline_thickness
	thickness_slider.value_changed.connect(func(value: float):
		outline_thickness=value
		update_outline()
	)
	box.add_child(thickness_slider)
	var ink_label=Label.new()
	ink_label.text="Intensidade do contorno"
	box.add_child(ink_label)
	var ink_slider=HSlider.new()
	ink_slider.min_value=.15
	ink_slider.max_value=1.0
	ink_slider.step=.05
	ink_slider.value=outline_intensity
	ink_slider.value_changed.connect(func(value: float):
		outline_intensity=value
		update_outline()
	)
	box.add_child(ink_slider)
	var tide_toggle=CheckButton.new()
	tide_toggle.text="Marés"
	tide_toggle.button_pressed=tides_enabled
	tide_toggle.toggled.connect(func(enabled: bool): tides_enabled=enabled)
	box.add_child(tide_toggle)
	var motion_toggle=CheckButton.new()
	motion_toggle.text="Correnteza e flutuação"
	motion_toggle.button_pressed=water_motion_enabled
	motion_toggle.toggled.connect(func(enabled: bool): water_motion_enabled=enabled)
	box.add_child(motion_toggle)
	var plants_toggle=CheckButton.new()
	plants_toggle.text="Vegetação aquática"
	plants_toggle.button_pressed=aquatic_enabled
	plants_toggle.toggled.connect(func(enabled: bool): aquatic_enabled=enabled)
	box.add_child(plants_toggle)
	var cascade_toggle=CheckButton.new()
	cascade_toggle.text="Cachoeiras e respingos"
	cascade_toggle.button_pressed=cascades_enabled
	cascade_toggle.toggled.connect(func(enabled: bool): cascades_enabled=enabled)
	box.add_child(cascade_toggle)
	var reflection_toggle=CheckButton.new()
	reflection_toggle.text="Reflexos experimentais"
	reflection_toggle.button_pressed=reflections_enabled
	reflection_toggle.toggled.connect(func(enabled: bool): reflections_enabled=enabled)
	box.add_child(reflection_toggle)
	var fish_toggle=CheckButton.new()
	fish_toggle.text="Cardumes visíveis"
	fish_toggle.button_pressed=fish_visuals_enabled
	fish_toggle.toggled.connect(func(enabled: bool): fish_visuals_enabled=enabled)
	box.add_child(fish_toggle)
	var erosion_toggle=CheckButton.new()
	erosion_toggle.text="Erosão do leito"
	erosion_toggle.button_pressed=erosion_enabled
	erosion_toggle.toggled.connect(func(enabled: bool): erosion_enabled=enabled)
	box.add_child(erosion_toggle)
	button(box,"Doar peixes à comunidade",donate_fish)
	button(box,"Visitar cachoeira",visit_cascade)
	button(box,"Soltar tronco na água",spawn_test_log)
	button(box,"Recolher tronco",collect_log)
	button(box,"Visitar costa",visit_coast)
	button(box,"Visitar lago",func(): player.position=Vector3(terrain.lake.x+60,base_height(terrain.lake.x+60,terrain.lake.y),terrain.lake.y))
	inventory_label=Label.new()
	box.add_child(inventory_label)
	inventory_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	inventory_label.custom_minimum_size.x=210
	panel.hide()
	create_village_panel(root)
	rotate_prompt=ColorRect.new()
	root.add_child(rotate_prompt)
	rotate_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rotate_prompt.color=Color(.04,.08,.07)
	var msg=Label.new()
	rotate_prompt.add_child(msg)
	msg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	msg.text="Vire o dispositivo\nUse o modo horizontal para explorar o mundo."
	msg.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	msg.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size",24)
	rotate_prompt.hide()
	update_hud()

# Find an actual dry shore beside marine water rather than guessing a coast
# coordinate. Search the coarse terrain grid only when the button is pressed.
func donate_fish() -> void:
	var donated=0
	for species in FishEcology.SPECIES:
		var count: int=int(bag.get(species,0))
		if count<=0: continue
		donated+=count
		bag.erase(species)
	if donated>0:
		society.food+=float(donated)*2.0
		society.sandbox.spread(player.position, "ajuda", "O jogador doou peixes.", 16.0)
		status.text="Doação: %d peixes à comunidade." % donated
	else:
		status.text="Nenhum peixe na mochila."

func visit_cascade() -> void:
	if terrain.cascade_start==Vector2.ZERO:
		status.text="Nenhuma cascata neste relevo."
		return
	var target: Vector2=terrain.cascade_start.lerp(terrain.cascade_end,.65)
	var destination=Vector3.ZERO
	var best=INF
	for i in range(1,20):
		for side in [-1,1]:
			var q=target+Vector2(float(i)*2.0*side,0)
			if q.x<2.0 or q.x>1022.0: continue
			if terrain.depth(q.x,q.y)>.08: continue
			var distance=q.distance_squared_to(target)
			if distance<best:
				best=distance
				destination=Vector3(q.x,terrain.height(q.x,q.y),q.y)
	if best==INF:
		status.text="Margem seca da cascata não encontrada."
		return
	player.position=destination
	grass_cell=Vector2i(-999,-999)
	status.text="Cascata do rio."

func spawn_test_log() -> void:
	if debris.spawn_near(player.position): status.text="Tronco solto na água."
	else: status.text="Aproxime-se da água ou recolha troncos existentes."

func collect_log() -> void:
	if debris.collect_near(player.position): add_item("Madeira")
	else: status.text="Aproxime-se de um tronco flutuante ou encalhado."

func visit_coast() -> void:
	var best=INF
	var destination: Vector3=player.position
	for z in range(1,terrain.GRID):
		for x in range(1,terrain.GRID):
			var wx: float=x*terrain.STEP
			var wz: float=z*terrain.STEP
			var sd: float=terrain.signed_depth(wx,wz)
			if sd>-.12 or sd<-5.0: continue
			if terrain.sample(terrain.factors,wx,wz)>.12: continue
			var near_sea=false
			for offset in [Vector2(terrain.STEP,0),Vector2(-terrain.STEP,0),Vector2(0,terrain.STEP),Vector2(0,-terrain.STEP)]:
				var q=Vector2(wx,wz)+offset
				if terrain.depth(q.x,q.y)>.3 and terrain.sample(terrain.factors,q.x,q.y)<.15:
					near_sea=true
					break
			if not near_sea: continue
			var dist=Vector2(wx-player.position.x,wz-player.position.z).length_squared()
			if dist<best:
				best=dist
				destination=Vector3(wx,terrain.height(wx,wz),wz)
	if best<INF:
		player.position=destination
		grass_cell=Vector2i(-999,-999)
		status.text="Costa oceânica."
	else:
		status.text="Nenhuma margem oceânica acessível encontrada."

func toggle_menu() -> void:
	if village_panel.visible:
		toggle_village()
		return
	menu_open=not menu_open
	panel.visible=menu_open
	input_vector=Vector2.ZERO
	knob.position=Vector2(60,60)
	update_hud()

func joystick_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed: touch_id=event.index; set_joystick(event.position)
		elif touch_id==event.index: touch_id=-1; set_joystick(Vector2(85,85))
	elif event is InputEventScreenDrag and event.index==touch_id: set_joystick(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: set_joystick(event.position)
		else: set_joystick(Vector2(85,85))
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0: set_joystick(event.position)

func set_joystick(pos: Vector2) -> void:
	var d=(pos-Vector2(85,85)).limit_length(60.)
	input_vector=d/60.
	knob.position=Vector2(60,60)+d

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_C: begin_action("chop")
			KEY_E: begin_action("gather")
			KEY_F: begin_action("fish")
			KEY_I,KEY_ESCAPE: toggle_menu()
			KEY_V: toggle_village()
