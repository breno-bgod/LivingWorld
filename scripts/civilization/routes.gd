extends RefCounted
# Coarse dry-land navigation graph, built once. Shallow fords are allowed.
const STEP:=16.0
const SIDE:=64
var graph:=AStar2D.new()
var terrain
var links: Dictionary={}
var closed_regions: Dictionary={}
var graph_revision: int=-1
func passable(a: Vector2,b: Vector2) -> bool:
	var count:=maxi(1,ceili(a.distance_to(b)/4.0))
	var previous: float=terrain.height(a.x,a.y)
	for i in range(count+1):
		var q:=a.lerp(b,float(i)/count)
		if (terrain.walking_depth(q.x,q.y) if terrain.has_method("walking_depth") else terrain.depth(q.x,q.y))>.22: return false
		var y: float=terrain.height(q.x,q.y)
		if terrain.has_method("bridge_height"): y=maxf(y,terrain.bridge_height(q.x,q.y))
		if i>0 and absf(y-previous)>3.0: return false
		previous=y
	return true
func setup(t) -> void:
	terrain=t
	graph_revision=int(t.water_revision)
	graph.clear()
	for z in range(SIDE):
		for x in range(SIDE):
			var p:=Vector2((x+.5)*STEP,(z+.5)*STEP)
			if terrain.depth(p.x,p.y)<=.15: graph.add_point(z*SIDE+x,p)
	for id in graph.get_point_ids():
		for next in [id+1 if id%SIDE<SIDE-1 else -1,id+SIDE]:
			if next<0 or not graph.has_point(next): continue
			if passable(graph.get_point_position(id),graph.get_point_position(next)): graph.connect_points(id,next)
func anchor(p: Vector2) -> int:
	var best: int=-1
	var distance:=INF
	var cx:=floori(p.x/STEP)
	var cz:=floori(p.y/STEP)
	for z in range(maxi(0,cz-3),mini(SIDE,cz+4)):
		for x in range(maxi(0,cx-3),mini(SIDE,cx+4)):
			var id:=z*SIDE+x
			if not graph.has_point(id): continue
			var q:=graph.get_point_position(id)
			var gap:=q.distance_squared_to(p)
			if gap<distance and passable(p,q): best=id; distance=gap
	return best
func key(a: String,b: String) -> String:
	return a+"|"+b if a<b else b+"|"+a
func between(a: Vector2,b: Vector2) -> PackedVector2Array:
	if passable(a,b): return PackedVector2Array([a,b])
	var start:=anchor(a)
	var finish:=anchor(b)
	if start<0 or finish<0: return PackedVector2Array()
	var core:=graph.get_point_path(start,finish)
	if core.is_empty(): return PackedVector2Array()
	var path:=PackedVector2Array([a])
	path.append_array(core)
	path.append(b)
	return path
func rebuild(regions: Dictionary) -> void:
	links.clear()
	var ids: Array=regions.keys()
	ids.sort()
	for i in range(ids.size()):
		for j in range(i+1,ids.size()):
			var a: String=ids[i]
			var b: String=ids[j]
			var path:=between(regions[a].center,regions[b].center)
			if path.is_empty(): continue
			var distance:=0.0
			for k in range(1,path.size()): distance+=path[k-1].distance_to(path[k])
			links[key(a,b)]={"a":a,"b":b,"path":path,"distance":distance,"days":maxi(1,ceili(distance/180.0))}
func sync_conditions(regions: Dictionary,day: int) -> void:
	closed_regions.clear()
	for r in regions.values():
		if int(r.get("route_closed_until",-1))>day: closed_regions[r.id]=true
func blocked(a: String,b: String) -> bool:
	return closed_regions.has(a) or closed_regions.has(b)
func refresh_if_changed(regions: Dictionary,day: int) -> void:
	sync_conditions(regions,day)
	# Hydrology changes are batched. Existing routes are also checked before
	# dispatch and settlement, avoiding a graph rebuild on every frame.
	if day%30==0 and graph_revision!=int(terrain.water_revision):
		setup(terrain)
		rebuild(regions)
func path_open(path: PackedVector2Array) -> bool:
	if path.size()<2: return false
	for i in range(1,path.size()):
		if not passable(path[i-1],path[i]): return false
	return true
func get_route(a: String,b: String) -> Dictionary:
	if blocked(a,b): return {}
	return links.get(key(a,b),{})
static func position_at(path: PackedVector2Array,fraction: float) -> Vector2:
	if path.is_empty(): return Vector2.ZERO
	var length:=0.0
	for i in range(1,path.size()): length+=path[i-1].distance_to(path[i])
	var remaining:=clampf(fraction,0.0,1.0)*length
	for i in range(1,path.size()):
		var span:=path[i-1].distance_to(path[i])
		if remaining<=span: return path[i-1].lerp(path[i],remaining/maxf(.001,span))
		remaining-=span
	return path[-1]
