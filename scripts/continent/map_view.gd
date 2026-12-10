extends Control
const Territories=preload("res://scripts/continent/territories.gd")
var engine
var observer:=Vector3.ZERO
var main_population:=0
func _ready() -> void:
	custom_minimum_size=Vector2(420,360)
func _draw() -> void:
	if not is_instance_valid(engine): return
	var side:=minf(size.x-16.0,size.y-16.0)
	var origin:=Vector2((size.x-side)*.5,8.0)
	var unit:=side/Territories.GRID
	draw_rect(Rect2(origin,Vector2.ONE*side),Color("#263b4e"))
	for z in range(Territories.GRID):
		for x in range(Territories.GRID):
			var id: String=engine.geography.cells[z*Territories.GRID+x]
			if id=="": continue
			var color: Color=Color("#ad855d") if id==Territories.HOMELAND else engine.politics.color_for(engine.regions[id])
			draw_rect(Rect2(origin+Vector2(x,z)*unit,Vector2.ONE*(unit+.2)),color.darkened(.25))
			if x>0 and engine.geography.cells[z*Territories.GRID+x-1]!=id:
				draw_line(origin+Vector2(x,z)*unit,origin+Vector2(x,z+1)*unit,Color("#242b33"),1.0)
			if z>0 and engine.geography.cells[(z-1)*Territories.GRID+x]!=id:
				draw_line(origin+Vector2(x,z)*unit,origin+Vector2(x+1,z)*unit,Color("#242b33"),1.0)
	var font:=ThemeDB.fallback_font
	var scale:=side/Territories.SIZE
	for route in engine.civilization.routes.links.values():
		var points:=PackedVector2Array()
		for q in route.path: points.append(origin+q*scale)
		if points.size()>1:
			var blocked: bool=engine.civilization.routes.blocked(route.a,route.b) or not engine.politics.diplomacy.allowed(route.a,route.b,engine.last_day)
			draw_polyline(points,Color("#b35e58") if blocked else Color("#d9c7a0"),1.2,true)
	for shipment in engine.civilization.trade.shipments:
		var progress:=clampf(float(engine.last_day-shipment.depart)/maxf(1.0,float(shipment.arrive-shipment.depart)),0,1)
		var q: Vector2=preload("res://scripts/civilization/routes.gd").position_at(shipment.path,progress)
		draw_circle(origin+q*scale,3.0,Color("#f4c35d"))
	var home: Vector2=origin+engine.home*scale
	draw_circle(home,5.0,Color("#f8e9c8"))
	draw_string(font,home+Vector2(7,-4),"Vila (%d)" % main_population,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	for r in engine.regions.values():
		var p: Vector2=origin+r.center*scale
		draw_circle(p,5.0,Color("#f8e9c8"))
		var population: int=engine.scheduler.population_of(r.id) if engine.scheduler.summaries.has(r.id) else engine.population(r)
		var label: String=r.name+" ("+str(population)+")"
		var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		var x:=clampf(p.x+7.0,origin.x,origin.x+side-width)
		draw_string(font,Vector2(x,p.y-6),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	var p:=origin+Vector2(observer.x,observer.z)*scale
	draw_circle(p,5.0,Color("#ffffff"))
	draw_arc(p,8.0,0,TAU,24,Color("#ffbc49"),2.0)
