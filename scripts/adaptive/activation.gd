extends RefCounted
const HOME: String="vila_inicial"
const SECTOR_SIZE: float=preload("res://scripts/terrain.gd").SECTOR_SIZE
var radius: float=512.0
var active: Dictionary={}
var active_sectors: Dictionary={}
var observer: Vector2=Vector2.ZERO
var sector: Vector2i=Vector2i.ZERO
func update(position: Vector2,regions: Dictionary,home: Vector2) -> void:
	observer=position
	sector=Vector2i(floori(position.x/SECTOR_SIZE),floori(position.y/SECTOR_SIZE))
	var next: Dictionary={}
	var centers: Dictionary={HOME:home}
	for r in regions.values(): centers[r.id]=r.center
	for id in centers:
		var distance: float=position.distance_to(centers[id])
		if distance<=(radius+64.0 if active.has(id) else radius): next[id]=true
	active=next
	active_sectors=sectors_at(position,radius)
func subset(regions: Dictionary) -> Dictionary:
	var result: Dictionary={}
	for id in active:
		if regions.has(id): result[id]=regions[id]
	return result
func mode(id: String,center: Vector2) -> String:
	if active.has(id): return "ativa"
	if observer.distance_to(center)<=radius+128.0: return "transição"
	return "hibernada"

# Include any sector intersecting the active circle, not just its center.
static func sectors_at(position: Vector2,distance: float) -> Dictionary:
	var result: Dictionary={}
	var lo:=Vector2i(floori((position.x-distance)/SECTOR_SIZE),floori((position.y-distance)/SECTOR_SIZE))
	var hi:=Vector2i(floori((position.x+distance)/SECTOR_SIZE),floori((position.y+distance)/SECTOR_SIZE))
	var terrain_count: int=preload("res://scripts/terrain.gd").SECTOR_COUNT
	for z in range(maxi(0,lo.y),mini(terrain_count-1,hi.y)+1):
		for x in range(maxi(0,lo.x),mini(terrain_count-1,hi.x)+1):
			var corner:=Vector2(x,z)*SECTOR_SIZE
			var closest:=position.clamp(corner,corner+Vector2.ONE*SECTOR_SIZE)
			if closest.distance_squared_to(position)<=distance*distance: result[Vector2i(x,z)]=true
	return result
