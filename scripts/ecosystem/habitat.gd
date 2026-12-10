extends RefCounted
const Species=preload("res://scripts/ecosystem/species.gd")
const CAPACITY:=100
static func create(id: String,center: Vector2,terrain,seed_value: int) -> Dictionary:
	var plots: Array=[]
	# Fixed geographic habitats; no additional animals spawned by human colonization.
	for ring in range(1,7):
		for i in range(16):
			var p:=center+Vector2.from_angle(float(i)*TAU/16.0)*float(ring)*12.0
			if p.x<4 or p.y<4 or p.x>1020 or p.y>1020 or terrain.depth(p.x,p.y)>.12: continue
			plots.append(p)
	if plots.is_empty(): plots.append(center)
	return {"id":id,"center":center,"seed":seed_value,"sites":plots,"animals":[],"forage":90.0,"capacity":100.0,"births":0,"deaths":0,"predation":0,"hunted":0,"tamed":0,"products":0,"immigration":0,"emigration":0,"last_day":-1,"yield":0,"claimed":true}
static func grow(h: Dictionary,rain: float,temp: float,houses: int) -> void:
	# Human settlement and grazing affect the same finite forage pool.
	h.capacity=clampf(100.0-float(houses)*3.0,45.0,100.0)
	var season:=clampf(1.0-absf(temp-22.0)*.025,.20,1.0)
	var growth:= (9.0+clampf(rain,0,1)*8.0)*season*float(h.capacity)/100.0
	h.forage=clampf(float(h.forage)+growth,0,float(h.capacity))
static func point(h: Dictionary,rng: RandomNumberGenerator,domestic: bool=false) -> Vector2:
	if domestic:
		var best: Vector2=h.sites[0]
		for p in h.sites:
			if p.distance_squared_to(h.center)<best.distance_squared_to(h.center): best=p
		return best+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0,3)
	return h.sites[rng.randi_range(0,h.sites.size()-1)]
