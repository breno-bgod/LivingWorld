extends RefCounted
const EntityRegistry=preload("res://scripts/entities/registry.gd")

const SaveFile = preload("res://scripts/save_file.gd")
const Geo = preload("res://scripts/geometry.gd")
const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const GroundTraffic = preload("res://scripts/ground_traffic.gd")
const PlayerProfile = preload("res://scripts/life/player_profile.gd")
const PlayerSurvival = preload("res://scripts/player_survival.gd")
const Exploration = preload("res://scripts/exploration.gd")
const Quests = preload("res://scripts/quests.gd")
const Tutorial = preload("res://scripts/tutorial.gd")
const ExplorationZones = preload("res://scripts/exploration_zones.gd")
const Taming = preload("res://scripts/ecosystem/taming.gd")
const Cave = preload("res://scripts/cave.gd")

const WORLD_FIELDS = ["day","clock","world_time","bag","discoveries","rate","zoom","inland_target","tide_target","hydro_clock","erosion_elapsed","erosion_real_clock","tides_enabled","water_motion_enabled","erosion_enabled","torch_enabled"]
const WEATHER_FIELDS = ["climate","storm","rain_amount","soil_wetness","puddle_storage"]
const TERRAIN_FIELDS = ["heights","water_offset","tide_offset","bed_pending","sediment_moved","sediment_load","lot_pads"]
const VILLAGE_FIELDS = ["food","water","medicine","goods","treasury","timber","births","deaths","day","relations","events","community_fish","flood_damage_clock","flood_debris"]
const SANDBOX_FIELDS = ["coins","partner","leader","rival","generosity","intimidation","news","next_memory_id"]
const FISH_FIELDS = ["stocks","last_day","total_caught","total_births","total_deaths","oxygen_index","quality_index"]
const HOUSE_FIELDS = ["building_art","grade","under_construction","phase","integrity","ruined","player_owned","tenant","player_home","owner_id","rent_rate","build_quality"]

static var pending: Dictionary = {}
static var next_campaign_seed := -1
static var next_player_profile: Dictionary = {}
static var open_creator_on_title := false

static func snapshot(world) -> Dictionary:
	var village = world.society
	var player := properties(world.player,["position","facing","wetness"])
	player["survival"] = world.survival.snapshot()
	player["profile"] = world.character_profile.duplicate(true)
	player["practice"] = world.character_practice.duplicate()
	player["loadout"] = world.loadout.snapshot()
	player["action"] = world.action
	player["time_left"] = world.action_timer
	player["target"] = {"id":world.action_target.get("id",-1)} if world.action=="chop" else world.action_target.duplicate(true)
	var houses := []
	for house in village.houses:
		var record := {"position":house.position,"yaw":house.rotation.y,"style":Geo.HOUSE_STYLES.find(house.get_meta("style"))}
		for key in HOUSE_FIELDS:
			if house.has_meta(key): record[key]=house.get_meta(key)
		houses.append(record)
	var people := []
	for person in village.people:
		var record: Dictionary = person.duplicate(true)
		record.erase("actor")
		record.erase("lease")
		record["lease_index"] = village.houses.find(person.get("lease"))
		record["tree_index"] = person.target.get("id",-1)
		record.erase("target")
		if person.alive:
			record["appearance"] = properties(person.actor,["position","shirt","facing","wetness"])
		people.append(record)
	var sites := []
	for site in village.sites:
		var record: Dictionary = site.duplicate(true)
		record["house_index"] = village.houses.find(site.house)
		record.erase("house")
		record.erase("marker")
		sites.append(record)
	var floating := []
	for log_entry in world.debris.records:
		var record: Dictionary = log_entry.duplicate(true)
		record["position"] = log_entry.node.position
		record.erase("node")
		floating.append(record)
	var result := {
		"schema_version":1,
		"seed":world.seed_value,
		"world":properties(world,WORLD_FIELDS),
		"player":player,
		"weather":properties(world.weather,WEATHER_FIELDS),
		"terrain":properties(world.terrain,TERRAIN_FIELDS),
		"traffic": world.terrain.traffic.snapshot(),
		"furniture": world.furnishings.snapshot(),
		"explored": world.exploration.known.duplicate(),
		"trees":world.forest.records.duplicate(true),
		"harvested":world.forest.harvested,
		"depleted_plants":world.flora.depleted_until.duplicate(),
		"village":properties(village,VILLAGE_FIELDS),
		"sandbox":properties(village.sandbox,SANDBOX_FIELDS),
		"economy":properties(village.economy,village.economy.FIELDS),
		"commerce":village.commerce.snapshot(),
		"continent":world.continent.snapshot(),
		"farm":properties(village.economy.farm,village.economy.farm.FIELDS),
		"council":properties(village.council,village.council.FIELDS),
		"salina":properties(world.salina,world.salina.FIELDS),
		"houses":houses,"people":people,"sites":sites,"floating":floating,
		"fish":properties(world.fish_ecology,FISH_FIELDS),
		"tiger_state":village.tiger_state.duplicate(true),
		"quests":world.quests_state.duplicate(true),
		"tutorial":world.tutorial_state.duplicate(true),
		"exploration_zones":world.exploration_state.duplicate(true),
		"taming":world.taming_state.duplicate(true),
		"cave":world.cave_state.duplicate(true),
		"random": [world.rng.state, village.rng.state, world.forest.rng.state, world.fish_ecology.rng.state],
	}

	if world.get("campaign") != null:
		result["frontier"] = world.campaign.snapshot()
	return result

static func properties(object: Object, fields: Array) -> Dictionary:
	var values := {}
	for key in fields:
		values[key] = object.get(key)
	return values.duplicate(true)

static func set_properties(object: Object, values: Dictionary, fields: Array) -> void:
	for key in fields:
		if values.has(key): object.set(key,values[key])

static func read(slot: String = SaveFile.PATH) -> Dictionary:
	for path in [slot, slot + ".bak"]:
		var data := SaveFile.read_file(path)
		if valid(data):
			return {"data":data,"backup":path.ends_with(".bak")}
	return {}

static func latest(a: String,b: String) -> Dictionary:
	if FileAccess.get_modified_time(a) < FileAccess.get_modified_time(b):
		var saved := read(b)
		return read(a) if saved.is_empty() else saved
	var saved := read(a)
	return read(b) if saved.is_empty() else saved

static func valid(data: Dictionary) -> bool:
	# P0: schema_version 1 é o formato atual. Saves antigos não têm
	# o campo e continuam válidos (legado); versão futura desconhecida
	# é rejeitada em vez de carregar dado que não sabemos ler.
	if data.has("schema_version") and (not data.schema_version is int or data.schema_version < 1 or data.schema_version > 1):
		return false
	if data.has("frontier") and not preload("res://scripts/frontier/campaign.gd").valid(data.frontier):
		return false
	if data.has("traffic") and not GroundTraffic.valid_snapshot(data.traffic):
		return false
	if data.has("explored") and not Exploration.valid(data.explored):
		return false
	if not data.get("seed") is int or not data.get("harvested") is int:
		return false
	for key in ["player","weather","terrain","village","sandbox","fish","world","depleted_plants"]:
		if not data.get(key) is Dictionary: return false
	for key in ["trees","people","houses","sites","floating","random"]:
		if not data.get(key) is Array: return false
	if data.player.has("profile") and not PlayerProfile.valid(data.player.profile):
		return false
	var practice: Variant = data.player.get("practice",{})
	if not practice is Dictionary:
		return false
	for skill in practice:
		if not PlayerProfile.ATTRIBUTES.has(skill) or not practice[skill] is int or not practice[skill] in range(41):
			return false
	if data.player.has("survival") and not PlayerSurvival.valid(data.player.survival):
		return false
	if not data.player.get("position") is Vector3 or data.random.size()!=4 or data.people.is_empty():
		return false
	# P0: facing é lido em restore() via player.orient() — sem ser
	# Vector3, o carregamento quebra. Tipo validado aqui, não lá.
	if data.player.has("facing") and not data.player.facing is Vector3:
		return false
	if data.player.has("wetness") and not data.player.wetness is float and not data.player.wetness is int:
		return false
	if not data.player.get("action") in ["","chop","fish","gather"] or not data.player.get("target") is Dictionary:
		return false
	var heights = data.terrain.get("heights")
	var pending_bed = data.terrain.get("bed_pending")
	if not heights is PackedFloat32Array or not pending_bed is PackedFloat32Array or heights.size()!=pending_bed.size():
		return false
	var pads = data.terrain.get("lot_pads",[])
	if not pads is Array or pads.size()>64: return false
	for pad in pads:
		if not pad is Dictionary or not pad.get("center") is Vector2 or not pad.get("half") is Vector2: return false
		if not pad.get("yaw") is float or not pad.get("level") is float or not pad.get("margin") is float: return false
		if not pad.center.is_finite() or not pad.half.is_finite() or not is_finite(pad.level) or not is_finite(pad.yaw): return false
		if pad.half.x<.5 or pad.half.y<.5 or pad.half.x>10.0 or pad.half.y>10.0 or pad.margin<.1 or pad.margin>5.0: return false
		if pad.has("grade") and (not pad.grade is float or not is_finite(pad.grade) or absf(pad.grade) > .20): return false
	for key in WORLD_FIELDS:
		if not data.world.has(key): return false
	var local_uids: Dictionary={}
	for index in data.people.size():
		var person = data.people[index]
		if not person is Dictionary or person.get("id",-1)!=index: return false
		var uid: String="vila_inicial:"+str(index)
		if person.has("uid") and (not person.uid is String or person.uid!=uid): return false
		if data.has("frontier") and (not person.get("camp") is int or person.camp<0 or person.camp>=data.frontier.camps.size()): return false
		if not EntityRegistry.valid_race(person): return false
		local_uids[uid]=true
		if person.get("alive",false) and not person.get("appearance") is Dictionary: return false
		if not valid_index(person.get("lease_index",-1),data.houses.size()): return false
		if not valid_index(person.get("tree_index",-1),data.trees.size()): return false
	if data.has("economy"):
		if not data.economy is Dictionary: return false
		for key in preload("res://scripts/village_economy.gd").FIELDS:
			if not data.economy.has(key): return false
	if data.has("commerce") and not data.commerce is Dictionary: return false
	if data.has("continent"):
		if not data.continent is Dictionary or not preload("res://scripts/continent/engine.gd").valid(data.continent): return false
		for region in data.continent.regions.values():
			for person in region.people:
				if local_uids.has(person.uid): return false
	for section in ["farm","council","salina"]:
		if data.has(section) and not data[section] is Dictionary: return false
	for site in data.sites:
		if not site is Dictionary or not valid_index(site.get("house_index",-2),data.houses.size()) or site.house_index<0:
			return false
		# P0: crew é lido como crew[1] em restore() — sem ser um
		# Array de índices válidos, o carregamento quebra.
		if site.has("crew"):
			if not site.crew is Array or site.crew.size() < 2:
				return false
			for member in site.crew:
				if not valid_index(member, data.people.size()):
					return false
	# P0: registros de casa nunca eram validados, mas restore() lê
	# position/yaw/style/integrity/phase/ruined diretamente. Campos
	# que o snapshot sempre grava são obrigatórios; os opcionais só
	# precisam ter o tipo certo quando presentes.
	for house in data.houses:
		if not house is Dictionary:
			return false
		if not house.get("position") is Vector3 or not house.position.is_finite():
			return false
		if not house.get("yaw") is float or not is_finite(house.yaw):
			return false
		if not house.get("style") is int or house.style < -1 or house.style >= Geo.HOUSE_STYLES.size():
			return false
		if house.has("under_construction") and not house.under_construction is bool:
			return false
		if house.has("grade") and not house.grade is Dictionary:
			return false
		if house.has("phase") and not house.phase is int:
			return false
		if house.has("integrity") and (not house.integrity is float and not house.integrity is int or float(house.integrity) < 0.0 or float(house.integrity) > 100.0):
			return false
		if house.has("ruined") and not house.ruined is bool:
			return false
	# P0: tiger_state persistido no save (Fase 9). Sem ele, depois do
	# load o tigre "visitava" de imediato (last_tiger_day perdido).
	if data.has("tiger_state"):
		if not data.tiger_state is Dictionary:
			return false
		for key in ["tiger_visits", "last_tiger_day", "weapons_level", "survived_attacks"]:
			if data.tiger_state.has(key) and not data.tiger_state[key] is int:
				return false
		if data.tiger_state.has("spawn_pending") and not data.tiger_state.spawn_pending is bool:
			return false
	# Fase 9: missões guardadas no save. Save antigo não tem o campo e
	# começa do zero; campo presente mas inválido rejeita o save.
	if data.has("quests") and (not data.quests is Dictionary or not Quests.valid(data.quests)):
		return false
	# Fase 10: progresso do tutorial guardado no save. Save antigo
	# nao tem o campo e nao reabre o tutorial (ver restore);
	# campo presente mas invalido rejeita o save.
	if data.has("tutorial") and not Tutorial.valid(data.tutorial):
		return false
	# Fase 11: lugares descobertos/diário. Save antigo nao tem o
	# campo e comeca sem descobertas; invalido rejeita o save.
	if data.has("exploration_zones") and not ExplorationZones.valid(data.exploration_zones):
		return false
	# Fase 12: estado de doma/montaria. Save antigo nao tem o campo
	# e comeca sem montaria; campo presente mas invalido rejeita.
	# Os campos por animal (tamed/nome/progresso) viajam dentro dos
	# habitats do ecossistema e sao saneados no restore dele.
	# Fase 14: estado da gruta (camaras, loot, Cristal). Save
	# antigo nao tem o campo e comeca com a gruta inexplorada.
	if data.has("cave") and not Cave.valid(data.cave):
		return false
	if data.has("taming") and not Taming.valid(data.taming):
		return false
	return true

static func valid_index(index, count: int) -> bool:
	return index is int and index>=-1 and index<count

static func restore(world, data: Dictionary) -> void:
	set_properties(world,data.world,WORLD_FIELDS)
	var loadout: Variant = data.player.get("loadout", {})
	world.loadout.restore(loadout if loadout is Dictionary else {}, world.bag)
	world.refresh_inventory_gear()
	set_properties(world.weather,data.weather,WEATHER_FIELDS)
	world.terrain.lot_pads.clear()
	world.terrain.lot_cells.clear()
	set_properties(world.terrain,data.terrain,TERRAIN_FIELDS)
	world.terrain.traffic.restore(data.get("traffic", PackedInt32Array()))
	world.terrain.build_terrain()
	world.terrain.build_water()
	var furniture: Variant = data.get("furniture", [])
	world.furnishings.restore(furniture if furniture is Array else [])
	world.exploration.restore(world.terrain, data.get("explored", PackedByteArray()))

	var forest = world.forest
	forest.records = data.trees
	forest.rebuild_index()
	forest.clocks_initialized=false
	forest.day = world.day
	forest.season = WeatherCycle.season(world.day)
	forest.harvested = data.harvested
	world.flora.depleted_until = data.depleted_plants
	world.flora.daily(world.day)

	var village = world.society
	for person in village.people:
		if is_instance_valid(person.actor): person.actor.free()
	for house in village.houses:
		house.free()
	village.people.clear()
	village.houses.clear()
	set_properties(village,data.village,VILLAGE_FIELDS)
	# P0: restaura o estado do tigre do save. Sem isso, last_tiger_day
	# se perdia e Tiger.should_visit() era verdadeiro logo após o load.
	if data.get("tiger_state") is Dictionary:
		village.tiger_state = data.tiger_state.duplicate(true)
	# Fase 9: restaura o progresso das missões; save antigo começa do zero.
	if data.get("quests") is Dictionary and Quests.valid(data.quests):
		world.quests_state = data.quests.duplicate(true)
	# Fase 10: retoma o tutorial no passo guardado. Save antigo, sem
	# o campo, marca o tutorial como concluido — quem ja jogava nao
	# e obrigado a refazer os primeiros 2 minutos.
	if data.has("tutorial") and Tutorial.valid(data.tutorial):
		world.tutorial_state = data.tutorial.duplicate(true)
	else:
		world.tutorial_state = Tutorial.completed_state()
	# Fase 11: restaura descobertas; save antigo comeca do zero.
	if data.has("exploration_zones") and ExplorationZones.valid(data.exploration_zones):
		world.exploration_state = data.exploration_zones.duplicate(true)
	# Fase 12: restaura doma/montaria; save antigo comeca do zero.
	# Se o animal montado nao existir mais nos habitats restaurados,
	# o mundo limpa a montaria no primeiro frame (update_taming).
	if data.has("taming") and Taming.valid(data.taming):
		world.taming_state = data.taming.duplicate(true)
	# Fase 14: restaura a gruta; save antigo comeca inexplorado.
	# Quem salvou dentro acorda na boca — world.setup_cave()
	# reposiciona o jogador depois que a gruta nasce.
	if data.has("cave") and Cave.valid(data.cave):
		world.cave_state = data.cave.duplicate(true)
	set_properties(village.sandbox,data.sandbox,SANDBOX_FIELDS)
	if data.has("economy"):
		set_properties(village.economy,data.economy,village.economy.FIELDS)
	else:
		# Older saves prepaid their orders in wood. Credit each undelivered
		# piece once so an existing order keeps its funded materials.
		for site in data.sites:
			village.economy.planks += maxi(0,site.wood-site.delivered-int(site.load))
	set_properties(village.economy.farm,data.get("farm",{}),village.economy.farm.FIELDS)
	set_properties(village.council,data.get("council",{}),village.council.FIELDS)
	set_properties(world.salina,data.get("salina",{}),world.salina.FIELDS)
	world.salina.update_sign()
	for record in data.houses:
		var house: Node3D = village.add_house_at(record.position,record.yaw,record.style,record.under_construction,record.grade,str(record.get("building_art","")))
		for key in ["player_owned","tenant","player_home","owner_id","rent_rate","build_quality"]:
			if record.has(key): house.set_meta(key,record[key])
		var index: int = village.houses.size()-1
		if not data.has("farm") and index<6 and index<data.people.size() and data.people[index].alive and not record.get("player_owned",false):
			house.set_meta("owner_id",index)
		# P0: integrity/phase/ruined têm padrão quando o registro não
		# os traz (saves antigos ou casa sem o meta). add_house_at já
		# deixa integrity em 100.0 e phase em 3.
		house.set_meta("integrity",float(record.get("integrity",100.0)))
		Geo.show_house_phase(house,int(record.get("phase",3)))
		village.apply_house_condition(house,bool(record.get("ruined",false)))
	for record in data.people:
		var lease: int = record.lease_index
		var tree: int = record.tree_index
		var appearance: Dictionary = record.get("appearance",{})
		record.erase("lease_index")
		record.erase("tree_index")
		record.erase("appearance")
		record.decision_wait = 0.0
		record.target = forest.records[tree] if tree>=0 else {}
		if lease>=0: record.lease = village.houses[lease]
		village.restore_resident(record,appearance)
	village.family.restore(village,world.day)
	village.commerce.restore(data.get("commerce",{}))
	for record in data.sites:
		var house: Node3D = village.houses[record.house_index]
		record.erase("house_index")
		village.register_site(house,record)
	village.finish_site()
	var active_site: Dictionary = village.sites.front() if not village.sites.is_empty() else {}
	# P0: crew[1] sem verificação quebrava o load quando a obra não
	# tinha 2 membros ou o índice não existia mais em people.
	if not active_site.is_empty() and active_site.get("load", false):
		var crew: Variant = active_site.get("crew", [])
		if crew is Array and crew.size() >= 2 and crew[1] is int and crew[1] >= 0 and crew[1] < village.people.size():
			var carrier: Dictionary = village.people[crew[1]]
			if carrier.alive and is_instance_valid(carrier.actor): carrier.actor.set_carrying(true,"board")
	village.economy.sync_visuals()
	set_properties(world.fish_ecology,data.fish,FISH_FIELDS)
	world.fish_ecology.update_totals()
	world.fish_ecology.refresh_habitats()
	for record in data.floating:
		var position: Vector3 = record.position
		record.erase("position")
		world.debris.restore_log(position,record)
	world.rng.state=data.random[0]
	village.rng.state=data.random[1]
	forest.rng.state=data.random[2]
	world.fish_ecology.rng.state=data.random[3]
	world.player.position=data.player.position
	world.player.position.y = maxf(world.player.position.y, world.terrain.height(world.player.position.x, world.player.position.z))
	world.player.orient(data.player.facing)
	world.player.wetness=data.player.wetness
	world.survival.restore(data.player.get("survival", {}))
	world.action = data.player.action
	world.action_timer = data.player.time_left
	var target: Dictionary = data.player.target
	if world.action=="chop":
		var index: int = target.get("id",-1)
		if index>=0 and index<forest.records.size() and forest.records[index].state=="alive":
			target = forest.records[index]
		else:
			world.action = ""
			target = {}
	world.action_target = target if not world.action.is_empty() else {}
	world.player.activity = world.action if not world.action.is_empty() else "idle"
