extends Node3D
# Lightweight buoyant logs; kinematic integration, not a rigid-body fluid solver.
const Geo=preload("res://scripts/geometry.gd")
const WoodArt=preload("res://scripts/illustrated_wood.gd")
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
	var root := Node3D.new()
	add_child(root)
	root.position=position
	root.rotation.y=entry.angle
	var direction := Vector2(cos(float(entry.angle)),-sin(float(entry.angle)))
	var art := WoodArt.log_card(root,"log_fallen_06",root.global_position,1.2,.26,direction)
	if art == null:
		Geo.limb(root,Vector3(-.60,0,0),Vector3(.60,0,0),.13,.11,Color(.39,.25,.14))
		Geo.limb(root,Vector3(-.61,0,0),Vector3(-.57,0,0),.10,.10,Color(.66,.48,.26))
	else:
		root.set_meta("illustrated_log",art)
	entry.node=root
	records.append(entry)

func simulate(dt: float,t: float,storm: float,observer: Vector3,overview: bool) -> void:
	for entry in records:
		var n: Node3D=entry.node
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
			p=q
			if velocity.length_squared()>.0004:
				entry.angle=lerp_angle(entry.angle,atan2(-velocity.z,velocity.x),minf(1.0,dt*1.4))
		else:
			velocity=Vector3.ZERO
		entry.velocity=velocity
		d=terrain.depth(p.x,p.z)
		entry.wet=d>.15
		var bed: float=terrain.height(p.x,p.z)+.13
		var vertical: float=entry.vertical
		if entry.wet:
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
			p.y=bed
			vertical=0.0
		entry.vertical=vertical
		n.position=p
		n.rotation=Vector3(0.0,entry.angle,sin(t*1.6+p.x)*.11 if entry.wet else 0.0)
		n.visible=not overview and p.distance_to(observer)<70.0
		if n.visible and n.has_meta("illustrated_log"):
			var art: MeshInstance3D = n.get_meta("illustrated_log")
			var direction := Vector2(cos(float(entry.angle)),-sin(float(entry.angle)))
			WoodArt.orient_log(art,"log_fallen_06",n.global_position,1.2,.26,direction)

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
	records[selected].node.queue_free()
	records.remove_at(selected)
	return true
