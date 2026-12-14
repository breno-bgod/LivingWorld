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
const Campaign = preload("res://scripts/frontier/campaign.gd")
const CampaignPanel = preload("res://scripts/frontier/panel.gd")
var campaign: Campaign
var frontier_spawn := Vector2.ZERO
const WorldSave = preload("res://scripts/world_save.gd")
const Terrain = preload("res://scripts/terrain.gd")
const ContinentalEngine=preload("res://scripts/continent/engine.gd")
const ContinentMap=preload("res://scripts/continent/map_view.gd")
const Exploration = preload("res://scripts/exploration.gd")
const ExpeditionUI = preload("res://scripts/ui/expedition_ui.gd")
const VillagePanel = preload("res://scripts/ui/village_panel.gd")
const PlayerProfile = preload("res://scripts/life/player_profile.gd")
const PlayerSurvival = preload("res://scripts/player_survival.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const AUTOSAVE_SECONDS := 75.0
var exploration := Exploration.new()
var expedition_ui: ExpeditionUI
var autosave_clock := 0.0
var closing_game := false
var continent: ContinentalEngine
var continent_dialog: AcceptDialog
const Forest = preload("res://scripts/trees.gd")
const Actor = preload("res://scripts/actor.gd")
const Society = preload("res://scripts/society.gd")
const CameraObserver = preload("res://scripts/camera_observer.gd")
const Regions = preload("res://scripts/regions.gd")
const Quests = preload("res://scripts/quests.gd")
const Tutorial = preload("res://scripts/tutorial.gd")
const ExplorationZones = preload("res://scripts/exploration_zones.gd")
const Tiger = preload("res://scripts/ecosystem/tiger.gd")
const AnimalCombat = preload("res://scripts/ecosystem/combat.gd")
const Taming = preload("res://scripts/ecosystem/taming.gd")
const Cave = preload("res://scripts/cave.gd")
const Races = preload("res://scripts/life/races.gd")
const Knowledge = preload("res://scripts/life/knowledge.gd")
const Geo = preload("res://scripts/geometry.gd")
const BuildingDistrict = preload("res://scripts/building_district.gd")
const BuildingCatalog = preload("res://scripts/building_catalog.gd")
const GroundCover = preload("res://scripts/ground_cover.gd")
const WindField = preload("res://scripts/wind_field.gd")
const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const SkyCycle = preload("res://scripts/sky_cycle.gd")
const Flora = preload("res://scripts/flora.gd")
const ForestClusters = preload("res://scripts/forest_clusters.gd")
const VillagePaving = preload("res://scripts/village_paving.gd")
const Settlement = preload("res://scripts/settlement.gd")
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
@export var skinned_characters := true
@export var pixel_characters: bool = true
# Fase 8 (Fase 2): 2ª vila DESLIGADA por padrão. O centro (682, 423)
# não foi verificado no editor — pode estar em água ou morro.
# Ligue no inspetor só depois de confirmar o terreno no Godot.
@export var second_village_enabled: bool = false
var terrain
var forest
const InventoryItems = preload("res://scripts/inventory/item_catalog.gd")
var survival := PlayerSurvival.new()
var character_profile := PlayerProfile.blank()
var character_practice: Dictionary = {}
var player
var society
var society2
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
var torch_toggle: CheckButton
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
var forest_clusters := ForestClusters.new()
var village_paving := VillagePaving.new()
var _paving_houses := -1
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
var hud: Label
var show_simulation_telemetry := false
var status: Label
var panel: PanelContainer
var rotate_prompt: ColorRect
var running = false
var body_actions=preload("res://scripts/animation/body_actions.gd").new()
var action = ""
var action_timer = 0.0
var action_hits = 0
var action_target: Dictionary = {}
var bag: Dictionary = {}
# Fase 9: progresso das 5 missões iniciais (quests.gd, guardado no save).
var quests_state: Dictionary = Quests.initial_state()
# Fase 10: tutorial guiado dos primeiros 2 minutos (tutorial.gd,
# guardado no save). Mira de treino + placa-guia sao primitivas
# criadas por codigo perto do spawn, so enquanto o tutorial dura.
var tutorial_state: Dictionary = Tutorial.initial_state()
var tutorial_dummy: Node3D
var tutorial_signpost: Node3D
var tutorial_lock := false
var last_input_kind := "desktop"
# Fase 9: carcaças com loot à espera de recolha com E. Não vão para o
# save — somem ao carregar (documentado na Fase 9).
var loot_piles: Array = []
var last_danger_level := -1
# Fase 11: exploração — lugares descobertos (save), nós dos lugares
# no mundo e relógio da checagem de zona/descoberta (0,5 s).
var exploration_state: Dictionary = ExplorationZones.initial_state()
# Fase 12: doma e montaria (taming.gd). O estado do jogador fica
# aqui (montaria atual, seguir/esperar, folego da montaria); cada
# animal guarda tamed/nome/progresso na propria ficha do habitat.
var taming_state: Dictionary = Taming.initial_state()
# Fase 14: interior da Gruta Fria (cave.gd). cave_info guarda a
# gruta construida (centro, limites, pontos); cave_inside diz se
# o jogador esta la dentro agora (espelha cave_state["inside"]).
var cave_state: Dictionary = Cave.initial_state()
var cave_info: Dictionary = {}
var cave_inside := false
var cave_chamber := ""
var cave_clock := 0.0
var recent_speed := 0.0
var fell_from_mount := false
var poi_nodes: Dictionary = {}
var exploration_clock := 0.0
var last_zone_id := ""
var night_warned := false
# Fase 9.1: combate estilo Souls. Uma camada de verbos so: teclado,
# mouse, controle e botoes de toque chamam combat_verb() — nunca uma
# implementacao paralela. Stamina e separada da energia de sobrevivencia.
var stamina := 100.0
var stamina_delay := 0.0
var attack_kind := "light"
var attack_contact := 0.18
var blocking := false
var parry_until_msec := 0
var riposte_until_msec := 0
var dodge_direction := Vector3.ZERO
var lock_target: Dictionary = {}
var last_move_vector := Vector2.ZERO
var touch_sprint := false
var loadout := preload("res://scripts/inventory/player_loadout.gd").new()
var furnishings := preload("res://scripts/inventory/furnishings.gd").new()
var ui_timer = 0.0
var camera_overview = false
# Fase 8 (câmera observadora): a simulação olha para o foco da câmera,
# não para o jogador. Com a câmera livre ligada (tecla O), WASD move o
# foco em vez do jogador; O volta ao jogador.
var free_camera_enabled = false
var free_camera_target := Vector3.ZERO
var seed_value = 7241
var rng = RandomNumberGenerator.new()
var zoom = 18.0

var salina := RegionalRoute.new()
var landscape_effects = preload("res://scripts/landscape_effects.gd").new()
var village_panel: VillagePanel
var discoveries: Array[String] = []

func _ready() -> void:
	var resume: Dictionary = WorldSave.pending
	var requested_seed: int = WorldSave.next_campaign_seed
	var requested_profile: Dictionary = WorldSave.next_player_profile
	WorldSave.next_player_profile = {}
	WorldSave.pending = {}
	WorldSave.next_campaign_seed = -1
	var interactive := get_tree().current_scene == self
	if resume.is_empty() and requested_seed < 0 and interactive:
		resume = WorldSave.latest(WorldSave.SaveFile.AUTOSAVE, WorldSave.SaveFile.FRONTIER_AUTOSAVE)
	# P0 (Fase 9): o modo padrão de um jogo novo é a campanha Frontier.
	# Um jogo novo interativo, sem save para retomar e sem semente
	# pedida, sempre começa em Frontier (frontier_start = true aqui).
	# O modo clássico da vila inicial só aparece ao carregar um save
	# sem dados de Frontier. Isso é uma decisão de design, não um
	# acidente — NÃO inverter o padrão sem discutir com o Breno.
	var frontier_start: bool = requested_seed >= 0 or (not resume.is_empty() and resume.data.has("frontier")) or (resume.is_empty() and interactive)
	if not resume.is_empty():
		seed_value = resume.data.seed
		character_profile = resume.data.player.get("profile", PlayerProfile.blank())
		character_practice = resume.data.player.get("practice", {}).duplicate()
	elif PlayerProfile.valid(requested_profile):
		character_profile = requested_profile
		seed_value = requested_seed if requested_seed >= 0 else randi_range(1,999999)
	elif frontier_start:
		seed_value = requested_seed if requested_seed >= 0 else randi_range(1,999999)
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
	terrain.from_zero = frontier_start
	terrain.generate(seed_value)
	# A5.1: plano do assentamento sobre o terreno gerado, antes da
	# floresta/flora (ruas e praça excluem vegetação) e da sociedade
	# (lotes com frente para a rua). Recalculado após restore.
	if not frontier_start:
		terrain.set_settlement(Settlement.plan(terrain, Terrain.VILLAGE, seed_value))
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
	player.ground_sampler = terrain
	player.foot_floor = foot_height
	add_child(player)
	var start: Vector2 = Campaign.beginning(terrain) if frontier_start else Terrain.VILLAGE
	frontier_spawn = start
	player.position=Vector3(start.x,terrain.height(start.x,start.y),start.y)
	# Fase 13: raça antes do setup para o rig nascer com as proporções.
	player.race_id = player_race()
	player.setup(true,25.,Color(PlayerProfile.SHIRTS[character_profile.shirt]),not skinned_characters)
	player.skin = Color(PlayerProfile.SKIN[character_profile.skin])
	if skinned_characters:
		player.enable_skinned(25.0,PlayerProfile.clothing(character_profile),character_profile.body,Color(PlayerProfile.HAIR[character_profile.hair]))
	elif pixel_characters: player.enable_pixel(25.0)
	else: player.enable_wet_visual()
	# Fase 13: raça do jogador (criador ou save antigo = humano).
	player.set_race(player_race())
	stamina = stamina_max()
	player.orient(Vector3(1,0,1))
	society=Society.new()
	add_child(society)
	society.skinned_residents=skinned_characters
	society.pixel_residents=pixel_characters and not skinned_characters
	if frontier_start:
		campaign = Campaign.new()
		add_child(campaign)
		campaign.setup(self)
		society.frontier = campaign
	society.setup(terrain,forest,player.position,seed_value,use_npc_vat)
	society.life.decision_time_budget_usec=maxi(0,decision_time_budget_usec)
	# Fase 8 (Fase 2): 2ª vila, só se second_village_enabled estiver
	# ligado no inspetor (padrão: desligado). Ver spawn_second_village()
	# — o centro (682, 423) ainda não foi verificado no editor.
	if second_village_enabled:
		spawn_second_village()
	processing_manager.budget_usec=maxi(0,optional_cpu_budget_usec)
	society.life.processing_manager=processing_manager
	society.life.virtual_time_budget_usec=maxi(0,virtual_time_budget_usec)
	society.fish_ecology=fish_ecology
	add_child(salina)
	if not frontier_start:
		salina.setup(terrain,society.center)
	add_child(flora)
	flora.setup(terrain,society.center,seed_value,society.houses,scenery_occupies)
	society.ground_flora = flora
	add_child(furnishings)
	furnishings.game = self
	if not resume.is_empty():
		WorldSave.restore(self,resume.data)
		if campaign != null:
			campaign.restore(resume.data.frontier)
		# A5.1: o terreno restaurado pode ser o antigo (save pré-bench);
		# o plano é recalculado sobre ele e a coerência reloca só o
		# impossível, preservando casas, donos e metadados.
		if not frontier_start:
			terrain.set_settlement(Settlement.plan(terrain, Terrain.VILLAGE, seed_value))
			society.plan = terrain.settlement
	terrain.defer_lot_rebuild=false
	terrain.flush_lots()
	if not frontier_start:
		society.apply_settlement_coherence()
	add_child(building_district)
	if not frontier_start:
		building_district.setup(terrain,forest,society.center)
	continent=ContinentalEngine.new()
	continent.visuals.skinned_residents = skinned_characters
	add_child(continent)
	continent.setup(terrain,forest,building_district,society.center,salina,seed_value,day,frontier_start)
	if not resume.is_empty(): continent.restore(resume.data.get("continent",{}))
	if resume.is_empty():
		exploration.restore(terrain, PackedByteArray())
	exploration.explore(player.position)
	setup_exploration_pois()
	setup_cave()
	continent.chronicles.capture_home(society,society.day)
	refresh_entity_registry()
	refresh_simulation_activity()
	terrain.refresh_sectors(observer_position(),camera_overview)
	add_child(landscape_effects)
	landscape_effects.setup(terrain, society.center, seed_value, forest)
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
	# A5: forest volume clusters + village tile paving (derived, unsaved).
	add_child(forest_clusters)
	forest_clusters.setup(terrain,forest,seed_value,scenery_occupies)
	add_child(village_paving)
	village_paving.setup(terrain,seed_value,society)
	_paving_houses = society.houses.size()
	update_fog(0.0,true)
	update_atmosphere()
	reflection=WaterReflection.new()
	add_child(reflection)
	reflection.setup(terrain,atmosphere)
	society.sync_visuals(observer_position(),npc_visual_radius(),camera_overview)
	if second_village_enabled and society2 != null: society2.sync_visuals(observer_position(),npc_visual_radius(),camera_overview)
	create_pixel_world()
	create_ui()
	if get_tree().current_scene == self: get_tree().set_auto_accept_quit(false)
	if not resume.is_empty():
		status.text = "Partida recuperada da cópia de segurança." if resume.backup else "Partida carregada."
	elif campaign != null:
		status.text = "Você chegou sem abrigo. E coleta, H bebe e P abre as obras."
	setup_tutorial()
	update_ground_rain()
	forest.update_visible(player.position)
	flora.visible = not camera_overview
	if flora.visible: flora.refresh(observer_position())
	ground_cover.refresh(observer_position(),camera_overview,forest.season)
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
	var h: float = terrain.height(x,z)
	if (skinned_characters or not pixel_characters) and terrain.depth(x,z) < .04:
		h = SurfaceSupport.area(terrain, Vector2(x,z), Vector2(.18,.18))
	var d=terrain.walking_depth(x,z)
	var y: float=society.walk_height(x,z,h+maxf(0,d-.95)) if is_instance_valid(society) else h+maxf(0,d-.95)
	if campaign != null: y=maxf(y,terrain.bridge_height(x,z))
	if is_instance_valid(continent): y=continent.visuals.walk_height(x,z,y)
	return y

func foot_height(x: float, z: float, ground: float) -> float:
	var height: float = society.foot_height(x, z, ground)
	if campaign != null:
		height = maxf(height,terrain.bridge_height(x,z))
	if is_instance_valid(continent):
		height = continent.visuals.walk_height(x, z, height)
	return height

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

func scenery_occupies(point: Vector2, clearance: float) -> bool:
	if furnishings.occupies(point, clearance):
		return true
	if campaign != null:
		for work in campaign.works.records:
			if work.complete and work.kind not in ["road","bridge"] and point.distance_to(work.a)<1.55+clearance:
				return true
	if society.economy.occupies_plant_spot(point, clearance) or forest.occupies_plant_spot(point, clearance):
		return true
	for home in society.houses:
		var half: Vector2 = home.get_meta("footprint") * .5 + Vector2.ONE * clearance
		var local: Vector3 = home.to_local(Vector3(point.x,home.position.y,point.y))
		if absf(local.x) < half.x and absf(local.z) < half.y:
			return true
	for plot in building_district.plots.values():
		var at: Vector3 = plot.position
		var half: Vector2 = plot.size * .5 + Vector2.ONE * clearance
		if absf(point.x - at.x) < half.x and absf(point.y - at.z) < half.y:
			return true
	return false

# Fase 8: ponto que a simulação e a câmera observam neste frame.
# Sem modo especial é o jogador; visão geral é o centro do mapa;
# câmera livre é o alvo solto (ver scripts/camera_observer.gd).
func observer_position() -> Vector3:
	return CameraObserver.focus_position(player.position, free_camera_enabled, free_camera_target, camera_overview)

func toggle_free_camera() -> void:
	free_camera_enabled = not free_camera_enabled
	if free_camera_enabled:
		free_camera_target = player.position
		status.text = "Câmera livre (tecla O volta ao jogador)."
	else:
		status.text = "Câmera no jogador."

# Fase 8 (Fase 2): 2ª vila (Floresta/Silvas). ATENÇÃO — o centro
# (682, 423) de scripts/regions.gd é uma proposta NÃO verificada no
# editor: pode estar em água, morro ou floresta densa. Confirme no
# Godot (terreno seco e plano, longe da vila inicial) antes de ligar
# second_village_enabled. A 2ª vila usa o ramo de 13 moradores fixos
# + 12 lenhadores, sobrenomes da tribo "floresta", e NÃO é salva no
# save (WorldSave só restaura a vila inicial) — ao carregar, ela
# reaparece do zero com a mesma seed.
func spawn_second_village() -> void:
	var centre2: Vector2 = Regions.second_village_center()
	society2 = Society.new()
	add_child(society2)
	society2.skinned_residents = skinned_characters
	society2.pixel_residents = pixel_characters and not skinned_characters
	society2.tribe_key = "floresta"
	society2.setup(terrain, forest, Vector3(centre2.x, terrain.height(centre2.x, centre2.y), centre2.y), seed_value + 1000, use_npc_vat)
	society2.life.decision_time_budget_usec = maxi(0, decision_time_budget_usec)
	society2.life.processing_manager = processing_manager
	society2.life.virtual_time_budget_usec = maxi(0, virtual_time_budget_usec)
	society2.fish_ecology = fish_ecology
	for i in range(12):
		society2.add_person(rng.randf_range(18.0, 55.0), i % 2, "lenhador")
	for i in range(6, 8):
		society2.build_house(i)
		society2.houses[-1].set_meta("owner_id", i)

func update_camera(dt: float) -> void:
	if free_camera_enabled:
		var move := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if move.length() > 0:
			free_camera_target = CameraObserver.move_free_target(free_camera_target, move.normalized(), dt)
	var target=observer_position()+Vector3(0,.9,0)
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
	if portrait or paused or gameplay_overlay_open(): return
	var tick_start:=Time.get_ticks_usec()
	var stage_start:=tick_start
	var v=input_vector
	if not menu_open:
		var keyboard=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		if keyboard.length()>0: v=keyboard.normalized()
	else: v=Vector2.ZERO
	# Fase 8: com a câmera livre ligada, WASD move o foco da câmera
	# (em update_camera), não o jogador.
	if free_camera_enabled: v=Vector2.ZERO
	last_move_vector = v
	stamina_delay = maxf(0.0, stamina_delay - dt)
	stamina = AnimalCombat.regen_stamina(stamina, dt, stamina_delay, stamina_max())
	_update_lock_on()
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
	var depth: float=terrain.walking_depth(old.x,old.z)
	var run: bool = survival.can_sprint() and stamina > 0.0 and (running or touch_sprint or Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_action_pressed("combat_sprint"))
	var desired=Vector3.ZERO
	if body_actions.state == "dodge":
		desired = dodge_direction * 7.5
	elif v.length()>.1 and not menu_open and action=="" and body_actions.state not in ["trip","land","fight","dive"]:
		var angle=snappedf(atan2(v.y,v.x),PI/4)
		var precise=Vector2(cos(angle),sin(angle))
		var direction=screen_direction(precise)
		# Facing comes from the intended camera-relative direction, not slope correction.
		player.orient(Vector3(precise.x+precise.y,0,-precise.x+precise.y))
		# Fase 13: velocidade a pé da raça (montado usa a do animal).
		var speed=(4.6 if run else 2.0)*minf(v.length(),1.)*(.65 if depth>1.1 else (.82 if depth>.12 else 1.))*(0.35 if blocking else 1.0)*Races.modifier(player_race(), "speed")
		# A5.1: declive desacelera o jogador como os NPCs (ruas do plano
		# ficam <=0,20; penhasco é barrado pelas cercas/colisões).
		var slope_ahead: Vector3 = old + direction * 1.2
		var player_grade: float = (terrain.height(slope_ahead.x, slope_ahead.z) - terrain.height(old.x, old.z)) / 1.2
		speed *= clampf(1.0 - maxf(0.0, player_grade - 0.12) * 1.3 - maxf(0.0, -player_grade - 0.30) * 0.6, 0.5, 1.0)
		if is_mounted():
			# Fase 12: montado, quem corre e o animal. Shift vira
			# galope e drena o folego da montaria, nao o do jogador.
			var mount_kind := String(mounted_animal().animal.get("kind", ""))
			var gallop: bool = run and v.length() > .1
			taming_state["mount_stamina"] = Taming.advance_mount_stamina(mount_kind, float(taming_state.get("mount_stamina", Taming.MOUNT_STAMINA_MAX)), gallop, dt)
			speed = Taming.mount_speed(mount_kind, gallop, float(taming_state["mount_stamina"])) * minf(v.length(), 1.) * (.35 if depth > .45 else 1.0)
			desired = direction * speed
		else:
			if run and v.length() > .1:
				stamina = maxf(0.0, stamina - AnimalCombat.STAMINA_SPRINT_PER_SECOND * dt)
				stamina_delay = AnimalCombat.STAMINA_REGEN_DELAY
			desired=direction*speed*survival.strength()
	if not lock_target.is_empty() and body_actions.state == "":
		player.orient(lock_target_point() - player.position)
	elif tutorial_lock and is_instance_valid(tutorial_dummy) and body_actions.state == "":
		player.orient(tutorial_dummy.position - player.position)
	if water_motion_enabled:
		desired+=terrain.water_current(old.x,old.z,world_time,storm)
	if body_actions.state=="dive":
		desired=body_actions.direction*3.0/rate
	var attempted: float=desired.length()*rate*dt
	player.velocity=desired*rate
	player.move_and_slide()
	var actual:=Vector2(player.position.x-old.x,player.position.z-old.z).length()
	if run and not is_mounted() and depth<.35 and body_actions.state=="" and body_actions.cooldown<=0.0 and attempted>.025 and actual<attempted*.28:
		var hit_wall:=false
		for i in range(player.get_slide_collision_count()):
			var hit=player.get_slide_collision(i)
			if absf(hit.get_normal().y)<.55 and desired.normalized().dot(hit.get_normal())<-.65: hit_wall=true
		if hit_wall: body_actions.trip(player.facing)
	player.position.x=clampf(player.position.x,2,1022)
	player.position.z=clampf(player.position.z,2,1022)
	terrain.refresh_sectors(observer_position(),camera_overview)
	var now_depth: float=terrain.walking_depth(player.position.x,player.position.z)
	var ground := base_height(player.position.x, player.position.z)
	if now_depth < .45:
		ground = Geo.solid_support_height(player, ground, Actor.WorldScale.ADULT_RADIUS * player.size_factor)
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
			land_player()
		else:
			var hit=player.move_and_collide(Vector3(0,dy,0))
			if hit!=null:
				if dy>0.0:
					body_actions.enter("fall",.4)
					body_actions.vertical_speed=0.0
				else: land_player()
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
	player.position.y = maxf(player.position.y, terrain.height(player.position.x, player.position.z))
	if is_mounted() and body_actions.state == "":
		# Fase 12: o jogador senta sobre a montaria (altura por
		# especie em taming.gd). A camera nao muda.
		# Fase 15: atividade "sit" para o visual sentar (fabrica
		# primitiva e sprite pixel ja conhecem; rig antigo cai no idle).
		player.activity = "sit"
		player.position.y += Taming.mount_height(String(mounted_animal().animal.get("kind", "")))
	exploration.explore(player.position)
	update_exploration(sim_dt)
	update_cave(sim_dt)
	update_taming(dt)
	player.pose_progress=body_actions.progress()
	if body_actions.state=="fight" and not body_actions.struck and body_actions.elapsed>=attack_contact:
		body_actions.struck=true
		resolve_punch()
	var traveled=Vector2(player.position.x-old.x,player.position.z-old.z).length()
	recent_speed = lerpf(recent_speed, traveled / maxf(dt, .001), .25)
	if tutorial_active() and traveled > 0.0:
		Tutorial.record_move(tutorial_state, traveled)
	wake_strength=lerpf(wake_strength,clampf(traveled/maxf(sim_dt,.001),0.0,1.0)*smoothstep(.12,.7,now_depth),1.0-exp(-sim_dt*6.0))
	update_player_work_pose(sim_dt)
	var effort := .32 if now_depth > 1.1 else 0.0
	if traveled > .003 and v.length() > .1:
		effort = (1.12 if run else .72) if now_depth > 1.1 else (1.0 if run else 0.0)
	var resting: bool = v.length() <= .1 and traveled < .003 and action == "" and body_actions.state == "" and now_depth < .35
	if is_mounted():
		# Fase 12: montado cansa bem menos (quem trabalha e o animal).
		effort = .25 if traveled > .003 else 0.0
		resting = false
	# Fase 11: pressão do ambiente por zona (frio/calor/noite/água
	# funda). No tutorial nada muda — primeira sessão segura.
	var pressure := {"drain": 1.0, "temp_offset": 0.0, "warning": ""}
	if not tutorial_active():
		if cave_inside:
			# Fase 14: dentro da gruta quem manda e a profundidade
			# (frio e desgaste por camara, cave.gd) — sem noite,
			# sem agua funda, sempre escuro. Tutorial isento.
			pressure = Cave.pressure_for(cave_chamber)
		else:
			var zone_now := ExplorationZones.zone_at(player.position.x, player.position.z)
			pressure = ExplorationZones.pressure(zone_now, is_night(), now_depth)
			# Fase 13: afinidade de zona da raça (elfo na mata, anão na pedra).
			pressure["drain"] = float(pressure["drain"]) * Races.zone_drain(player_race(), String(zone_now.get("region", "")))
	# Fase 13: "carry" vira cansaço de viagem — quem carrega melhor
	# (anão) cansa menos com a mochila; recuperação é a da raça.
	survival.advance(sim_dt, effort*float(pressure["drain"])*(1.0-.07*skill_rank("vigor"))/Races.modifier(player_race(), "carry"), resting, temperature() + float(pressure["temp_offset"]), player.wetness, nearby_warmth(), Races.modifier(player_race(), "health_regen"))
	if survival.health <= 0.0:
		end_life()
		return
	if campaign != null:
		campaign.update_player(sim_dt,traveled)
	player.animate(sim_dt,traveled,run)
	update_action(sim_dt)
	mass_metrics.record("player_world",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	forest.simulate(sim_dt)
	# P0: exatamente UM begin_tick() por frame. Society.simulate() já
	# começa o tick do gerenciador (society.gd simulate()), então o
	# else abaixo chamava begin_tick() uma segunda vez com a 2ª vila
	# desligada — zerando lanes e contando o ciclo duas vezes. O
	# begin_tick() de reserva só roda quando nenhuma simulação rodou.
	var residents_simulated := false
	if campaign != null or continent.scheduler.home_active():
		society.simulate(sim_dt,clock/60.,observer_position(),storm,npc_visual_radius()+12.0,camera_overview)
	# A5.1: casa nova (crescimento) ganha spur/cerca e a pavimentação refaz.
	if not terrain.from_zero and society.houses.size() != _paving_houses:
		_paving_houses = society.houses.size()
		Settlement.refresh_segments(terrain, society.plan, society.houses)
		village_paving.rebuild()
		residents_simulated = true
	if second_village_enabled and society2 != null:
		society2.simulate(sim_dt,clock/60.,observer_position(),storm,npc_visual_radius()+12.0,camera_overview)
	elif not residents_simulated:
		processing_manager.begin_tick()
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
	if traveled > .003 and body_actions.state not in ["jump", "fall", "dive"]:
		terrain.record_foot_traffic(old, player.position)
	terrain.traffic.tick(dt, sim_dt)
	ground_cover.update_motion(old,player.position,world_time,wind.velocity)
	# A5 bend pushers: player + up to 7 nearest NPC actors.
	var pusher_npcs: Array = []
	for person in society.people:
		if not person.get("alive", false): continue
		var actor: Node3D = person.get("actor")
		if actor == null or not is_instance_valid(actor): continue
		var d2 := actor.position.distance_squared_to(player.position)
		if d2 < 900.0: pusher_npcs.append([d2, actor.position])
	pusher_npcs.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	var npc_pos: Array = []
	for entry in pusher_npcs.slice(0, 7): npc_pos.append(entry[1])
	ground_cover.set_pushers(player.position, npc_pos)
	flora.set_pushers(player.position, npc_pos)
	flora.update_motion(player.position,wind.velocity,world_time)
	mass_metrics.record("environment",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	forest.update_visible(player.position)
	forest_clusters.refresh(player.position,camera_overview)
	building_district.refresh(player.position,detail_radius,camera_overview)
	mass_metrics.record("streaming",Time.get_ticks_usec()-stage_start)
	stage_start=Time.get_ticks_usec()
	flora.visible = not camera_overview
	if flora.visible: flora.refresh(observer_position())
	# Fase 9: o loop de decisão dos animais roda junto com o visual e
	# devolve eventos (ataque de predador ao jogador) para aplicar aqui.
	var eco_events: Array = continent.tick(observer_position(),dt,camera_overview,clock/60.0,clampf(solar_energy,.12,1.0))
	for eco_event in eco_events:
		if String(eco_event.get("type",""))=="predator_attack":
			var foe := "tigre" if String(eco_event.get("kind",""))=="tiger" else "lobo"
			if tutorial_active():
				# Fase 10: primeira sessao segura — durante o tutorial
				# o predador avisa (wind-up) mas nao fere o jogador.
				status.text = "O %s recuou. Durante o tutorial ele só avisa." % foe
			else:
				var harm := take_combat_hit(float(eco_event.get("damage",0.0)))
				status.text = ("Você evitou o ataque do %s." % foe) if harm <= 0 else "Um %s atacou você · −%d de vida" % [foe, harm]
				if fell_from_mount:
					fell_from_mount = false
					status.text += " Você caiu da montaria!"
		elif String(eco_event.get("type",""))=="tamed_killed":
			# Fase 12: predador matou um companheiro — morte
			# permanente, carcaca com o loot da Fase 9 no local.
			var dead_pos: Vector2 = eco_event.get("position", Vector2(player.position.x, player.position.z))
			loot_piles.append({
				"kind": String(eco_event.get("kind","")), "label": String(eco_event.get("name","")),
				"point": Vector3(dead_pos.x, player.position.y, dead_pos.y),
				"loot": AnimalCombat.loot_for(String(eco_event.get("kind",""))),
			})
			status.text = "Seu companheiro %s morreu. A carcaça ficou no local." % String(eco_event.get("name",""))
		elif String(eco_event.get("type",""))=="predator_windup":
			if cave_inside and not torch_enabled:
				# Fase 14: no escuro da gruta o aviso vira so som —
				# sem tocha nao da para ler o golpe (risco da luz).
				status.text = "Você ouve garras na pedra, mas não vê de onde vem o golpe. Acenda a tocha (T/toque Tocha)!"
			else:
				status.text = "O %s se prepara para atacar — esquive (Espaço/toque) ou defenda (F/toque)!" % ("tigre" if String(eco_event.get("kind",""))=="tiger" else "lobo")
	sun_shafts.sync(dt,world_time,player.position,solar_direction,sun.light_color,solar_energy,fog_strength,storm,shaft_mode,camera_overview,detail_radius)
	local_lights.sync(dt,world_time,player.position,player.facing,solar_energy,rain_amount,storm,maxi(local_light_mode, 1) if cave_inside else local_light_mode,torch_enabled,camera_overview,shadow_mode==2)
	contact_ao.sync(dt,contact_ao_enabled and not camera_overview,player.position,terrain,forest,society)
	ground_cover.update_light(solar_direction if solar_energy>moon_energy else moon_direction,
		sun.light_color,maxf(solar_energy,moon_energy) if leaf_transmission else 0.0)
	var canopy_dt: float=processing_manager.periodic_due("canopy",dt,1.0/30.0,.10)
	if canopy_dt>0.0:
		processing_manager.begin_lane("canopy",1,0)
		processing_manager.take("canopy")
		forest.apply_wind(canopy_dt,wind.velocity,player.position)
		forest_clusters.update_fade(player.position)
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
	if campaign != null or continent.scheduler.home_active(): society.sync_visuals(player.position,npc_visual_radius(),camera_overview)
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
	if campaign != null or continent.scheduler.home_active(): society.update_character_weather(dt,rain_amount,temp,t,pos,detail,daylight,npc_visual_radius()+12.0,camera_overview)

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
	atmosphere.fog_density=clampf(fog_strength*.36,0.0,.82) if fog_mode==1 else clampf(fog_strength,0.0,.90)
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
	var horizon := sky.horizon
	var zenith := sky.zenith
	var sunlight := sky.sunlight
	if atmosphere:
		atmosphere.background_color=horizon
		var ambient=Color("#607395").lerp(Color("#b1c4c6"),day_light).lerp(Color("#99a9b5"),storm*.33)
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
	sun.shadow_opacity=lerpf(.77,.46,storm)
	sun.shadow_blur=lerpf(.20,.53,storm)
	# Fase 14: dentro da gruta e sempre noite fechada — o ambiente
	# escurece e o sol quase some; quem ilumina e a tocha do
	# jogador (luz local de 6 m). Fora da gruta, nada muda.
	if cave_inside and atmosphere:
		atmosphere.ambient_light_color=Color("#141c2a")
		atmosphere.ambient_light_energy=.05
		atmosphere.fog_light_color=Color("#0d1219")
		sun.light_energy*=.08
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
	# Fase 12: pular/mergulhar montado nao existe — desmonte antes.
	if is_mounted():
		status.text = "Desmonte para pular ou mergulhar (Y/toque Montar/A)."
		return
	if paused or interface_open() or camera_overview or action!="" or body_actions.state!="": return
	var depth: float=terrain.depth(player.position.x,player.position.z)
	match kind:
		"jump":
			if depth>.45: return
			if spend_player_energy(kind): body_actions.jump()
		"dive":
			var ahead: Vector3=player.position+player.facing*1.5
			if depth<=1.1 and terrain.depth(ahead.x,ahead.z)<=1.1:
				status.text="Aproxime-se de água profunda."
				return
			if spend_player_energy(kind): body_actions.enter("dive",.80,player.facing)
		"fight":
			combat_verb("light")

## Fase 9.1: camada unica de verbos de combate. Desktop (mouse/
## teclado), controle e botoes de toque (mobile) chamam esta funcao —
## input -> verbo -> combate. Verbos: light, heavy, dodge,
## block_start, block_end, lock_on, interact.
func combat_verb(verb: String) -> void:
	if verb == "block_end":
		blocking = false
		return
	if paused or interface_open() or camera_overview:
		return
	# Fase 12: verbos de doma/montaria passam pela mesma camada.
	if verb in ["tame_feed", "tame_mount", "tame_companion"]:
		if tutorial_active():
			status.text = "Domar animais fica para depois do tutorial."
			return
		match verb:
			"tame_feed": do_feed()
			"tame_mount": do_mount_toggle()
			"tame_companion": toggle_companion_mode()
		return
	# Fase 12: montado nao luta (compromisso Souls). Esquiva
	# montado desmonta, sem i-frames.
	if is_mounted() and verb in ["light", "heavy", "block_start", "lock_on"]:
		status.text = "Montado não dá para lutar. Desmonte com Y/toque Montar/A no controle."
		return
	if is_mounted() and verb == "dodge":
		dismount()
		status.text = "Você desmontou para se mover livre."
		return
	var depth: float = terrain.depth(player.position.x, player.position.z)
	match verb:
		"interact":
			interact()
			tutorial_event("interact")
		"lock_on":
			toggle_lock_on()
		"block_start":
			if action != "" or body_actions.state != "":
				return
			blocking = true
			parry_until_msec = Time.get_ticks_msec() + int(AnimalCombat.PARRY_WINDOW * 1000.0)
			tutorial_event("block")
		"light", "heavy":
			if action != "" or body_actions.state != "" or depth > .45:
				return
			if not spend_stamina(AnimalCombat.stamina_cost(verb)):
				return
			attack_kind = verb
			var timing := AnimalCombat.attack_timing(verb)
			attack_contact = float(timing.contact)
			var heading: Vector3 = player.facing
			if not lock_target.is_empty():
				heading = (lock_target_point() - player.position)
				heading.y = 0.0
				if heading.length() > .01:
					heading = heading.normalized()
					player.orient(heading)
			body_actions.enter("fight", float(timing.duration), heading)
			tutorial_event(verb)
		"dodge":
			if action != "" or body_actions.state != "" or depth > .45:
				return
			if not spend_stamina(AnimalCombat.stamina_cost(verb)):
				return
			blocking = false
			if last_move_vector.length() > .1:
				dodge_direction = screen_direction(last_move_vector.normalized())
			else:
				dodge_direction = player.facing
			dodge_direction.y = 0.0
			if dodge_direction.length() < .01:
				dodge_direction = Vector3(0, 0, 1)
			dodge_direction = dodge_direction.normalized()
			player.orient(dodge_direction)
			body_actions.enter("dodge", AnimalCombat.DODGE_DURATION, dodge_direction)
			tutorial_event("dodge")


## Fase 13: raça do jogador a partir do perfil do criador/save.
func player_race() -> String:
	return PlayerProfile.race_id(character_profile)


## Fôlego máximo da raça do jogador (base do combate Souls).
func stamina_max() -> float:
	return Races.stamina_max(player_race(), AnimalCombat.STAMINA_MAX)


func spend_stamina(cost: float) -> bool:
	if stamina < cost:
		status.text = "Sem fôlego. Recue e respire."
		return false
	stamina -= cost
	stamina_delay = AnimalCombat.STAMINA_REGEN_DELAY
	return true


func toggle_lock_on() -> void:
	if tutorial_lock:
		tutorial_lock = false
		status.text = "Mira solta."
		return
	if not lock_target.is_empty():
		lock_target = {}
		status.text = "Mira solta."
		return
	var best: Dictionary = {}
	var best_d := 18.0
	if is_instance_valid(continent):
		for habitat in continent.ecosystem.habitats.values():
			for animal in habitat.animals:
				if String(animal.get("kind", "")) not in ["tiger", "wolf"]:
					continue
				var d := Vector2(animal.position).distance_to(Vector2(player.position.x, player.position.z))
				if d < best_d:
					best_d = d
					best = {"habitat": habitat, "animal": animal}
	if best.is_empty() and tutorial_active() and is_instance_valid(tutorial_dummy):
		# Fase 10: sem predador por perto, a mira trava na mira de
		# treino — o passo ensina o verbo sem exigir um tigre.
		tutorial_lock = true
		status.text = "Mira travada na mira de treino."
		tutorial_event("lock_on")
		return
	lock_target = best
	if not best.is_empty():
		tutorial_event("lock_on")
	status.text = "Mira travada no %s." % AnimalCombat.label_for(String(best.animal.get("kind", ""))) if not best.is_empty() else "Nenhum predador por perto para mirar."


func lock_target_point() -> Vector3:
	if lock_target.is_empty():
		return player.position + player.facing
	var pos: Vector2 = Vector2(lock_target.animal.position)
	return Vector3(pos.x, player.position.y, pos.y)


func _update_lock_on() -> void:
	if lock_target.is_empty():
		return
	var animal: Dictionary = lock_target.get("animal", {})
	if animal.is_empty() or not lock_target.habitat.animals.has(animal):
		lock_target = {}
		return
	if Vector2(animal.position).distance_to(Vector2(player.position.x, player.position.z)) > 22.0:
		lock_target = {}

func resolve_punch() -> void:
	# Fase 10: a mira de treino e o alvo seguro dos ataques leve e
	# pesado — acerta nela antes de qualquer morador/animal.
	if tutorial_active() and is_instance_valid(tutorial_dummy):
		var to_dummy: Vector3 = tutorial_dummy.position - player.position
		to_dummy.y = 0.0
		if to_dummy.length() < 1.9 and to_dummy.length() > .01 and to_dummy.normalized().dot(body_actions.direction) >= .5:
			riposte_until_msec = 0
			status.text = "Acertou a mira de treino."
			tutorial_event(attack_kind)
			return
	var nearest: Dictionary={}
	var sword := loadout.has_equipped("Espada curta", bag)
	var best := 1.82 if sword else 1.35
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
	var riposte := Time.get_ticks_msec() <= riposte_until_msec
	# Fase 13: dano causado da raça (anão +10%).
	var damage := AnimalCombat.player_attack_damage(attack_kind, sword, riposte) * Races.modifier(player_race(), "damage_dealt")
	if nearest.is_empty():
		# Fase 9: sem morador à frente, o golpe pode atingir um animal.
		if not _resolve_animal_punch(sword, damage):
			status.text="Golpe no ar."
		return
	var can_parry: bool = nearest.energy >= 26.0 and best <= 1.35
	riposte_until_msec = 0
	nearest.energy = maxf(0.0, float(nearest.energy)-damage*.45)
	nearest.actor.react("hurt",.55)
	nearest.actor.orient(player.position-nearest.actor.position)
	society.sandbox.remember(nearest,"Fui agredido pelo jogador.",-2)
	nearest.task="avoid_player"
	nearest.decision_wait=1.0
	status.text = "%s atingiu %s." % ["Ataque pesado" if attack_kind == "heavy" else ("Espada" if sword else "Golpe leve"), nearest.name]
	if can_parry:
		var harm := take_combat_hit(8.0)
		status.text = "%s revidou · −%d de vida" % [nearest.name, harm]

func _resolve_animal_punch(sword: bool, damage: float = 12.0) -> bool:
	# Fase 9: combate com animais. Devolve false quando não há animal
	# ao alcance — aí o golpe é "no ar". O animal morre com dano
	# acumulado (combat_health) e deixa uma carcaça com loot para
	# recolher com E; não cai loot direto na mochila.
	if not is_instance_valid(continent):
		return false
	var prey: Dictionary = AnimalCombat.nearest_animal(continent.ecosystem.habitats, player.global_position, body_actions.direction, sword)
	if prey.is_empty():
		return false
	var animal: Dictionary = prey.animal
	var kind := String(animal.get("kind", ""))
	var label := AnimalCombat.label_for(kind)
	var died := AnimalCombat.hit_animal(animal, damage)
	riposte_until_msec = 0
	if not died:
		status.text = "%s atingiu %s." % ["Ataque pesado" if attack_kind == "heavy" else ("Espada" if sword else "Golpe leve"), label]
		return true
	continent.ecosystem.population.remove(prey.habitat, animal, "hunt")
	loot_piles.append({
		"kind": kind, "label": label,
		"point": Vector3(animal.position.x, player.position.y, animal.position.y),
		"loot": AnimalCombat.loot_for(kind),
	})
	record_quest("hunt")
	if kind == "tiger":
		record_quest("tiger")
		if not society.tiger_state.is_empty():
			var attack: Dictionary = Tiger.record_attack(society.tiger_state, day, true)
			society.tiger_state["spawn_pending"] = false
			society.events.append("Você derrotou o tigre! A vila avançou: " + String(attack.get("stage_name", "")) + ".")
		status.text = "Você derrotou o tigre! Recolha a pele com E/toque Pegar."
	else:
		status.text = "Abateu %s. Recolha o loot com E/toque Pegar." % label
	return true


func record_quest(event: String, amount: int = 1) -> void:
	# Fase 9: regista um evento nas missões e anuncia as que se
	# concluem agora. O painel Objetivos (tecla J) mostra o progresso.
	for quest_id in Quests.record(quests_state, event, amount):
		var objective := Quests.objective_by_id(quest_id)
		status.text = "Objetivo cumprido: %s (%s)" % [String(objective.get("title", quest_id)), String(objective.get("reward", ""))]
		if Quests.is_complete(quests_state):
			status.text += " · Aventura completa!"


## Fase 9: próximas missões para o painel Objetivos (expedition_ui).
func quest_lines() -> Array:
	if Quests.is_complete(quests_state):
		return [{"label": "Aventura completa ✓", "done": true}]
	var lines: Array = []
	for objective in Quests.next_objectives(quests_state, 2):
		lines.append({"label": Quests.display_line(objective), "done": false})
	return lines


## Fase 10: tutorial guiado. O estado puro vive em tutorial.gd;
## aqui ficam os eventos do mundo, a mira de treino e a placa-guia
## (primitivas por codigo, sem modelo esculpido), o prompt para a UI
## e a seguranca da primeira sessao (sem tigre, sem dano de
## predador, morte volta ao spawn sem perder progresso).
func tutorial_active() -> bool:
	return Tutorial.is_active(tutorial_state)


func tutorial_current_id() -> String:
	return String(Tutorial.current_step(tutorial_state).get("id", ""))


func setup_tutorial() -> void:
	if tutorial_active():
		spawn_tutorial_props()


func tutorial_event(event: String) -> void:
	if not tutorial_active():
		return
	if Tutorial.record(tutorial_state, event).is_empty():
		return
	if not tutorial_active():
		remove_tutorial_props()
		status.text = "Tutorial completo. Primeiro objetivo: cortar uma árvore."


func tutorial_objectives_opened() -> void:
	if not tutorial_active():
		return
	if tutorial_current_id() == "handoff":
		tutorial_event("handoff")
	else:
		tutorial_event("objectives")


func finish_tutorial() -> void:
	if tutorial_current_id() == "handoff":
		tutorial_event("handoff")


func skip_tutorial() -> void:
	if not tutorial_active():
		return
	Tutorial.skip(tutorial_state)
	remove_tutorial_props()
	status.text = "Tutorial pulado. Primeiro objetivo: cortar uma árvore (objetivos no painel)."


func restart_tutorial() -> void:
	tutorial_state = Tutorial.initial_state()
	spawn_tutorial_props()
	if menu_open:
		toggle_menu()
	status.text = "Tutorial reiniciado. Siga o passo no topo da tela."


func tutorial_prompt() -> Dictionary:
	if not tutorial_active():
		return {"visible": false}
	var step := Tutorial.current_step(tutorial_state)
	var device := last_input_kind
	if is_instance_valid(expedition_ui) and expedition_ui.touch_controls:
		device = "touch"
	return {
		"visible": true,
		"step": Tutorial.current_index(tutorial_state) + 1,
		"total": Tutorial.STEPS.size(),
		"title": String(step.get("title", "")),
		"prompt": Tutorial.prompt_for(step, device),
		"can_finish": String(step.get("id", "")) == "handoff",
	}


func spawn_tutorial_props() -> void:
	if is_instance_valid(tutorial_dummy):
		return
	var props := Tutorial.spawn_props(self)
	tutorial_dummy = props.dummy
	tutorial_signpost = props.signpost


func remove_tutorial_props() -> void:
	tutorial_lock = false
	Tutorial.remove_props(self)

func nearest_loot_pile(point: Vector3, radius: float) -> Dictionary:
	# Fase 9: carcaça mais próxima para recolher com E.
	var best: Dictionary = {}
	var best_d2 := radius * radius
	for pile in loot_piles:
		var d2 := Vector2(pile.point.x - point.x, pile.point.z - point.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = pile
	return best


func collect_loot(pile: Dictionary) -> void:
	# Fase 9: recolhe a carcaça com E — cada item vai para a mochila.
	var loot: Dictionary = pile.get("loot", {})
	var parts: Array[String] = []
	for item in loot:
		bag[item] = int(bag.get(item, 0)) + int(loot[item])
		parts.append("+%d %s" % [int(loot[item]), item])
	loot_piles.erase(pile)
	status.text = " ".join(parts) if not parts.is_empty() else "Nada para recolher."
	tutorial_event("interact")


## Fase 11: cria os lugares descobríveis (primitivas por código,
## posição determinística pela seed; sem terra seca, não nasce).
func setup_exploration_pois() -> void:
	poi_nodes = ExplorationZones.spawn_pois(self, seed_value)
	last_zone_id = String(ExplorationZones.zone_at(player.position.x, player.position.z)["region"])


func is_night() -> bool:
	return clock < 360.0 or clock >= 1140.0


func discovered_poi_count() -> int:
	return int(exploration_state.get("discovered", []).size())


func poi_total_count() -> int:
	return ExplorationZones.POIS.size()


## Marcadores para o mapa (map_canvas.gd): só descoberto aparece.
func poi_markers() -> Array:
	var markers: Array = []
	for poi_id in poi_nodes:
		var poi := ExplorationZones.poi_by_id(String(poi_id))
		var point: Vector3 = poi_nodes[poi_id]["point"]
		markers.append({"id": poi_id, "name": String(poi.get("name", poi_id)), "point": Vector2(point.x, point.z), "discovered": ExplorationZones.is_discovered(exploration_state, String(poi_id)), "explored": String(poi_id) == "gruta_fria" and bool(cave_state.get("deep_reached", false))})
	return markers


func nearest_poi(radius: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d2 := radius * radius
	for poi_id in poi_nodes:
		var point: Vector3 = poi_nodes[poi_id]["point"]
		var d2 := Vector2(point.x - player.position.x, point.z - player.position.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = ExplorationZones.poi_by_id(String(poi_id))
	return best


## Recolhe o loot do lugar descoberto mais perto (uma vez só).
func collect_poi_loot() -> bool:
	var poi := nearest_poi(ExplorationZones.LOOT_RADIUS)
	if poi.is_empty():
		return false
	var loot := ExplorationZones.take_loot(exploration_state, String(poi["id"]))
	if loot.is_empty():
		return false
	var parts: Array[String] = []
	for item in loot:
		bag[item] = int(bag.get(item, 0)) + int(loot[item])
		parts.append("+%d %s" % [int(loot[item]), item])
	status.text = "%s: %s" % [String(poi["name"]), " ".join(parts)]
	tutorial_event("interact")
	return true


## Fase 11: checagem de exploração a cada 0,5 s de simulação —
## descoberta de lugar, chegada à montanha, volta com recurso raro
## e aviso de noite em zona perigosa. Barato: 6 lugares + 1 zona.
func update_exploration(sim_dt: float) -> void:
	exploration_clock += sim_dt
	if exploration_clock < 0.5:
		return
	exploration_clock = 0.0
	var zone := ExplorationZones.zone_at(player.position.x, player.position.z)
	# Descoberta por proximidade (vale também no tutorial: é só lore).
	var poi := nearest_poi(ExplorationZones.DISCOVER_RADIUS)
	if not poi.is_empty() and ExplorationZones.discover(exploration_state, String(poi["id"])):
		status.text = "Lugar descoberto: %s — %s (loot com E/toque Pegar/X)" % [String(poi["name"]), String(poi["lore"])]
		record_quest("poi")
		# Fase 12: descobrir lugar montado fecha a missao de viagem.
		if is_mounted():
			record_quest("mount_poi")
		if String(poi["kind"]) == "cave":
			record_quest("cave")
	# Chegar ao chão de pedra da montanha.
	if terrain.biome(player.position.x, player.position.z) == "mountain":
		record_quest("mountain")
		if is_mounted():
			record_quest("mount_poi")
	# Voltar vivo à Vila Central carregando recurso raro.
	if bool(exploration_state.get("carrying_rare", false)) and String(zone["region"]) == "central":
		exploration_state["carrying_rare"] = false
		record_quest("rare_return")
	# Aviso ao cair a noite em zona perigosa (uma vez por noite).
	if is_night() and int(zone["danger"]) >= 2 and not night_warned and not tutorial_active():
		night_warned = true
		status.text = String(ExplorationZones.pressure(zone, true, terrain.depth(player.position.x, player.position.z))["warning"])
	elif not is_night():
		night_warned = false
	last_zone_id = String(zone["region"])


## Fase 14: constrói o interior da Gruta Fria atrás da boca
## (cave.gd) e cria o habitat dos lobos do covil. Sem lugar da
## gruta ou sem sítio seco, a gruta simplesmente não nasce — a
## boca continua sendo só o lugar da Fase 11. Quem salvou dentro
## acorda na boca (opção segura de load, documentada na fase).
func setup_cave() -> void:
	cave_info = {}
	cave_inside = false
	cave_chamber = ""
	if not poi_nodes.has("gruta_fria"):
		return
	var poi_point: Vector3 = poi_nodes["gruta_fria"]["point"]
	cave_info = Cave.build(self, poi_point, seed_value)
	if cave_info.is_empty():
		return
	if is_instance_valid(continent) and continent.ecosystem != null:
		continent.ecosystem.add_cave_habitat(cave_info["center"], cave_info["den"], cave_info["bounds"])
	# Load seguro: posição salva dentro dos limites da gruta (ou
	# estado "inside") volta para a boca, do lado de fora.
	var bounds: Rect2 = cave_info["bounds"]
	if bool(cave_state.get("inside", false)) or bounds.has_point(Vector2(player.position.x, player.position.z)):
		var out_point: Vector3 = cave_info["entrance_out"]
		player.position = Vector3(out_point.x, base_height(out_point.x, out_point.z), out_point.z)
		cave_state["inside"] = false
		status.text = "Você acordou na Boca da Gruta Fria."


func cave_chamber_now() -> String:
	if cave_info.is_empty() or not cave_inside:
		return ""
	var local := Cave.world_to_local(cave_info["center"], Vector2(player.position.x, player.position.z), seed_value)
	return Cave.chamber_at(local)


## Dica de interação da gruta para o HUD/toque (mesmo formato das
## outras dicas). {} = nada da gruta por perto.
func cave_interaction_hint() -> Dictionary:
	if cave_info.is_empty() or tutorial_active():
		return {}
	if not cave_inside:
		var entrance: Vector3 = cave_info["entrance_out"]
		if Vector2(player.position.x, player.position.z).distance_to(Vector2(entrance.x, entrance.z)) <= Cave.ENTER_RADIUS:
			# Loot da boca (Fase 11) vem antes na dica de cima.
			return {"kind": "gather", "name": "Entrar na Gruta Fria"}
		return {}
	var exit_point: Vector3 = cave_info["exit_point"]
	if Vector2(player.position.x, player.position.z).distance_to(Vector2(exit_point.x, exit_point.z)) <= Cave.ENTER_RADIUS:
		return {"kind": "gather", "name": "Sair da gruta"}
	var loot_points: Dictionary = cave_info["loot_points"]
	for chamber_id in loot_points:
		if String(chamber_id) in cave_state.get("looted", []):
			continue
		var point: Vector3 = loot_points[chamber_id]
		if Vector2(player.position.x, player.position.z).distance_to(Vector2(point.x, point.z)) <= Cave.LOOT_RADIUS:
			return {"kind": "gather", "name": "Recolher: " + String(Cave.chamber_data(String(chamber_id)).get("name", chamber_id))}
	return {}


## Verbo de interagir dentro do território da gruta: entrar,
## sair e recolher loot das câmaras. true = o verbo foi da gruta.
func cave_try_interact() -> bool:
	if cave_info.is_empty():
		return false
	if tutorial_active():
		return false
	if not cave_inside:
		var entrance: Vector3 = cave_info["entrance_out"]
		if Vector2(player.position.x, player.position.z).distance_to(Vector2(entrance.x, entrance.z)) > Cave.ENTER_RADIUS:
			return false
		# Loot da boca ainda por recolher tem prioridade (Fase 11).
		var poi := nearest_poi(ExplorationZones.LOOT_RADIUS)
		if not poi.is_empty() and String(poi["id"]) == "gruta_fria" and ExplorationZones.is_discovered(exploration_state, "gruta_fria") and not ("gruta_fria" in exploration_state.get("looted", [])):
			return false
		if is_mounted():
			dismount()
			status.text = "A montaria não entra na gruta. Ela espera aqui fora — entre com E/toque Pegar."
			return true
		enter_cave()
		return true
	# Dentro: sair pela boca ou recolher loot da câmara.
	var exit_point: Vector3 = cave_info["exit_point"]
	if Vector2(player.position.x, player.position.z).distance_to(Vector2(exit_point.x, exit_point.z)) <= Cave.ENTER_RADIUS:
		exit_cave()
		return true
	var loot_points: Dictionary = cave_info["loot_points"]
	for chamber_id in loot_points:
		var point: Vector3 = loot_points[chamber_id]
		var distance := Vector2(player.position.x, player.position.z).distance_to(Vector2(point.x, point.z))
		if distance > Cave.LOOT_RADIUS:
			continue
		if String(chamber_id) in cave_state.get("looted", []):
			status.text = "Aqui já foi recolhido."
			return true
		if not Cave.can_see(distance, torch_enabled):
			status.text = "Escuro demais para recolher. Acenda a tocha (T/toque Tocha) e chegue perto."
			return true
		var loot := Cave.take_loot(cave_state, String(chamber_id))
		if loot.is_empty():
			return true
		var parts: Array[String] = []
		for item in loot:
			bag[item] = int(bag.get(item, 0)) + int(loot[item])
			parts.append("+%d %s" % [int(loot[item]), item])
		status.text = "%s: %s" % [String(Cave.chamber_data(String(chamber_id)).get("name", chamber_id)), " ".join(parts)]
		if bool(cave_state.get("carrying_crystal", false)):
			status.text += " · Leve o Cristal vivo até a Vila Central!"
		return true
	return false


func enter_cave() -> void:
	var spawn: Vector3 = cave_info["spawn_inside"]
	player.position = Vector3(spawn.x, base_height(spawn.x, spawn.z), spawn.z)
	player.activity = "idle"
	reset_movement_input()
	lock_target = {}
	cave_inside = true
	cave_state["inside"] = true
	cave_state["entered"] = true
	cave_chamber = "entrada"
	if torch_enabled:
		status.text = "Você entrou na Gruta Fria. A tocha mostra o caminho — o covil fica ao norte."
	else:
		status.text = "Você entrou na Gruta Fria. Escuro demais: acenda a tocha (T/toque Tocha) antes de ir fundo."


func exit_cave() -> void:
	var out_point: Vector3 = cave_info["entrance_out"]
	player.position = Vector3(out_point.x, base_height(out_point.x, out_point.z), out_point.z)
	player.activity = "idle"
	reset_movement_input()
	lock_target = {}
	cave_inside = false
	cave_state["inside"] = false
	cave_chamber = ""
	if bool(cave_state.get("carrying_crystal", false)):
		status.text = "Você saiu da gruta com o Cristal. Volte vivo à Vila Central!"
	else:
		status.text = "Você saiu da Gruta Fria."


## Checagem da gruta (0,25 s): câmara atual, fundo alcançado,
## volta com o Cristal e a trava da montaria. Barato: 4 câmaras.
func update_cave(sim_dt: float) -> void:
	if cave_info.is_empty():
		return
	cave_clock += sim_dt
	if cave_clock < 0.25:
		return
	cave_clock = 0.0
	# Trava de segurança: montado nunca fica dentro da gruta.
	if cave_inside and is_mounted():
		dismount()
		status.text = "A montaria não entra na gruta. Ela espera do lado de fora."
	if cave_inside:
		var chamber := cave_chamber_now()
		if chamber != "" and chamber != cave_chamber:
			cave_chamber = chamber
			var data := Cave.chamber_data(chamber)
			status.text = "%s — %s" % [String(data.get("name", chamber)), String(data.get("warning", ""))]
			if chamber == "fundo" and not bool(cave_state.get("deep_reached", false)):
				cave_state["deep_reached"] = true
				record_quest("cave_deep")
				var journal: Array = exploration_state.get("journal", [])
				journal.append("Gruta Fria (fundo) — %s" % String(data.get("lore", "")))
				exploration_state["journal"] = journal
	# Voltar vivo à Vila Central carregando o Cristal.
	if bool(cave_state.get("carrying_crystal", false)) and not cave_inside:
		var zone := ExplorationZones.zone_at(player.position.x, player.position.z)
		if String(zone["region"]) == "central":
			cave_state["carrying_crystal"] = false
			record_quest("cave_return")


func _handle_tiger_visit() -> void:
	# Fase 9: agenda e encerra a visita do tigre. O spawn acontece
	# quando society.daily marcou spawn_pending; o tigre fica até 5
	# dias e depois vai embora sozinho (a vila sobrevive e a escalada
	# de armas avança). Se o jogador o matar, resolve_punch já fecha
	# a visita — aqui só resta o caso de ele ainda estar vivo.
	if campaign != null or not is_instance_valid(continent):
		return
	if tutorial_active():
		# Fase 10: nenhuma visita do tigre durante o tutorial. O
		# spawn_pending fica guardado e a visita acontece depois.
		return
	if bool(society.tiger_state.get("spawn_pending", false)):
		if continent.ecosystem.find_tiger().is_empty():
			var tiger: Dictionary = continent.ecosystem.spawn_tiger(day)
			if not tiger.is_empty():
				status.text = "Um tigre ronda perto da vila. Cuidado!"
		society.tiger_state["spawn_pending"] = false
		return
	var found: Dictionary = continent.ecosystem.find_tiger()
	if found.is_empty():
		return
	var animal: Dictionary = found.animal
	if day - int(animal.get("spawn_day", day)) >= 5:
		continent.ecosystem.population.remove(found.habitat, animal, "hunt")
		if not society.tiger_state.is_empty():
			var attack: Dictionary = Tiger.record_attack(society.tiger_state, day, true)
			society.events.append("O tigre foi embora depois de rondar a vila. Os moradores avançaram: " + String(attack.get("stage_name", "")) + ".")


const ACTION_KEYS := {"chop":"C", "gather":"E", "fish":"R", "tame_feed":"U", "tame_mount":"Y", "tame_companion":"N"}
const ACTION_NAMES := {"chop":"Cortar", "gather":"Coletar", "fish":"Pescar", "tame_feed":"Oferecer", "tame_mount":"Montar", "tame_companion":"Seguir/esperar"}
const ACTION_PROGRESS := {"chop":"Cortando", "gather":"Coletando", "fish":"Pescando"}

func action_candidate(kind: String) -> Dictionary:
	match kind:
		"gather":
			# Fase 9: a carcaça com loot tem prioridade sobre plantas.
			var pile := nearest_loot_pile(player.position, 3.0)
			if not pile.is_empty():
				return {"target": pile, "point": pile.point, "name": pile.label, "loot": true}
			var log_record: Dictionary = forest.nearest(player.position, 3.0, "fallen")
			if not log_record.is_empty():
				return {"target":log_record, "point":Vector3(log_record.x, player.position.y, log_record.z), "name":"Tronco caído", "fallen":true}
			var plant: Dictionary = flora.nearby(player.position)
			if not plant.is_empty():
				return {"target":plant, "point":plant.point, "name":plant.kind}
		"chop":
			var tree: Dictionary = forest.nearest(player.position, 3.0)
			if not tree.is_empty():
				return {"target":tree, "point":Vector3(tree.x, player.position.y, tree.z), "name":"Árvore"}
		"fish":
			var point := nearby_water()
			if point.is_finite():
				return {"target":{"water":Vector2(point.x, point.z)}, "point":point, "name":"Margem para pescar"}
	return {}

func nearest_speaker() -> Dictionary:
	var result := {}
	var nearest := 2.65 * 2.65
	for person in society.people:
		if not person.alive or person.age < 6.0 or not is_instance_valid(person.actor):
			continue
		var distance: float = player.position.distance_squared_to(person.actor.position)
		if distance < nearest:
			nearest = distance
			var community := "Vila inicial"
			# P0: person.camp vem do save e pode estar fora do alcance.
			if campaign != null and person.get("camp") is int and person.camp >= 0 and person.camp < campaign.camps.size():
				var camp: Dictionary = campaign.camps[person.camp]
				community = camp.name if campaign.population(society, camp.id).size() > 1 else ""
			result = {"person":person, "people":society.people, "community":community}
	for id in continent.visuals.active:
		# P0: id e local_id vêm de estruturas que o save pode ter
		# deixado inconsistentes — nunca indexar sem verificar.
		if not continent.regions.has(id):
			continue
		var region: Dictionary = continent.regions[id]
		if not region.get("people") is Array:
			continue
		var sprites: Dictionary = continent.visuals.active[id].sprites
		for local_id in sprites:
			if not local_id is int or local_id < 0 or local_id >= region.people.size():
				continue
			var person: Dictionary = region.people[local_id]
			if not person.alive or person.age < 6.0:
				continue
			var distance: float = player.position.distance_squared_to(sprites[local_id].global_position)
			if distance < nearest:
				nearest = distance
				result = {"person":person, "people":region.people, "community":region.name}
	return result

func try_conversation() -> bool:
	if interface_open() or paused or camera_overview or not action.is_empty() or not body_actions.state.is_empty():
		return false
	if not furnishings.pending.is_empty() or (campaign != null and not campaign.placement.is_empty()):
		return false
	if terrain.depth(player.position.x, player.position.z) > .45:
		return false
	var speaker := nearest_speaker()
	if speaker.is_empty():
		return false
	close_hud_panels()
	reset_movement_input()
	if speaker.person.has("actor"):
		speaker.person.actor.orient(player.position-speaker.person.actor.position)
	expedition_ui.conversation.open(speaker)
	# Fase 13: missões de raças — conhecer outro povo e ouvir um
	# mestre de outra raça (título de Mestre/Ancião da Fase 4).
	var speaker_race := Races.race_of_person(speaker.person)
	if speaker_race != player_race():
		record_quest("meet_race")
		if Knowledge.title_of(speaker.person) != "":
			record_quest("learn_race")
	return true

func interact() -> void:
	# Fase 14: a gruta tem prioridade no seu territorio (entrar,
	# sair e loot das camaras) — fora dela, nada muda.
	if cave_try_interact():
		return
	# Dentro da gruta o E nao vira coleta comum nem conversa:
	# la dentro so vale sair, recolher loot das camaras e lutar.
	if cave_inside:
		status.text = "Saída ao sul, loot nas câmaras. A tocha (T) mostra o caminho."
		return
	# Fase 11: loot de lugar descoberto tem prioridade (E/toque Pegar).
	if collect_poi_loot():
		return
	# Fase 12: E contextual de doma — desmontar, montar ou oferecer
	# comida, conforme o animal por perto (mesmos verbos de U/Y).
	if not tutorial_active() and tame_context_action():
		return
	if campaign != null and furnishings.pending.is_empty() and campaign.placement.is_empty() and furnishings.prop_in_reach("Cama de madeira") and not interface_open():
		begin_action("sleep")
		return
	if not furnishings.nearest_chest().is_empty() or not try_conversation():
		begin_action("gather")

func interaction_hint() -> Dictionary:
	if paused or camera_overview or body_actions.state != "" or terrain.depth(player.position.x, player.position.z) > .45:
		return {}
	var chest: Dictionary = furnishings.nearest_chest()
	if not chest.is_empty() and furnishings.pending.is_empty() and (campaign == null or campaign.placement.is_empty()):
		return {"kind":"chest", "name":"Baú de madeira"}
	if not furnishings.pending.is_empty() or (campaign != null and not campaign.placement.is_empty()):
		return {"kind":"gather", "name":"Marcar neste local"}
	if campaign != null and furnishings.prop_in_reach("Cama de madeira"):
		return {"kind":"sleep", "name":"Cama de madeira"}
	var poi := nearest_poi(ExplorationZones.LOOT_RADIUS)
	if not poi.is_empty() and ExplorationZones.is_discovered(exploration_state, String(poi["id"])) and not (String(poi["id"]) in exploration_state.get("looted", [])):
		return {"kind":"gather", "name":String(poi["name"])}
	# Fase 14: dicas da gruta (entrar, sair, loot das camaras).
	var cave_hint := cave_interaction_hint()
	if not cave_hint.is_empty():
		return cave_hint
	# Fase 12: dica de doma/montaria (nunca durante o tutorial).
	if not tutorial_active():
		var tame_hint := tame_interaction_hint()
		if not tame_hint.is_empty():
			return tame_hint
	var speaker := nearest_speaker()
	var closest := {}
	var distance := INF
	for kind in ["gather", "chop", "fish"]:
		var candidate := action_candidate(kind)
		if not candidate.is_empty():
			var gap: float = player.position.distance_squared_to(candidate.point)
			if gap < distance:
				distance = gap
				closest = {"kind":kind, "name":candidate.name}
	return closest

func skill_rank(skill: String) -> int:
	return mini(5,int(character_profile.skills.get(skill,0))+floori(float(character_practice.get(skill,0))/8.0))

func record_practice(skill: String) -> void:
	character_practice[skill] = mini(40,int(character_practice.get(skill,0))+1)

func action_duration(kind: String, target: Dictionary) -> float:
	match kind:
		"chop":
			var duration := clampf(forest.tree_height(target)*.9, 5., 22.) if not target.is_empty() else 5.0
			return (duration*.62 if loadout.has_equipped("Machado de lenhador", bag) else duration)*(1.0-.08*skill_rank("craft"))
		"fish": return (5.2 if loadout.has_equipped("Vara de pesca", bag) else 8.0)*(1.0-.09*skill_rank("field"))
		_: return 1.1*(1.0-.08*skill_rank("field"))

func begin_action(kind: String) -> void:
	if kind == "interact":
		interact()
		return
	if kind == "talk":
		try_conversation()
		return
	# Fase 12: botoes de toque contextuais chamam begin_action com
	# o kind da dica — doma/montaria vai para a camada de verbos.
	if kind in ["tame_feed", "tame_mount", "tame_companion"]:
		combat_verb(kind)
		return
	if kind == "sleep":
		if campaign != null and furnishings.prop_in_reach("Cama de madeira") and not interface_open():
			status.text = campaign.rest()
		return
	if kind == "chest":
		try_open_chest()
		return
	if kind == "gather" and not furnishings.pending.is_empty() and not interface_open() and not paused and action.is_empty() and body_actions.state.is_empty():
		status.text = furnishings.confirm()
		return
	if campaign != null and kind=="gather" and not interface_open() and not paused and not camera_overview and action=="" and body_actions.state=="":
		if not campaign.placement.is_empty():
			status.text = campaign.mark(campaign.aiming_point(false))
			return
		if try_open_chest() or campaign.begin_labor() or campaign.harvest():
			return
	if campaign == null and kind == "gather" and try_open_chest():
		return
	if paused or camera_overview or interface_open() or body_actions.state != "" or not ACTION_KEYS.has(kind):
		return
	if action == kind:
		action = ""
		action_target = {}
		player.activity = "idle"
		status.text = "Ação cancelada."
		return
	if terrain.depth(player.position.x, player.position.z) > .45:
		status.text = "Volte à terra firme."
		return
	if not has_action_tool(kind):
		status.text = "Equipe um machado para cortar." if kind == "chop" else "Equipe uma vara para pescar."
		return
	var candidate := action_candidate(kind)
	if candidate.is_empty():
		match kind:
			"chop": status.text = "Aproxime-se de uma árvore."
			"fish": status.text = "Aproxime-se da margem."
			"gather":
				var plant: Dictionary = flora.nearby(player.position, false)
				status.text = "Aproxime-se de uma planta ou pedra." if plant.is_empty() else "%s ainda não está pronto para colher." % plant.kind
		return
	if not spend_player_energy(kind):
		return
	var point: Vector3 = candidate.point
	player.orient(point - player.position)
	if candidate.get("fallen", false):
		# A5: the fallen trunk is harvested in segments (+2 Madeira per hit,
		# trunk visibly shrinks; the stump remains at the end).
		var collected: int = forest.chop_log(candidate.target, player.position)
		action_target = {}
		action = ""
		player.activity = "idle"
		bag["Madeira"] = int(bag.get("Madeira", 0)) + collected
		if collected > 0:
			record_practice("field")
		var seg_left := int(candidate.target.get("log_segments", 0))
		status.text = "+%d Madeira · tronco: %d trechos" % [collected, seg_left] if seg_left > 0 else "+%d Madeira · restou o toco" % collected
		return
	# Fase 9: recolher a carcaça com E é imediato, como o tronco caído.
	if candidate.get("loot", false):
		collect_loot(candidate.target)
		action_target = {}
		action = ""
		player.activity = "idle"
		return
	action_target = candidate.target
	action_timer = action_duration(kind, action_target)
	action_hits = int(action_target.get("chops", 0)) if kind == "chop" else 0
	action = kind
	player.action_phase = 0.0
	player.activity = kind
	status.text = ACTION_PROGRESS[kind]
func has_action_tool(kind: String) -> bool:
	match kind:
		"chop": return loadout.has_equipped("Machado de lenhador", bag)
		"fish": return loadout.has_equipped("Vara de pesca", bag)
	return true

func spend_player_energy(kind: String) -> bool:
	if survival.spend(kind):
		return true
	status.text = "Pouca energia. Pare para descansar."
	return false

func land_player() -> void:
	var damage := survival.land(body_actions.vertical_speed)
	body_actions.land()
	if damage > 0:
		status.text = "Queda forte · −%d de vida" % damage

func end_life() -> void:
	if tutorial_active():
		# Fase 10: morrer no tutorial nao encerra a jornada nem
		# perde o progresso — volta ao spawn com metade da vida.
		survival.health = 50.0
		survival.energy = maxf(survival.energy, 50.0)
		survival.food = maxf(survival.food, 50.0)
		survival.hydration = maxf(survival.hydration, 50.0)
		stamina = stamina_max()
		blocking = false
		lock_target = {}
		if is_mounted():
			dismount()
		tutorial_lock = false
		action = ""
		action_target = {}
		body_actions.reset()
		player.position = Vector3(frontier_spawn.x, base_height(frontier_spawn.x, frontier_spawn.y), frontier_spawn.y)
		player.activity = "idle"
		reset_movement_input()
		status.text = "Você caiu, mas o tutorial continua. Sem perder o progresso."
		return
	# Fase 11: morrer com recurso raro não fecha "voltar vivo".
	exploration_state["carrying_rare"] = false
	# Fase 12: morrer tambem nao fecha "voltar vivo com a montaria".
	taming_state["left_home_mounted"] = false
	# Fase 14: morrer com o Cristal nao fecha "voltar vivo com o
	# Cristal"; quem morre dentro acorda na boca ao carregar
	# (setup_cave reposiciona quem salvou dentro dos limites).
	cave_state["carrying_crystal"] = false
	cave_state["inside"] = false
	cave_inside = false
	paused = true
	close_hud_panels()
	reset_movement_input()
	persist_progress()
	var defeat := AcceptDialog.new()
	defeat.title = "Fim da jornada"
	defeat.dialog_text = "Você morreu. Volte ao menu para começar outra campanha ou carregar um salvamento manual."
	defeat.ok_button_text = "Voltar ao menu"
	var leave := func(): get_tree().change_scene_to_file("res://TitleMenu.tscn")
	defeat.confirmed.connect(leave)
	defeat.canceled.connect(leave)
	add_child(defeat)
	defeat.popup_centered()

func nearby_warmth() -> float:
	if campaign == null:
		return 0.0
	var point := campaign.player_point()
	for work in campaign.works.records:
		if campaign.warm_fire(work, point):
			return minf(14.0, maxf(0.0, 22.0-temperature()))
	return 0.0

func nearby_water(fresh_only: bool = false) -> Vector3:
	for i in range(16):
		var angle := i * TAU / 16.0
		var point: Vector3 = player.position + Vector3(cos(angle), 0, sin(angle)) * 3.5
		if terrain.depth(point.x, point.z) > .35 and (not fresh_only or terrain.sample(terrain.factors, point.x, point.z) >= .65):
			return point
	return Vector3.INF

func consume_from_bag(item: String) -> String:
	var is_water := item == PlayerSurvival.WATER_ITEM
	if not is_water and not PlayerSurvival.FOOD.has(item):
		return "Este item não pode ser consumido."
	var amount := int(bag.get(item, 0))
	if amount < 1:
		return "Esse item acabou."
	if action != "" or body_actions.state != "":
		return "Termine a ação atual antes de consumir um item."
	if terrain.depth(player.position.x, player.position.z) > .45:
		return "Fique em terra firme para consumir um item."
	if is_water:
		if survival.hydration >= PlayerSurvival.CAPACITY - .1:
			return "Você já está hidratado."
		survival.drink()
	else:
		if survival.food >= PlayerSurvival.CAPACITY - .1:
			return "Você já está saciado."
		survival.eat(item)
	if amount == 1:
		bag.erase(item)
	else:
		bag[item] = amount - 1
	return "Você bebeu água." if is_water else "Você comeu %s." % item.to_lower()

func refresh_inventory_gear() -> void:
	if is_instance_valid(player.skinned):
		player.skinned.set_inventory_gear(loadout.equipped)

func use_inventory_item(item: String, from_shortcut: bool = false) -> String:
	var result := ""
	if int(bag.get(item, 0)) <= 0:
		result = "Esse item acabou."
	elif InventoryItems.is_food(item):
		result = consume_from_bag(item)
	elif paused or action != "" or body_actions.state != "":
		result = "Termine a ação atual antes de usar esse item."
	elif InventoryItems.EQUIPMENT.has(item):
		var use_action: String = InventoryItems.EQUIPMENT[item].get("action", "")
		if from_shortcut and loadout.has_equipped(item, bag) and not use_action.is_empty():
			if use_action == "fight":
				begin_body_action(use_action)
			else:
				begin_action(use_action)
			return status.text
		result = loadout.equip(item, bag)
		refresh_inventory_gear()
	elif InventoryItems.FURNITURE.has(item):
		close_hud_panels()
		if campaign != null:
			campaign.cancel_placement()
		furnishings.pending = item
		result = "Aponte para o local · E posiciona %s · Esc cancela" % item.to_lower()
	else:
		result = "%s · %d na mochila" % [item, bag[item]]
	status.text = result
	expedition_ui.refresh_shortcuts()
	return result

func craft_inventory_item(item: String) -> String:
	if paused or action != "" or body_actions.state != "":
		return "Termine a ação atual antes de fabricar."
	var recipe: Dictionary = InventoryItems.RECIPES.get(item, {})
	if recipe.is_empty():
		return "Receita indisponível."
	if terrain.depth(player.position.x, player.position.z) > .15:
		return "Volte à terra firme para fabricar."
	if (item != "Sopa de hortaliças") and not inventory_workshop_near():
		return "Aproxime-se de uma bancada pronta. A primeira pode ser construída pelo menu Obras."
	if item == "Sopa de hortaliças" and campaign != null and nearby_warmth() <= 0.0:
		return "Aproxime-se de uma fogueira acesa."
	for material in recipe.needs:
		if int(bag.get(material, 0)) < int(recipe.needs[material]):
			return "Falta %s para fabricar %s." % [material.to_lower(), item.to_lower()]
	for material in recipe.needs:
		bag[material] -= int(recipe.needs[material])
		if bag[material] <= 0:
			bag.erase(material)
	add_item(item)
	record_practice("craft")
	return "Fabricado · %s" % item

func inventory_workshop_near() -> bool:
	if campaign != null:
		var point := campaign.player_point()
		return campaign.works.records.any(func(work):
			return work.kind in ["bench", "workshop"] and work.complete and point.distance_to(work.a) < 4.0
		)
	return player.position.distance_to(society.depot()) < 4.0

func can_trade_inventory() -> bool:
	if campaign != null:
		return campaign.near_camp(campaign.player_point(), 11.0) >= 0 or not continent.nearby(player.position, 11.0).is_empty()
	return player.position.distance_to(society.depot()) < 11.0 or not continent.nearby(player.position, 11.0).is_empty()

func buy_inventory_leather() -> String:
	if not can_trade_inventory():
		return "Aproxime-se de um acampamento ou povoado."
	if society.sandbox.coins < 2:
		return "O couro custa duas moedas."
	society.sandbox.coins -= 2
	if campaign != null:
		var id := campaign.near_camp(campaign.player_point(), 11.0)
		if id >= 0:
			campaign.camps[id].coins += 2
		else:
			var market: Dictionary = continent.nearby(player.position, 11.0)
			market.treasury += 2
	else:
		society.treasury += 2
	add_item("Couro")
	return "Comprado · Couro"

func take_combat_hit(amount: float) -> int:
	# Fase 9.1: i-frames da esquiva e parry anulam; bloqueio reduz e
	# drena stamina; sem stamina o bloqueio quebra (guard break).
	var now := Time.get_ticks_msec()
	var resolved := AnimalCombat.resolve_incoming(amount, {
		"iframes": body_actions.state == "dodge" and AnimalCombat.dodge_has_iframes(body_actions.elapsed),
		"parry": blocking and now <= parry_until_msec,
		"blocking": blocking,
		"stamina": stamina,
	})
	stamina = maxf(0.0, stamina - float(resolved.stamina_cost))
	if float(resolved.stamina_cost) > 0.0:
		stamina_delay = AnimalCombat.STAMINA_REGEN_DELAY
	match String(resolved.outcome):
		"evaded":
			return 0
		"parried":
			riposte_until_msec = now + int(AnimalCombat.RIPOSTE_WINDOW * 1000.0)
			status.text = "Parry! Ataque leve agora para o contra-ataque."
			return 0
		"guard_break":
			blocking = false
			status.text = "Bloqueio quebrado — sem fôlego!"
	# Fase 13: dano sofrido da raça (elfo +10%, anão −10%).
	var impact := maxi(1, roundi(float(resolved.damage)*(1.0-loadout.protection(bag))*Races.modifier(player_race(), "damage_taken")))
	survival.health = maxf(0, survival.health-impact)
	player.react("hurt", .4)
	# Fase 12: dano montado derruba o jogador, com espera para
	# remontar. Esquiva/parry nao chegam aqui (dano zero acima).
	if is_mounted() and Taming.should_dismount(float(impact)):
		dismount(true)
	return impact

func eat_carried_food() -> void:
	if interface_open():
		return
	for item in PlayerSurvival.FOOD:
		if int(bag.get(item, 0)) > 0:
			status.text = consume_from_bag(item)
			return
	status.text = "Colha frutas para comer. Abra a mochila com B."

func drink_water() -> void:
	if interface_open() or action != "" or body_actions.state != "":
		return
	if survival.hydration >= PlayerSurvival.CAPACITY - .1:
		status.text = "Você já está hidratado."
		return
	if terrain.depth(player.position.x, player.position.z) > .45:
		status.text = "Volte à margem para beber."
		return
	var economy = society.economy
	if campaign == null and economy.nearby(player.position, economy.granary_position, 4.0) and economy.dry(economy.granary_position) and society.water >= 1.0:
		society.water -= 1.0
		survival.drink()
		status.text = "Você bebeu água do celeiro."
	elif nearby_water(true).is_finite():
		survival.drink()
		status.text = "Você bebeu água doce."
	elif int(bag.get(PlayerSurvival.WATER_ITEM, 0)) > 0:
		status.text = consume_from_bag(PlayerSurvival.WATER_ITEM)
	else:
		status.text = "Procure uma margem de água doce." if campaign != null else "Beba no celeiro ou numa margem de água doce."

func update_player_work_pose(dt: float) -> void:
	if action.is_empty():
		player.set_work_pose(Vector3.INF, 0.0, 0.0)
		return
	var target := Vector3.INF
	match action:
		"gather":
			target = action_target.get("point", Vector3.INF)
			if target.is_finite():
				target.y += .18 if action_target.get("kind", "") in ["Pedra", "Morango silvestre"] else .52
		"chop":
			target = Vector3(action_target.x, base_height(action_target.x, action_target.z) + .88, action_target.z)
		"fish":
			var point: Vector2 = action_target.get("water", Vector2(player.position.x, player.position.z))
			target = Vector3(point.x, terrain.water_level(point.x, point.y) + .015, point.y)
	var duration := action_duration(action, action_target)
	player.set_work_pose(target, duration - action_timer + dt, duration)

func update_action(dt: float) -> void:
	if action=="": return
	if not has_action_tool(action):
		action = ""
		player.activity = "idle"
		status.text = "Ação interrompida. A ferramenta precisa estar equipada."
		return
	if terrain.depth(player.position.x,player.position.z)>.45:
		action=""
		player.activity="idle"
		status.text="Ação interrompida pela água."
		return
	action_timer-=dt
	# A5: axe hits land during the chop action — each hit deepens the
	# visible notch (forest.chop); the last hit fells the tree.
	if action=="chop" and action_target.get("state","") == "alive":
		var needed: int = forest.chops_needed(action_target)
		var duration := action_duration(action, action_target)
		var progress := clampf(1.0 - action_timer/maxf(duration, .01), 0.0, 1.0)
		while action_hits < needed-1 and progress >= float(action_hits+1)/float(needed):
			forest.chop(action_target, player.position)
			action_hits += 1
	if action_timer>0: return
	if action=="chop":
		if action_target.get("state","") == "alive":
			var result: Dictionary = forest.chop(action_target,player.position)
			if result.get("felled", false):
				record_practice("craft")
				status.text="Árvore cortada."
				record_quest("chop")
			else:
				status.text="O entalhe aprofunda (%d/%d)." % [int(result.get("chops",0)), int(result.get("needed",0))]
	elif action=="fish":
		var species: String=fish_ecology.catch_at(action_target.get("water",Vector2(player.position.x,player.position.z)))
		if species!="":
			add_item(species)
			record_practice("field")
			record_quest("fish")
		else:
			status.text="Nenhum peixe fisgado. Tente outra margem."
	elif action=="gather":
		var crop: String = flora.collect(action_target)
		if not crop.is_empty():
			add_item(crop)
			record_practice("field")
			record_quest("gather")
			if crop == "Pedra" and loadout.has_equipped("Picareta", bag):
				bag[crop] += 1
				status.text = "+2 Pedra · Picareta"
			# Fase 11: achado extra pela tabela do bioma (costa=Sal,
			# montanha=Pedra/Ferramentas raras, mata/campo=Erva).
			var bonus := ExplorationZones.bonus_for_biome(terrain.biome(player.position.x, player.position.z), rng.randf())
			if not bonus.is_empty() and bonus != crop:
				bag[bonus] = int(bag.get(bonus, 0)) + 1
				status.text += " · +%s do bioma" % bonus
				if bonus in ExplorationZones.RARE_ITEMS:
					exploration_state["carrying_rare"] = true
		else:
			status.text = "O recurso já não está disponível."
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
	if campaign != null:
		campaign.day_start(society,day,rainfall())
	if campaign != null or not is_instance_valid(continent) or continent.scheduler.home_active():
		society.daily(day, rainfall(), temperature())
		if second_village_enabled and society2 != null: society2.daily(day, rainfall(), temperature())
		# Fase 9: nasce o tigre da visita agendada, ou ele vai embora.
		_handle_tiger_visit()
	salina.daily()
	if is_instance_valid(continent):
		var main: Dictionary={}
		if continent.scheduler.home_active():
			var live: int=society.people.filter(func(p): return p.alive).size()
			var workers: int=society.people.filter(func(p): return p.alive and p.age>=18 and p.age<65 and p.health>40).size()
			main={"live":live,"workers":workers,"houses":society.houses.size(),"food":society.food}
		main["frontier"] = campaign != null
		continent.advance_day(day,rainfall(),temperature(),main,campaign != null)
		if campaign != null:
			campaign.record_regional_events()
		if campaign == null and continent.scheduler.home_active():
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
	var overnight: float = 1440.0 - clock + 420.0
	survival.sleep(overnight)
	world_time += overnight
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
	village_panel = VillagePanel.new()
	root.add_child(village_panel)
	village_panel.setup(self, root)

func toggle_village() -> void:
	if campaign != null:
		show_campaign(1)
		return
	if village_panel.visible:
		village_panel.hide()
		expedition_ui.tick()
		return
	close_hud_panels()
	reset_movement_input()
	update_discoveries()
	village_panel.open()
	expedition_ui.tick()

func toggle_backpack() -> void:
	var open := not expedition_ui.bag_open()
	close_hud_panels()
	reset_movement_input()
	expedition_ui.set_bag(open)
	expedition_ui.tick()

func try_open_chest() -> bool:
	if paused or camera_overview or interface_open() or not action.is_empty() or not body_actions.state.is_empty() or terrain.depth(player.position.x, player.position.z) > .45:
		return false
	var chest: Dictionary = furnishings.nearest_chest()
	if chest.is_empty():
		return false
	close_hud_panels()
	reset_movement_input()
	expedition_ui.chest.open(chest)
	return true

func close_hud_panels() -> void:
	expedition_ui.conversation.close()
	expedition_ui.chest.close()
	if campaign != null and is_instance_valid(campaign.panel):
		campaign.panel.hide()
	if expedition_ui.map_open():
		expedition_ui.set_map(false)
	expedition_ui.set_bag(false)
	village_panel.hide()
	menu_open = false
	panel.hide()

func reset_movement_input() -> void:
	input_vector = Vector2.ZERO
	if is_instance_valid(expedition_ui) and is_instance_valid(expedition_ui.joystick):
		expedition_ui.joystick.reset()

func interface_open() -> bool:
	return menu_open or gameplay_overlay_open()

func gameplay_overlay_open() -> bool:
	return expedition_ui.conversation.visible or (campaign != null and is_instance_valid(campaign.panel) and campaign.panel.visible) or expedition_ui.map_open() or expedition_ui.bag_open() or expedition_ui.chest.visible or village_panel.visible or (is_instance_valid(building_catalog) and building_catalog.visible) or (is_instance_valid(continent_dialog) and continent_dialog.visible)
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
	expedition_ui.location.text = continent.label(continent.territory_at(player.position)) if is_instance_valid(continent) else "Living World"
	if campaign != null:
		var camp_id := campaign.near_camp(campaign.player_point(),20.0)
		if camp_id >= 0:
			expedition_ui.location.text = campaign.camps[camp_id].name
		elif continent.territory_at(player.position) == "vila_inicial":
			expedition_ui.location.text = "Terras livres"
	var live=0
	for p in society.people:
		if p.alive: live+=1
	# Fase 9: avisa ao entrar numa zona de perigo (regions.gd). O aviso
	# só dispara quando o nível muda — não a cada frame.
	var danger := Regions.danger_at(player.position.x, player.position.z)
	if danger != last_danger_level:
		last_danger_level = danger
		if danger > 0 and not tutorial_active():
			var zone := ExplorationZones.zone_at(player.position.x, player.position.z)
			status.text = "%s (%s) · %s Recomendado: %s (nível %d). %s" % [String(zone["name"]), String(zone["region_name"]), Regions.danger_label(danger), String(zone["gear"]), int(zone["level"]), String(zone["hint"])]
	if show_simulation_telemetry:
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
	else:
		hud.text = ""

func save_game() -> void:
	var result := WorldSave.SaveFile.write(WorldSave.snapshot(self), WorldSave.SaveFile.FRONTIER if campaign != null else WorldSave.SaveFile.PATH)
	toggle_menu()
	status.text = "Partida salva." if result==OK else "Falha ao salvar: " + error_string(result)

func load_game() -> void:
	var saved := WorldSave.read(WorldSave.SaveFile.FRONTIER if campaign != null else WorldSave.SaveFile.PATH)
	if saved.is_empty():
		saved = WorldSave.read(WorldSave.SaveFile.FRONTIER_AUTOSAVE if campaign != null else WorldSave.SaveFile.AUTOSAVE)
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

func _process(dt: float) -> void:
	if is_instance_valid(expedition_ui):
		expedition_ui.tick()
		expedition_ui.compass.update_heading(player.facing, dt)
	if get_tree().current_scene != self or not is_node_ready():
		return
	autosave_clock += dt
	if autosave_clock >= AUTOSAVE_SECONDS:
		persist_progress()

func persist_progress() -> Error:
	autosave_clock = 0.0
	exploration.explore(player.position)
	return WorldSave.SaveFile.write(WorldSave.snapshot(self), WorldSave.SaveFile.FRONTIER_AUTOSAVE if campaign != null else WorldSave.SaveFile.AUTOSAVE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and get_tree().current_scene == self:
		save_and_quit()

func save_and_quit() -> void:
	if closing_game:
		return
	var result := persist_progress()
	if result == OK:
		closing_game = true
		get_tree().quit()
		return
	var alert := AcceptDialog.new()
	alert.title = "Falha ao salvar"
	alert.dialog_text = "O progresso continua aberto. " + error_string(result)
	alert.add_button("Sair sem salvar", false, "leave")
	alert.custom_action.connect(func(_action: StringName): get_tree().quit())
	add_child(alert)
	alert.popup_centered()

func save_and_return_to_title() -> void:
	var saved := persist_progress()
	if saved != OK:
		status.text = "Não foi possível guardar a partida atual."
		return
	var result := get_tree().change_scene_to_file("res://TitleMenu.tscn")
	if result != OK:
		status.text = "Não foi possível abrir o menu principal."

func toggle_exploration() -> void:
	var open := not expedition_ui.map_open()
	close_hud_panels()
	reset_movement_input()
	if open:
		exploration.explore(player.position)
		expedition_ui.set_map(true)
	expedition_ui.tick()


func settings_section(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(options)
	return options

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
	var root := ExpeditionUI.new()
	canvas.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.setup(self)
	expedition_ui = root
	if campaign != null:
		campaign.panel = CampaignPanel.new()
		root.add_child(campaign.panel)
		campaign.panel.setup(self,root)
	hud = root.information
	status = root.status
	panel=PanelContainer.new()
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -261
	panel.offset_right = 261
	panel.set_anchor_and_offset(SIDE_TOP, .10, 0)
	panel.set_anchor_and_offset(SIDE_BOTTOM, .90, 0)
	var menu_body := VBoxContainer.new()
	panel.add_child(menu_body)
	var menu_head := HBoxContainer.new()
	menu_body.add_child(menu_head)
	var title := root.text_label("Menu da partida", 27, ExpeditionUI.PAPER, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_head.add_child(title)
	button(menu_head, "Voltar", toggle_menu)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_body.add_child(tabs)
	var box := settings_section(tabs, "Partida")
	button(box,"Começar do zero",start_new_campaign)
	button(box,"Retomar campanha",switch_campaign_saved.bind(true))
	button(box,"Retomar Vila inicial",switch_campaign_saved.bind(false))
	button(box,"Salvar partida",save_game)
	button(box,"Repetir tutorial",restart_tutorial)
	button(box,"Carregar partida",load_game)
	button(box,"Salvar e voltar ao menu principal",save_and_return_to_title)
	button(box,"Salvar e sair",save_and_quit)
	button(box, "Pausar / retomar", func():
		paused = not paused
		status.text = "Simulação em pausa." if paused else "Simulação retomada."
	)
	button(box,"Tempo 1× / 2× / 4× / 8×",func(): rate=1. if rate>=8. else rate*2.)
	button(box, "Abrir mochila · B", toggle_backpack)
	box = settings_section(tabs, "Mundo")
	button(box,"Mapa de exploração",toggle_exploration)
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
	var diagnostics := CheckButton.new()
	diagnostics.text = "Dados de simulação"
	diagnostics.button_pressed = show_simulation_telemetry
	diagnostics.toggled.connect(func(enabled: bool):
		show_simulation_telemetry = enabled
		update_hud()
	)
	box.add_child(diagnostics)
	box = settings_section(tabs, "Visual")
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
	torch_toggle=CheckButton.new()
	torch_toggle.text="Tocha do jogador"
	torch_toggle.button_pressed=torch_enabled
	torch_toggle.toggled.connect(set_player_torch)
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
	box = settings_section(tabs, "Locais")
	button(box,"Doar peixes no celeiro",func(): status.text = donate_fish())
	button(box,"Catálogo de construções",func(): building_catalog.popup_centered())
	button(box,"Visitar cachoeira",visit_cascade)
	button(box,"Soltar tronco na água",spawn_test_log)
	button(box,"Recolher tronco",collect_log)
	button(box,"Visitar costa",visit_coast)
	button(box,"Visitar lago",func(): player.position=Vector3(terrain.lake.x+60,base_height(terrain.lake.x+60,terrain.lake.y),terrain.lake.y))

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
	root.move_child(root.atlas_overlay, root.get_child_count() - 2)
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
	var open := not (menu_open or expedition_ui.map_open() or expedition_ui.bag_open() or village_panel.visible)
	close_hud_panels()
	menu_open = open
	panel.visible = open
	reset_movement_input()
	update_hud()
	expedition_ui.tick()


func set_player_torch(enabled: bool) -> void:
	torch_enabled = enabled
	if is_instance_valid(torch_toggle):
		torch_toggle.set_pressed_no_signal(enabled)

func start_new_campaign() -> void:
	if get_tree().current_scene != self:
		return
	if persist_progress() != OK:
		status.text = "Não foi possível guardar a partida atual."
		return
	WorldSave.open_creator_on_title = true
	if get_tree().change_scene_to_file("res://TitleMenu.tscn") != OK:
		WorldSave.open_creator_on_title = false
		status.text = "Falha ao abrir o criador de personagem."

func switch_campaign_saved(frontier_slot: bool) -> void:
	var manual: String = WorldSave.SaveFile.FRONTIER if frontier_slot else WorldSave.SaveFile.PATH
	var automatic: String = WorldSave.SaveFile.FRONTIER_AUTOSAVE if frontier_slot else WorldSave.SaveFile.AUTOSAVE
	var saved := WorldSave.latest(manual,automatic)
	if saved.is_empty():
		status.text = "Ainda não há uma partida salva nesse modo."
		if menu_open: toggle_menu()
		return
	if get_tree().current_scene == self and persist_progress() != OK:
		status.text = "Não foi possível guardar a partida atual."
		return
	WorldSave.pending = saved
	if get_tree().reload_current_scene()!=OK:
		WorldSave.pending = {}
		status.text = "Falha ao carregar a partida."

func show_campaign(tab: int = 0) -> void:
	if campaign == null:
		return
	var already: bool = campaign.panel.visible and campaign.panel.tabs.current_tab == tab
	close_hud_panels()
	reset_movement_input()
	if not already:
		campaign.cancel_placement()
		campaign.panel.open(tab)

func _unhandled_input(event: InputEvent) -> void:
	# Fase 10: o prompt do tutorial segue o ultimo dispositivo usado.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		last_input_kind = "touch"
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		last_input_kind = "gamepad"
	elif event is InputEventMouseButton or event is InputEventKey:
		last_input_kind = "desktop"
	# Fase 11: mapa de exploração — M (teclado) ou View/Select
	# (controle); no toque é o botão Mapa. Fecha se já estiver aberto.
	if event.is_action_pressed("exploration_map"):
		toggle_exploration()
		get_viewport().set_input_as_handled()
		return
	# Fase 9.1: verbos Souls por acao de input (mouse/teclado/controle).
	# Botoes de toque chamam combat_verb() direto, sem passar por aqui.
	if not interface_open() and not paused and not camera_overview:
		for verb in ["light", "heavy", "dodge", "lock_on", "interact"]:
			if event.is_action_pressed("combat_" + verb):
				# Na marcacao de obra da campanha, o clique esquerdo marca.
				if verb == "light" and campaign != null and not campaign.placement.is_empty():
					break
				combat_verb(verb)
				get_viewport().set_input_as_handled()
				return
		for tame_verb in ["tame_feed", "tame_mount", "tame_companion"]:
			if event.is_action_pressed(tame_verb):
				combat_verb(tame_verb)
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("combat_block") or event.is_action_pressed("combat_parry"):
			combat_verb("block_start")
			get_viewport().set_input_as_handled()
			return
		if event.is_action_released("combat_block") or event.is_action_released("combat_parry"):
			combat_verb("block_end")
			get_viewport().set_input_as_handled()
			return
	if campaign == null or campaign.placement.is_empty() or interface_open():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if expedition_ui.touch_controls and expedition_ui.joystick.get_global_rect().has_point(event.position):
			return
		status.text = campaign.mark(campaign.aiming_point(true))
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		last_input_kind = "desktop"
		if expedition_ui.conversation.visible:
			if event.physical_keycode in [KEY_ESCAPE, KEY_E]:
				expedition_ui.conversation.close()
			get_viewport().set_input_as_handled()
			return
		if expedition_ui.chest.visible and event.physical_keycode in [KEY_ESCAPE, KEY_E]:
			expedition_ui.chest.close()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_ESCAPE and not furnishings.pending.is_empty():
			furnishings.pending = ""
			status.text = "Posicionamento cancelado."
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_E and event.ctrl_pressed and not interface_open() and not paused:
			status.text = furnishings.reclaim()
			get_viewport().set_input_as_handled()
			return
		if campaign != null and (event.physical_keycode in [KEY_P,KEY_J] or (event.physical_keycode==KEY_ESCAPE and (campaign.panel.visible or not campaign.placement.is_empty()))):
			if event.physical_keycode==KEY_ESCAPE:
				campaign.panel.hide()
				campaign.cancel_placement()
				status.text = "Modo de marcação encerrado."
			else:
				if event.physical_keycode==KEY_J:
					tutorial_objectives_opened()
				show_campaign(0 if event.physical_keycode==KEY_P else 2)
			get_viewport().set_input_as_handled()
			return
		if expedition_ui.handle_hud_key(event.physical_keycode):
			get_viewport().set_input_as_handled()
			return
		match event.physical_keycode:
			KEY_G: eat_carried_food()
			KEY_H: drink_water()
			KEY_C: begin_action("chop")
			KEY_E: interact()
			KEY_R: begin_action("fish")
			KEY_Z: begin_body_action("jump")
			KEY_X: begin_body_action("dive")
			# Espaco = esquiva, F = bloqueio/parry, Q/botao do meio =
			# mira: tratados como acoes em _unhandled_input (Fase 9.1).
			KEY_M: toggle_exploration()
			KEY_I,KEY_ESCAPE: toggle_menu()
			KEY_V: toggle_village()
			KEY_O: toggle_free_camera()
			KEY_B: toggle_backpack()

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
	map.exploration=exploration
	map.main_population=society.people.filter(func(p): return p.alive).size()
	box.add_child(map)
	var note:=Label.new()
	note.text="Ponto branco: jogador · rotas vermelhas: embargo\nConfederações compartilham cor; limites são geográficos."
	box.add_child(note)
	for r in continent.regions.values():
		if not exploration.contains(r.center): continue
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


## Fase 12: doma e montaria. As regras puras vivem em
## ecosystem/taming.gd; aqui ficam a busca de animais, os verbos
## (oferecer/montar/seguir-esperar) e o movimento da companhia.
## Desktop (U/Y/N), controle (Y/A/DPad cima) e toque (botao
## contextual da dica) chamam combat_verb() — camada unica.

func find_animal_by_id(animal_id: int) -> Dictionary:
	if animal_id < 0 or not is_instance_valid(continent):
		return {}
	for habitat in continent.ecosystem.habitats.values():
		for animal in habitat.animals:
			if int(animal.get("id", -1)) == animal_id:
				return {"habitat": habitat, "animal": animal}
	return {}


func tamed_animals() -> Array:
	var result: Array = []
	if not is_instance_valid(continent):
		return result
	for habitat in continent.ecosystem.habitats.values():
		for animal in habitat.animals:
			if bool(animal.get("tamed", false)):
				result.append({"habitat": habitat, "animal": animal})
	return result


func mounted_animal() -> Dictionary:
	var found := find_animal_by_id(int(taming_state.get("mounted_id", -1)))
	if found.is_empty() or not bool(found.animal.get("tamed", false)):
		return {}
	return found


func is_mounted() -> bool:
	return int(taming_state.get("mounted_id", -1)) >= 0 and not mounted_animal().is_empty()


func nearest_tame_candidate() -> Dictionary:
	if not is_instance_valid(continent):
		return {}
	var origin := Vector2(player.position.x, player.position.z)
	var best: Dictionary = {}
	var best_d := Taming.FEED_RANGE
	var now := Time.get_ticks_msec()
	for habitat in continent.ecosystem.habitats.values():
		for animal in habitat.animals:
			if not Taming.can_offer(animal, now):
				continue
			var d := Vector2(animal.position).distance_to(origin)
			if d < best_d:
				best_d = d
				best = {"habitat": habitat, "animal": animal, "distance": d}
	return best


func nearest_mount_candidate() -> Dictionary:
	var origin := Vector2(player.position.x, player.position.z)
	var best: Dictionary = {}
	var best_d := Taming.MOUNT_RANGE
	for entry in tamed_animals():
		var animal: Dictionary = entry.animal
		if not Taming.is_mountable(String(animal.get("kind", ""))):
			continue
		var d := Vector2(animal.position).distance_to(origin)
		if d < best_d:
			best_d = d
			best = entry
	return best


func tame_interaction_hint() -> Dictionary:
	if is_mounted():
		return {"kind": "tame_mount", "name": "Desmontar de %s" % Taming.display_name(mounted_animal().animal)}
	var mount_cand := nearest_mount_candidate()
	if not mount_cand.is_empty():
		return {"kind": "tame_mount", "name": "Montar em %s" % Taming.display_name(mount_cand.animal)}
	var feed_cand := nearest_tame_candidate()
	if not feed_cand.is_empty() and Taming.taming_unlocked(quests_state):
		var animal: Dictionary = feed_cand.animal
		var kind := String(animal.get("kind", ""))
		var food := Taming.food_in_bag(kind, bag)
		if not food.is_empty():
			return {"kind": "tame_feed", "name": "%s selvagem — oferecer %s (%d/%d)" % [Taming.label_for(kind), food, int(animal.get("tame_feeds", 0)), Taming.feeds_needed(kind)]}
		return {"kind": "tame_feed", "name": "%s selvagem — gosta de %s" % [Taming.label_for(kind), " ou ".join(Taming.foods_for(kind))]}
	for entry in tamed_animals():
		var animal: Dictionary = entry.animal
		if Vector2(animal.position).distance_to(Vector2(player.position.x, player.position.z)) < 4.0:
			return {"kind": "tame_companion", "name": "%s — %s" % [Taming.display_name(animal), "esperar aqui" if String(taming_state.get("follow_mode", "follow")) == "follow" else "seguir você"]}
	return {}


## E contextual: desmonta, monta ou oferece, nessa ordem.
func tame_context_action() -> bool:
	if is_mounted():
		dismount()
		return true
	if not nearest_mount_candidate().is_empty():
		do_mount_toggle()
		return true
	if not nearest_tame_candidate().is_empty():
		do_feed()
		return true
	return false


func do_feed() -> void:
	if action != "" or body_actions.state != "":
		return
	if not Taming.taming_unlocked(quests_state):
		status.text = "Domar abre depois de colher 3 alimentos ou caçar um animal (objetivos com J)."
		return
	if tamed_animals().size() >= Taming.MAX_TAMED:
		status.text = "Você já tem %d companheiros. Cuide deles antes de domar outro." % Taming.MAX_TAMED
		return
	var cand := nearest_tame_candidate()
	if cand.is_empty():
		status.text = "Nenhum animal domável por perto. Cabra, cervo, galinha e coelho adultos aceitam comida."
		return
	var animal: Dictionary = cand.animal
	var kind := String(animal.get("kind", ""))
	var food := Taming.food_in_bag(kind, bag)
	if food.is_empty():
		status.text = "%s gosta de %s. Colha frutas com E e volte devagar." % [Taming.label_for(kind), " ou ".join(Taming.foods_for(kind))]
		return
	if int(bag.get(food, 0)) <= 1:
		bag.erase(food)
	else:
		bag[food] = int(bag[food]) - 1
	var calm: bool = recent_speed < Taming.CALM_SPEED and lock_target.is_empty()
	var result := Taming.offer_result(kind, int(animal.get("tame_feeds", 0)), calm, rng.randf())
	animal["tame_feeds"] = int(result["feeds"])
	match String(result["outcome"]):
		"fled":
			animal["tame_cooldown_until"] = Time.get_ticks_msec() + int(Taming.FLEE_COOLDOWN_SECONDS * 1000.0)
			var away: Vector2 = (Vector2(animal.position) - Vector2(player.position.x, player.position.z))
			away = away.normalized() if away.length() > .1 else Vector2.from_angle(rng.randf() * TAU)
			var fled_to: Vector2 = Vector2(animal.position) + away * 5.0
			fled_to.x = clampf(fled_to.x, 4.0, 1020.0)
			fled_to.y = clampf(fled_to.y, 4.0, 1020.0)
			if terrain.depth(fled_to.x, fled_to.y) <= .12:
				animal.position = fled_to
			status.text = "%s se assustou e fugiu. Aproxime-se devagar, sem correr, e tente de novo." % Taming.label_for(kind)
		"fed":
			status.text = "%s aceitou %s. Confiança %d/%d — continue oferecendo com calma." % [Taming.label_for(kind), food, int(result["feeds"]), Taming.feeds_needed(kind)]
		"tamed":
			Taming.apply_tame(animal, rng)
			record_quest("tame")
			if Taming.is_mountable(kind):
				status.text = "%s agora é seu companheiro! Monte com Y/toque Montar/A no controle." % Taming.display_name(animal)
			else:
				status.text = "%s agora é seu companheiro e vai seguir você!" % Taming.display_name(animal)


func do_mount_toggle() -> void:
	if is_mounted():
		dismount()
		return
	if action != "" or body_actions.state != "":
		return
	var cand := nearest_mount_candidate()
	if cand.is_empty():
		status.text = "Nenhuma montaria domada por perto. Dome uma cabra ou um cervo primeiro (U/toque Oferecer)."
		return
	var animal: Dictionary = cand.animal
	if terrain.depth(player.position.x, player.position.z) > .45:
		status.text = "Fique em terra firme para montar."
		return
	if not Taming.can_mount(animal, taming_state):
		status.text = "Espere um pouco para remontar em %s." % Taming.display_name(animal)
		return
	taming_state["mounted_id"] = int(animal.get("id", -1))
	animal["mounted"] = true
	animal.position = Vector2(player.position.x, player.position.z)
	blocking = false
	lock_target = {}
	status.text = "Você montou em %s. Shift/toque Correr galopa; Y desmonta. Montado não dá para lutar." % Taming.display_name(animal)


func dismount(by_damage: bool = false) -> void:
	var found := mounted_animal()
	if found.is_empty():
		taming_state["mounted_id"] = -1
		return
	var animal: Dictionary = found.animal
	animal["mounted"] = false
	var side := Vector2(player.facing.z, -player.facing.x)
	if side.length() < .1:
		side = Vector2(1, 0)
	var beside: Vector2 = Vector2(player.position.x, player.position.z) + side.normalized() * 1.4
	beside.x = clampf(beside.x, 4.0, 1020.0)
	beside.y = clampf(beside.y, 4.0, 1020.0)
	if terrain.depth(beside.x, beside.y) <= .12:
		animal.position = beside
	taming_state["mounted_id"] = -1
	if by_damage:
		taming_state["remount_cooldown"] = Taming.REMOUNT_COOLDOWN_SECONDS
		fell_from_mount = true
		status.text = "Você caiu da montaria!"
	else:
		status.text = "Você desmontou de %s." % Taming.display_name(animal)


func toggle_companion_mode() -> void:
	if tamed_animals().is_empty():
		status.text = "Você ainda não tem companheiro. Dome um animal com U/toque Oferecer."
		return
	if String(taming_state.get("follow_mode", "follow")) == "follow":
		taming_state["follow_mode"] = "wait"
		status.text = "Seu companheiro vai esperar aqui. N/toque Seguir para chamar de volta."
	else:
		taming_state["follow_mode"] = "follow"
		status.text = "Seu companheiro vai seguir você."


## Movimento da companhia e consistencia da montaria, todo frame.
func update_taming(dt: float) -> void:
	taming_state["remount_cooldown"] = maxf(0.0, float(taming_state.get("remount_cooldown", 0.0)) - dt)
	# Montaria guardada no save pode nao existir mais (morte diaria,
	# save antigo): limpa sem quebrar.
	if int(taming_state.get("mounted_id", -1)) >= 0 and mounted_animal().is_empty():
		taming_state["mounted_id"] = -1
		status.text = "Sua montaria não está mais aqui."
	var player2 := Vector2(player.position.x, player.position.z)
	var facing2 := Vector2(player.facing.x, player.facing.z)
	var behind := -facing2.normalized() * 2.4 if facing2.length() > .1 else Vector2(0, 2.4)
	var player_danger := int(ExplorationZones.zone_at(player2.x, player2.y).get("danger", 0))
	if is_mounted():
		var mount: Dictionary = mounted_animal().animal
		mount.position = player2
		mount["last_move"] = day
		if terrain.depth(player2.x, player2.y) > 1.1:
			dismount()
			status.text = "Água funda demais para a montaria. Você desmontou."
		var zone := ExplorationZones.zone_at(player2.x, player2.y)
		if String(zone.get("region", "")) != "central":
			taming_state["left_home_mounted"] = true
		elif bool(taming_state.get("left_home_mounted", false)):
			taming_state["left_home_mounted"] = false
			record_quest("mount_return")
	for entry in tamed_animals():
		var animal: Dictionary = entry.animal
		if int(animal.get("id", -1)) == int(taming_state.get("mounted_id", -1)):
			continue
		# Fase 14: companheiro nao entra na gruta — espera do lado
		# de fora, onde ficou, ate o jogador sair.
		if cave_inside:
			continue
		var ft := Taming.follow_target(Vector2(animal.position), player2, behind, String(taming_state.get("follow_mode", "follow")))
		if ft.is_empty():
			continue
		# Companhia a pe nao entra sozinha na zona de perigo 3:
		# espera na fronteira ate o jogador voltar.
		if player_danger >= 3 and int(ExplorationZones.zone_at(Vector2(animal.position).x, Vector2(animal.position).y).get("danger", 0)) < 3:
			continue
		if bool(ft.get("teleport", false)):
			var candidate: Vector2 = player2 + behind
			if terrain.depth(candidate.x, candidate.y) <= .12:
				animal.position = candidate
			elif terrain.depth(player2.x, player2.y) <= .12:
				animal.position = player2
			continue
		var step := Taming.follow_speed(String(animal.get("kind", "")), float(ft.get("distance", 0.0))) * dt
		var next: Vector2 = Vector2(animal.position).move_toward(Vector2(ft["point"]), step)
		# Nao entra em agua funda sozinho: para na margem.
		if terrain.depth(next.x, next.y) > .12:
			continue
		animal.position = next
		animal["last_move"] = day
