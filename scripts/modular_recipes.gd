extends RefCounted
const Geo=preload("res://scripts/geometry.gd")
const Parts=preload("res://scripts/modular_parts.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const ENTRIES := [
	["recipe_market","Mercado modular","Modulares"],
	["recipe_bakery","Padaria modular","Modulares"],
	["recipe_dock","Casa de pesca e doca modular","Modulares"]
]
const SIZES := {"recipe_market":Vector2(9.0,8.0),"recipe_bakery":Vector2(7.5,7.0),"recipe_dock":Vector2(9.0,7.0)}
const PREVIEW := {"recipe_market":"mod_market_stall_blue","recipe_bakery":"mod_bakery_bread_display","recipe_dock":"mod_dock_crane"}
const WOOD := Color("#755137")
const STONE := Color("#92908a")
const PLASTER := Color("#d5c2a0")
const TILE := Color("#355a78")

static func has_recipe(id: String) -> bool:
	return SIZES.has(id)

static func size_for(id: String) -> Vector2:
	return SIZES.get(id,Vector2(4.0,4.0))

# Every box has a real 3D transform and optional collision; recipes specify
# stages so the same geometry can be displayed progressively later.
static func piece(parent: Node3D, pos: Vector3, size: Vector3, color: Color, phase: int, solid: bool=false, roll: float=0.0) -> MeshInstance3D:
	var mesh := Geo.box(parent,pos,size,color)
	mesh.rotation.z=roll
	if color==STONE: Geo.pixel_surface(mesh,Color("#82745f"))
	elif color==WOOD and size.y<.25 and size.x>1.0: Geo.pixel_surface(mesh,WOOD,1)
	mesh.set_meta("modular_phase",phase)
	if solid: Geo.solid(mesh)
	return mesh

static func prop(parent: Node3D, kit: String, part: String, pos: Vector3, h: float, phase: int=4, width: float=1.0) -> void:
	var height := WorldScale.prop_height(part,h)
	var card := Parts.add_prop(parent,kit,part,pos,height,width)
	if card != null:
		card.set_meta("modular_phase",phase)
		# Large props get physical depth and shadows separate from the sprite.
		if height>=.45 and part not in ["banner","sign","net","lantern","rope","window","door","chandelier"]:
			var quad := card.mesh as QuadMesh
			var ratio := quad.size.x if quad!=null else .8
			var physical_width := clampf(ratio*height*width*.65,.25,2.2)
			var depth := clampf(height*.45,.28,1.2)
			var proxy := piece(parent,pos+Vector3(0,height*.39,-depth*.18),Vector3(physical_width,height*.78,depth),WOOD,phase,true)
			proxy.set_meta("modular_proxy",true)
			proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	else:
		piece(parent,pos+Vector3.UP*height*.26,Vector3(height*.55*width,height*.52,height*.45),WOOD,phase,height>=.45)

static func gabled_roof(parent: Node3D, center: Vector3, width: float, length: float, pitch: float, phase: int=3) -> void:
	var half := width*.5+.18
	for sign_value in [-1.0,1.0]:
		var side: float=sign_value
		piece(parent,center+Vector3(side*half*.5,tan(pitch)*half*.5,0),Vector3(half/cos(pitch),.18,length+.55),TILE,phase,true,-side*pitch)
	var gable := PrismMesh.new()
	gable.size=Vector3(width,tan(pitch)*half,length)
	var mesh := Geo.mesh(parent,gable,center+Vector3.UP*tan(pitch)*half*.5,PLASTER)
	mesh.set_meta("modular_phase",phase)

static func beams(parent: Node3D, width: float, length: float, height: float) -> void:
	for x in [-width*.5,width*.5]:
		for z in [-length*.5,length*.5]:
			piece(parent,Vector3(x,height*.5,z),Vector3(.22,height,.22),WOOD,2,true)
		piece(parent,Vector3(x,height,0),Vector3(.24,.24,length+.22),WOOD,2,true)
	for z in [-length*.5,length*.5]:
		piece(parent,Vector3(0,height,z),Vector3(width+.22,.24,.24),WOOD,2,true)

static func build(parent: Node3D, id: String, phase: int=4) -> void:
	match id:
		"recipe_market":
			piece(parent,Vector3(0,.05,0),Vector3(8.8,.10,7.8),STONE,0)
			# Open central pavilion with actual columns, roof and aisle.
			beams(parent,3.4,3.6,2.65)
			gabled_roof(parent,Vector3(0,2.75,0),3.7,3.8,.56)
			for i in range(4):
				var x: float=-3.2 if i%2==0 else 3.2
				var z: float=-2.3 if i<2 else 2.3
				var stall: String=["stall_blue","stall_red","stall_green","stall_purple"][i]
				prop(parent,"market",stall,Vector3(x,.12,z),2.0)
			prop(parent,"market","produce_red",Vector3(-2.4,.12,0),.55)
			prop(parent,"market","produce_green",Vector3(2.4,.12,0),.55)
			prop(parent,"market","barrel",Vector3(1.1,.12,2.6),.75)
			prop(parent,"market","crate",Vector3(-1.1,.12,2.6),.65)
			prop(parent,"market","bench",Vector3(0,.12,3.15),.55)
			prop(parent,"market","banner",Vector3(-1.65,1.85,1.9),1.05)
		"recipe_bakery":
			piece(parent,Vector3(0,.05,0),Vector3(7.1,.10,6.7),STONE,0)
			# Open-front bakehouse: visible work area rather than a closed card.
			piece(parent,Vector3(0,1.25,-2.5),Vector3(5.1,2.5,.24),PLASTER,1,true)
			for x in [-2.55,2.55]:
				piece(parent,Vector3(x,1.25,-.95),Vector3(.24,2.5,3.1),PLASTER,1,true)
			beams(parent,5.1,4.2,2.55)
			# Roof covers back half only so the front workbench is readable.
			gabled_roof(parent,Vector3(0,2.65,-1.65),5.25,2.2,.52)
			piece(parent,Vector3(-1.6,2.75,-2.05),Vector3(.58,2.2,.58),STONE,3)
			prop(parent,"bakery","oven",Vector3(-1.55,.12,-.75),1.45)
			prop(parent,"bakery","shelf",Vector3(1.6,.12,-.65),1.2)
			prop(parent,"bakery","table",Vector3(-1.15,.12,1.0),.95)
			prop(parent,"bakery","bread_display",Vector3(1.15,.12,1.0),1.25)
			prop(parent,"bakery","barrel",Vector3(-2.9,.12,1.6),.72)
			prop(parent,"bakery","flour",Vector3(-2.25,.12,2.15),.55)
			prop(parent,"bakery","sign",Vector3(2.8,.12,2.0),1.9)
		"recipe_dock":
			# Dry-land exhibition of the dock recipe. Water placement is a later step.
			for i in range(12):
				piece(parent,Vector3(0,.06,-3.0+float(i)*.55),Vector3(8.4,.12,.53),WOOD.lightened(.025*float(i%3)),0)
			for x in [-3.8,3.8]:
				for z in [-2.6,0.0,2.6]:
					piece(parent,Vector3(x,.47,z),Vector3(.18,.94,.18),WOOD,1,true)
			piece(parent,Vector3(-1.6,1.3,-2.25),Vector3(3.4,2.6,.18),PLASTER,1,true)
			for x in [-3.3,.1]:
				piece(parent,Vector3(x,1.3,-1.1),Vector3(.18,2.6,2.3),PLASTER,1,true)
			beams_at(parent,Vector3(-1.6,0,-1.1),3.4,2.3,2.6)
			gabled_roof(parent,Vector3(-1.6,2.7,-1.1),3.7,2.65,.58)
			prop(parent,"dock","crane",Vector3(2.7,.12,-1.6),2.15)
			prop(parent,"dock","boat",Vector3(2.65,.12,2.0),.80,4,1.15)
			prop(parent,"dock","net",Vector3(-3.25,.12,1.5),1.5)
			prop(parent,"dock","rope",Vector3(1.25,.12,.25),.33)
			prop(parent,"dock","crate",Vector3(-2.35,.12,2.35),.65)
			prop(parent,"dock","barrel",Vector3(-1.5,.12,2.35),.8)
			prop(parent,"dock","table",Vector3(-1.6,.12,.65),.8)
	set_phase(parent,phase)

static func beams_at(parent: Node3D, at: Vector3, width: float, length: float, height: float) -> void:
	var group := Node3D.new()
	parent.add_child(group)
	group.position=at
	beams(group,width,length,height)

static func set_phase(parent: Node3D, phase: int) -> void:
	for child in parent.get_children():
		if child is MeshInstance3D and child.has_meta("modular_phase"):
			var visible_now: bool=int(child.get_meta("modular_phase"))<=phase
			child.visible=visible_now
			if child.get_meta("modular_proxy",false): child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			for sub in child.get_children():
				if sub is StaticBody3D: sub.set_deferred("collision_layer",1 if visible_now else 0)
		elif child is Node3D and not child is CollisionShape3D:
			set_phase(child,phase)
