extends RefCounted
# Stable regional capitals and geographic divisions on the existing heightfield.
const SIZE:=1024.0
const GRID:=32
const HOMELAND:="vila_inicial"
const CULTURES=[
	{"id":"vale","name":"Vale da Aurora","people":"Aurorenses","specialty":"agricultura","color":Color("#c4a45b"),"jobs":["agricultor","agricultor","artesão","agricultor"],"names":["Alma","Breno","Cora","Dário","Elina","Fausto"]},
	{"id":"bosque","name":"Bosque de Ambar","people":"Ambarinos","specialty":"madeira e coleta","color":Color("#72975f"),"jobs":["coletor","lenhador","artesão","coletor"],"names":["Iara","Lino","Mira","Nilo","Olívia","Rui"]},
	{"id":"serra","name":"Serra de Pedra","people":"Serranos","specialty":"pedra e artesanato","color":Color("#9b8fb7"),"jobs":["agricultor","pedreiro","artesão","agricultor"],"names":["Ada","Cael","Dora","Eron","Flora","Galo"]},
	{"id":"costa","name":"Terras da Maré","people":"Mareanos","specialty":"coleta e comércio","color":Color("#5fa5ad"),"jobs":["coletor","comerciante","artesão","coletor"],"names":["Luma","Marin","Nara","Oren","Pia","Téo"]},
]
var cells: Array=[]
var occupied: Dictionary={}
func tree_clear(p: Vector2,radius: float) -> bool:
	var c:=Vector2i(floori(p.x/8.0),floori(p.y/8.0))
	for z in range(-2,3):
		for x in range(-2,3):
			for q in occupied.get(c+Vector2i(x,z),[]):
				if p.distance_squared_to(q)<radius*radius: return false
	return true
func index_trees(forest) -> void:
	occupied.clear()
	for t in forest.records:
		if t.state in ["decayed","processed"]: continue
		var q:=Vector2(t.x,t.z)
		var cell:=Vector2i(floori(q.x/8.0),floori(q.y/8.0))
		if not occupied.has(cell): occupied[cell]=[]
		occupied[cell].append(q)
func dry_plot(terrain,q: Vector2,r: float,max_slope: float) -> bool:
	var low: float=terrain.height(q.x,q.y)
	var high:=low
	for offset in [Vector2.ZERO,Vector2(r,r),Vector2(-r,r),Vector2(r,-r),Vector2(-r,-r),Vector2(0,r+2.0)]:
		var p: Vector2=q+offset
		if p.x<6 or p.y<6 or p.x>SIZE-6 or p.y>SIZE-6 or terrain.depth(p.x,p.y)>.05: return false
		var y: float=terrain.height(p.x,p.y)
		low=minf(low,y)
		high=maxf(high,y)
	return high-low<=max_slope
func choose_plots(terrain,center: Vector2,district,limit: int=4,existing: Array=[]) -> Array:
	var plots: Array=[]
	for ring in range(1,6):
		for x in range(-ring,ring+1):
			for z in range(-ring,ring+1):
				if maxi(absi(x),absi(z))!=ring: continue
				var q:=center+Vector2(x,z)*8.0
				if not tree_clear(q,4.3) or not dry_plot(terrain,q,2.8,1.35): continue
				var clash:=false
				for plot in district.plots.values():
					var p: Vector3=plot.position
					if q.distance_squared_to(Vector2(p.x,p.z))<144.0: clash=true; break
				if clash: continue
				for old in plots+existing:
					if q.distance_squared_to(old)<64.0: clash=true; break
				if clash: continue
				plots.append(q)
				if plots.size()==limit: return plots
	return plots
func generate(terrain,forest,district,center: Vector3,salina) -> Array:
	index_trees(forest)
	var home:=Vector2(center.x,center.z)
	var choices: Array=[]
	var candidates: Array=[]
	for z in range(48,977,24):
		for x in range(48,977,24):
			var q:=Vector2(x,z)
			if q.distance_squared_to(home)<150.0*150.0: continue
			if not salina.trail.is_empty() and q.distance_squared_to(Vector2(salina.market.x,salina.market.z))<65.0*65.0: continue
			if not dry_plot(terrain,q,5.0,3.5) or not tree_clear(q,2.0): continue
			candidates.append(q)
	for culture in CULTURES:
		var scored: Array=[]
		for q in candidates:
			var distance: float=q.distance_to(home)
			for old in choices: distance=minf(distance,q.distance_to(old.center))
			if distance<115.0: continue
			var biome: String=terrain.biome(q.x,q.y)
			var preference:=0.0
			match culture.id:
				"vale": preference=80.0 if biome=="field" else 0.0
				"bosque": preference=90.0 if biome=="forest" else 0.0
				"serra": preference=clampf(float(terrain.height(q.x,q.y)),0,150)*.6
				"costa": preference=90.0 if terrain.signed_depth(q.x,q.y)>-8.0 else 0.0
			scored.append({"point":q,"score":distance+preference})
		scored.sort_custom(func(a,b): return a.score>b.score)
		for item in scored:
			var q: Vector2=item.point
			var lots:=choose_plots(terrain,q,district)
			if lots.size()<3: continue
			choices.append({"id":culture.id,"name":culture.name,"people_name":culture.people,"specialty":culture.specialty,"color":culture.color,"center":q,"lots":lots,"jobs":culture.jobs.duplicate(),"names":culture.names.duplicate()})
			break
	return choices
func rebuild(terrain,regions: Dictionary,home: Vector2) -> void:
	cells.clear()
	for z in range(GRID):
		for x in range(GRID):
			var p:=Vector2((x+.5)*SIZE/GRID,(z+.5)*SIZE/GRID)
			cells.append("" if terrain.depth(p.x,p.y)>.15 else owner(p,regions,home))
func owner(p: Vector2,regions: Dictionary,home: Vector2) -> String:
	var closest:=HOMELAND
	var best:=p.distance_squared_to(home)
	for id in regions:
		var d: float=p.distance_squared_to(regions[id].center)
		if d<best: best=d; closest=id
	return closest
