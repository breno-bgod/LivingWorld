extends CharacterBody3D
const Geo = preload("res://scripts/geometry.gd")
const CelStyle=preload("res://scripts/cel_style.gd")
var rig: Node3D
var torso: Node3D
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var shins: Array[Node3D] = []
var phase = 0.0
var size_factor = 1.0
var is_player = false
var facing = Vector3(0,0,1)
var activity = "idle"
var run_blend = 0.0
var moving = false
var action_phase = 0.0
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

func setup(player_flag: bool, age: float, color: Color, build_visual: bool = true) -> void:
	is_player = player_flag
	shirt = color
	size_factor = clampf(.35+age/22.0,.35,1.0)
	if age>=65: size_factor = .92
	var col = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = .26*size_factor
	cap.height = 1.65*size_factor
	col.shape = cap
	add_child(col)
	col.position.y = .825*size_factor
	collision_layer = 2
	collision_mask = 1 if is_player else 0
	# A batched NPC retains its character body, but has no individual mesh rig.
	if not build_visual: return
	rig = pivot(self,Vector3.ZERO)
	rig.scale = Vector3.ONE*size_factor
	torso = pivot(rig,Vector3(0,.82,0))
	Geo.box(torso,Vector3(0,.25,0),Vector3(.46,.55,.30),shirt)
	Geo.ball(torso,Vector3(0,.72,.02),.18,skin,8)
	Geo.box(torso,Vector3(0,.84,-.04),Vector3(.34,.13,.30),Color(.64,.64,.61) if age>=65 else Color(.20,.13,.08))
	for side in [-1,1]:
		Geo.box(torso,Vector3(side*.065,.74,.175),Vector3(.027,.028,.014),Color(.08,.10,.09))
		var arm = pivot(torso,Vector3(side*.29,.46,0))
		Geo.limb(arm,Vector3.ZERO,Vector3(0,-.25,0),.085,.075,shirt)
		Geo.limb(arm,Vector3(0,-.25,0),Vector3(0,-.49,.06),.064,.055,skin)
		arms.append(arm)
		var leg = pivot(rig,Vector3(side*.12,.82,0))
		Geo.limb(leg,Vector3.ZERO,Vector3(0,-.37,0),.10,.085,Color(.20,.24,.27))
		var knee = pivot(leg,Vector3(0,-.37,0))
		Geo.limb(knee,Vector3.ZERO,Vector3(0,-.37,0),.08,.067,Color(.20,.24,.27))
		Geo.box(knee,Vector3(0,-.39,.05),Vector3(.17,.13,.25),Color(.23,.16,.11))
		legs.append(leg)
		shins.append(knee)
	tool_node = pivot(arms[1],Vector3(0,-.50,.06))
	Geo.limb(tool_node,Vector3.ZERO,Vector3(0,.45,.38),.027,.027,Color(.47,.29,.14))
	Geo.box(tool_node,Vector3(0,.45,.38),Vector3(.26,.13,.09),Color(.65,.67,.68))
	tool_node.hide()

func orient(direction: Vector3) -> void:
	if direction.length_squared()<.000001: return
	var ang = atan2(direction.x,direction.z)
	ang = snappedf(ang,PI/4)
	facing = Vector3(sin(ang),0,cos(ang))
	if is_instance_valid(rig): rig.rotation.y = ang

func animate(dt: float,distance: float,running: bool) -> void:
	moving = distance>.0001
	run_blend = lerpf(run_blend,1.0 if running and moving else 0.0,minf(1,dt*9))
	var amt = 1.0 if moving else 0.0
	phase += distance/lerpf(1.1,1.95,run_blend)*TAU
	action_phase += dt
	if not is_instance_valid(rig):
		update_vat_state(dt,running)
		return
	var stride = lerpf(.49,.85,run_blend)*amt
	for i in range(2):
		var a = phase+i*PI
		legs[i].rotation.x = sin(a)*stride
		shins[i].rotation.x = maxf(0,cos(a))*.65*amt
		arms[i].rotation.x = -sin(a)*stride*.75
	torso.rotation.x = run_blend*.15
	torso.position.y = .82+absf(sin(phase))*.045*amt
	tool_node.visible = activity=="chop"
	if activity=="chop": arms[1].rotation.x = -1.0+sin(action_phase*TAU/1.5)*1.1
	elif activity=="gather": torso.rotation.x = .55; arms[1].rotation.x = -.9
	elif activity=="fish": arms[1].rotation.x = -1.1+sin(action_phase*2)*.1
	elif activity=="swim": arms[0].rotation.x = sin(action_phase*5)*1.5; arms[1].rotation.x = -sin(action_phase*5)*1.5

# Logical animation state is cheap to update; all vertex deformation is on the GPU.
func update_vat_state(dt: float, running: bool) -> void:
	var next_clip = VAT_IDLE
	match activity:
		"chop": next_clip=VAT_CHOP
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
	for mat in wet_materials:
		mat.set_shader_parameter("wetness",wetness)
		mat.set_shader_parameter("rain_exposure",rain_exposure)
		mat.set_shader_parameter("rain_amount",rain)
		mat.set_shader_parameter("weather_time",t)
		mat.set_shader_parameter("wet_detail",detail)
		mat.set_shader_parameter("wet_daylight",daylight)
		mat.set_shader_parameter("actor_origin",global_position)
