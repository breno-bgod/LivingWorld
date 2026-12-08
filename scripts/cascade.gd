extends Node3D
# A wet ribbon follows the generated steep river bed; no imported geometry.
var terrain
var sheet: MeshInstance3D
var material: ShaderMaterial
var spray: MultiMeshInstance3D
var last_revision=-1
var active=false
var base_pos=Vector3.ZERO
var spray_material: StandardMaterial3D
var center_pos=Vector3.ZERO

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
	spray_material=StandardMaterial3D.new()
	spray_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	spray_material.albedo_color=Color(.73,.88,.89)
	spray.material_override=spray_material
	spray.extra_cull_margin=2.0
	add_child(spray)
	rebuild()

func rebuild() -> void:
	last_revision=terrain.water_revision
	active=terrain.cascade_start!=Vector2.ZERO
	if not active:
		sheet.mesh=null
		return
	var a: Vector2=terrain.cascade_start
	var b: Vector2=terrain.cascade_end
	var axis: Vector2=(b-a).normalized()
	var cross=Vector2(axis.y,-axis.x)
	var width=14.0
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	var across=8
	var length_steps=24
	var length_m=0.0
	var previous=Vector3(a.x,terrain.water_level(a.x,a.y),a.y)
	for j in range(1,length_steps+1):
		var q=a.lerp(b,float(j)/length_steps)
		var point=Vector3(q.x,terrain.water_level(q.x,q.y),q.y)
		length_m+=point.distance_to(previous)
		previous=point
	material.set_shader_parameter("cascade_size",Vector2(width,maxf(1.0,length_m)))
	for j in range(length_steps):
		for i in range(across):
			var corners: Array[Vector4]=[]
			for k in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
				var v=float(k.y)/length_steps
				var u=float(k.x)/across
				var q: Vector2=a.lerp(b,v)+cross*((u-.5)*width)
				corners.append(Vector4(q.x,terrain.water_level(q.x,q.y)+.17,q.y,terrain.depth(q.x,q.y)-.08))
			# Clip individual triangles instead of dropping whole cells near
			# exposed rocks or a receding river.
			for tri in [[corners[0],corners[1],corners[2]],[corners[1],corners[3],corners[2]]]:
				var polygon: Array=terrain.clip_triangle(tri)
				for k in range(1,polygon.size()-1):
					for point in [polygon[0],polygon[k],polygon[k+1]]:
						var p: Vector4=point
						var delta=Vector2(p.x,p.z)-a
						var u=clampf(delta.dot(cross)/width+.5,0.0,1.0)
						var v=clampf(delta.dot(axis)/maxf(a.distance_to(b),.01),0.0,1.0)
						var before=Vector2(p.x,p.z)-axis
						var after=Vector2(p.x,p.z)+axis
						var gradient: float=absf(terrain.water_level(before.x,before.y)-terrain.water_level(after.x,after.y))*.5
						st.set_uv(Vector2(u,v))
						st.set_uv2(Vector2(maxf(0.0,p.w+.08),clampf(gradient,0.0,1.0)))
						st.add_vertex(Vector3(p.x,p.y,p.z))
						count+=1
	active=count>0
	if not active:
		sheet.mesh=null
		return
	st.generate_normals()
	sheet.mesh=st.commit()
	center_pos=Vector3((a.x+b.x)*.5,terrain.water_level((a.x+b.x)*.5,(a.y+b.y)*.5),(a.y+b.y)*.5)
	base_pos=Vector3(b.x,terrain.water_level(b.x,b.y)+.18,b.y)

func simulate(t: float,storm: float,observer: Vector3,enabled: bool,overview: bool,daylight: float,quality: int) -> void:
	if last_revision!=terrain.water_revision: rebuild()
	var near=active and enabled and not overview and Vector2(observer.x-center_pos.x,observer.z-center_pos.z).length()<85.0
	sheet.visible=near
	spray.visible=near
	if not near: return
	material.set_shader_parameter("world_time",fmod(t,4096.0))
	material.set_shader_parameter("storm",storm)
	material.set_shader_parameter("daylight",daylight)
	material.set_shader_parameter("quality",quality)
	var flow=clampf(1.0+terrain.water_offset*.16,.25,1.65)
	material.set_shader_parameter("flow_strength",flow)
	spray_material.albedo_color=Color(.73,.88,.89)*lerpf(.30,1.0,daylight)
	spray.visible=near and terrain.depth(base_pos.x,base_pos.z)>.12
	var count=mini(spray.multimesh.instance_count,roundi((8.0+float(quality)*8.0+storm*4.0)*minf(1.0,flow)))
	spray.multimesh.visible_instance_count=count
	if not spray.visible: return
	for i in range(count):
		var life=fposmod(t*(.75+float(i%5)*.08)+float(i)*.371,1.0)
		var offset=Vector3(sin(float(i)*2.39996)*5.5*life,4.0*life*(1.0-life)*(1.0+storm),cos(float(i)*2.39996)*1.8*life)
		var scale=Vector3.ONE*maxf(.05,1.0-life)*sqrt(flow)
		spray.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale),base_pos+offset))
