extends RefCounted
const CELL := 6.0
var buckets: Dictionary={}
var points: Dictionary={}
func rebuild(people: Array) -> void:
	buckets.clear()
	points.clear()
	for person in people:
		if not person.alive or not is_instance_valid(person.get("actor")): continue
		var p: Vector3=person.actor.position
		var cell:=Vector2i(floori(p.x/CELL),floori(p.z/CELL))
		if not buckets.has(cell): buckets[cell]=[]
		buckets[cell].append(person.id)
		points[person.id]=p
func query(position: Vector3,radius: float,limit: int=64) -> Array:
	var results: Array=[]
	var center:=Vector2i(floori(position.x/CELL),floori(position.z/CELL))
	var reach:=ceili(radius/CELL)
	for z in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			for id in buckets.get(center+Vector2i(x,z),[]):
				var p: Vector3=points[id]
				if Vector2(p.x-position.x,p.z-position.z).length_squared()<=radius*radius:
					results.append(id)
	results.sort_custom(func(a,b): return position.distance_squared_to(points[a])<position.distance_squared_to(points[b]))
	return results.slice(0,limit)
