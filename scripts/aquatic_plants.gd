extends Node3D
# Local, deterministic aquatic foliage; no imported textures or extra colliders.
const CAPACITY=420
var terrain
var seed_value=0
var plants: MultiMeshInstance3D
var material: ShaderMaterial
var last_cell=Vector2i(-999,-999)
var last_revision=-1
var last_range=-1

func setup(t: Node3D,seed_number: int) -> void:
	terrain=t
	seed_value=seed_number
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(5):
		var angle=float(blade)*TAU/5.0
		var dir=Vector3(cos(angle),0,sin(angle))
		var side=Vector3(-dir.z,0,dir.x)
		var h=.38+float(blade%3)*.19
		var mid=dir*.14+Vector3.UP*h*.55
		var tip=dir*.32+Vector3.UP*h
		for p in [-side*.07,side*.07,mid-side*.05,side*.07,mid+side*.05,mid-side*.05,mid-side*.05,mid+side*.05,tip]:
			st.set_uv(Vector2(.5,clampf(p.y/h,0.0,1.0)))
			st.add_vertex(p)
	st.generate_normals()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=st.commit()
	mm.instance_count=CAPACITY
	mm.visible_instance_count=0
	plants=MultiMeshInstance3D.new()
	plants.multimesh=mm
	plants.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material=ShaderMaterial.new()
	material.shader=preload("res://shaders/aquatic_plants.gdshader")
	plants.material_override=material
	plants.extra_cull_margin=1.0
	add_child(plants)

func refresh(observer: Vector3,overview: bool,enabled: bool,view_range: float=65.0) -> void:
	plants.visible=enabled and not overview
	if not plants.visible: return
	var cell=Vector2i(floori(observer.x/8.0),floori(observer.z/8.0))
	var range_cells=clampi(roundi(view_range/4.0),9,15)
	if last_cell==cell and last_revision==terrain.water_revision and last_range==range_cells: return
	last_range=range_cells
	last_cell=cell
	last_revision=terrain.water_revision
	var mm=plants.multimesh
	var count=0
	# Stable candidate grid across refreshes and water-level changes.
	for i in range(cell.x*4-range_cells,cell.x*4+range_cells+1):
		for j in range(cell.y*4-range_cells,cell.y*4+range_cells+1):
			if count>=CAPACITY: break
			var x: float=(i+terrain.rand_at(i,j,seed_value+1801))*2.0
			var z: float=(j+terrain.rand_at(i,j,seed_value+1802))*2.0
			if x<2.0 or z<2.0 or x>1022.0 or z>1022.0: continue
			var d: float=terrain.depth(x,z)
			var inland: float=terrain.sample(terrain.factors,x,z)
			if d<.08 or d>1.8: continue
			if terrain.rand_at(i,j,seed_value+1803)>(.55 if inland>.45 else .24): continue
			var r: float=terrain.rand_at(i,j,seed_value+1804)
			var size: float=lerpf(.55,1.35,r)
			var color=Color(.27,.48,.19) if inland>.45 else Color(.17,.36,.25)
			if d>.65: color=color.lerp(Color(.09,.28,.18),.4)
			mm.set_instance_transform(count,Transform3D(Basis(Vector3.UP,r*TAU).scaled(Vector3.ONE*size),Vector3(x,terrain.height(x,z),z)))
			mm.set_instance_color(count,color)
			count+=1
	mm.visible_instance_count=count

func set_weather(t: float,storm: float) -> void:
	material.set_shader_parameter("world_time",fmod(t,8192.0))
	material.set_shader_parameter("storm",storm)
