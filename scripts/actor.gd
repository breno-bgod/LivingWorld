extends CharacterBody3D
const Geo = preload("res://scripts/geometry.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const CelStyle=preload("res://scripts/cel_style.gd")
const PixelCharacter=preload("res://scripts/pixel_character.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const RpgActorVisual = preload("res://scripts/animation/rpg_actor_visual.gd")
const PrimitiveHumanoid = preload("res://scripts/animation/primitive_humanoid.gd")
## Fase 15: fábrica de humanoide primitivo como visual padrão com
## esqueleto. Desligar volta ao rig antigo (fallback) sem tocar em
## nenhum outro sistema; caminhos pixel/VAT não mudam.
const USE_PRIMITIVE_FACTORY := true
const Races = preload("res://scripts/life/races.gd")
const FootIK = preload("res://scripts/animation/foot_ik.gd")
var ground_sampler
var foot_floor: Callable
var adaptive_feet := false
var foot_ik := FootIK.new()
var foot_pose := Vector3i.ZERO
var reach_target := Vector3.INF
var work_progress := -1.0
var work_total := 0.0
var pixel_sprite: Sprite3D
var pixel_style_id := 0
var pixel_sex := 0
var pixel_age := 2
var pixel_hair := Color("#382923")
const WorldArt = preload("res://scripts/pixel_style.gd")
var pixel_tint := Color.WHITE
var pixel_frame_key := ""
var pixel_enabled := false
# Visual com esqueleto ativo: fábrica primitiva (Fase 15) ou o rig
# antigo, mesma interface. Sem tipo fixo de propósito (duck typing).
var skinned
# Fase 13: raça deste corpo (proporções do rig; ver races.gd).
var race_id := "human"
var rig: Node3D
var torso: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var shins: Array[Node3D] = []
var phase = 0.0
var size_factor = 1.0
var body_collider: CollisionShape3D
var is_player = false
var facing = Vector3(0,0,1)
var activity = "idle"
var run_blend = 0.0
var moving = false
var action_phase = 0.0
var pose_progress := 0.0
var reaction := ""
var reaction_left := 0.0
var reaction_duration := 0.0

func react(kind: String, duration: float) -> void:
	reaction=kind
	reaction_left=duration
	reaction_duration=duration

func set_work_pose(point: Vector3, elapsed: float, duration: float) -> void:
	reach_target = point
	work_total = duration
	work_progress = clampf(elapsed / duration, 0.0, 1.0) if duration > 0.0 else -1.0

func advance_reaction(dt: float) -> bool:
	if reaction_left<=0.0: return false
	reaction_left=maxf(0.0,reaction_left-dt)
	activity=reaction
	pose_progress=1.0-reaction_left/maxf(.001,reaction_duration)
	return true
var tool_node: Node3D
# VAT IDs must match the order of clips in npc_vat.gd.
const VAT_IDLE = 0
const VAT_WALK = 1
const VAT_RUN = 2
const VAT_CHOP = 3
const VAT_GATHER = 4
const VAT_FISH = 5
const VAT_SWIM = 6
var vat_clip = VAT_IDLE
var vat_previous = VAT_IDLE
var vat_phase = 0.0
var vat_mix = 1.0
var skin = Color(.84,.64,.44)
var shirt = Color(.30,.46,.63)
var wetness = 0.0
var rain_exposure = 1.0
var wet_materials: Array[ShaderMaterial] = []

func pivot(parent: Node3D,p: Vector3) -> Node3D:
	var n = Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

var hip_height := 0.82
var posture := 0.0
var gait := 1.0
var walk_blend := 0.0
var visual_age_group := -1
var cargo_mesh: Node3D
var hammer: Node3D

static func age_group(age: float) -> int:
	return 0 if age < 13.0 else (1 if age < 18.0 else (3 if age >= 65.0 else 2))

func setup(player_flag: bool, age: float, color: Color, build_visual: bool = true) -> void:
	is_player = player_flag
	shirt = color
	body_collider = CollisionShape3D.new()
	body_collider.shape = CapsuleShape3D.new()
	add_child(body_collider)
	resize_body(age)
	collision_layer = 2
	collision_mask = 3 if is_player else 1
	if is_player: collision_layer = 4
	# A batched NPC retains its character body, but has no individual mesh rig.
	if not build_visual: return
	build_rig(age)

## Fase 13: define a raça e reaplica as proporções ao visual ativo.
func set_race(new_race: String) -> void:
	race_id = Races.sanitize(new_race)
	if is_instance_valid(skinned):
		skinned.set_race(race_id)
	if is_instance_valid(rig):
		rig.scale = race_scale()


## Escala do rig primitivo com as proporções da raça.
func race_scale() -> Vector3:
	var data := Races.data_of(race_id)
	return Vector3(size_factor * float(data.get("width", 1.0)), size_factor * float(data.get("height", 1.0)), size_factor * float(data.get("width", 1.0)))


func resize_body(age: float) -> void:
	size_factor = .92 if age >= 65.0 else clampf(.35 + age / 22.0, .35, 1.0)
	if is_instance_valid(skinned):
		skinned.set_body_size(size_factor)
	if body_collider == null:
		return
	var shape := body_collider.shape as CapsuleShape3D
	var radius: float = WorldScale.ADULT_RADIUS * size_factor
	if absf(shape.radius - radius) < .002:
		return
	shape.radius = radius
	shape.height = WorldScale.ADULT_HEIGHT * size_factor
	body_collider.position.y = shape.height * .5

func build_rig(age: float, style: int = -1, sex: int = 0) -> void:
	if is_instance_valid(rig):
		remove_child(rig)
		rig.queue_free()
	arms.clear()
	legs.clear()
	shins.clear()
	wet_materials.clear()
	visual_age_group = age_group(age)
	var child := visual_age_group == 0
	var elder := visual_age_group == 3
	var customized := style >= 0
	var body_width := 0.46
	var head_radius := 0.18
	# Fase 13: proporções da raça no rig primitivo.
	var race_data := Races.data_of(race_id)
	var hair := Color(.64,.64,.61) if elder else Color(.20,.13,.08)
	var tunic := false
	if customized:
		var complexions := [Color("#a56548"), Color("#e5ac7d"), Color("#774839"), Color("#c0885e"), Color("#efc4a0"), Color("#915936")]
		var hair_colors := [Color("#382520"), Color("#181a21"), Color("#783c27"), Color("#b68148")]
		skin = complexions[style % complexions.size()]
		hair = Color("#cbc6ba") if elder else hair_colors[(style + sex) % hair_colors.size()]
		body_width = (0.39 if sex == 1 else 0.49) + float(style % 3 - 1) * 0.035
		tunic = sex == 1 and style % 3 != 0
	body_width *= float(race_data.get("width", 1.0))
	hip_height = (0.68 if child else 0.82) * float(race_data.get("height", 1.0))
	head_radius = 0.225 if child else 0.18
	posture = 0.18 if elder else 0.0
	gait = 0.66 if elder else (0.88 if child else 1.0)
	var limb_length := (hip_height - 0.08) / 2.0 * float(race_data.get("limb", 1.0))
	rig = pivot(self,Vector3.ZERO)
	rig.scale = race_scale()
	rig.rotation.y = atan2(facing.x, facing.z)
	torso = pivot(rig,Vector3(0,hip_height,0))
	Geo.box(torso,Vector3(0,.25,0),Vector3(body_width,.55,.30),shirt)
	var head := Geo.ball(torso,Vector3(0,.72,.02),head_radius,skin,8)
	head.scale.z = 0.94
	Geo.box(torso,Vector3(0,.84,-.04),Vector3(head_radius*1.88,.13,.30),hair)
	if customized:
		if style % 4 == 0:
			Geo.ball(torso, Vector3(0,.84,-.19),.105,hair,6)
		elif style % 4 == 1:
			Geo.box(torso, Vector3(0,.65,-.13),Vector3(.36,.29,.14),hair)
		elif style % 4 == 2:
			Geo.ball(torso, Vector3(-.09,.90,-.04),.125,hair,6)
		else:
			Geo.box(torso, Vector3(0,.92,0),Vector3(.41,.10,.38),shirt.darkened(.27))
		if tunic:
			Geo.limb(torso, Vector3(0,-.17,0),Vector3(0,.19,0),.29,.196,shirt.darkened(.15))
		if child:
			Geo.box(torso, Vector3(0,.26,-.21),Vector3(.29,.34,.18),Color("#b88942"))
		elif elder:
			Geo.box(torso, Vector3(0,.49,.02),Vector3(body_width+.08,.13,.36),Color("#a99570"))
	# Fase 13: traço primitivo da raça — orelhas pontudas do elfo,
	# barba do anão. Primitivas simples, sem modelo esculpido.
	match String(race_data.get("feature", "")):
		"ears":
			for side in [-1, 1]:
				Geo.limb(torso, Vector3(side * head_radius * .8, .76, .0), Vector3(side * (head_radius + .13), .88, -.02), .032, .012, skin)
		"beard":
			Geo.box(torso, Vector3(0, .58, head_radius * .62), Vector3(head_radius * 1.15, .22, .10), hair)
			Geo.box(torso, Vector3(0, .46, head_radius * .55), Vector3(head_radius * .8, .16, .09), hair)
	var eyes_z := 0.02 + head_radius * 0.86
	for side in [-1,1]:
		Geo.box(torso,Vector3(side*.065,.74,eyes_z),Vector3(.027,.028,.014),Color(.08,.10,.09))
		var arm = pivot(torso,Vector3(side*(body_width*.5+.06),.46,0))
		Geo.limb(arm,Vector3.ZERO,Vector3(0,-.25,0),.085,.075,shirt)
		Geo.limb(arm,Vector3(0,-.25,0),Vector3(0,-.49,.06),.064,.055,skin)
		arms.append(arm)
		var leg = pivot(rig,Vector3(side*.12,hip_height,0))
		Geo.limb(leg,Vector3.ZERO,Vector3(0,-limb_length,0),.10,.085,Color(.20,.24,.27))
		var knee = pivot(leg,Vector3(0,-limb_length,0))
		Geo.limb(knee,Vector3.ZERO,Vector3(0,-limb_length,0),.08,.067,Color(.20,.24,.27))
		Geo.box(knee,Vector3(0,-limb_length-.02,.05),Vector3(.17,.13,.25),Color(.23,.16,.11))
		legs.append(leg)
		shins.append(knee)
	tool_node = pivot(arms[1],Vector3(0,-.50,.06))
	Geo.limb(tool_node,Vector3.ZERO,Vector3(0,.45,.38),.027,.027,Color(.47,.29,.14))
	Geo.box(tool_node,Vector3(0,.45,.38),Vector3(.26,.13,.09),Color(.65,.67,.68))
	tool_node.hide()
	if customized:
		hammer = pivot(arms[1],Vector3(0,-.49,.07))
		Geo.limb(hammer,Vector3.ZERO,Vector3(0,.25,.11),.023,.023,Color("#805134"))
		Geo.box(hammer,Vector3(0,.27,.11),Vector3(.21,.085,.09),Color("#61676c"))
		hammer.hide()

func orient(direction: Vector3) -> void:
	if direction.length_squared()<.000001: return
	var ang = atan2(direction.x,direction.z)
	ang = snappedf(ang,PI/4)
	facing = Vector3(sin(ang),0,cos(ang))
	if is_instance_valid(cargo_mesh): cargo_mesh.rotation.y = ang
	if is_instance_valid(rig): rig.rotation.y = ang
	if is_instance_valid(skinned): skinned.orient(facing)

func animate(dt: float,distance: float,running: bool) -> void:
	moving = distance>.0001
	run_blend = lerpf(run_blend,1.0 if running and moving else 0.0,minf(1,dt*9))
	walk_blend = move_toward(walk_blend, 1.0 if moving else 0.0, dt * 7.0)
	var amt = walk_blend
	phase += distance/lerpf(1.1,1.95,run_blend)*TAU
	action_phase += dt
	if not is_player:
		update_vat_state(dt,running)
	if pixel_enabled:
		refresh_pixel(running, dt)
		return
	if is_instance_valid(skinned):
		if skinned.visible:
			var carrying := is_instance_valid(cargo_mesh) and cargo_mesh.visible
			var progress := work_progress
			if activity in ["jump", "fall", "land", "hurt", "fight", "trip", "dive"]:
				progress = pose_progress
			skinned.animate(dt, distance, running, activity, carrying, is_player, progress, reach_target, work_total)
			skinned.adjust_floor(ground_sampler, foot_floor, activity in ["jump", "fall", "swim", "dive"], dt)
		return
	if not is_instance_valid(rig) or not rig.visible:
		return
	var stride = lerpf(.49,.85,run_blend)*amt*gait
	for i in range(2):
		var a = phase+i*PI
		legs[i].rotation.x = sin(a)*stride
		shins[i].rotation.x = maxf(0,cos(a))*.65*amt
		arms[i].rotation.x = -sin(a)*stride*.75
	torso.rotation.x = posture + run_blend*.15
	torso.position.y = hip_height+absf(sin(phase))*.045*amt
	tool_node.visible = activity=="chop"
	if is_instance_valid(hammer): hammer.visible = activity=="build"
	if is_instance_valid(cargo_mesh) and cargo_mesh.visible:
		arms[0].rotation.x = -.95
		arms[1].rotation.x = -.95
	if activity=="chop": arms[1].rotation.x = -1.0+sin(action_phase*TAU/1.5)*1.1
	elif activity=="build": arms[1].rotation.x = -1.1+sin(action_phase*TAU/0.64)*.59
	elif activity=="gather": torso.rotation.x = .55; arms[1].rotation.x = -.9
	elif activity=="fish": arms[1].rotation.x = -1.1+sin(action_phase*2)*.1
	elif activity=="swim": arms[0].rotation.x = sin(action_phase*5)*1.5; arms[1].rotation.x = -sin(action_phase*5)*1.5
	elif activity in ["jump","fall","land","trip","dive","hurt","fight"]:
		var envelope:=sin(clampf(pose_progress,0.0,1.0)*PI)
		match activity:
			"jump","fall":
				legs[0].rotation.x=-.55
				legs[1].rotation.x=.40
				shins[0].rotation.x=.85
				arms[0].rotation.x=-1.0
				arms[1].rotation.x=-1.0
			"land","trip":
				torso.rotation.x=.65*envelope
				torso.position.y=hip_height-.24*envelope
				for i in range(2):
					legs[i].rotation.x=-.55*envelope
					shins[i].rotation.x=1.0*envelope
					arms[i].rotation.x=-1.1*envelope
			"dive":
				torso.rotation.x=1.0*envelope
				arms[0].rotation.x=-2.2*envelope
				arms[1].rotation.x=-2.2*envelope
			"fight":
				arms[0].rotation.x=-1.15
				arms[1].rotation.x=-.9-1.1*envelope
				torso.rotation.x=.24*envelope
			"hurt": torso.rotation.x=-.35*envelope

# Logical animation state is cheap to update; all vertex deformation is on the GPU.
func update_vat_state(dt: float, running: bool) -> void:
	var next_clip = VAT_IDLE
	match activity:
		"chop","build": next_clip=VAT_CHOP
		"gather": next_clip=VAT_GATHER
		"fish": next_clip=VAT_FISH
		"swim": next_clip=VAT_SWIM
		_: 
			if moving: next_clip=VAT_RUN if running else VAT_WALK
	if next_clip!=vat_clip:
		vat_previous=vat_clip
		vat_clip=next_clip
		vat_mix=0.0
	vat_mix=minf(1.0,vat_mix+dt/.22)
	match vat_clip:
		VAT_WALK,VAT_RUN: vat_phase=fposmod(phase/TAU,1.0)
		VAT_CHOP: vat_phase=fposmod(action_phase/1.5,1.0)
		VAT_FISH: vat_phase=fposmod(action_phase/PI,1.0)
		VAT_SWIM: vat_phase=fposmod(action_phase*5.0/TAU,1.0)
		_: vat_phase=0.0

func wet_material_part(c: Color) -> int:
	if c.is_equal_approx(shirt): return 0
	if c.is_equal_approx(skin): return 1
	if c.is_equal_approx(Color(.20,.13,.08)) or c.is_equal_approx(Color(.64,.64,.61)): return 2
	if c.is_equal_approx(Color(.08,.10,.09)): return 3
	if c.is_equal_approx(Color(.20,.24,.27)): return 4
	if c.is_equal_approx(Color(.23,.16,.11)): return 5
	if c.is_equal_approx(Color(.47,.29,.14)): return 6
	return 7

func enable_wet_visual() -> void:
	# Only real articulated actors use these local materials. The temporary VAT
	# baking source retains the original StandardMaterial3D colors.
	if not is_instance_valid(rig) or not wet_materials.is_empty(): return
	var cache: Dictionary={}
	for node in rig.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=node
		var original=mesh.material_override as StandardMaterial3D
		if original==null: continue
		var c=original.albedo_color
		if not cache.has(c):
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://shaders/character_wet.gdshader")
			mat.set_shader_parameter("base_color",c)
			mat.set_shader_parameter("material_part",wet_material_part(c))
			CelStyle.apply_shader(mat,.48,.18)
			cache[c]=mat
			wet_materials.append(mat)
		mesh.material_override=cache[c]

func update_wetness(dt: float,rain: float,temp: float,sheltered: bool,depth: float) -> void:
	rain_exposure=0.0 if sheltered else 1.0
	var soak=rain*rain_exposure*.17
	# Wading wets the lower body approximately; swimming soaks the whole body.
	var water_contact=smoothstep(.10,1.15,depth)
	var target=maxf(water_contact,wetness)
	var drying=(.012+maxf(0.0,temp-15.0)*.0015)*(1.35 if sheltered else 1.0)
	wetness=clampf(wetness+dt*(soak*(1.0-wetness)+water_contact*.65*(target-wetness)-drying*(1.0-rain*rain_exposure)*wetness*(1.0-water_contact)),0.0,1.0)

func apply_wet_visual(rain: float,t: float,detail: float,daylight: float) -> void:
	if is_instance_valid(skinned) and skinned.visible:
		skinned.apply_weather(wetness, rain_exposure, rain, t, detail, daylight, global_position)
	if pixel_enabled:
		var light:=clampf(daylight,.20,1.0)
		pixel_tint = WorldArt.sprite_light(light, rain) * lerpf(1.0, .88, wetness)
		pixel_tint.a=1.0
		if is_instance_valid(pixel_sprite): pixel_sprite.modulate=pixel_tint
	for mat in wet_materials:
		mat.set_shader_parameter("wetness",wetness)
		mat.set_shader_parameter("rain_exposure",rain_exposure)
		mat.set_shader_parameter("rain_amount",rain)
		mat.set_shader_parameter("weather_time",t)
		mat.set_shader_parameter("wet_detail",detail)
		mat.set_shader_parameter("wet_daylight",daylight)
		mat.set_shader_parameter("actor_origin",global_position)


var cargo_kind := ""

func set_carrying(active: bool, kind: String = "log") -> void:
	if not active:
		if is_instance_valid(cargo_mesh):
			cargo_mesh.hide()
			cargo_mesh.set_meta("pixel_carrying",false)
		return
	if is_instance_valid(cargo_mesh) and cargo_kind!=kind:
		cargo_mesh.hide()
		cargo_mesh.queue_free()
		cargo_mesh = null
	if not is_instance_valid(cargo_mesh):
		cargo_kind = kind
		cargo_mesh = pivot(self,Vector3(0,1.15,0))
		match kind:
			"food": Geo.box(cargo_mesh,Vector3(0,0,.28),Vector3(.47,.30,.31),Color("#b99a65"))
			"board": Geo.box(cargo_mesh,Vector3(0,0,.27),Vector3(1.2,.10,.21),Color("#c68b52"))
			_: Geo.limb(cargo_mesh, Vector3(-.63,0,.27),Vector3(.63,0,.27),.125,.11,Color("#815331"))
		cargo_mesh.rotation.y = atan2(facing.x,facing.z)
	cargo_mesh.set_meta("pixel_carrying",active)
	cargo_mesh.visible = active and not pixel_enabled

func enable_skinned(age: float, style: int = 0, sex: int = 0, chosen_hair: Color = Color.TRANSPARENT) -> void:
	if is_instance_valid(skinned):
		remove_child(skinned)
		skinned.queue_free()
	pixel_enabled = false
	pixel_style_id = style
	pixel_sex = sex
	pixel_age = age_group(age)
	if not is_player:
		skin = PixelCharacter.SKIN[posmod(style, PixelCharacter.SKIN.size())]
	pixel_hair = Color("#b7b0a3") if pixel_age == 3 else PixelCharacter.HAIR[posmod(style + sex, PixelCharacter.HAIR.size())]
	if chosen_hair.a > 0.0:
		pixel_hair = chosen_hair
	if is_instance_valid(pixel_sprite): pixel_sprite.hide()
	if is_instance_valid(rig): rig.hide()
	# Fase 15: fábrica primitiva por padrão; acima do teto de atores
	# físicos com fábrica (ou com a flag desligada) usa o rig antigo.
	# O jogador sempre usa a fábrica.
	var use_factory := USE_PRIMITIVE_FACTORY and (is_player or get_tree().get_nodes_in_group("primitive_humanoid").size() < PrimitiveHumanoid.MAX_FACTORY_ACTORS)
	skinned = PrimitiveHumanoid.new() if use_factory else RpgActorVisual.new()
	add_child(skinned)
	skinned.setup(shirt, skin, pixel_hair, style, sex, pixel_age, size_factor)
	skinned.set_race(race_id)
	skinned.orient(facing, true)

func enable_pixel(age: float,style: int=0,sex: int=0) -> void:
	if is_instance_valid(skinned): skinned.hide()
	pixel_enabled=true
	pixel_style_id=style
	pixel_sex=sex
	pixel_age=age_group(age)
	if not is_player: skin=PixelCharacter.SKIN[posmod(style,PixelCharacter.SKIN.size())]
	pixel_hair=Color("#b7b0a3") if pixel_age==3 else PixelCharacter.HAIR[posmod(style+sex,PixelCharacter.HAIR.size())]
	if is_instance_valid(rig): rig.hide()
	if is_instance_valid(cargo_mesh):
		if not cargo_mesh.has_meta("pixel_carrying"): cargo_mesh.set_meta("pixel_carrying",cargo_mesh.visible)
		cargo_mesh.hide()
	if not is_instance_valid(pixel_sprite):
		pixel_sprite=Sprite3D.new()
		pixel_sprite.name="PixelCharacter"
		add_child(pixel_sprite)
		PixelCharacter.configure(pixel_sprite)
	pixel_frame_key=""
	refresh_pixel(false)

func refresh_pixel(running: bool, dt: float = 0.0) -> void:
	if not is_instance_valid(pixel_sprite) or not pixel_sprite.visible:
		return
	var dir := PixelCharacter.direction(facing)
	var clip: String = activity
	var steps := PixelCharacter.STEPS
	var motion := 1.0
	var pace := 0.0
	var progress := fposmod(action_phase / 2.5, 1.0)
	if clip == "idle" or clip == "":
		clip = "idle"
		if walk_blend > .06:
			clip = "run" if running else "walk"
			progress = fposmod(phase / TAU, 1.0)
			motion = snappedf(walk_blend, .25)
			pace = snappedf(run_blend, .25)
	elif clip in ["jump", "fall", "trip", "dive", "fight", "land", "hurt"]:
		progress = clampf(pose_progress, 0.0, 1.0)
	elif clip in ["chop", "build", "fish", "gather", "swim"]:
		var period: float = {"chop": 1.5, "build": .64, "fish": 2.4, "gather": 1.1, "swim": 1.05}[clip]
		progress = fposmod(action_phase / period, 1.0)
	if clip in ["idle", "sit"]:
		progress = floorf(progress * 8.0) / 8.0
	var frame := mini(steps - 1, floori(progress * steps))
	var cargo := cargo_kind if is_instance_valid(cargo_mesh) and cargo_mesh.get_meta("pixel_carrying", false) else ""
	# Fase 13: sprite pixel só muda de altura com a raça (a arte é fixa).
	var height: float = 1.46 * size_factor * Races.modifier(race_id, "height")
	var metre := PixelCharacter.design_metre(height)
	if (is_player or adaptive_feet) and is_instance_valid(ground_sampler) and clip in FootIK.SUPPORTED:
		if dt > 0.0:
			var walking := motion if clip in ["walk", "run"] else 0.0
			var cycle := float(frame) / steps
			var rig_pose := PixelCharacter.RpgMotion.sample(clip, frame, pace)
			var feet := PixelCharacter.feet_for(dir, cycle, walking, pace, clip, rig_pose)
			var leads := PixelCharacter.RpgMotion.foot_leads(rig_pose, dir)
			var elapsed := minf(dt, .05)
			foot_pose = foot_ik.adapt(self, ground_sampler, foot_floor, facing, walking, leads, feet, metre, elapsed, .035 if is_player else .083)
	elif foot_pose != Vector3i.ZERO or foot_ik.sample_left != 0.0:
		foot_ik.reset()
		foot_pose = Vector3i.ZERO
	var target := Vector2i.ZERO
	if clip == "gather" and reach_target.is_finite():
		var delta := reach_target - global_position
		var design := Vector2(
			PixelCharacter.WIDTH * .5 + delta.dot(PixelCharacter.FRAME.x) / metre,
			PixelCharacter.GROUND - delta.dot(PixelCharacter.FRAME.y) / metre
		)
		target = Vector2i(design.clamp(Vector2(-12, 4), Vector2(60, 65)).snapped(Vector2(2, 2)))
	var key := "%d/%s/%d/%s/%.2f/%.2f/%s/%s" % [dir, clip, frame, cargo, motion, pace, foot_pose, target]
	if pixel_frame_key != key or pixel_sprite.texture == null:
		pixel_frame_key = key
		pixel_sprite.texture = PixelCharacter.get_frame(shirt, skin, pixel_hair, pixel_style_id, pixel_sex, pixel_age, dir, clip, frame, cargo, motion, pace, foot_pose, target)
	pixel_sprite.pixel_size = PixelCharacter.art_pixel_size(height)
	var tilt := 0.0
	var anchor := 1.0
	var sign_dir := -1.0 if dir in [5, 6, 7] else 1.0
	var envelope := sin(clampf(pose_progress, 0.0, 1.0) * PI)
	match clip:
		"trip":
			tilt = sign_dir * .80 * envelope
			anchor = 1.0 - .38 * envelope
		"dive":
			tilt = sign_dir * 1.06 * envelope
			anchor = 1.0 - .38 * envelope
		"hurt":
			tilt = -sign_dir * .27 * envelope
		"fall":
			tilt = sign_dir * .16
	pixel_sprite.basis = PixelCharacter.upright_basis(tilt)
	pixel_sprite.position = PixelCharacter.upright_offset(height, anchor)
	if is_instance_valid(ground_sampler) and pixel_sprite.is_inside_tree():
		var dimensions := Vector2(PixelCharacter.W, PixelCharacter.H) * pixel_sprite.pixel_size
		var lift := SurfaceSupport.sprite_lift(ground_sampler, pixel_sprite.texture, pixel_sprite.global_transform, dimensions)
		pixel_sprite.global_position.y += lift
	pixel_sprite.modulate = pixel_tint
