extends Node3D
# An optional outdoor exhibition, distinct from the active village simulation.
const Art = preload("res://scripts/illustrated_buildings.gd")
const Illustrated = preload("res://scripts/illustrated_vegetation.gd")
const Geo = preload("res://scripts/geometry.gd")
const Recipes = preload("res://scripts/modular_recipes.gd")
var terrain
var forest
var plots: Dictionary = {}
var active: Dictionary = {}
var last_cell := Vector2i(-999,-999)
var last_radius := -1.0
var last_overview := false

func setup(ground: Node3D, trees: Node3D, village_center: Vector3) -> void:
	terrain=ground
	forest=trees
	var entries: Array = Recipes.ENTRIES.duplicate()
	for entry in Art.ENTRIES:
		if FileAccess.file_exists(Illustrated.DIR+str(entry[0])+".png") or ResourceLoader.exists(Illustrated.DIR+str(entry[0])+".png"): entries.append(entry)
	if entries.is_empty(): return
	# Reserve 16 m cells outside the village. Do not remove trees or alter terrain.
	var candidates: Array[Vector2] = []
	for ring in range(5,18):
		for z in range(-ring,ring+1):
			for x in range(-ring,ring+1):
				if maxi(absi(x),absi(z))!=ring: continue
				candidates.append(Vector2(village_center.x+float(x)*16.0,village_center.z+float(z)*16.0))
	var cursor := 0
	for entry in entries:
		var size := Recipes.size_for(entry[0]) if Recipes.has_recipe(entry[0]) else Art.footprint(entry)
		while cursor<candidates.size():
			var q: Vector2 = candidates[cursor]
			cursor+=1
			if q.x<12.0 or q.y<12.0 or q.x>1012.0 or q.y>1012.0: continue
			if terrain.biome(q.x,q.y)!="field": continue
			if terrain.village_path(q.x,q.y)>.08: continue
			var margin := maxf(size.x,size.y)*.5+.5
			var low: float = terrain.height(q.x,q.y)
			var high := low
			var dry := true
			for offset in [Vector2.ZERO,Vector2(-margin,-margin),Vector2(margin,-margin),Vector2(-margin,margin),Vector2(margin,margin),Vector2(0,margin+3.0)]:
				var p: Vector2 = q+offset
				if terrain.depth(p.x,p.y)>.05: dry=false
				var level: float = terrain.height(p.x,p.y)
				if offset.y<=margin:
					low=minf(low,level)
					high=maxf(high,level)
			if not dry or high-low>.80: continue
			var obstructed := false
			for tree in forest.records:
				if tree.state=="decayed": continue
				if q.distance_squared_to(Vector2(tree.x,tree.z))<pow(margin+4.0,2.0):
					obstructed=true
					break
			if obstructed: continue
			plots[entry[0]]={"position":Vector3(q.x,high+.06,q.y),"size":size,"low":low,"label":entry[1],"category":entry[2]}
			break

func destination(id: String) -> Vector3:
	if not plots.has(id): return Vector3.INF
	var plot: Dictionary=plots[id]
	var origin: Vector3=plot.position
	var size: Vector2=plot.size
	for offset in [Vector2(0,size.y*.5+2.5),Vector2(size.x*.5+2.5,0),Vector2(0,-size.y*.5-2.5),Vector2(-size.x*.5-2.5,0)]:
		var q: Vector2=Vector2(origin.x,origin.z)+offset
		if terrain.depth(q.x,q.y)>.08: continue
		var clear := true
		for tree in forest.records:
			if tree.state in ["decayed","processed"]: continue
			if q.distance_squared_to(Vector2(tree.x,tree.z))<4.0:
				clear=false
				break
		if clear: return Vector3(q.x,terrain.height(q.x,q.y)+.03,q.y)
	return Vector3.INF

func refresh(observer: Vector3, radius: float, overview: bool) -> void:
	var cell := Vector2i(floori(observer.x/8.0),floori(observer.z/8.0))
	if cell==last_cell and absf(radius-last_radius)<1.0 and overview==last_overview: return
	last_cell=cell
	last_radius=radius
	last_overview=overview
	for id in plots:
		var plot: Dictionary=plots[id]
		var p: Vector3=plot.position
		var gap := Vector2(observer.x-p.x,observer.z-p.z).length()
		# The demonstration district is streamed independently of the village.
		var budget := minf(radius+12.0,54.0)
		if not overview and gap<budget:
			if not active.has(id): spawn(id,plot)
		elif active.has(id) and (overview or gap>budget+10.0):
			var node: Node3D=active[id]
			node.hide()
			if node is StaticBody3D: node.set_deferred("collision_layer",0)
			node.queue_free()
			active.erase(id)

func spawn(id: String, plot: Dictionary) -> void:
	var root := StaticBody3D.new()
	root.collision_layer=1
	root.collision_mask=0
	add_child(root)
	root.position=plot.position
	var size: Vector2=plot.size
	if Recipes.has_recipe(id):
		var foundation_fill := maxf(.12,root.position.y-float(plot.low))
		var base:=Geo.box(root,Vector3(0,-foundation_fill*.5,0),Vector3(size.x,foundation_fill,size.y),Color("#777264"))
		Geo.pixel_surface(base,Color("#82745f"))
		Geo.solid(base)
		Recipes.build(root,id)
		active[id]=root
		return
	var card := Art.place(root,id,size)
	if card != null:
		# Exhibition models have no procedural house shell. A low-cost shadow
		# proxy follows the footprint rather than the tilted sprite plane.
		var proxy := Geo.box(root,Vector3(0,1.25,0),Vector3(size.x*.82,2.5,size.y*.82),Color("#777264"))
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if card == null:
		root.queue_free()
		return
	var shape := BoxShape3D.new()
	shape.size=Vector3(size.x*.90,2.8,size.y*.90)
	var collision := CollisionShape3D.new()
	collision.shape=shape
	collision.position.y=1.4
	root.add_child(collision)
	var fill := maxf(.12,root.position.y-float(plot.low))
	var base:=Geo.box(root,Vector3(0,-fill*.5,0),Vector3(size.x,fill,size.y),Color("#777264"))
	Geo.pixel_surface(base,Color("#82745f"))
	Geo.solid(base)
	active[id]=root
