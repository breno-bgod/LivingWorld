extends Node3D
# Bounded real local lights. A single optional local shadow caster.
const COUNT=4
const FlameShader = preload("res://shaders/village_flame.gdshader")
const SmokeShader = preload("res://shaders/village_smoke.gdshader")
const Geo=preload("res://scripts/geometry.gd")
var terrain
var society
var forest
var lamps: Array[OmniLight3D]=[]
var fire: Node3D
var flame: MeshInstance3D
var smoke: MeshInstance3D
var torch_flame: MeshInstance3D
var fire_position=Vector3.ZERO
var fire_valid=false
var active_count=0
var used_slots: Array[bool]=[false,false,false,false]
var timer=1.0
var selected_homes: Array[Node3D]=[]

func setup(t: Node3D,s: Node3D,f: Node3D) -> void:
	terrain=t
	society=s
	forest=f
	# Deterministic dry, reasonably clear spot within the settlement.
	for radius in [5.0,7.0,9.0,11.0,14.0]:
		if fire_valid: break
		for i in range(16):
			var a=float(i)*TAU/16.0
			var p: Vector3=society.center+Vector3(cos(a)*radius,0,sin(a)*radius)
			if p.x<4.0 or p.z<4.0 or p.x>1020.0 or p.z>1020.0: continue
			if terrain.depth(p.x,p.z)>.08: continue
			p.y=terrain.height(p.x,p.z)
			var clear=true
			for home in society.houses:
				if Vector2(p.x-home.position.x,p.z-home.position.z).length()<4.0:
					clear=false
					break
			if not clear: continue
			for tree in forest.records:
				if tree.state=="alive" and Vector2(p.x-tree.x,p.z-tree.z).length()<2.5:
					clear=false
					break
			if clear:
				fire_position=p
				fire_valid=true
				break

func effect_quad(parent: Node3D, shader: Shader, dimensions: Vector2) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = dimensions
	mesh.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = shader
	mesh.material_override = material
	mesh.extra_cull_margin = 2.0
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

var fire_collider: StaticBody3D

func ensure_pool() -> void:
	if not lamps.is_empty(): return
	for i in range(COUNT):
		var light=OmniLight3D.new()
		light.light_color=Color(1.0,.68,.35)
		light.light_energy=0.0
		light.omni_range=6.0
		light.omni_attenuation=1.35
		light.shadow_enabled=false
		light.light_bake_mode=Light3D.BAKE_DISABLED
		add_child(light)
		light.hide()
		lamps.append(light)
	if fire_valid:
		fire=Node3D.new()
		add_child(fire)
		fire.position=fire_position
		var stones := CylinderShape3D.new()
		stones.radius = .63
		stones.height = .26
		fire_collider = Geo.solid_shape(fire, stones, Transform3D(Basis.IDENTITY, Vector3.UP * .13))
		fire_collider.collision_layer = 0
		for i in range(6):
			var a=float(i)*TAU/6.0
			Geo.ball(fire,Vector3(cos(a)*.5,.12,sin(a)*.5),.16,Color(.40,.40,.37))
		for i in range(2):
			var a=float(i)*PI*.5
			var v=Vector3(cos(a)*.40,.16,sin(a)*.40)
			Geo.limb(fire,Vector3(-v.x,v.y,-v.z),v,.07,.07,Color(.30,.17,.09))
		flame=effect_quad(fire, FlameShader, Vector2(1.2, 1.2))
		flame.position.y = 0.68
		smoke = effect_quad(fire, SmokeShader, Vector2(2.2, 3.4))
		smoke.position.y = 2.35
		smoke.material_override.set_shader_parameter("density", 0.48)
		smoke.material_override.set_shader_parameter("ember_strength", 0.55)
		fire.hide()
	torch_flame=effect_quad(self, FlameShader, Vector2(0.32, 0.55))
	torch_flame.material_override.set_shader_parameter("seed", 24.0)
	torch_flame.hide()

func disable() -> void:
	active_count=0
	for light in lamps:
		light.hide()
		light.shadow_enabled=false
	if is_instance_valid(fire):
		fire.hide()
		fire_collider.set_deferred("collision_layer", 0)
	if is_instance_valid(torch_flame): torch_flame.hide()

func select_homes(observer: Vector3) -> void:
	selected_homes.clear()
	for home in society.houses:
		if not is_instance_valid(home) or home.get_meta("ruined",false): continue
		if terrain.depth(home.position.x,home.position.z)>.15: continue
		if home.position.distance_to(observer)>20.0: continue
		selected_homes.append(home)
	selected_homes.sort_custom(func(a: Node3D,b: Node3D): return a.position.distance_squared_to(observer)<b.position.distance_squared_to(observer))
	while selected_homes.size()>2: selected_homes.pop_back()

func activate_light(i: int,p: Vector3,energy: float,reach: float,color: Color,shadow: bool) -> void:
	var light=lamps[i]
	light.global_position=p
	light.light_color=color
	light.omni_range=reach
	light.light_energy=energy
	if light.shadow_enabled!=shadow: light.shadow_enabled=shadow
	if not light.visible: light.show()
	used_slots[i]=true
	active_count+=1

func sync(dt: float,t: float,observer: Vector3,facing: Vector3,solar: float,rain: float,storm: float,mode: int,torch: bool,overview: bool,allow_shadow: bool) -> void:
	if mode==0 or overview:
		disable()
		return
	var darkness=1.0-smoothstep(.10,.55,solar)
	if darkness<.02 and not torch and lamps.is_empty(): return
	ensure_pool()
	active_count=0
	used_slots.fill(false)
	var flicker=.87+.10*sin(t*11.0)+.03*sin(t*23.0)
	var shadow_available=mode==2 and allow_shadow
	var torch_on=torch and terrain.depth(observer.x,observer.z)<.9 and rain<.88
	torch_flame.visible=torch_on
	if torch_on:
		var direction=Vector3(facing.x,0,facing.z).normalized()
		var p=observer+Vector3.UP*1.25+direction*.58
		torch_flame.global_position=p
		torch_flame.scale.y = flicker
		torch_flame.material_override.set_shader_parameter("effect_time", t)
		activate_light(0,p,1.30*flicker,6.0,Color(1.0,.65,.30),shadow_available)
		shadow_available=false
	var fire_on=fire_valid and darkness>.06 and rain<.70 and terrain.depth(fire_position.x,fire_position.z)<.10 and fire_position.distance_to(observer)<26.0
	if is_instance_valid(fire):
		var visible_now: bool = fire_position.distance_to(observer) < 26.0
		if fire.visible != visible_now:
			fire.visible = visible_now
			fire_collider.set_deferred("collision_layer", Geo.STRUCTURE_LAYER if visible_now else 0)
		flame.visible=fire_on
		smoke.visible = fire_on
		if fire_on:
			flame.scale=Vector3(.85+.08*sin(t*8.0),flicker,1.0)
			flame.material_override.set_shader_parameter("effect_time", t)
			smoke.material_override.set_shader_parameter("effect_time", t)
			activate_light(1,fire_position+Vector3.UP*.78,1.65*darkness*flicker,8.0,Color(1.0,.60,.25),shadow_available)
			shadow_available=false
	timer+=dt
	if timer>=.5:
		timer=0.0
		select_homes(observer)
	if darkness>.06:
		var i=2
		for home in selected_homes:
			if not is_instance_valid(home) or home.get_meta("ruined",false): continue
			if terrain.depth(home.position.x,home.position.z)>.15: continue
			activate_light(i,home.to_global(Vector3(0,1.65,.45)),.88*darkness,4.5,Color(1.0,.76,.43),shadow_available)
			shadow_available=false
			i+=1
	# Only deactivate unused slots after selection; do not churn shadow maps.
	for i in range(lamps.size()):
		if used_slots[i]: continue
		var light=lamps[i]
		if light.visible: light.hide()
		if light.shadow_enabled: light.shadow_enabled=false
