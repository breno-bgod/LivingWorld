extends Node3D
# Independent, procedural VAT adaptation inspired by the technique presented by
# shadecore_dev: https://github.com/shadecoredev/AnimatedMultimeshInstance3D
# Uses the project's own Actor geometry and poses; no external addon or assets.
const Actor = preload("res://scripts/actor.gd")
const FRAMES = 12
const CLIPS = ["idle","walk","run","chop","gather","fish","swim"]
const CHUNK = 24.0
const CAPACITY = 80
const TEMPLATE_SHIRT = Color(.123,.456,.789)
var baked_mesh: ArrayMesh
var material: ShaderMaterial
var position_texture: ImageTexture
var normal_texture: ImageTexture
var vertex_count = 0
var chunks: Dictionary = {}
var visible_count = 0
var draw_batches = 0
var cast_npc_shadows=false

func material_id(color: Color) -> int:
	if color.is_equal_approx(TEMPLATE_SHIRT): return 0
	if color.is_equal_approx(Color(.84,.64,.44)): return 1
	if color.is_equal_approx(Color(.20,.13,.08)): return 2
	if color.is_equal_approx(Color(.08,.10,.09)): return 3
	if color.is_equal_approx(Color(.20,.24,.27)): return 4
	if color.is_equal_approx(Color(.23,.16,.11)): return 5
	if color.is_equal_approx(Color(.47,.29,.14)): return 6
	return 7

func bake() -> bool:
	# One temporary articulated model is sampled once, then released.
	var source=Actor.new()
	add_child(source)
	source.hide()
	source.setup(false,25.0,TEMPLATE_SHIRT)
	source.collision_layer=0
	source.collision_mask=0
	var parts: Array = []
	var indices=PackedInt32Array()
	var colors=PackedColorArray()
	var uvs=PackedVector2Array()
	vertex_count=0
	for node in source.rig.find_children("*","MeshInstance3D",true,false):
		var part: MeshInstance3D=node
		if not part.mesh: continue
		var mat = part.material_override as StandardMaterial3D
		var id = material_id(mat.albedo_color) if mat else 7
		for surface in range(part.mesh.get_surface_count()):
			var data: Array=part.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array=data[Mesh.ARRAY_NORMAL]
			if vertices.is_empty() or normals.size()!=vertices.size():
				source.free()
				return false
			var first=vertex_count
			var is_tool: bool=source.tool_node.is_ancestor_of(part)
			parts.append({"node":part,"vertices":vertices,"normals":normals,"start":first,"tool":is_tool})
			for i in range(vertices.size()):
				colors.append(Color.WHITE)
				uvs.append(Vector2(float(id),0.0))
			if data[Mesh.ARRAY_INDEX]!=null and data[Mesh.ARRAY_INDEX].size()>0:
				for i in data[Mesh.ARRAY_INDEX]: indices.append(first+int(i))
			else:
				for i in range(vertices.size()): indices.append(first+i)
			vertex_count+=vertices.size()
	if vertex_count<=0 or vertex_count>4096:
		source.free()
		return false
	var total_frames=FRAMES*CLIPS.size()
	var pos_image=Image.create(total_frames,vertex_count,false,Image.FORMAT_RGBAF)
	var norm_image=Image.create(total_frames,vertex_count,false,Image.FORMAT_RGBAF)
	if pos_image==null or norm_image==null:
		source.free()
		return false
	var base_vertices=PackedVector3Array()
	var base_normals=PackedVector3Array()
	base_vertices.resize(vertex_count)
	base_normals.resize(vertex_count)
	for clip in range(CLIPS.size()):
		for sample_index in range(FRAMES):
			var cycle=float(sample_index)/FRAMES
			pose_source(source,clip,cycle)
			var frame=clip*FRAMES+sample_index
			var inv: Transform3D=source.global_transform.affine_inverse()
			var hand: Vector3=inv*source.tool_node.global_position
			for part in parts:
				var node: MeshInstance3D=part.node
				var tr: Transform3D=inv*node.global_transform
				var nb: Basis=tr.basis.inverse().transposed()
				var verts: PackedVector3Array=part.vertices
				var norms: PackedVector3Array=part.normals
				for v in range(verts.size()):
					var row: int=part.start+v
					var p: Vector3=tr*verts[v]
					var n: Vector3=(nb*norms[v]).normalized()
					# Keep one topology for all clips. Hide the axe by collapsing
					# its triangles to the hand except in chopping poses.
					if part.tool and clip!=Actor.VAT_CHOP: p=hand
					pos_image.set_pixel(frame,row,Color(p.x,p.y,p.z,1.0))
					norm_image.set_pixel(frame,row,Color(n.x,n.y,n.z,1.0))
					if frame==0:
						base_vertices[row]=p
						base_normals[row]=n
	source.free()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=base_vertices
	arrays[Mesh.ARRAY_NORMAL]=base_normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV2]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	baked_mesh=ArrayMesh.new()
	baked_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	position_texture=ImageTexture.create_from_image(pos_image)
	normal_texture=ImageTexture.create_from_image(norm_image)
	if position_texture==null or normal_texture==null: return false
	material=ShaderMaterial.new()
	material.shader=preload("res://shaders/npc_vat.gdshader")
	material.set_shader_parameter("vertex_animation",position_texture)
	material.set_shader_parameter("normal_animation",normal_texture)
	material.set_shader_parameter("frames_per_clip",FRAMES)
	material.set_shader_parameter("clip_count",CLIPS.size())
	return baked_mesh.get_surface_count()==1

func pose_source(a: Actor,clip: int,cycle: float) -> void:
	# Bake the existing procedural animations without changing the player rig.
	a.activity="idle" if clip in [Actor.VAT_IDLE,Actor.VAT_WALK,Actor.VAT_RUN] else CLIPS[clip]
	a.phase=cycle*TAU
	a.run_blend=1.0 if clip==Actor.VAT_RUN else 0.0
	a.action_phase=cycle*1.5
	if clip==Actor.VAT_FISH: a.action_phase=cycle*PI
	if clip==Actor.VAT_SWIM: a.action_phase=cycle*TAU/5.0
	var moving: bool=clip in [Actor.VAT_WALK,Actor.VAT_RUN]
	a.walk_blend = 1.0 if moving else 0.0
	a.animate(0.0,.0002 if moving else 0.0,clip==Actor.VAT_RUN)

func make_chunk(key: Vector2i) -> MultiMeshInstance3D:
	var node=MultiMeshInstance3D.new()
	node.position=Vector3(key.x*CHUNK,0,key.y*CHUNK)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=baked_mesh
	mm.instance_count=CAPACITY
	mm.visible_instance_count=0
	node.multimesh=mm
	node.set_layer_mask_value(2,true)
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_npc_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	chunks[key]=node
	return node

func sync(people: Array,observer: Vector3,radius: float,overview: bool) -> void:
	if material==null: return
	var groups: Dictionary={}
	visible_count=0
	draw_batches=0
	# Simulation and collision are independent of visual culling.
	if not overview:
		for p in people:
			if not p.alive or not is_instance_valid(p.actor): continue
			var a: Actor=p.actor
			if is_instance_valid(a.rig) and a.rig.visible: continue
			var delta=Vector2(a.global_position.x-observer.x,a.global_position.z-observer.z)
			if delta.length_squared()>radius*radius: continue
			var key=Vector2i(floori(a.global_position.x/CHUNK),floori(a.global_position.z/CHUNK))
			if not groups.has(key): groups[key]=[]
			groups[key].append(p)
	for key in chunks.keys():
		if not groups.has(key):
			chunks[key].hide()
			chunks[key].queue_free()
			chunks.erase(key)
	for key in groups:
		var node: MultiMeshInstance3D=chunks.get(key)
		if not is_instance_valid(node): node=make_chunk(key)
		var mm: MultiMesh=node.multimesh
		var members: Array=groups[key]
		var count=mini(members.size(),CAPACITY)
		var lo=Vector3(INF,INF,INF)
		var hi=Vector3(-INF,-INF,-INF)
		for i in range(count):
			var p: Dictionary=members[i]
			var a=p.actor
			var age: float=p.age
			var size: float=.92 if age>=65.0 else clampf(.35+age/22.0,.35,1.0)
			var pos: Vector3=node.to_local(a.global_position)
			var angle=atan2(a.facing.x,a.facing.z)
			mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*size),pos))
			# Alpha packs 6-bit wetness + shelter/exposure + elder flag;
			# custom-data animation channels are left intact.
			var flags = (128 if age>=65.0 else 0)+(64 if a.rain_exposure>.5 else 0)+roundi(clampf(a.wetness,0.0,1.0)*63.0)
			mm.set_instance_color(i,Color(a.shirt.r,a.shirt.g,a.shirt.b,float(flags)/255.0))
			# Small numeric values survive Compatibility's 16-bit packing.
			mm.set_instance_custom_data(i,Color((float(a.vat_clip)+.5)/CLIPS.size(),(float(a.vat_previous)+.5)/CLIPS.size(),a.vat_phase,a.vat_mix))
			lo=lo.min(pos)
			hi=hi.max(pos)
		# Covers all animated poses, including the axe and arm swings.
		mm.custom_aabb=AABB(lo-Vector3(2,2,2),hi-lo+Vector3(4,5,4))
		mm.visible_instance_count=count
		visible_count+=count
		draw_batches+=1

func set_weather(rain: float,t: float,observer: Vector3,detail: float,daylight: float) -> void:
	if material==null: return
	material.set_shader_parameter("rain_amount",rain)
	material.set_shader_parameter("weather_time",t)
	material.set_shader_parameter("weather_observer",observer)
	material.set_shader_parameter("wet_detail",detail)
	material.set_shader_parameter("wet_daylight",daylight)

func set_shadow_mode(enabled: bool) -> void:
	cast_npc_shadows=enabled
	for node in chunks.values():
		if is_instance_valid(node): node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
