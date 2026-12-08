extends Node3D
# Optional local planar OBJECT reflection. Water and terrain are omitted from
# the mirror camera, avoiding recursion and terrain back-face obstruction.
var terrain
var viewport: SubViewport
var mirror: Camera3D
var mirror_environment: Environment
var source_environment: Environment
var plane_height=0.0
var plane_valid=false
var search_clock=1.0

func setup(t: Node3D,source_env: Environment) -> void:
	# Keep optional reflections out of the main scene startup path.
	terrain=t
	source_environment=source_env

func ensure_viewport() -> bool:
	if is_instance_valid(viewport) and is_instance_valid(mirror):
		return true
	if is_instance_valid(viewport):
		viewport.queue_free()
		viewport=null
	if not is_instance_valid(source_environment) or not is_inside_tree():
		return false
	viewport=SubViewport.new()
	viewport.size=Vector2i(320,180)
	# Viewport's Godot 4 property is transparent_bg, not transparent_background.
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	viewport.world_3d=get_viewport().world_3d
	mirror=Camera3D.new()
	mirror.projection=Camera3D.PROJECTION_ORTHOGONAL
	mirror.cull_mask=2
	mirror_environment=source_environment.duplicate() as Environment
	mirror_environment.background_mode=Environment.BG_CLEAR_COLOR
	mirror.environment=mirror_environment
	viewport.add_child(mirror)
	mirror.current=true
	if terrain.water_material:
		terrain.water_material.set_shader_parameter("reflection_texture",viewport.get_texture())
	return true

func choose_plane(pos: Vector3) -> void:
	plane_valid=false
	var best=INF
	for radius in [0.0,4.0,8.0,16.0,24.0,32.0]:
		for i in range(12):
			var angle=float(i)*TAU/12.0
			var q=pos+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if q.x<1.0 or q.z<1.0 or q.x>1023.0 or q.z>1023.0: continue
			if terrain.depth(q.x,q.z)<.25: continue
			var factor: float=terrain.sample(terrain.factors,q.x,q.z)
			# Reflect only horizontal coastal or lake water, not the sloping river.
			if factor>.12 and factor<.97: continue
			if radius<best:
				best=radius
				plane_height=terrain.water_level(q.x,q.z)
				plane_valid=true
		if plane_valid: break

func sync(source: Camera3D,observer: Vector3,dt: float,enabled: bool,overview: bool,env: Environment) -> void:
	if not terrain.water_material: return
	var mat: ShaderMaterial=terrain.water_material
	if not enabled or overview:
		if is_instance_valid(viewport):
			viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		mat.set_shader_parameter("reflection_enabled",0.0)
		search_clock=1.0
		return
	search_clock+=dt
	if search_clock>=.35:
		search_clock=0.0
		choose_plane(observer)
	if not plane_valid:
		if is_instance_valid(viewport):
			viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		mat.set_shader_parameter("reflection_enabled",0.0)
		return
	if not ensure_viewport():
		mat.set_shader_parameter("reflection_enabled",0.0)
		return
	var screen=source.get_viewport().get_visible_rect().size
	var desired=Vector2i(maxi(64,roundi(screen.x*.25)),maxi(64,roundi(screen.y*.25)))
	if viewport.size!=desired: viewport.size=desired
	var p=source.global_position
	p.y=2.0*plane_height-p.y
	var forward=-source.global_transform.basis.z
	var up=source.global_transform.basis.y
	forward.y=-forward.y
	up.y=-up.y
	mirror.keep_aspect=source.keep_aspect
	mirror.size=source.size
	mirror.near=source.near
	mirror.far=source.far
	mirror.look_at_from_position(p,p+forward,up)
	mirror_environment.ambient_light_color=env.ambient_light_color
	mirror_environment.ambient_light_energy=env.ambient_light_energy
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	mat.set_shader_parameter("reflection_enabled",1.0)
	mat.set_shader_parameter("reflection_level",plane_height)
