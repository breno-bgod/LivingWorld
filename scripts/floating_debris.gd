extends Node3D
# Lightweight buoyant logs; kinematic integration, not a rigid-body fluid solver.
const Geo=preload("res://scripts/geometry.gd")
const Wood = preload("res://scripts/world_wood.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const CAPACITY=32
var terrain
var records: Array[Dictionary]=[]

func setup(t: Node3D) -> void:
	terrain=t

func spawn_near(origin: Vector3) -> bool:
	if records.size()>=CAPACITY: return false
	var best=INF
	var point=Vector3.ZERO
	for radius in [0.0,1.5,3.0,5.0,8.0,12.0,18.0]:
		for i in range(16):
			var angle=float(i)*TAU/16.0
			var q=origin+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if q.x<2.0 or q.z<2.0 or q.x>1022.0 or q.z>1022.0: continue
			if terrain.depth(q.x,q.z)<.35: continue
			if radius<best:
				best=radius
				point=q
		if best<INF: break
	if best==INF: return false
	var position := Vector3(point.x,terrain.water_level(point.x,point.z)+.04,point.z)
	restore_log(position,{"velocity":Vector3.ZERO,"vertical":0.0,"angle":0.0,"wet":true})
	return true

func restore_log(position: Vector3, entry: Dictionary) -> void:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = Geo.STRUCTURE_LAYER
	body.collision_mask = Geo.STRUCTURE_LAYER
	add_child(body)
	var yaw := float(entry.angle)
	entry.wet = terrain.depth(position.x, position.z) > .15
	if entry.wet:
		var level := SurfaceSupport.axis_floor(terrain, position, Basis(Vector3.UP, yaw), 1.2, .13)
		position.y = maxf(position.y, level)
		body.global_transform = Transform3D(Basis(Vector3.UP, yaw), position)
	else:
		body.global_transform = Wood.resting_pose(body, terrain, position, 1.2, .13, yaw)
		entry.ground_level = terrain.height(position.x, position.z)
	Wood.collider(body, 1.2, .13, Wood.HORIZONTAL)
	Wood.cylinder(body, Vector3.ZERO, 1.2, .13, Color("#705139"), Wood.HORIZONTAL)
	entry.node = body
	records.append(entry)

func simulate(dt: float,t: float,storm: float,observer: Vector3,overview: bool) -> void:
	for entry in records:
		var n: AnimatableBody3D=entry.node
		var p: Vector3=n.position
		var d: float=terrain.depth(p.x,p.z)
		var velocity: Vector3=entry.velocity
		if d>.15:
			var flow: Vector3=terrain.water_current(p.x,p.z,t,storm)
			# Approximate drag, buoyant-body inertia, and gentle player contact.
			var push=p-observer
			push.y=0.0
			if push.length()<.72 and push.length()>.01:
				flow+=push.normalized()*(.72-push.length())*1.5
			velocity=velocity.lerp(flow,1.0-exp(-dt*1.8))
			var q=p+velocity*dt
			q.x=clampf(q.x,2.0,1022.0)
			q.z=clampf(q.z,2.0,1022.0)
			# Logs strand when they run onto dry terrain; they refloat on flooding.
			var impact := KinematicCollision3D.new()
			if n.test_move(n.global_transform, q-p, impact, .005):
				q = p + impact.get_travel()
				velocity = velocity.slide(impact.get_normal()) * .55
			p=q
			if velocity.length_squared()>.0004:
				entry.angle=lerp_angle(entry.angle,atan2(-velocity.z,velocity.x),minf(1.0,dt*1.4))
		else:
			velocity=Vector3.ZERO
		entry.velocity=velocity
		d=terrain.depth(p.x,p.z)
		var was_wet: bool = entry.wet
		entry.wet=d>.15
		var yaw := Basis(Vector3.UP, float(entry.angle))
		var roll := sin(t*1.6+p.x)*.11 if entry.wet else 0.0
		var pose := yaw * Basis(Vector3.BACK, roll)
		var vertical: float=entry.vertical
		if entry.wet:
			var bed := SurfaceSupport.axis_floor(terrain, p, pose, 1.2, .13)
			var target: float=maxf(bed,terrain.water_level(p.x,p.z)+.04+terrain.wave_lift(p.x,p.z,t,storm))
			# Damped vertical buoyancy, with bounded substeps at accelerated time.
			var steps=clampi(ceili(dt/.025),1,16)
			var sub=dt/steps
			for step in range(steps):
				vertical+=(target-p.y)*14.0*sub
				vertical*=exp(-3.5*sub)
				p.y+=vertical*sub
				if p.y<bed:
					p.y=bed
					vertical=maxf(0.0,vertical)
		else:
			var terrain_level: float = terrain.height(p.x,p.z)
			if was_wet or absf(terrain_level - float(entry.get("ground_level", INF))) > .025:
				var rest := Wood.resting_pose(n, terrain, p, 1.2, .13, float(entry.angle))
				pose = rest.basis
				p = rest.origin
				entry.ground_level = terrain_level
			else:
				pose = n.global_basis
			vertical=0.0
		entry.vertical=vertical
		n.transform = Transform3D(pose, p)
		n.visible = not overview and p.distance_to(observer) < 70.0

func collect_near(pos: Vector3) -> bool:
	var best=3.0
	var selected=-1
	for i in range(records.size()):
		var node: Node3D=records[i].node
		var d=pos.distance_to(node.position)
		if d<best:
			best=d
			selected=i
	if selected<0: return false
	records[selected].node.hide()
	Geo.disable_solids(records[selected].node)
	records[selected].node.queue_free()
	records.remove_at(selected)
	return true
