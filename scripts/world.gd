extends Node3D
const MassMetrics=preload("res://scripts/adaptive/mass_metrics.gd")
var mass_metrics:=MassMetrics.new()
const ProcessingManager=preload("res://scripts/adaptive/processing_manager.gd")
var processing_manager:=ProcessingManager.new()
@export var optional_cpu_budget_usec: int=3500
@export var virtual_time_budget_usec: int=1500
const EntityRegistry=preload("res://scripts/entities/registry.gd")
var entity_registry:=EntityRegistry.new()
@export var decision_time_budget_usec: int=1500
const FarmCycle = preload("res://scripts/farm_cycle.gd")
const RegionalRoute = preload("res://scripts/regional_route.gd")
const SocialMemory = preload("res://scripts/social_memory.gd")
const WorldSave = preload("res://scripts/world_save.gd")
const Terrain = preload("res://scripts/terrain.gd")
const ContinentalEngine=preload("res://scripts/continent/engine.gd")
const ContinentMap=preload("res://scripts/continent/map_view.gd")
var continent: ContinentalEngine
var continent_dialog: AcceptDialog
const Forest = preload("res://scripts/trees.gd")
const Actor = preload("res://scripts/actor.gd")
const Society = preload("res://scripts/society.gd")
const Geo = preload("res://scripts/geometry.gd")
const IllustratedLighting = preload("res://scripts/illustrated_vegetation.gd")
const BuildingDistrict = preload("res://scripts/building_district.gd")
const BuildingCatalog = preload("res://scripts/building_catalog.gd")
const GroundCover = preload("res://scripts/ground_cover.gd")
const WindField = preload("res://scripts/wind_field.gd")
const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const SkyCycle = preload("res://scripts/sky_cycle.gd")
const Flora = preload("res://scripts/flora.gd")
const AquaticPlants = preload("res://scripts/aquatic_plants.gd")
const Cascade = preload("res://scripts/cascade.gd")
const FloatingDebris = preload("res://scripts/floating_debris.gd")
const WaterReflection = preload("res://scripts/water_reflection.gd")
const FishEcology = preload("res://scripts/fish_ecology.gd")
const LeafDrift = preload("res://scripts/leaf_drift.gd")
const CelStyle=preload("res://scripts/cel_style.gd")
const PixelStyle=preload("res://scripts/pixel_style.gd")
var pixel_layer: CanvasLayer
var pixel_material: ShaderMaterial
var pixel_resolution := 360.0
const SunShafts=preload("res://scripts/sun_shafts.gd")
const LocalLights=preload("res://scripts/local_lights.gd")
const ContactAO=preload("res://scripts/contact_ao.gd")
@export var use_npc_vat: bool = true
@export var pixel_characters: bool = true
var terrain
var forest
var player
var society
var building_district := BuildingDistrict.new()
var building_catalog: AcceptDialog
var camera: Camera3D
var sun: DirectionalLight3D
var atmosphere: Environment
var water_quality = 1
var shadow_mode=1
var shaft_mode=0
var sun_shafts: SunShafts
var sky := SkyCycle.new()
var solar_direction: Vector3:
	get: return sky.solar_direction
var solar_energy: float:
	get: return sky.solar_energy
var moon_enabled=true
var moon_energy: float:
	get: return sky.moon_energy
var moon_direction: Vector3:
	get: return sky.moon_direction
var moon_phase: float:
	get: return sky.moon_phase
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
var fog_update_clock=0.0
var leaf_mode=0 # Optional, disabled at startup for stability/performance.
var leaf_drift: LeafDrift
var cel_mode=0 # Natural by default; optional anime lighting.
var outline_mode=0 # off by default, then light/detailed
var outline_thickness=1.5
var outline_intensity=.72
var outline_quad: MeshInstance3D
var outline_material: ShaderMaterial
var ground_cover := GroundCover.new()
var wind := WindField.new()
var flora := Flora.new()
var clock = 420.0
var day = 0
var world_time = 0.0
var rate = 1.0
var paused = false
var menu_open = false
var weather := WeatherCycle.new()
var climate: int:
	get: return weather.climate
	set(value): weather.climate = value
var storm: float:
	get: return weather.storm
var rain_amount: float:
	get: return weather.rain_amount
	set(value): weather.rain_amount = value
var soil_wetness: float:
	get: return weather.soil_wetness
var puddle_storage: float:
	get: return weather.puddle_storage
var puddles_enabled = true
var rain_quality = 0
var character_wet_detail = false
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
var body_actions=preload("res://scripts/animation/body_actions.gd").new()
var action = ""
var action_timer = 0.0
var action_target: Dictionary = {}
var bag: Dictionary = {}
var ui_timer = 0.0
var camera_overview = false
var seed_value = 7241
var rng = RandomNumberGenerator.new()
var zoom = 18.0

var salina := RegionalRoute.new()
var landscape_effects = preload("res://scripts/landscape_effects.gd").new()
var village_panel: PanelContainer
var village_actions: VBoxContainer
var village_description: Label
var village_result := ""
var discoveries: Array[String] = []

func _ready() -> void:
	var resume: Dictionary = WorldSave.pending
	WorldSave.pending = {}
	if not resume.is_empty(): seed_value = resume.data.seed
	CelStyle.mode=0
	Geo.geometry_houses=true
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
	if pixel_characters: player.enable_pixel(25.0)
	else: player.enable_wet_visual()
	player.orient(Vector3(1,0,1))
	society=Society.new()
	add_child(society)
	society.pixel_residents=pixel_characters
	society.setup(terrain,forest,player.position,seed_value,use_npc_vat)
	society.life.decision_time_budget_usec=maxi(0,decision_time_budget_usec)
	processing_manager.budget_usec=maxi(0,optional_cpu_budget_usec)
	society.life.processing_manager=processing_manager
	society.life.virtual_time_budget_usec=maxi(0,virtual_time_budget_usec)
	society.fish_ecology=fish_ecology
	add_child(salina)
	salina.setup(terrain,society.center)
	add_child(flora)
	flora.setup(terrain,society.center,seed_value,society.houses)
	if not resume.is_empty(): WorldSave.restore(self,resume.data)
	terrain.defer_lot_rebuild=false
	terrain.flush_lots()
	add_child(building_district)
	building_district.setup(terrain,forest,society.center)
	continent=ContinentalEngine.new()
	add_child(continent)
	continent.setup(terrain,forest,building_district,society.center,salina,seed_value,day)
	if not resume.is_empty(): continent.restore(resume.data.get("continent",{}))
	continent.chronicles.capture_home(society,society.day)
	refresh_entity_registry()
	refresh_simulation_activity()
	terrain.refresh_sectors(player.position,camera_overview)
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
	add_child(ground_cover)
	ground_cover.setup(terrain,seed_value)
	update_fog(0.0,true)
	update_atmosphere()
	reflection=WaterReflection.new()
	add_child(reflection)
	reflection.setup(terrain,atmosphere)
	society.sync_visuals(player.position,npc_visual_radius(),camera_overview)
	create_pixel_world()
	create_ui()
	if not resume.is_empty():
		status.text = "Partida recuperada da cópia de segurança." if resume.backup else "Partida carregada."
	update_ground_rain()
	forest.update_visible(player.position)
	flora.visible = not camera_overview
	if flora.visible: flora.refresh(player.position)
	ground_cover.refresh(player.position,camera_overview,forest.season)
	contact_ao.sync(0.0,contact_ao_enabled,player.position,terrain,forest,society)
	aquatic.refresh(player.position,false,true,detail_radius)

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
	var y: float=society.walk_height(x,z,h+maxf(0,d-.95)) if is_instance_valid(society) else h+maxf(0,d-.95)
	if is_instance_valid(continent): y=continent.visuals.walk_height(x,z,y)
	return y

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
	if not CelStyle.apply_shader(ground_cover.grass_material,0.0,0.0): ok=false
	if not CelStyle.apply_shader(aquatic.material,0.0,0.0): ok=false
	if not CelStyle.apply_shader(fish_ecology.visual_material,.26,.06): ok=false
	if is_instance_valid(leaf_drift.batch):
		CelStyle.apply_standard(leaf_drift.batch.material_override as StandardMaterial3D)
	if is_instance_valid(status):
		if ok:
			status.text=["Iluminação pixel base","Anime suave","Anime marcado"][cel_mode]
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
	if portrait or paused or village_panel.visible or (is_instance_valid(building_catalog) and building_catalog.visible) or (is_instance_valid(continent_dialog) and continent_dialog.visible): return
	var tick_start:=Time.get_ticks_usec()
	var stage_start:=tick_start
	var v=input_vector
	if not menu_open:
		var keyboard=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if keyboard.length()>0: v=keyboard.normalized()
	else: v=Vector2.ZERO
	refresh_simulation_activity(false)
	var sim_dt=dt*rate
	world_time+=sim_dt
	clock+=sim_dt
	while clock>=1440.:
		clock-=1440.
		advance_day()
	update_hydrology(sim_dt)
	if continent.scheduler.home_active():
		society.update_house_floods(sim_dt)
		for origin in society.flood_debris: debris.spawn_near(origin)
		society.flood_debris.clear()
	var old=player.position
	body_actions.advance(dt)
	var depth: float=terrain.depth(old.x,old.z)
	var run=running or Input.is_physical_key_pressed(KEY_SHIFT)
	var desired=Vector3.ZERO
	if v.length()>.1 and not menu_open and action=="" and body_actions.state not in ["trip","land","fight","dive"]:
		var angle=snappedf(atan2(v.y,v.x),PI/4)
		var precise=Vector2(cos(angle),sin(angle))
		var direction=screen_direction(precise)
		# Facing comes from the intended camera-relative direction, not slope correction.
		player.orient(Vector3(precise.x+precise.y,0,-precise.x+precise.y))
		var speed=(4.6 if run else 2.0)*minf(v.length(),1.)*(.65 if depth>1.1 else (.82 if depth>.12 else 1.))
		desired=direction*speed
	if water_motion_enabled:
		desired+=terrain.water_current(old.x,old.z,world_time,storm)
	if body_actions.state=="dive":
		desired=body_actions.direction*3.0/rate
	var attempted: float=desired.length()*rate*dt
	player.velocity=desired*rate
	if desired.length_squared()>.000001: player.move_and_slide()
	var actual:=Vector2(player.position.x-old.x,player.position.z-old.z).length()
	if run and depth<.35 and body_actions.state=="" and body_actions.cooldown<=0.0 and attempted>.025 and actual<attempted*.28:
		var hit_wall:=false
		for i in range(player.get_slide_collision_count()):
			var hit=player.get_slide_collision(i)
			if absf(hit.get_normal().y)<.55 and desired.normalized().dot(hit.get_normal())<-.65: hit_wall=true
		if hit_wall: body_actions.trip(player.facing)
	player.position.x=clampf(player.position.x,2,1022)
	player.position.z=clampf(player.position.z,2,1022)
	terrain.refresh_sectors(player.position,camera_overview)
	var now_depth: float=terrain.depth(player.position.x,player.position.z)
	var ground:=base_height(player.position.x,player.position.z)
	if body_actions.state=="" and now_depth<.45 and old.y-ground>.24:
		body_actions.enter("fall",.4)
		body_actions.vertical_speed=0.0
	if body_actions.airborne():
		var dy: float=body_actions.gravity_step(dt)
		var next_y: float=player.position.y+dy
		if now_depth>1.1 and next_y<=ground:
			player.position.y=ground
			body_actions.reset()
		elif dy<=0.0 and next_y<=ground:
			player.position.y=ground
			body_actions.land()
		else:
			var hit=player.move_and_collide(Vector3(0,dy,0))
			if hit!=null:
				if dy>0.0:
					body_actions.enter("fall",.4)
					body_actions.vertical_speed=0.0
				else: body_actions.land()
	elif body_actions.state=="dive":
		if now_depth>1.1:
			player.position.y=maxf(terrain.height(player.position.x,player.position.z)+.12,ground-.48*sin(body_actions.progress()*PI))
		else:
			player.position.y=ground
			if body_actions.elapsed>.32: body_actions.reset()
	else:
		player.position.y=ground
	if continent.scheduler.home_active():
		for home in society.houses: Geo.update_house_occlusion(home,player.position)
	if water_motion_enabled and now_depth>1.1 and body_actions.state=="":
		player.position.y+=terrain.wave_lift(player.position.x,player.position.z,world_time,storm)
	if action=="":
		player.activity=body_actions.state if body_actions.state!="" else ("swim" if now_depth>1.1 else "idle")
	player.pose_progress=body_actions.progress()
	if body_actions.state=="fight" and not body_actions.struck and body_actions.elapsed>=.18:
		body_actions.struck=true
		resolve_punch()
	var traveled=Vector2(player.position.x-old.x,player.position.z-old.z).length()
	wake_strength=lerpf(wake_strength,clampf(traveled/maxf(sim_dt,.001),0.0,1.0)*smoothstep(.12,.7,now_depth),1.0-exp(-sim_dt*6.0))
	player.animate(sim_dt,traveled,run)
	update_action(sim_dt)
	mass_metrics.record("player_world",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	forest.simulate(sim_dt)
	if continent.scheduler.home_active(): society.simulate(sim_dt,clock/60.,player.position,storm,npc_visual_radius()+12.0,camera_overview)
	else: processing_manager.begin_tick()
	mass_metrics.record("residents",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	weather.update(sim_dt,sim_dt,day,clock,terrain,seed_value)
	update_ground_rain()
	update_fog(dt)
	update_aquatic_ecosystem(sim_dt,dt)

	update_atmosphere()
	update_character_weather(sim_dt,clampf(solar_energy,.12,1.0))
	landscape_effects.sync(dt, world_time, player.position, solar_energy, rain_amount, storm, temperature(), clock / 60.0, camera_overview)
	wind.update(world_time,storm)
	ground_cover.update_motion(old,player.position,world_time,wind.velocity)
	flora.update_motion(player.position,wind.velocity,world_time)
	mass_metrics.record("environment",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	forest.update_visible(player.position)
	building_district.refresh(player.position,detail_radius,camera_overview)
	continent.tick(player.position,dt,camera_overview,clock/60.0,clampf(solar_energy,.12,1.0))
	mass_metrics.record("streaming",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	flora.visible = not camera_overview
	if flora.visible: flora.refresh(player.position)
	sun_shafts.sync(dt,world_time,player.position,solar_direction,sun.light_color,solar_energy,fog_strength,storm,shaft_mode,camera_overview,detail_radius)
	local_lights.sync(dt,world_time,player.position,player.facing,solar_energy,rain_amount,storm,local_light_mode,torch_enabled,camera_overview,shadow_mode==2)
	contact_ao.sync(dt,contact_ao_enabled and not camera_overview,player.position,terrain,forest,society)
	ground_cover.update_light(solar_direction if solar_energy>moon_energy else moon_direction,
		sun.light_color,maxf(solar_energy,moon_energy) if leaf_transmission else 0.0)
	var canopy_dt: float=processing_manager.periodic_due("canopy",dt,1.0/30.0,.10)
	if canopy_dt>0.0:
		processing_manager.begin_lane("canopy",1,0)
		processing_manager.take("canopy")
		forest.apply_wind(canopy_dt,wind.velocity)
		processing_manager.end_lane("canopy")
	ground_cover.refresh(player.position,camera_overview,forest.season)
	leaf_drift.simulate(dt,sim_dt,world_time,storm,rain_amount,forest.season,player.position,leaf_mode,camera_overview,detail_radius)
	aquatic.refresh(player.position,camera_overview,aquatic_enabled,detail_radius)
	aquatic.set_weather(world_time,storm)
	cascade.simulate(world_time,storm,player.position,cascades_enabled,camera_overview,clampf(sun.light_energy,.12,1.0),water_quality)
	debris.simulate(sim_dt,world_time,storm,player.position,camera_overview)
	fish_ecology.render_near(player.position,dt,world_time,fish_visuals_enabled,camera_overview,detail_radius)
	update_camera(dt)
	update_outline()
	reflection.sync(camera,player.position,dt,reflections_enabled and not (fog_culling and fog_strength>.72),camera_overview,atmosphere)
	if continent.scheduler.home_active(): society.sync_visuals(player.position,npc_visual_radius(),camera_overview)
	ui_timer+=dt
	if ui_timer>.25:
		ui_timer=0.
		update_discoveries()
	var hud_dt: float=processing_manager.periodic_due("hud",dt,.25,.25)
	if hud_dt>0.0:
		processing_manager.begin_lane("hud",1,0)
		processing_manager.take("hud")
		update_hud()
		processing_manager.end_lane("hud")
	mass_metrics.record("presentation",Time.get_ticks_usec()-stage_start)
	mass_metrics.record("physics_tick",Time.get_ticks_usec()-tick_start)

func update_ground_rain() -> void:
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
	if continent.scheduler.home_active(): society.update_character_weather(dt,rain_amount,temp,t,pos,detail,daylight,npc_visual_radius()+12.0,camera_overview)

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
	atmosphere.fog_density=clampf(fog_strength*.58,0.0,.82) if fog_mode==1 else clampf(fog_strength,0.0,.90)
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
	forest.set_detail_range(tree_radius)
	flora.set_radius(mini(6,maxi(3,ceili(detail_radius/11.0))))
	ground_cover.set_detail(fog_strength,fog_culling and not camera_overview)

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
	sun.directional_shadow_max_distance=100.0 if shadow_mode<2 else 180.0
	sun.directional_shadow_fade_start=.90
	sun.directional_shadow_split_1=.58
	sun.directional_shadow_blend_splits=false
	sun.shadow_bias=.08
	sun.shadow_normal_bias=.7
	sun.shadow_enabled=shadow_mode>0 and not camera_overview and maxf(solar_energy,moon_energy)>.035
	if is_instance_valid(society) and society.vat_enabled and is_instance_valid(society.vat):
		society.vat.set_shadow_mode(shadow_mode==2)

func update_atmosphere() -> void:
	sky.update(day,clock,storm,moon_enabled)
	var day_light := sky.daylight
	IllustratedLighting.update_lighting(day_light,storm,rain_amount)
	var horizon := sky.horizon
	var zenith := sky.zenith
	var sunlight := sky.sunlight
	if atmosphere:
		atmosphere.background_color=horizon
		var ambient=Color(.36,.43,.62).lerp(Color(.80,.86,.84),day_light).lerp(Color(.58,.63,.70),storm*.45)
		if indirect_enabled:
			var ground: Color=terrain.ground_color(player.position.x,player.position.z)
			ambient=ambient.lerp(ground.lerp(ambient,.45),day_light*.30*(1.0-storm*.55))
		atmosphere.ambient_light_color=ambient
		atmosphere.ambient_light_energy=lerpf(.23,.53 if shadow_mode>0 and not camera_overview else .65,day_light)
		atmosphere.fog_light_color=horizon.lerp(Color(.68,.75,.80)*lerpf(.27,1.0,day_light),.38)
	# Reuse one directional light: one set of shadow maps, no simultaneous
	# sun and moon shadow passes.
	var moon_active=moon_energy>solar_energy
	var active_direction=moon_direction if moon_active else solar_direction
	sun.look_at(sun.global_position-active_direction,Vector3.UP)
	sun.light_color=Color(.55,.70,1.0) if moon_active else sunlight
	sun.light_energy=moon_energy if moon_active else solar_energy
	sun.shadow_enabled=shadow_mode>0 and not camera_overview and maxf(solar_energy,moon_energy)>.035
	sun.shadow_opacity=lerpf(.88,.34,storm)
	sun.shadow_blur=lerpf(.25,.65,storm)
	if terrain.water_material:
		var mat: ShaderMaterial=terrain.water_material
		mat.set_shader_parameter("world_time",fmod(world_time,8192.0))
		mat.set_shader_parameter("storm",storm)
		mat.set_shader_parameter("rain_amount",rain_amount)
		mat.set_shader_parameter("sediment_load",terrain.sediment_load)
		mat.set_shader_parameter("wake_position",player.position)
		mat.set_shader_parameter("wake_strength",wake_strength)
		mat.set_shader_parameter("daylight",day_light)
		mat.set_shader_parameter("sun_direction",solar_direction)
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
		ground_cover.invalidate()
		flora.invalidate()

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
			ground_cover.invalidate()
			flora.invalidate()
			forest.last_cell=Vector2i(-999,-999)
	if fish_refresh_clock>=5.0 and fish_ecology.habitat_revision!=terrain.water_revision and fish_ecology.habitat_refresh_row<0:
		fish_refresh_clock=0.0
		fish_ecology.begin_habitat_refresh()
	fish_ecology.step_habitat_refresh()

func rainfall() -> float:
	return weather.rainfall(day)

func temperature() -> float:
	return weather.temperature(day)

func begin_body_action(kind: String) -> void:
	if paused or menu_open or camera_overview or village_panel.visible or action!="" or body_actions.state!="": return
	if is_instance_valid(building_catalog) and building_catalog.visible: return
	if is_instance_valid(continent_dialog) and continent_dialog.visible: return
	var depth: float=terrain.depth(player.position.x,player.position.z)
	match kind:
		"jump":
			if depth>.45: return
			body_actions.jump()
		"dive":
			var ahead: Vector3=player.position+player.facing*1.5
			if depth<=1.1 and terrain.depth(ahead.x,ahead.z)<=1.1:
				status.text="Aproxime-se de água profunda."
				return
			body_actions.enter("dive",.80,player.facing)
		"fight":
			if depth>.45: return
			body_actions.enter("fight",.48,player.facing)

func resolve_punch() -> void:
	var nearest: Dictionary={}
	var best:=1.35
	for p in society.people:
		if not p.alive or p.age<18.0 or not is_instance_valid(p.actor): continue
		var delta: Vector3=p.actor.global_position-player.global_position
		if absf(delta.y)>.75: continue
		delta.y=0.0
		var distance:=delta.length()
		if distance<.01 or distance>=best or delta.normalized().dot(body_actions.direction)<.60: continue
		var query:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP*.8,p.actor.global_position+Vector3.UP*.8,1)
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): continue
		best=distance
		nearest=p
	if nearest.is_empty():
		status.text="Golpe no ar."
		return
	nearest.energy=maxf(0.0,float(nearest.energy)-5.0)
	nearest.actor.react("hurt",.55)
	nearest.actor.orient(player.position-nearest.actor.position)
	society.sandbox.remember(nearest,"Fui agredido pelo jogador.",-2)
	nearest.task="avoid_player"
	nearest.decision_wait=1.0
	status.text="Golpe atingiu %s." % nearest.name

func begin_action(kind: String) -> void:
	if body_actions.state!="": return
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
		action_target=flora.nearby(player.position)
		if action_target.is_empty():
			var plant: Dictionary = flora.nearby(player.position,false)
			status.text="Aproxime-se de uma planta ou pedra." if plant.is_empty() else "%s ainda não está pronto para colher." % plant.kind
			return
		player.orient(action_target.point-player.position)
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
		var crop: String = flora.collect(action_target)
		if not crop.is_empty(): add_item(crop)
		else: status.text="O recurso já não está disponível."
	action=""
	player.activity="idle"

func advance_day() -> void:
	refresh_simulation_activity()
	day += 1
	flora.daily(day)
	var nature_scope: Variant=null
	if is_instance_valid(continent): nature_scope=continent.scheduler.activation.active_sectors
	forest.daily(day, rainfall(), temperature(),nature_scope)
	fish_ecology.daily(day, temperature(), rainfall(), terrain.sediment_load,nature_scope)
	if not is_instance_valid(continent) or continent.scheduler.home_active(): society.daily(day, rainfall(), temperature())
	salina.daily()
	if is_instance_valid(continent):
		var main: Dictionary={}
		if continent.scheduler.home_active():
			var live: int=society.people.filter(func(p): return p.alive).size()
			var workers: int=society.people.filter(func(p): return p.alive and p.age>=18 and p.age<65 and p.health>40).size()
			main={"live":live,"workers":workers,"houses":society.houses.size(),"food":society.food}
		continent.advance_day(day,rainfall(),temperature(),main)
		if continent.scheduler.home_active():
			society.food+=continent.ecosystem.claim_home(day)
			continent.chronicles.capture_home(society,day)
		refresh_entity_registry()

func refresh_entity_registry() -> void:
	if not is_instance_valid(continent): return
	entity_registry.rebuild(society.people,continent.regions,continent.ecosystem.habitats,forest.records)
	if not entity_registry.collisions.is_empty(): push_warning("Duplicate entity identities: "+str(entity_registry.collisions))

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
	if salina.nearby(player.position,8.0):
		place = RegionalRoute.NAME
	elif player.position.distance_to(society.center) < 30.0:
		place = "Vila"
	elif terrain.cascade_start != Vector2.ZERO and location.distance_to(terrain.cascade_start) < 28.0:
		place = "Cachoeira"
	elif location.distance_to(terrain.lake) < 62.0:
		place = "Lago"
	elif player.position.z > 960:
		place = "Costa"
	if is_instance_valid(continent):
		var remote: Dictionary=continent.nearby(player.position)
		if not remote.is_empty(): place=remote.name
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
		"Vila · %d moedas · %d toras na mochila" % [village.coins, bag.get("Madeira", 0)],
		"Estoque · %d toras · %d tábuas · %d frescas · %d conservas" % [society.timber,society.economy.planks,floori(society.food),society.economy.farm.preserved],
		salina.directions(player.position),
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
		lines.append("Decisão: " + person.get("decision_reason","Ainda estou decidindo o que fazer."))
		lines.append("Fome %d%% · Energia %d%%" % [roundi(person.hunger),roundi(person.energy)])
		lines.append(preload("res://scripts/economy/finance.gd").summary(person))
		var life_data: Dictionary=person.get("life",{})
		if not life_data.is_empty():
			lines.append("Social %d%% · Lazer %d%% · Estresse %d%%" % [roundi(life_data.social),roundi(life_data.leisure),roundi(life_data.stress)])
			village_button("Conhecer história e objetivos",show_life_profile.bind(person))
		var mentor: int = person.get("mentor",-1)
		if mentor>=0:
			lines.append("Aprendiz de %s · %d dias" % [society.people[mentor].name,person.apprentice_days])
		var skills: Dictionary = person.get("trade_skills",{})
		var progress: Array[String] = []
		for skill in skills:
			progress.append("%s %d" % [skill.capitalize(),roundi(skills[skill])])
		if not progress.is_empty(): lines.append("Ofícios · " + " · ".join(progress))
		for experience in person.get("experiences",[]).slice(-4):
			lines.append("  • " + SocialMemory.describe(experience,society.people))
		for memory in person.memory.slice(-3):
			lines.append("  • " + memory)
		village_button("Conversar", village.talk.bind(person))
		if person.age >= 18:
			village_button("Convidar para um encontro", village.flirt.bind(person))
			village_button("Ameaçar", village.threaten.bind(person))
		if person.career == "desempregado":
			village_button("Oferecer emprego · 8 moedas", village.hire.bind(person))
	if is_instance_valid(house):
		lines.append("Casa próxima · %s" % ("sua propriedade" if house.get_meta("player_owned", false) else "à venda"))
		lines.append("%s · qualidade %d%%" % [house.get_meta("style","Casa"),roundi(house.get_meta("build_quality",70.0))])
		var owner: int = house.get_meta("owner_id",-1)
		if owner>=0: lines.append("Proprietário: " + str(society.people[owner].name))
		if house.get_meta("player_owned", false):
			var tenant: int = house.get_meta("tenant",-1)
			if tenant>=0: lines.append("Inquilino: " + str(society.people[tenant].name))
			village_button("Ajustar aluguel · %d moedas/dia" % house.get_meta("rent_rate",village.RENT),village.cycle_rent.bind(house))
			village_button("Morar nesta casa", village.settle.bind(house))
			if not person.is_empty():
				village_button("Alugar à família próxima", village.rent.bind(house, person))
			if house.get_meta("player_home", false):
				village_button("Descansar até amanhã", rest_at_home.bind(house))
				if village.partner >= 0:
					village_button("Adotar uma criança", village.adopt.bind(house))
		else:
			village_button("Comprar casa · %d moedas" % village.HOUSE_PRICE, village.buy.bind(house))
	var economy = society.economy
	if is_instance_valid(continent):
		lines.append("Território: "+continent.label(continent.territory_at(player.position)))
		var remote: Dictionary=continent.nearby(player.position)
		if not remote.is_empty(): village_button("Conhecer "+str(remote.name),show_remote_region.bind(remote.id))
	village_button("Economia da vila · preços e negócios",show_economy_report)
	if economy.nearby(player.position,society.center,16.0):
		lines.append("Conselho · " + society.council.report)
		if society.council.vote_day>=0:
			lines.append("Votação marcada para o dia %d." % (society.council.vote_day+1))
		else:
			village_button("Propor conservas ao conselho",society.council.propose.bind("food",day))
			village_button("Propor prioridade às moradias",society.council.propose.bind("homes",day))
	if economy.nearby(player.position,economy.field_position):
		lines.append(economy.field_label())
		for crop in FarmCycle.CROPS:
			if economy.farm.suitability(crop,day):
				village_button("Escolher plantio: " + crop,economy.farm.choose.bind(crop,day))
	if salina.nearby(player.position):
		village_button("Comprar sal · 3 moedas",salina.buy_salt.bind(bag,village,player.position))
		village_button("Vender tora · 6 moedas",salina.sell_log.bind(bag,village,player.position))
	if economy.nearby(player.position,economy.depot_position):
		village_button("Entregar tora ao depósito", deliver_wood)
	if economy.nearby(player.position,economy.granary_position):
		lines.append("Sal no celeiro: %d · na mochila: %d" % [economy.farm.salt,bag.get("Sal",0)])
		village_button("Conservar 4 porções com sal",economy.farm.conserve.bind(economy,bag))
		if int(bag.get("Sal",0))>0:
			village_button("Doar 1 sal ao celeiro",donate_salt)
		if Flora.FRUITS.keys().any(func(crop): return int(bag.get(crop,0))>0):
			village_button("Entregar frutas ao celeiro", deliver_fruit)
		if FishEcology.SPECIES.any(func(fish): return int(bag.get(fish,0))>0):
			village_button("Entregar peixes ao celeiro", donate_fish)
	for style in Geo.HOUSE_STYLES.size():
		village_button("Encomendar %s · %d tábuas" % [Geo.HOUSE_STYLES[style], village.BUILD_BOARDS], village.build.bind(player.position, style))
	village_description.text = "
".join(lines)

func donate_salt() -> String:
	if int(bag.get("Sal",0))<1: return "Você ainda não tem sal."
	if not society.economy.dry(society.economy.granary_position): return "O celeiro está alagado."
	bag["Sal"] -= 1
	society.economy.farm.salt += 1
	return "Sal guardado para o próximo lote de conservas do conselho."

func deliver_fruit() -> String:
	if not society.economy.nearby(player.position,society.economy.granary_position) or not society.economy.dry(society.economy.granary_position):
		return "Leve as frutas até o celeiro quando a entrada estiver seca."
	var portions := 0
	for crop in Flora.FRUITS:
		portions += int(bag.get(crop,0))
		bag.erase(crop)
	if portions==0: return "Você ainda não colheu frutas."
	society.food += portions
	society.sandbox.spread(player.position,"ajuda","O jogador abasteceu a vila com frutas.",16.0)
	return "Você entregou frutas à vila. Porções: %d." % portions

func deliver_wood() -> String:
	if not society.economy.nearby(player.position,society.depot()) or not society.economy.dry(society.depot()):
		return "Leve a tora até o depósito quando a entrada estiver seca."
	if int(bag.get("Madeira", 0)) < 1:
		return "Corte uma árvore com C, espere cair e recolha a madeira com E."
	bag["Madeira"] -= 1
	society.timber += 1
	var payment := mini(society.commerce.market.quote("wood"),floori(society.treasury))
	if payment>0: society.commerce.ledger.transfer(society,society.commerce.shops,-1,-2,payment,"madeira do jogador")
	var observed: int = society.sandbox.spread(player.position, "ajuda", "O jogador entregou madeira à vila.", 16.0)
	return "Tora entregue. Você recebeu %d moedas. Testemunhas: %d." % [payment,observed]

func add_item(item: String) -> void:
	bag[item]=int(bag.get(item,0))+1
	status.text="+1 "+item

func update_hud() -> void:
	var live=0
	for p in society.people:
		if p.alive: live+=1
	hud.text="Ano %d · Dia %d · %s  %02d:%02d\n%d°C · Habitantes %d · Cortes %d" % [floori(day/360.)+1,day%360+1,WeatherCycle.SEASON_NAMES[WeatherCycle.season(day)],floori(clock/60.),floori(fmod(clock,60.)),int(temperature()),live,forest.harvested]
	if is_instance_valid(continent):
		hud.text+="\n"+continent.label(continent.territory_at(player.position))+" · Continente: %d vivos" % (live+continent.scheduler.count(continent.regions))
	var weather_label := "Sem precipitação"
	if rain_amount > 0.12:
		weather_label = "Neve" if landscape_effects.snowfall >= 0.5 else "Chuva"
	hud.text += "\n" + weather_label + " · Solo %d%% úmido" % roundi(soil_wetness * 100.0)
	hud.text+=" · Acúmulo %d%%" % roundi(puddle_storage*100.0)
	hud.text+="\nJogador %d%% molhado" % roundi(player.wetness*100.0)
	hud.text+=" · Maré %+.2f m · Água interior %+.2f m" % [terrain.tide_offset,terrain.water_offset]
	hud.text+="\nCasas alagadas %d · Ruínas %d · Troncos %d" % [society.flooded_houses,society.ruined_houses,debris.records.size()]
	hud.text+="\nPeixes ~%d · Capturas %d · Turbidez %d%%" % [fish_ecology.total_population,fish_ecology.total_caught,roundi(terrain.sediment_load*100.0)]
	hud.text+="\nNeblina %d%% · Alcance %.0f m · Grama %d · Árvores %d" % [roundi(fog_strength*100.0),detail_radius,ground_cover.visible_blades(),forest.shown.size()]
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
	inventory_label.text="Mochila: "+(", ".join(items) if not items.is_empty() else "vazia")+"\nCeleiro %.0f · Água %.0f · Toras %d · Tábuas %d\nNascimentos %d · Falecimentos %d" % [society.food,society.water,society.timber,society.economy.planks,society.births,society.deaths]
	inventory_label.text+="\nPesca da comunidade: %d · Oxigênio %.0f%%" % [society.community_fish,fish_ecology.oxygen_index*100.0]

func save_game() -> void:
	var result := WorldSave.SaveFile.write(WorldSave.snapshot(self))
	toggle_menu()
	status.text = "Partida salva." if result==OK else "Falha ao salvar: " + error_string(result)

func load_game() -> void:
	var saved := WorldSave.read()
	if saved.is_empty():
		toggle_menu()
		status.text = "Nenhuma partida válida para carregar."
		return
	WorldSave.pending = saved
	var result := get_tree().reload_current_scene()
	if result!=OK:
		WorldSave.pending = {}
		toggle_menu()
		status.text = "Falha ao carregar: " + error_string(result)

func button(parent: Control,title: String,callback: Callable) -> Button:
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(104,46)
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func create_pixel_world() -> void:
	pixel_layer=CanvasLayer.new()
	pixel_layer.layer=0
	add_child(pixel_layer)
	var screen:=ColorRect.new()
	pixel_layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pixel_material=ShaderMaterial.new()
	pixel_material.shader=preload("res://shaders/pixel_world.gdshader")
	pixel_material.set_shader_parameter("virtual_height",pixel_resolution)
	screen.material=pixel_material

func create_ui() -> void:
	var canvas=CanvasLayer.new()
	canvas.layer=1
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
	button(right,"Pular [Espaço]",func(): begin_body_action("jump"))
	button(right,"Mergulhar [Q]",func(): begin_body_action("dive"))
	button(right,"Brigar [R]",func(): begin_body_action("fight"))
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
	button(box,"Salvar partida",save_game)
	button(box,"Carregar partida",load_game)
	button(box,"Pausar / retomar",func(): paused=not paused)
	button(box,"Tempo 1× / 2× / 4× / 8×",func(): rate=1. if rate>=8. else rate*2.)
	button(box,"Explorar / mapa",func(): camera_overview=not camera_overview; terrain.refresh_sectors(player.position,camera_overview))
	button(box,"Mapa político do continente",show_continent_map)
	button(box,"Ecossistema · fauna e criação",show_ecosystem)
	button(box,"Crônicas do mundo · história e famílias",show_world_chronicles)
	button(box,"Simulação adaptativa · notícias",show_adaptive_simulation)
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
	cel_option.add_item("Iluminação: pixel base",0)
	cel_option.add_item("Iluminação: anime suave",1)
	cel_option.add_item("Iluminação: anime marcada",2)
	cel_option.select(cel_mode)
	cel_option.item_selected.connect(set_cel_style)
	box.add_child(cel_option)
	var pixel_option:=OptionButton.new()
	pixel_option.add_item("Pixel: fino (480 linhas)",0)
	pixel_option.add_item("Pixel: padrão (360 linhas)",1)
	pixel_option.add_item("Pixel: clássico (240 linhas)",2)
	pixel_option.select(1)
	pixel_option.item_selected.connect(func(index: int):
		pixel_resolution=float([480,360,240][index])
		pixel_material.set_shader_parameter("virtual_height",pixel_resolution)
	)
	box.add_child(pixel_option)
	var house_option:=OptionButton.new()
	house_option.add_item("Casas: volume pixel-art",0)
	house_option.add_item("Casas: ilustrações originais",1)
	house_option.select(0)
	house_option.item_selected.connect(func(index: int):
		Geo.geometry_houses=index==0
		for home in society.houses: Geo.show_house_phase(home,int(home.get_meta("phase",3)))
	)
	box.add_child(house_option)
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
	button(box,"Doar peixes no celeiro",func(): status.text = donate_fish())
	button(box,"Catálogo de construções",func(): building_catalog.popup_centered())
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
	var catalog := BuildingCatalog.new()
	root.add_child(catalog)
	catalog.setup(building_district)
	catalog.visit_requested.connect(visit_building)
	building_catalog=catalog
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
func donate_fish() -> String:
	if not society.economy.nearby(player.position,society.economy.granary_position) or not society.economy.dry(society.economy.granary_position):
		return "Leve os peixes até o celeiro quando a entrada estiver seca."
	var donated=0
	for species in FishEcology.SPECIES:
		var count: int=int(bag.get(species,0))
		if count<=0: continue
		donated+=count
		bag.erase(species)
	if donated>0:
		society.food+=float(donated)*2.0
		society.sandbox.spread(player.position, "ajuda", "O jogador doou peixes.", 16.0)
		return "Doação: %d peixes ao celeiro." % donated
	return "Nenhum peixe na mochila."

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
	ground_cover.invalidate()
	flora.invalidate()
	status.text="Cascata do rio."

func visit_building(id: String) -> void:
	var target := building_district.destination(id)
	if not target.is_finite():
		status.text="Sem entrada seca para este modelo. Confira as texturas e o catálogo."
		building_catalog.hide()
		return
	building_catalog.hide()
	if menu_open: toggle_menu()
	player.position=target
	ground_cover.invalidate()
	flora.invalidate()
	building_district.refresh(player.position,detail_radius,camera_overview)
	status.text="Distrito de demonstração de construções."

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
		ground_cover.invalidate()
		flora.invalidate()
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
			KEY_SPACE: begin_body_action("jump")
			KEY_Q: begin_body_action("dive")
			KEY_R: begin_body_action("fight")
			KEY_I,KEY_ESCAPE: toggle_menu()
			KEY_V: toggle_village()

func show_life_profile(person: Dictionary) -> String:
	var dialog:=AcceptDialog.new()
	add_child(dialog)
	dialog.title="História de "+person.name
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(430,310)
	dialog.add_child(scroll)
	var info:=Label.new()
	info.custom_minimum_size.x=410
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	society.family.refresh(society)
	info.text=society.life.describe(person)+"\n\nFamília e formação\n"+society.family.describe(person,society)
	scroll.add_child(info)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(460,360))
	return "História de "+person.name

func show_economy_report() -> String:
	var dialog:=AcceptDialog.new()
	add_child(dialog)
	dialog.title="Economia da vila"
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(440,280)
	dialog.add_child(scroll)
	var label:=Label.new()
	label.custom_minimum_size.x=420
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text=society.commerce.report(society)
	scroll.add_child(label)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(470,330))
	return "Mercado local"

func show_continent_map() -> void:
	if not is_instance_valid(continent): return
	if is_instance_valid(continent_dialog): continent_dialog.free()
	continent_dialog=AcceptDialog.new()
	add_child(continent_dialog)
	continent_dialog.title="Territórios e povos"
	var box:=VBoxContainer.new()
	continent_dialog.add_child(box)
	var map:=ContinentMap.new()
	map.engine=continent
	map.observer=player.position
	map.main_population=society.people.filter(func(p): return p.alive).size()
	box.add_child(map)
	var note:=Label.new()
	note.text="Ponto branco: jogador · rotas vermelhas: embargo\nConfederações compartilham cor; limites são geográficos."
	box.add_child(note)
	for r in continent.regions.values():
		var b:=Button.new()
		b.text="%s · %d habitantes" % [r.name,continent.population(r)]
		b.pressed.connect(func(): show_remote_region(r.id))
		box.add_child(b)
	continent_dialog.popup_centered(Vector2i(460,560))

func show_remote_region(id: String) -> String:
	if not continent.regions.has(id): return "Território indisponível."
	var dialog:=AcceptDialog.new()
	add_child(dialog)
	dialog.title=continent.label(id)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(460,350)
	dialog.add_child(scroll)
	var label:=Label.new()
	label.custom_minimum_size.x=435
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text=continent.report(continent.regions[id])
	scroll.add_child(label)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(480,400))
	return continent.label(id)

func show_ecosystem() -> void:
	if not is_instance_valid(continent): return
	if is_instance_valid(continent_dialog): continent_dialog.free()
	continent_dialog=AcceptDialog.new()
	add_child(continent_dialog)
	continent_dialog.title="Ecossistema vivo"
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(450,380)
	continent_dialog.add_child(scroll)
	var label:=Label.new()
	label.custom_minimum_size.x=425
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text=continent.ecosystem.report()
	scroll.add_child(label)
	continent_dialog.popup_centered(Vector2i(480,430))

func show_world_chronicles() -> void:
	if not is_instance_valid(continent): return
	if is_instance_valid(continent_dialog): continent_dialog.free()
	continent_dialog=AcceptDialog.new()
	add_child(continent_dialog)
	continent_dialog.title="Crônicas do mundo"
	var browser=preload("res://scripts/chronicles/browser.gd").new()
	continent_dialog.add_child(browser)
	browser.setup(continent,society)
	continent_dialog.popup_centered(Vector2i(580,460))

func refresh_simulation_activity(force: bool=true) -> void:
	if not is_instance_valid(continent): return
	var was_active: bool=continent.scheduler.home_active()
	continent.scheduler.update(player.position,continent,day,force)
	if was_active and not continent.scheduler.home_active():
		for home in society.houses: Geo.update_house_occlusion(home,player.position)
		society.sync_visuals(player.position,0.0,true)
		society.life.execution_debt.clear()
		society.life.weather_debt.clear()
	if continent.scheduler.home_active() and society.day<day:
		preload("res://scripts/life/relationships.gd").decay(society,day)
		preload("res://scripts/adaptive/hibernation.gd").residents(society.people,day-society.day,day)
		society.day=day
		society.life.initialized=false
		continent.chronicles.capture_home(society,day)

func show_adaptive_simulation() -> void:
	if not is_instance_valid(continent): return
	if is_instance_valid(continent_dialog): continent_dialog.free()
	continent_dialog=AcceptDialog.new()
	add_child(continent_dialog)
	continent_dialog.title="Simulação adaptativa"
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(470,350)
	continent_dialog.add_child(scroll)
	var label:=Label.new()
	label.custom_minimum_size.x=445
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.text=entity_registry.report()+"\n"+processing_manager.report()+"\n"+mass_metrics.report()+"\nDecisões: %d · tarefas físicas: %d · virtuais: %d · limite de decisões: %d µs\n\n" % [society.life.last_decisions,society.life.last_physical_steps,society.life.last_virtual_steps,society.life.decision_time_budget_usec]+continent.scheduler.report(continent)
	scroll.add_child(label)
	continent_dialog.popup_centered(Vector2i(490,400))
