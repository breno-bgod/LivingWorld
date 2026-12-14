extends RefCounted
const HOUSE_WIDTHS = [3.8, 4.8, 3.6]
const HOUSE_DEPTHS = [3.3, 3.8, 4.0]
const HOUSE_STYLES = ["Chalé", "Casa com alpendre", "Sobrado"]
const CelStyle=preload("res://scripts/cel_style.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const PixelStyle=preload("res://scripts/pixel_style.gd")
static var pixel_surfaces: Dictionary={}
# All meshes created in code. A shared material cache avoids duplicate resources.
static var materials: Dictionary = {}
static var foliage_materials: Dictionary={}
static var leaf_transmission=true
# Olime Road A7: apresentacao de casas do Kit Casa (base modular A6+A7).
# Desligado por padrao; quando ligado, Geo.house delega ao KitCasa, que
# fala o mesmo contrato de metadados/fases/colisores. Ver
# docs/biblioteca-3d/kits/kit-casa.md (contrato de integracao).
const KitCasaScript = preload("res://scripts/kit_casa.gd")
static var kit_casa_enabled := false

static func house_footprint(variant: int, art := "") -> Vector2:
	if kit_casa_enabled:
		return KitCasaScript.footprint_for(variant, art)
	var style := posmod(variant, 3)
	return Vector2(HOUSE_WIDTHS[style], HOUSE_DEPTHS[style])
static func material(c: Color) -> StandardMaterial3D:
	if not materials.has(c):
		var m = StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = .98
		m.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		CelStyle.apply_standard(m)
		materials[c] = m
	return materials[c]

static func refresh_cel_materials() -> void:
	for mat in materials.values():
		CelStyle.apply_standard(mat)
	for mat in foliage_materials.values():
		CelStyle.apply_standard(mat)

static func set_leaf_transmission(enabled: bool) -> void:
	leaf_transmission=enabled
	for mat in foliage_materials.values():
		mat.backlight_enabled=enabled

static func foliage(parent: Node3D,p: Vector3,r: float,c: Color) -> MeshInstance3D:
	var n=ball(parent,p,r,c,6)
	if not foliage_materials.has(c):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=c
		mat.roughness=.98
		mat.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
		mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		mat.backlight=Color(c.r*.48,c.g*.62,c.b*.35,1.0)
		mat.backlight_enabled=leaf_transmission
		CelStyle.apply_standard(mat)
		foliage_materials[c]=mat
	n.material_override=foliage_materials[c]
	return n

static func mesh(parent: Node3D, shape: Mesh, p: Vector3, c: Color) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	n.mesh = shape
	# Layer 2 is the optional object-reflection camera; main camera sees both.
	n.set_layer_mask_value(2,true)
	n.material_override = material(c)
	parent.add_child(n)
	n.position = p
	return n

static func box(parent: Node3D,p: Vector3,s: Vector3,c: Color) -> MeshInstance3D:
	var m = BoxMesh.new()
	m.size = s
	return mesh(parent,m,p,c)

static func ball(parent: Node3D,p: Vector3,r: float,c: Color, detail: int = 6) -> MeshInstance3D:
	var m = SphereMesh.new()
	m.radius = r
	m.height = r*2
	m.radial_segments = detail
	m.rings = 3
	return mesh(parent,m,p,c)

static func limb(parent: Node3D,a: Vector3,b: Vector3,r: float,rt: float,c: Color,collider: bool = false) -> MeshInstance3D:
	var v = b-a
	var m = CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = rt
	m.height = maxf(.01,v.length())
	m.radial_segments = 6
	m.rings = 0
	var n = mesh(parent,m,(a+b)*.5,c)
	if v.length()>.001:
		n.quaternion = Quaternion(Vector3.UP,v.normalized())
	if collider:
		var col = CollisionShape3D.new()
		var cap = CapsuleShape3D.new()
		cap.radius = maxf(.02,r)
		cap.height = maxf(2*r,v.length()+2*r)
		col.shape = cap
		parent.add_child(col)
		col.position = n.position
		col.quaternion = n.quaternion
	return n

static func house(parent: Node3D, p: Vector3, variant: int, art := "") -> Node3D:
	if kit_casa_enabled:
		var kc = KitCasaScript.new()
		return kc.build_house(parent, p, variant, art)
	var root := Node3D.new()
	parent.add_child(root)
	root.position = p
	var style := posmod(variant, 3)
	var width: float = HOUSE_WIDTHS[style]
	var depth: float = HOUSE_DEPTHS[style]
	var wall_height: float = [2.35, 2.65, 3.75][style]
	var roof_angle: float = [0.63, 0.32, 0.51][style]
	var wall: Color = [Color("#c5ad87"), Color("#cbb593"), Color("#aab4a8")][style]
	var tile: Color = [Color("#934e3b"), Color("#4c7770"), Color("#637586")][style]
	var beam := Color("#6d503b")
	root.set_meta("footprint", Vector2(width, depth))
	root.set_meta("wall_height", wall_height)
	root.set_meta("style", HOUSE_STYLES[style])
	var floor_piece := box(root, Vector3(0,-.14,0), Vector3(width,.28,depth), Color("#69645b"))
	pixel_surface(floor_piece, PixelStyle.WOOD, 1)
	floor_piece.set_meta("phase", 0)
	solid(floor_piece)
	var rear:=box(root, Vector3(0,wall_height*.5,-depth*.5), Vector3(width,wall_height,.16),wall)
	solid(rear)
	pixel_surface(rear,wall,3)
	for side in [-1.0,1.0]:
		var side_wall:=box(root, Vector3(side*width*.5,wall_height*.5,0), Vector3(.16,wall_height,depth),wall)
		solid(side_wall)
		pixel_surface(side_wall,wall,3)
		for z in [-depth*.23,depth*.23]:
			var window_at:=Vector3(side*(width*.5+.085),1.42,z)
			box(root,window_at,Vector3(.085,.70,.74),beam)
			box(root,window_at+Vector3(side*.052,.035,0),Vector3(.03,.52,.55),Color("#47616a"))
			box(root,window_at+Vector3(side*.071,.035,0),Vector3(.025,.54,.065),beam)
			box(root,window_at+Vector3(side*.08,-.35,0),Vector3(.18,.09,.86),beam)
		var frontage := (width - .94) * .5
		var front_wall:=box(root, Vector3(side*(.47+frontage*.5),wall_height*.5,depth*.5),Vector3(frontage,wall_height,.16),wall)
		solid(front_wall)
		pixel_surface(front_wall,wall,3)
		solid(box(root, Vector3(side*(width*.5-.12),wall_height*.5,depth*.5+.09),Vector3(.16,wall_height,.17),beam))
		var lens := Vector3(side*width*.32,1.48,depth*.5+.09)
		box(root,lens,Vector3(.58,.58,.055),Color("#344954"))
		box(root,lens+Vector3(0,-.32,.03),Vector3(.72,.09,.16),beam)
		box(root,lens+Vector3(0,0,.035),Vector3(.056,.58,.035),beam)
		if style == 2:
			box(root,lens+Vector3(0,1.39,0),Vector3(.55,.69,.06),Color("#344954"))
		var slope_span := width*.5+.28
		var roof := box(root,Vector3(side*slope_span*.5,wall_height+tan(roof_angle)*slope_span*.5,0),Vector3(slope_span/cos(roof_angle),.17,depth+.55),tile)
		roof.rotation.z = -side*roof_angle
		solid(roof)
		pixel_surface(roof,tile,2)
		roof.set_meta("roof",true)
		roof.set_meta("phase", 3)
	var gable := PrismMesh.new()
	var rise := tan(roof_angle) * width * .5
	gable.size = Vector3(width, rise, depth)
	var gable_piece:=mesh(root, gable, Vector3(0,wall_height+rise*.5,0), wall.darkened(.1))
	pixel_surface(gable_piece,wall.darkened(.1),3)
	gable_piece.set_meta("phase",3)
	var lintel_height := wall_height - WorldScale.DOOR_HEIGHT
	var lintel:=box(root,Vector3(0,WorldScale.DOOR_HEIGHT+lintel_height*.5,depth*.5),Vector3(.94,lintel_height,.16),wall)
	pixel_surface(lintel,wall,3)
	solid(lintel)
	for side in [-1.0,1.0]:
		solid(box(root,Vector3(side*.49,.97,depth*.5+.1),Vector3(.12,1.94,.19),beam))
	box(root,Vector3(0,1.97,depth*.5+.1),Vector3(1.12,.16,.19),beam)

	if style == 1:
		for side in [-1.0,1.0]:
			solid(box(root,Vector3(side*1.15,1.05,depth*.5+1.08),Vector3(.16,2.10,.16),beam))
		var awning := box(root,Vector3(0,2.19,depth*.5+.66),Vector3(2.72,.17,1.56),tile)
		awning.rotation.x = .13
		solid(awning)
		pixel_surface(awning,tile,2)
		awning.set_meta("roof",true)
		awning.set_meta("phase", 3)
	else:
		var chimney:=box(root,Vector3(-width*.32,wall_height+.63,-depth*.25),Vector3(.52,1.28,.52),Color("#846d5c"))
		pixel_surface(chimney,Color("#846d5c"))
		chimney.set_meta("phase",3)
	for child in root.get_children():
		if child is MeshInstance3D and child.get_meta("phase",1)>0:
			child.set_meta("house_shell",true)
	return root

static func doorstep(house: Node3D) -> Vector3:
	var footprint: Vector2 = house.get_meta("footprint")
	return house.to_global(Vector3(0,0,footprint.y*.5+house.get_meta("entry_length", 0.0)+.65))


const STRUCTURE_LAYER := 1

static func solid(piece: MeshInstance3D) -> StaticBody3D:
	return box_collider(piece, Vector3.ZERO, (piece.mesh as BoxMesh).size)

static func box_collider(parent: Node3D, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = STRUCTURE_LAYER
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	return body

static func solid_shape(parent: Node3D, shape: Shape3D, pose: Transform3D = Transform3D.IDENTITY) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = STRUCTURE_LAYER
	body.collision_mask = 0
	body.transform = pose
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body

static func capsule_for_log(length: float, radius: float) -> CapsuleShape3D:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = maxf(radius * 2.0, length)
	return shape

static func solid_log(parent: Node3D, center: Vector3, axis: Vector2, length: float, radius: float) -> StaticBody3D:
	var direction := Vector3(axis.x, 0, axis.y).normalized()
	var stand := Transform3D(Basis(Quaternion(Vector3.UP, direction)), center)
	return solid_shape(parent, capsule_for_log(length, radius), parent.global_transform.affine_inverse() * stand)

static func disable_solids(node: Node3D) -> void:
	if node is PhysicsBody3D:
		node.set_deferred("collision_layer", 0)
	for body in node.find_children("*", "PhysicsBody3D", true, false):
		body.set_deferred("collision_layer", 0)

static func solid_support_height(actor: CharacterBody3D, ground: float, foot_radius: float) -> float:
	var foot := actor.global_position
	if foot.y < ground + .09:
		return ground
	var space := actor.get_world_3d().direct_space_state
	var best := ground
	var margin := foot_radius * .54
	for offset in [Vector3.ZERO, Vector3.RIGHT * margin, Vector3.LEFT * margin, Vector3.BACK * margin, Vector3.FORWARD * margin]:
		var point := foot + Vector3(offset)
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * .095, Vector3(point.x, ground + .003, point.z), STRUCTURE_LAYER)
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y > .62:
			best = maxf(best, hit.position.y + .014)
	return best

static func pixel_surface(piece: MeshInstance3D, color: Color, kind: int=0) -> void:
	var key := color.to_html()+str(kind)
	if not pixel_surfaces.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/pixel_masonry.gdshader")
		mat.set_shader_parameter("stone_color",color)
		mat.set_shader_parameter("mortar_color",color.darkened(.25))
		mat.set_shader_parameter("surface_kind",kind)
		pixel_surfaces[key]=mat
	piece.material_override=pixel_surfaces[key]

static func foundation(house: Node3D, ground: float, approach: float, length: float, terrain = null) -> void:
	var size: Vector2 = house.get_meta("footprint")
	var y := house.position.y
	var fill := maxf(.24, y-ground+.06)
	if house.get_meta("kit_casa", false):
		# Kit Casa: fundacao visual ja montada; aqui so o colisor de apoio
		# oculto, os metadados de entrada e os modulos de escada do kit.
		var support := box(house,Vector3(0,-fill*.5,0),Vector3(size.x,fill,size.y),Color("#777264"))
		support.set_meta("phase",0)
		support.set_meta("foundation_collision",true)
		solid(support)
		support.hide()
		house.set_meta("entry_length", length)
		house.set_meta("entry_ground", approach)
		var kc = KitCasaScript.new()
		kc.add_entry_stairs(house, approach - y)
		return
	# A single solid floor supports the simulation. On old steep plots,
	# stepped retaining blocks follow the local ground rather than one tall cube.
	if terrain==null or fill<=.85:
		var base := box(house,Vector3(0,-fill*.5,0),Vector3(size.x,fill,size.y),Color("#777264"))
		pixel_surface(base,PixelStyle.STONE)
		base.set_meta("phase",0)
	else:
		var cell := size/3.0
		for ix in range(3):
			for iz in range(3):
				var local := Vector3((float(ix)-1.0)*cell.x,0,(float(iz)-1.0)*cell.y)
				var low := y
				for offset in [Vector3.ZERO,Vector3(-cell.x*.5,0,-cell.y*.5),Vector3(cell.x*.5,0,-cell.y*.5),Vector3(-cell.x*.5,0,cell.y*.5),Vector3(cell.x*.5,0,cell.y*.5)]:
					var point := house.to_global(local+offset)
					low=minf(low,terrain.height(point.x,point.z))
				var depth := maxf(.24,y-low+.06)
				var base := box(house,local+Vector3(0,-depth*.5,0),Vector3(cell.x+.01,depth,cell.y+.01),Color("#777264").darkened(.035*float((ix+iz)%3)))
				pixel_surface(base,PixelStyle.STONE)
				base.set_meta("phase",0)
	# Keep a single simple collider, independent of the visible retaining blocks.
	var support := box(house,Vector3(0,-fill*.5,0),Vector3(size.x,fill,size.y),Color("#777264"))
	support.set_meta("phase",0)
	support.set_meta("foundation_collision",true)
	solid(support)
	support.hide()
	house.set_meta("entry_length", length)
	house.set_meta("entry_ground", approach)
	var steps := maxi(1, ceili((y-approach)/.19))
	for i in range(steps):
		var depth := length / float(steps)
		var top := lerpf(y, approach, float(i)/float(steps))
		var height := maxf(.15,top-approach+.15)
		var stair := box(house, Vector3(0,top-y-height*.5,size.y*.5+(i+.5)*depth),Vector3(1.35,height,depth+.02),Color("#847869"))
		pixel_surface(stair,PixelStyle.STONE.lightened(.08))
		stair.set_meta("phase", 2)

static func show_house_phase(house: Node3D, phase: int) -> void:
	house.set_meta("phase", phase)
	var ruined: bool = house.get_meta("ruined",false)
	var inside: bool=house.get_meta("viewer_inside",false) and phase>=3 and not ruined
	for piece in house.get_children():
		if piece is MeshInstance3D:
			var built: bool = piece.get_meta("phase", 1) <= phase
			var shell: bool = piece.get_meta("house_shell",false)
			var support_only: bool = piece.get_meta("foundation_collision", false)
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if support_only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			piece.visible = built and not support_only
			if inside and shell:
				var offset: Vector3=piece.global_position-house.global_position
				if piece.get_meta("phase",1)>=3 or offset.dot(Vector3(1.0,0.0,1.0).normalized())>.38:
					piece.visible=false
			for child in piece.get_children():
				if child is StaticBody3D:
					child.set_deferred("collision_layer", 1 if built and not ruined else 0)

# Fixed camera: expose the procedural interior only while the player is
# inside the physical footprint. Never change collision for the cutaway.
static func update_house_occlusion(house: Node3D, observer: Vector3) -> void:
	var size: Vector2=house.get_meta("footprint")
	var p := house.to_local(observer)
	# Kit Casa: o teto do teste "dentro" e a altura do beiral (sobrado tem
	# andar superior); legado mantem 3.0.
	var cap := float(house.get_meta("wall_height", 3.0)) if house.get_meta("kit_casa", false) else 3.0
	var inside: bool = absf(p.x)<size.x*.5-.15 and absf(p.z)<size.y*.5-.15 and p.y>=-.35 and p.y<cap and house.get_meta("phase",-1)>=3 and not house.get_meta("ruined",false)
	if inside==house.get_meta("viewer_inside",false): return
	house.set_meta("viewer_inside",inside)
	show_house_phase(house,int(house.get_meta("phase",3)))
