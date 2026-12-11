extends Node3D

const Geo = preload("res://scripts/geometry.gd")
const CELL := 42.0
const REFRESH := .70
const FLIGHT := {
	"andorinha": {"label":"Andorinha", "body":Color("#42596c"), "light":Color("#e7d9be"), "dark":Color("#293c4c"), "span":.58, "pace":.44, "flap":4.8, "height":3.4, "group":4},
	"garca": {"label":"Garça", "body":Color("#e9e7d8"), "light":Color("#fff3df"), "dark":Color("#626d77"), "span":1.30, "pace":.25, "flap":1.64, "height":2.0, "group":2},
	"coruja": {"label":"Coruja", "body":Color("#9d7459"), "light":Color("#d0ad83"), "dark":Color("#5d4d47"), "span":1.01, "pace":.30, "flap":2.14, "height":3.2, "group":1},
}

var terrain
var forest
var seed_value := 0
var clock := 0.0
var refresh_left := 0.0
var active: Dictionary = {}
var kits: Dictionary = {}
var last_mode := ""

func setup(world_terrain, world_seed: int, trees = null) -> void:
	terrain = world_terrain
	forest = trees
	seed_value = world_seed
	for kind in FLIGHT:
		var spec: Dictionary = FLIGHT[kind]
		kits[kind] = {
			"inner": wing_mesh(Color(spec.body), Color(spec.dark), false, kind),
			"outer": wing_mesh(Color(spec.body).darkened(.16), Color(spec.dark), true, kind),
		}

func sync(dt: float, observer: Vector3, hour: float, rain: float, storm: float, enabled: bool) -> void:
	if not enabled or storm > .85:
		hide()
		return
	show()
	clock += dt
	var night := hour < 5.45 or hour >= 19.35
	var mode := "night" if night else "day"
	refresh_left -= dt
	if mode != last_mode or refresh_left <= 0.0:
		last_mode = mode
		refresh_left = REFRESH
		update_flocks(Vector2(observer.x, observer.z), night)
	for flock in active.values():
		for i in flock.birds.size():
			fly(flock, flock.birds[i], i, dt, rain, observer)

func update_flocks(observer: Vector2, night: bool) -> void:
	var cell := Vector2i(floori(observer.x/CELL), floori(observer.y/CELL))
	var choices: Array[Dictionary] = []
	for dz in range(-1,2):
		for dx in range(-1,2):
			var square := cell + Vector2i(dx,dz)
			var flock := plan(square, night)
			if flock.is_empty():
				continue
			flock["distance"] = observer.distance_squared_to(flock.center)
			if flock.distance < 60.0 * 60.0:
				choices.append(flock)
	choices.sort_custom(func(a,b): return a.distance < b.distance)
	var recent: Dictionary = {}
	for flock in choices.slice(0, 5):
		var key: Vector2i = flock.cell
		recent[key] = true
		if active.has(key) and active[key].kind == flock.kind:
			continue
		if active.has(key):
			release(active[key])
		flock["birds"] = []
		for i in range(int(FLIGHT[flock.kind].group)):
			flock.birds.append(build_bird(flock.kind))
		active[key] = flock
	for key in active.keys():
		if not recent.has(key):
			release(active[key])
			active.erase(key)

func plan(square: Vector2i, night: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (square.x * 73856093) ^ (square.y * 19349663)
	var center := (Vector2(square)+Vector2.ONE*.5)*CELL + Vector2(rng.randf_range(-9,9),rng.randf_range(-9,9))
	if minf(center.x, center.y) < 16 or maxf(center.x, center.y) >= float(terrain.SIZE)-16:
		return {}
	var woodland: bool = terrain.biome(center.x, center.y) == "forest"
	var wet: Array[Vector2] = []
	for i in 10:
		var p := center + Vector2.from_angle(i*TAU/10.0)*float(7+(i%3)*5)
		if terrain.depth(p.x,p.y) > .18:
			wet.append(p)
		woodland = woodland or terrain.biome(p.x,p.y) == "forest"
	var kind := "andorinha"
	if night:
		if not woodland:
			return {}
		kind = "coruja"
	elif not wet.is_empty() and (wet.size() >= 3 or (square.x+square.y)%2 == 0):
		kind = "garca"
		center = wet[0].lerp(center, .37)
	elif terrain.depth(center.x, center.y) > 1.6:
		return {}
	return {"cell":square,"center":center,"kind":kind,"offset":rng.randf_range(0,TAU),"turn":rng.randf_range(0,TAU),"radius":rng.randf_range(11,16)}

func release(flock: Dictionary) -> void:
	for bird in flock.birds:
		var root: Node3D = bird.root
		root.hide()
		root.queue_free()


func choose_perch(flock: Dictionary, point: Vector3, index: int, observer: Vector3) -> Dictionary:
	var kind: String = flock.kind
	if forest != null and kind != "garca" and (kind == "coruja" or index % 2 == 0):
		var tree: Dictionary = forest.nearest(point, 19.0)
		var branch: Vector3 = forest.bird_perch(tree, index)
		if branch.is_finite() and distance_on_ground(branch, observer) > scare_radius(kind)+1.0:
			return {"point":branch, "tree":tree}
	if kind == "coruja":
		return {}
	var base := Vector2(point.x, point.z)
	for i in range(21):
		var angle: float = flock.turn + (i+index)*TAU/7.0
		var radius := 0.0 if i==0 else 1.2+floorf(float(i-1)/7.0)*2.7
		var p := base+Vector2.from_angle(angle)*radius
		if minf(p.x,p.y)<2.0 or maxf(p.x,p.y)>float(terrain.SIZE)-2.0:
			continue
		if terrain.depth(p.x,p.y) > .05:
			continue
		var at := Vector3(p.x,terrain.height(p.x,p.y),p.y)
		if distance_on_ground(at, observer) <= scare_radius(kind)+1.0:
			continue
		if absf(terrain.height(p.x+.20,p.y)-at.y) > .24 or absf(terrain.height(p.x,p.y+.20)-at.y) > .24:
			continue
		if forest != null and forest.occupies_plant_spot(p, .36):
			continue
		var floor := at
		for offset: Vector2 in [Vector2(.12,0), Vector2(-.12,0), Vector2(0,.12), Vector2(0,-.12)]:
			floor.y = maxf(floor.y,terrain.height(p.x+offset.x,p.y+offset.y))
		var ray := PhysicsRayQueryParameters3D.create(floor+Vector3.UP*.75, floor+Vector3.UP*.13, Geo.STRUCTURE_LAYER)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return {"point":floor, "tree":{}}
	return {}

func distance_on_ground(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x, a.z-b.z).length()

func scare_radius(kind: String) -> float:
	return 10.0 if kind == "garca" else (8.0 if kind == "coruja" else 6.5)

func flight_ground(p: Vector2) -> float:
	return maxf(terrain.height(p.x,p.y), terrain.water_level(p.x,p.y))

func fly(flock: Dictionary, bird: Dictionary, index: int, dt: float, rain: float, observer: Vector3) -> void:
	var kind: String = flock.kind
	var spec: Dictionary = FLIGHT[kind]
	var root: Node3D = bird.root
	var angle: float = clock*spec.pace + flock.offset + index*.16
	var form := Vector2(cos(angle)*flock.radius, sin(angle)*flock.radius*.67)
	var spread := Vector2(float(index%2)*1.6, float(index)*.75)
	var p: Vector2 = flock.center + (form+spread).rotated(flock.turn)
	var tangent := Vector2(-sin(angle), cos(angle)*.67).rotated(flock.turn).normalized()
	var ground := maxf(flight_ground(p), terrain.height(p.x+tangent.x*2.0,p.y+tangent.y*2.0)-.45)
	var woods: bool = kind != "garca" and terrain.biome(p.x,p.y) == "forest"
	var target := Vector3(p.x, ground+float(spec.height)+sin(angle*2.0+index*.23)*(.42 if kind=="garca" else .74)+(1.8 if woods else 0.0), p.y)
	if not root.visible:
		root.position = target
		bird.heading = Vector3(tangent.x,0,tangent.y)
		bird.next_rest = clock+4.0+index*1.9
		if index%2==0:
			bird.perch = choose_perch(flock, root.position, index, observer)
			if not bird.perch.is_empty():
				bird.state = "perched"
				root.position = bird.perch.point+Vector3.UP*float(bird.foot_height)
				bird.until = clock+8.5+index*2.0
		root.show()

	var previous := root.position
	var resting: bool = bird.state in ["landing","perched"]
	if resting:
		var support: Dictionary = bird.perch.tree
		var footing: Vector3 = bird.perch.point
		var unstable: bool = support.get("state","alive") != "alive" or (support.is_empty() and terrain.depth(footing.x,footing.z) > .10)
		var startled := distance_on_ground(root.position, observer) < scare_radius(kind) and (not support.is_empty() or absf(observer.y-root.position.y) < 4.0)
		if unstable or startled or (bird.state=="perched" and clock>=float(bird.until)):
			bird.state = "escaping"
			bird.until = clock+(2.1 if startled else 1.0)
			var away := root.position-observer
			away.y = 0.0
			bird.heading = away.normalized() if startled and away.length_squared() > .1 else Vector3(tangent.x,0,tangent.y)
			bird.next_rest = clock+8.0+index*1.35
	elif bird.state=="cruise" and clock>=float(bird.next_rest):
		bird.next_rest = clock+4.5+index*.40
		bird.perch = choose_perch(flock, root.position, index, observer)
		if not bird.perch.is_empty():
			bird.state = "landing"

	match bird.state:
		"perched":
			pass
		"landing":
			var landing: Vector3 = bird.perch.point + Vector3.UP*float(bird.foot_height)
			var left := distance_on_ground(root.position, landing)
			var approach := landing
			if left > .5:
				approach.y = maxf(landing.y + minf(3.9,left*.53), flight_ground(Vector2(root.position.x,root.position.z))+.94)
				root.position = root.position.move_toward(approach, minf(6.0,2.4+left*.32)*dt)
			else:
				root.position = root.position.move_toward(landing, 2.38*dt)
				if root.position.distance_squared_to(landing)<.015:
					root.position = landing
					bird.state = "perched"
					bird.until = clock+8.5+index*1.3
		"escaping":
			var pace := 6.9 if kind=="andorinha" else 5.7
			var motion: Vector3 = bird.heading*pace*dt
			root.position.x = clampf(root.position.x+motion.x,1.0,float(terrain.SIZE)-1.0)
			root.position.z = clampf(root.position.z+motion.z,1.0,float(terrain.SIZE)-1.0)
			root.position.y = maxf(root.position.y+2.45*dt, flight_ground(Vector2(root.position.x,root.position.z))+.75)
			if clock>=float(bird.until):
				bird.state = "cruise"
		_:
			root.position = root.position.move_toward(target, (8.6 if kind=="andorinha" else 7.1)*dt)
			root.position.y = maxf(root.position.y, flight_ground(Vector2(root.position.x,root.position.z))+.70)

	var movement := root.position-previous
	movement.y = 0
	if movement.length_squared() > .00001:
		bird.heading = movement.normalized()
	var heading: Vector3 = bird.heading
	if heading.length_squared() > .01:
		root.basis = Basis.looking_at(heading, Vector3.UP)
	var perched: bool = bird.state=="perched"
	var resting_legs: Node3D = bird.feet
	var flight_legs: Node3D = bird.flight_feet
	resting_legs.visible = perched or (bird.state=="landing" and root.position.distance_to(bird.perch.point) < 1.35)
	flight_legs.visible = not resting_legs.visible
	if not perched and bird.state=="cruise":
		root.rotate_object_local(Vector3.FORWARD, (.22 if kind=="andorinha" else .13)+rain*.08)
	var cycle: float = clock*spec.flap + index*.33 + flock.offset
	var beat := sin(cycle*TAU)
	var glide := smoothstep(.55, .93, sin(angle*1.8)) if kind != "coruja" else .12
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var wing: Node3D = bird.wings[i]
		var tip: Node3D = bird.tips[i]
		wing.rotation.z = side * (-.72 if perched else lerpf(.72*beat+.15, -.12, glide))
		wing.rotation.y = side * (1.31 if perched else .05)
		tip.rotation.z = side * (-.35 if perched else lerpf(.42*sin(cycle*TAU-.66), -.08, glide))
		tip.rotation.y = side * ((beat+.25)*.12 if not perched else .31)

func build_bird(kind: String) -> Dictionary:
	var spec: Dictionary = FLIGHT[kind]
	var root := Node3D.new()
	root.set_meta("species", kind)
	root.hide()
	add_child(root)
	var share: float = spec.span
	var length := share*(.29 if kind=="andorinha" else .38)
	var body := Geo.ball(root, Vector3.ZERO, length, spec.body, 10)
	body.scale = Vector3(.54,.60,1.0)
	var belly := Geo.ball(root, Vector3(0,-length*.22,-length*.40), length*.61, spec.light, 8)
	belly.scale = Vector3(.70,.67,1.0)
	var head := Vector3(0,length*.19,-length*.93)
	var feet := Node3D.new()
	var flight_feet := Node3D.new()
	root.add_child(feet)
	root.add_child(flight_feet)
	var foot_height := length*(1.48 if kind=="garca" else .86)
	for side in [-1.0,1.0]:
		var toe := Vector3(side*length*.24,-foot_height,0)
		Geo.limb(feet,Vector3(toe.x,-length*.34,length*.18),toe,.026 if kind=="garca" else .018,.013,Color("#7c6950"))
		Geo.limb(feet,toe,toe-Vector3(0,0,length*.21),.016,.008,Color("#7c6950"))
	feet.hide()
	if kind == "garca":
		Geo.limb(root, Vector3(0,0,-length*.58), Vector3(0,length*.72,-length*1.42), length*.19,length*.15,spec.light)
		head = Vector3(0,length*.72,-length*1.54)
		for side in [-1.0,1.0]:
			Geo.limb(flight_feet,Vector3(side*.07,-length*.21,length*.56),Vector3(side*.09,-length*.29,length*1.55),.016,.011,Color("#625348"))
	var face := Geo.ball(root, head, length*(.72 if kind=="coruja" else .44), spec.light if kind=="coruja" else spec.body, 9)
	face.scale = Vector3(1, .94, .89)
	var bill_color := Color("#c6a46a") if kind == "garca" or kind == "coruja" else Color("#554c45")
	Geo.limb(root, head - Vector3(0,.025,length*.27), head + Vector3(0,-.035,-length*(.95 if kind=="garca" else .51)), length*.16,.009,bill_color)
	for side in [-1.0,1.0]:
		var eye := head + Vector3(side*length*.33,length*.11,-length*.24)
		Geo.ball(root,eye,length*.085,Color("#332b27"),6)
		if kind=="andorinha":
			Geo.limb(root,Vector3(side*.03,0,length*.75),Vector3(side*.115,-.02,length*2.20),.041,.008,spec.dark)
		elif kind=="coruja":
			Geo.limb(root,head+Vector3(side*length*.44,length*.29,0),head+Vector3(side*length*.50,length*.78,.035),.061,.009,spec.dark)
	var wings: Array[Node3D] = []
	var tips: Array[Node3D] = []
	for side in [-1.0,1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side*length*.39, length*.18, -.015)
		root.add_child(pivot)
		var art := MeshInstance3D.new()
		art.mesh = kits[kind].inner
		art.scale = Vector3(side*share,share,share)
		pivot.add_child(art)
		var joint := Node3D.new()
		joint.position = Vector3(side*share*.51,0,share*.12)
		pivot.add_child(joint)
		var feathers := MeshInstance3D.new()
		feathers.mesh = kits[kind].outer
		feathers.scale = Vector3(side*share,share,share)
		joint.add_child(feathers)
		wings.append(pivot)
		tips.append(joint)
	return {"root":root,"wings":wings,"tips":tips,"feet":feet,"flight_feet":flight_feet,"foot_height":foot_height,
		"state":"cruise","until":0.0,"next_rest":0.0,"perch":{},"heading":Vector3.FORWARD}

func wing_mesh(color: Color, shade: Color, outer: bool, kind: String) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := StandardMaterial3D.new()
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.vertex_color_use_as_albedo = true
	skin.roughness = .92
	surface.set_material(skin)
	var point := Vector3(.51,.012,.12)
	if outer:
		var sharp := kind=="andorinha"
		var tip := Vector3(.51,-.005,.30 if sharp else .22)
		var trailing := Vector3(.31,-.018,.42 if sharp else .32)
		var leading_base := Vector3(-.105,0,-.063)
		var trailing_base := Vector3(-.077,-.012,.207)
		triangle(surface, leading_base, tip, trailing, color)
		triangle(surface, leading_base, trailing, trailing_base, shade)
		triangle(surface, trailing, tip, Vector3(.41,-.014,.365 if sharp else .267), shade.lightened(.09))
	else:
		var base := Vector3(.0, .0, -.13)
		var elbow := Vector3(.33,.036,-.054)
		var trailing := Vector3(.40,-.016,.31)
		triangle(surface, base, elbow, point, color.lightened(.07))
		triangle(surface, base, point, trailing, color)
		triangle(surface, base, trailing, Vector3(.06,-.015,.21), shade)
	surface.generate_normals()
	return surface.commit()

func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for p in [a,b,c]:
		surface.set_color(color)
		surface.add_vertex(p)
