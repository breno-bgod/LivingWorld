extends Node3D
const Geo = preload("res://scripts/geometry.gd")
const Actor = preload("res://scripts/actor.gd")
const NPCVAT = preload("res://scripts/npc_vat.gd")
var vat: NPCVAT
var vat_enabled = false
var terrain
var forest
var fish_ecology
var community_fish=0
var people: Array = []
var relations: Dictionary = {}
var events: Array[String] = []
var rng = RandomNumberGenerator.new()
var center = Vector3.ZERO
var food = 104.0
var water = 78.0
var medicine = 12.0
var goods = 8.0
var treasury = 150.0
var timber = 0
var births = 0
var deaths = 0
var houses: Array = []
var flood_damage_clock=0.0
var flood_debris: Array[Vector3]=[]
var flooded_houses=0
var ruined_houses=0
var day = 0
var society_elapsed = 0.0
var names = ["Ana","Bento","Clara","Davi","Eva","Félix","Helena","Ivo","Lia","Miguel","Nina","Otávio","Rosa"]

func setup(t: Node3D,f: Node3D,p: Vector3,seed_value: int,enable_vat: bool = true) -> void:
	terrain=t
	forest=f
	center=p
	rng.seed=seed_value+162
	if enable_vat:
		vat=NPCVAT.new()
		add_child(vat)
		vat_enabled=vat.bake()
		if not vat_enabled:
			push_warning("VAT bake failed; using original NPC rigs.")
			vat.queue_free()
			vat=null
	var ages=[25,33,41,49,32,35,70,73,22,23,8,15,1]
	for i in range(ages.size()):
		var role = "lenhador" if i<4 else ("agricultor" if i in [4,5] else ("artesão" if i==8 else ("pescador" if i==9 else "morador")))
		add_person(float(ages[i]),i%2,role)
	pair(4,5)
	pair(6,7)
	for i in [10,11,12]: people[i].parents=[4,5]
	people[5].parents=[6,7]
	for i in range(6): build_house(i)
	events.append("Comunidade fundada com 13 habitantes.")

func safe_position(x: float,z: float) -> Vector3:
	for i in range(30):
		var q=Vector2(clampf(x+rng.randf_range(-5,5),2,1022),clampf(z+rng.randf_range(-5,5),2,1022))
		if terrain.depth(q.x,q.y)<.1: return Vector3(q.x,terrain.height(q.x,q.y),q.y)
	return center

func add_person(age: float,sex: int,career: String,parents: Array = []) -> void:
	var id=people.size()
	var a=Actor.new()
	add_child(a)
	a.position=safe_position(center.x+rng.randf_range(-13,13),center.z+rng.randf_range(-13,13))
	a.setup(false,age,Color.from_hsv(rng.randf(),.43,.65),not vat_enabled)
	if not vat_enabled: a.enable_wet_visual()
	var p={"id":id,"name":names[id%names.size()]+" "+str(id+1),"age":age,"sex":sex,"career":career,"alive":true,"partner":-1,"parents":parents,"due":-1,"last_birth":-600,"personality":rng.randf(),"vigor":rng.randf(),"education":0.,"hunger":0.,"thirst":0.,"energy":100.,"health":100.,"happiness":65.,"money":20.,"ill":false,"home":a.position,"actor":a,"target":{},"timer":0.,"task":"idle","memory":[],"goal":a.position}
	people.append(p)

func relation_key(a: int,b: int) -> String:
	return str(mini(a,b))+":"+str(maxi(a,b))

func pair(a: int,b: int) -> void:
	people[a].partner=b
	people[b].partner=a
	relations[relation_key(a,b)]=65.0

func ancestors(id: int, depth: int = 0) -> Array:
	if depth>3 or id<0 or id>=people.size(): return []
	var out=[]
	for p in people[id].parents:
		out.append(p)
		out.append_array(ancestors(p,depth+1))
	return out

func kin(a: int,b: int) -> bool:
	var aa=ancestors(a)
	var bb=ancestors(b)
	if a in bb or b in aa: return true
	for p in aa:
		if p in bb: return true
	return false

func build_house(i: int) -> void:
	var pos=safe_position(center.x+cos(i*2.4)*(12+i*.7),center.z+sin(i*2.4)*(12+i*.7))
	var house=Geo.house(self,pos)
	house.set_meta("integrity",100.0)
	house.set_meta("ruined",false)
	var defaults: Array[Transform3D]=[]
	for child in house.get_children():
		if child is MeshInstance3D: defaults.append(child.transform)
	house.set_meta("intact_transforms",defaults)
	houses.append(house)

func daily(new_day: int,rain: float,temp: float) -> void:
	day=new_day
	var live=people.filter(func(p): return p.alive)
	var babies=[]
	for p in live:
		p.age+=1./360.
		if p.age>105 or (p.age>65 and rng.randf()<.00003*exp((p.age-65)/12.)) or p.health<=0:
			p.alive=false
			p.actor.queue_free()
			if p.partner>=0:
				people[p.partner].partner=-1
				people[p.partner].money+=p.money
			p.partner=-1
			deaths+=1
			events.append(p.name+" faleceu.")
			continue
		if p.due>=0 and day>=p.due and live.size()+babies.size()<80:
			babies.append([p.id,p.partner])
			p.due=-1
			p.last_birth=day
		if p.sex==1 and p.age>=18 and p.age<46 and p.partner>=0 and p.due<0 and day-p.last_birth>540 and rng.randf()<.004:
			if people[p.partner].alive and people[p.partner].age>=18: p.due=day+270
		if p.age>=18 and p.age<65 and p.career=="agricultor": food+=rain*4.0
		if p.age>=18 and p.age<65 and p.career=="artesão": goods+=.8
		if p.age>=6 and p.age<18: p.education=minf(100,p.education+.05)
		if food>1: food-=1; p.hunger=maxf(0,p.hunger-20)
		else: p.hunger=minf(100,p.hunger+18)
		if water>1: water-=1; p.thirst=maxf(0,p.thirst-20)
		else: p.thirst=minf(100,p.thirst+23)
		if rng.randf()<.002: p.ill=true
		if p.ill and medicine>=1: medicine-=1; p.ill=false
		p.health=clampf(p.health+(1. if not p.ill else -4.)-maxf(0,p.hunger-70)*.1-maxf(0,p.thirst-65)*.15,0,100)
		p.happiness=clampf(p.happiness+(1. if p.hunger<40 else -2.),0,100)
	water+=rain*maxf(1.,live.size())*2.0
	for b in babies:
		add_person(0.,rng.randi_range(0,1),"morador",b)
		births+=1
		events.append("Nasceu "+people[-1].name)
	for i in range(live.size()):
		var a=live[i]
		if not a.alive: continue
		for j in range(i+1,live.size()):
			var b=live[j]
			if not b.alive: continue
			var key=relation_key(a.id,b.id)
			var score=float(relations.get(key,0.))
			score=clampf(score+(0.45-absf(a.personality-b.personality))*1.4+rng.randf_range(-.5,.5),-100,100)
			relations[key]=score
			if score>55 and a.partner<0 and b.partner<0 and a.age>=18 and b.age>=18 and a.sex!=b.sex and not kin(a.id,b.id):
				pair(a.id,b.id)
				events.append(a.name+" e "+b.name+" formaram uma família.")
	if day%90==0: events.append(["Festa das Sementes","Feira do Sol","Festa da Colheita","Encontro de Inverno"][floori(day/90.)%4])
	if timber>=12 and houses.size()<14:
		timber-=12
		build_house(houses.size())
	if events.size()>80: events=events.slice(-80)

func move(p: Dictionary,target: Vector3,dt: float) -> float:
	var a=p.actor
	var v=target-a.position
	v.y=0
	var d=v.length()
	if d<.9: return 0.
	var step=minf(d-.8,dt*(.85 if p.age>=65 else 1.4))
	var q=a.position+v.normalized()*step
	if terrain.depth(q.x,q.z)>.35: return 0.
	a.position=Vector3(q.x,terrain.height(q.x,q.z),q.z)
	a.orient(v)
	return step

# Emergency movement to shallower ground when rising water reaches a resident.
# Simple local escape search, not full pathfinding or disaster evacuation.
func escape_flood(a: Actor,dt: float) -> float:
	var pos: Vector3=a.position
	var depth_here: float=terrain.depth(pos.x,pos.z)
	var best: float=depth_here
	var dir=Vector3.ZERO
	for k in range(12):
		var theta=float(k)*TAU/12.0
		var v=Vector3(cos(theta),0,sin(theta))
		var q=pos+v*3.0
		if q.x<2.0 or q.x>1022.0 or q.z<2.0 or q.z>1022.0: continue
		var d: float=terrain.depth(q.x,q.z)
		if d<best-.001:
			best=d
			dir=v
	if dir.length_squared()<.01:
		a.position.y=terrain.height(pos.x,pos.z)+maxf(0.0,depth_here-.95)
		a.activity="swim" if depth_here>1.1 else "idle"
		return 0.0
	var step=minf(1.0,dt*1.15)
	var q=pos+dir*step
	var d: float=terrain.depth(q.x,q.z)
	a.position=Vector3(q.x,terrain.height(q.x,q.z)+maxf(0.0,d-.95),q.z)
	a.orient(dir)
	a.activity="swim" if d>1.1 else "idle"
	return step

func simulate(dt: float,hour: float) -> void:
	for p in people:
		if not p.alive: continue
		var a=p.actor
		var distance=0.0
		a.activity="idle"
		if terrain.depth(a.position.x,a.position.z)>.35:
			distance=escape_flood(a,dt)
			a.animate(dt,distance,false)
			continue
		a.position.y=terrain.height(a.position.x,a.position.z)
		if p.age<2: continue
		if hour<6 or hour>=21:
			distance=move(p,p.home,dt)
		elif p.career=="pescador" and p.age>=18 and p.age<65 and hour>=7 and hour<18 and is_instance_valid(fish_ecology):
			distance=fish_work(p,dt)
		elif p.career=="lenhador" and p.age>=18 and p.age<65 and hour>=7 and hour<18:
			var t: Dictionary=p.target
			if t.is_empty() or t.state not in ["alive","fallen","falling"]:
				p.target=forest.nearest(a.position,48.0,"fallen")
				if p.target.is_empty(): p.target=forest.nearest(a.position,48.0)
				p.timer=0.
				t=p.target
			if not t.is_empty() and t.state!="falling":
				var target=Vector3(t.x,0,t.z)
				if Vector2(a.position.x-t.x,a.position.z-t.z).length()>1.5:
					distance=move(p,target,dt)
				else:
					a.orient(target-a.position)
					a.activity="chop"
					p.timer+=dt
					if t.state=="alive" and p.timer>=30.:
						forest.cut(t,a.position)
						p.timer=0.
					elif t.state=="fallen" and p.timer>=12.:
						t.state="processed"
						forest.remove_visual(t.id)
						forest.last_cell=Vector2i(-999,-999)
						timber+=3
						p.target={}
		else:
			if a.position.distance_to(p.goal)<1.5 or rng.randf()<dt*.008:
				p.goal=safe_position(center.x+rng.randf_range(-15,15),center.z+rng.randf_range(-15,15))
			distance=move(p,p.goal,dt)
		a.animate(dt,distance,false)

func sync_visuals(observer: Vector3,radius: float,overview: bool) -> void:
	if vat_enabled and is_instance_valid(vat):
		vat.sync(people,observer,radius,overview)
	else:
		for p in people:
			if not p.alive or not is_instance_valid(p.actor): continue
			var a: Actor=p.actor
			var delta=Vector2(a.global_position.x-observer.x,a.global_position.z-observer.z)
			a.visible=not overview and delta.length_squared()<radius*radius

# Existing houses have simple solid geometry; roof footprint is an approximate
# shelter test, not an interior navigation or occlusion system.
func sheltered_at(pos: Vector3,body_height: float) -> bool:
	for house in houses:
		if not is_instance_valid(house) or house.get_meta("ruined",false): continue
		var q: Vector3=house.to_local(pos)
		if absf(q.x)>2.25 or absf(q.z)>1.98: continue
		var roof_height=3.35-absf(q.x)*.42
		if q.y>=-.25 and q.y+body_height<roof_height: return true
	return false

func update_character_weather(dt: float,rain: float,temp: float,t: float,observer: Vector3,detail_enabled: bool,daylight: float) -> void:
	for p in people:
		if not p.alive or not is_instance_valid(p.actor): continue
		var a: Actor=p.actor
		var pos: Vector3=a.global_position
		var height_factor: float=.92 if p.age>=65.0 else clampf(.35+p.age/22.0,.35,1.0)
		a.update_wetness(dt,rain,temp,sheltered_at(pos,height_factor*1.8),terrain.depth(pos.x,pos.z))
		if not vat_enabled:
			var detail=1.0 if detail_enabled and pos.distance_to(observer)<18.0 else 0.0
			a.apply_wet_visual(rain,t,detail,daylight)
	if vat_enabled and is_instance_valid(vat):
		vat.set_weather(rain,t,observer,1.0 if detail_enabled else 0.0,daylight)

# Accumulated inundation degrades buildings; repair is paid in existing timber.
# Mesh transforms are derived from the intact version, not accumulated each tick.
func update_house_floods(dt: float) -> void:
	flood_damage_clock+=dt
	if flood_damage_clock<1.0: return
	var elapsed=flood_damage_clock
	flood_damage_clock=0.0
	flooded_houses=0
	ruined_houses=0
	for house in houses:
		if not is_instance_valid(house): continue
		var pos: Vector3=house.global_position
		var depth: float=terrain.depth(pos.x,pos.z)
		var integrity: float=house.get_meta("integrity",100.0)
		var ruined: bool=house.get_meta("ruined",false)
		if depth>.18:
			flooded_houses+=1
			integrity=maxf(0.0,integrity-elapsed*smoothstep(.18,1.8,depth)*.23)
		elif integrity<100.0 and timber>=3 and depth<.05:
			timber-=3
			integrity=minf(100.0,integrity+25.0)
			events.append("Construção reparada com madeira.")
		if integrity<=0.0 and not ruined:
			ruined=true
			flood_debris.append(pos)
			events.append("Uma construção desabou durante a enchente.")
		elif ruined and integrity>=50.0:
			ruined=false
			events.append("Construção recuperada.")
		house.set_meta("integrity",integrity)
		house.set_meta("ruined",ruined)
		if ruined: ruined_houses+=1
		var defaults: Array=house.get_meta("intact_transforms",[])
		var i=0
		for child in house.get_children():
			if not child is MeshInstance3D: continue
			if i>=defaults.size(): break
			var tr: Transform3D=defaults[i]
			var damage=1.0-integrity/100.0
			if child.get_meta("roof",false):
				tr.origin.y-=damage*.72
				tr.basis=Basis(Vector3.FORWARD,damage*.26*(1.0 if i%2==0 else -1.0))*tr.basis
			if ruined:
				tr.origin.y*=.25
				tr.basis=tr.basis.scaled(Vector3(1.0,.30,1.0))
			child.transform=tr
			i+=1
	if events.size()>80: events=events.slice(-80)

func fish_work(p: Dictionary,dt: float) -> float:
	var a: Actor=p.actor
	var spot: Dictionary=p.get("fish_spot",{})
	var cooldown: float=p.get("fish_retry",0.0)
	if cooldown>0.0:
		p.fish_retry=maxf(0.0,cooldown-dt)
		return 0.0
	if spot.is_empty() or fish_ecology.stock_at(spot.water)<3.0 or terrain.depth(spot.bank.x,spot.bank.z)>.15:
		spot=fish_ecology.find_bank(a.position)
		p.fish_spot=spot
		p.timer=0.0
		if spot.is_empty():
			p.fish_retry=25.0
			return 0.0
	var bank: Vector3=spot.bank
	if Vector2(a.position.x-bank.x,a.position.z-bank.z).length()>1.2:
		var moved=move(p,bank,dt)
		if moved<=0.0:
			p.fish_spot={}
			p.fish_retry=25.0
		return moved
	a.orient(Vector3(spot.water.x-a.position.x,0,spot.water.y-a.position.z))
	a.activity="fish"
	p.timer+=dt
	if p.timer>=32.0:
		p.timer=0.0
		var species: String=fish_ecology.catch_at(spot.water,true)
		if species!="":
			food+=2.0
			community_fish+=1
			p.money+=1.0
		else:
			p.fish_spot={}
			p.fish_retry=20.0
	return 0.0
