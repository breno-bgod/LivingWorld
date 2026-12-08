extends Node3D
# A wet ribbon follows the generated steep river bed; no imported geometry.
const Geo=preload("res://scripts/geometry.gd")
var terrain
var sheet: MeshInstance3D
var material: ShaderMaterial
var spray: MultiMeshInstance3D
var last_revision=-1
var active=false
var base_pos=Vector3.ZERO

func setup(t: Node3D) -> void:
	terrain=t
	sheet=MeshInstance3D.new()
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material=ShaderMaterial.new()
	material.shader=preload("res://shaders/cascade.gdshader")
	material.render_priority=1
	sheet.material_override=material
	add_child(sheet)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	var ball=SphereMesh.new()
	ball.radius=.055
	ball.height=.11
	ball.radial_segments=5
	ball.rings=2
	mm.mesh=ball
	mm.instance_count=28
	spray=MultiMeshInstance3D.new()
	spray.multimesh=mm
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(.73,.88,.89)
	spray.material_override=m
	add_child(spray)
	rebuild()

func rebuild() -> void:
	last_revision=terrain.water_revision
	active=terrain.cascade_start!=Vector2.ZERO
	if not active: return
	var a: Vector2=terrain.cascade_start
	var b: Vector2=terrain.cascade_end
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	var across=8
	var length_steps=16
	for j in range(length_steps):
		for i in range(across):
			var corners: Array[Vector3]=[]
			var uvs: Array[Vector2]=[]
			var wet=true
			for k in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
				var v=float(k.y)/length_steps
				var u=float(k.x)/across
				var q: Vector2=a.lerp(b,v)+Vector2((u-.5)*14.0,0.0)
				if terrain.depth(q.x,q.y)<.10: wet=false
				corners.append(Vector3(q.x,terrain.water_level(q.x,q.y)+.17,q.y))
				uvs.append(Vector2(u,v))
			if not wet: continue
			for k in [0,1,2,1,3,2]:
				st.set_uv(uvs[k])
				st.add_vertex(corners[k])
				count+=1
	active=count>0
	if not active:
		sheet.mesh=null
		return
	st.generate_normals()
	sheet.mesh=st.commit()
	base_pos=Vector3(b.x,terrain.water_level(b.x,b.y)+.18,b.y)

func simulate(t: float,storm: float,observer: Vector3,enabled: bool,overview: bool) -> void:
	if last_revision!=terrain.water_revision: rebuild()
	var near=active and enabled and not overview and Vector2(observer.x-base_pos.x,observer.z-base_pos.z).length()<85.0
	sheet.visible=near
	spray.visible=near
	if not near: return
	material.set_shader_parameter("world_time",fmod(t,4096.0))
	material.set_shader_parameter("storm",storm)
	for i in range(spray.multimesh.instance_count):
		var life=fposmod(t*(.75+float(i%5)*.08)+float(i)*.371,1.0)
		var offset=Vector3(sin(float(i)*2.39996)*5.5*life,4.0*life*(1.0-life)*(1.0+storm),cos(float(i)*2.39996)*1.8*life)
		var scale=Vector3.ONE*maxf(.05,1.0-life)
		spray.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale),base_pos+offset))
