extends SceneTree

const Terrain=preload("res://scripts/terrain.gd")
const Geo=preload("res://scripts/geometry.gd")
const Cleanup=preload("res://scripts/asset_cleanup.gd")
const Art=preload("res://scripts/illustrated_vegetation.gd")
const Buildings=preload("res://scripts/illustrated_buildings.gd")
const Parts=preload("res://scripts/modular_parts.gd")
const Recipes=preload("res://scripts/modular_recipes.gd")
const Trees=preload("res://scripts/trees.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const PixelStyle=preload("res://scripts/pixel_style.gd")
const PixelCharacter=preload("res://scripts/pixel_character.gd")
const Actor=preload("res://scripts/actor.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> void:
	if not value:
		failures+=1
		push_error("TEST FAILED: "+label)

func run() -> void:
	# Every committed PNG must decode; run the same cleanup used by gameplay.
	var count := 0
	var changed := 0
	var styled := 0
	var dir := DirAccess.open("res://assets/vegetation_local")
	check(dir!=null,"asset directory")
	if dir!=null:
		for file in dir.get_files():
			if not file.ends_with(".png"): continue
			var img := Image.load_from_file(Art.DIR+file)
			check(img!=null and not img.is_empty(),"decode "+file)
			if img==null or img.is_empty(): continue
			var cleaned := Cleanup.clean(img)
			check(cleaned!=null and cleaned.get_size()==img.get_size(),"dimensions "+file)
			check(cleaned.get_format()==Image.FORMAT_RGBA8,"RGBA "+file)
			var sprite := PixelStyle.sprite(cleaned,file.get_basename())
			check(maxi(sprite.get_width(),sprite.get_height())<=PixelStyle.texture_limit(file.get_basename()),"pixel density "+file)
			check(sprite.get_format()==Image.FORMAT_RGBA8,"pixel format "+file)
			styled+=1
			count+=1
			if cleaned.get_data()!=img.get_data(): changed+=1
	# A5: the 50 retired vegetation PNGs were removed (Kit Exterior 3D
	# substitutes); 140 building/modular PNGs remain for the Kit Casa stage.
	check(count==140,"all 140 remaining PNGs")
	print("ASSET AUDIT: ",count," processed, ",changed," changed in memory, ",styled," pixel styled")
	check(Buildings.ENTRIES.size()==58,"58 buildings")
	check(Parts.entries().size()==82,"82 modular parts")
	for entry in Buildings.ENTRIES:
		check(FileAccess.file_exists(Art.DIR+str(entry[0])+".png"),"building asset "+str(entry[0]))
	for entry in Parts.entries():
		check(FileAccess.file_exists(Art.DIR+str(entry[0])+".png"),"modular asset "+str(entry[0]))
	check(WorldScale.prop_height("table",5.0)==.90,"common table scale")
	# Sloped dry test terrain, away from channels.
	var t:=Terrain.new()
	root.add_child(t)
	var n: int=(Terrain.GRID+1)*(Terrain.GRID+1)
	t.heights.resize(n)
	t.levels.resize(n)
	t.factors.resize(n)
	t.levels.fill(0.0)
	t.factors.fill(0.0)
	for j in range(Terrain.GRID+1):
		for i in range(Terrain.GRID+1):
			t.heights[t.idx(i,j)]=30.0+.06*float(i)*Terrain.STEP+.035*float(j)*Terrain.STEP
	var p:=Vector3(512.0,0,520.0)
	var original: float=t.height(p.x,p.z)
	var outside: float=t.height(550.0,550.0)
	check(t.prepare_lot(p,PI*.25,Vector2(4,3)),"prepare sloped dry lot")
	for local in [Vector3(-2,0,-1.5),Vector3(2,0,-1.5),Vector3(-2,0,1.5),Vector3(2,0,1.5)]:
		var q: Vector3=p+Basis(Vector3.UP,PI*.25)*local
		check(absf(t.height(q.x,q.z)-original)<.12,"flat footprint")
	check(absf(t.height(550.0,550.0)-outside)<.001,"unrelated terrain unchanged")
	check(t.prepare_lot(p,PI*.25,Vector2(4,3)) and t.lot_pads.size()==1,"duplicate pad")
	t.flush_lots()
	check(is_instance_valid(t.terrain_node),"graded mesh")
	check(t.resident_sectors.size()==25 and t.ground_sectors.size()==25,"bounded initial terrain sectors")
	var revision: int=t.water_revision
	var held: MeshInstance3D=t.ground_sectors[Vector2i(4,4)]
	t.refresh_sectors(Vector3(650,0,520),false)
	check(t.ground_sectors[Vector2i(4,4)]==held,"overlapping terrain reused")
	check(not t.resident_sectors.has(Vector2i(2,4)) and t.resident_sectors.has(Vector2i(7,4)),"sector transition loads and unloads")
	check(t.water_revision==revision,"streaming does not change hydrology revision")
	var loads: int=t.sector_loads
	t.refresh_sectors(Vector3(660,0,525),false)
	check(t.sector_loads==loads,"same sector no rebuild")
	t.refresh_sectors(Vector3(30,0,30),false)
	check(t.resident_sectors.size()==9,"world edge clipped")
	t.refresh_sectors(Vector3(30,0,30),true)
	check(t.ground_sectors.size()==64,"overview renders full existing map")
	t.refresh_sectors(Vector3(512,0,520),false)
	check(t.ground_sectors.size()==25 and absf(t.height(p.x,p.z)-original)<.12,"overview exit preserves graded height")
	# The existing global heightfield is authoritative, including boundaries.
	for key in t.ground_sectors:
		var mesh: ArrayMesh=t.ground_sectors[key].mesh
		var vertices: PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			if absf(vertex.y-t.height(vertex.x,vertex.z))>.002:
				check(false,"sector vertex height continuity")
				break
	print("SECTOR TEST: 25 local / 64 overview; shared terrain; hydrology revision unchanged")
	var fixture:=Node3D.new()
	root.add_child(fixture)
	var lot:=Geo.house(fixture,Vector3(p.x,original+.12,p.z),0)
	Geo.foundation(lot,original,original,1.2,t)
	Buildings.attach_house(lot,0)
	lot.set_meta("ruined",false)
	Geo.show_house_phase(lot,3)
	await process_frame
	var shell: Array = lot.get_children().filter(func(piece):
		return piece is MeshInstance3D and piece.get_meta("house_shell",false))
	var roof: Array = shell.filter(func(piece): return piece.get_meta("roof",false))
	check(shell.size()>8 and not roof.is_empty() and roof.all(func(piece): return piece.visible),
		"completed house has a visible physical shell")
	Geo.update_house_occlusion(lot,lot.global_position+Vector3(0,.1,0))
	check(lot.get_meta("viewer_inside",false) and roof.all(func(piece): return not piece.visible),
		"interior cutaway hides the physical roof")
	Geo.update_house_occlusion(lot,lot.global_position+Vector3(10,0,10))
	check(roof.all(func(piece): return piece.visible),"physical roof restored")
	Geo.show_house_phase(lot,1)
	check(roof.all(func(piece): return not piece.visible),"unfinished roof stays hidden")
	var actor:=Actor.new()
	root.add_child(actor)
	actor.setup(true,25.0,Color("#4276a0"),false)
	actor.enable_pixel(25.0)
	check(is_instance_valid(actor.pixel_sprite) and actor.pixel_sprite.texture!=null,"pixel player")
	for i in range(8):
		var direction:=Vector3(sin(float(i)*PI*.25),0,cos(float(i)*PI*.25))
		actor.orient(direction)
		actor.animate(.15,.20,false)
		check(actor.pixel_sprite.texture.get_size()==Vector2(PixelCharacter.W,PixelCharacter.H),"direction frame")
	actor.activity="chop"
	actor.animate(.15,0,false)
	check(actor.pixel_sprite.texture!=null,"pixel action frame")
	for entry in Recipes.ENTRIES:
		var node:=Node3D.new()
		root.add_child(node)
		Recipes.build(node,entry[0],4)
		check(node.get_child_count()>10,"recipe "+str(entry[0]))
		Recipes.set_phase(node,0)
		Recipes.set_phase(node,4)
		node.queue_free()
	var forest:=Trees.new()
	root.add_child(forest)
	forest.terrain=t
	var tree: Dictionary={"id":0,"x":530.0,"z":530.0,"age":40.0,"species":0,"health":100.0,"state":"processed","direction":Vector2.RIGHT,"angle":0.0,"broken":0,"death":1}
	var body:=forest.build_tree(tree)
	check(body.has_meta("stump"),"processed tree stump")
	if body.has_meta("stump"):
		var stump: Node3D=body.get_meta("stump")
		check(stump.get_children().any(func(n): return n is StaticBody3D),"stump collision")
	var life_engine=preload("res://scripts/life/engine.gd").new()
	var profile=preload("res://scripts/life/profile.gd")
	var first: Dictionary={"id":0,"age":25.0,"career":"agricultor","money":20.0,"education":0.0,"partner":-1,"ill":false,"home":Vector3.ZERO}
	var second: Dictionary=first.duplicate(true)
	second.id=1
	life_engine.register(first,7241,0)
	life_engine.register(second,7241,0)
	check(first.life.traits!=second.life.traits,"individual traits")
	var before: Dictionary=first.life.duplicate(true)
	life_engine.register(first,7241,1)
	check(first.life.traits==before.traits,"save migration idempotent")
	check(first.life.goals.size()>0,"individual goals")
	check(profile.summary(first).contains("Ambição"),"profile labels")
	var restored: Dictionary=bytes_to_var(var_to_bytes(first))
	check(restored.life==first.life,"life data serialization")
	first.money=1000.0
	preload("res://scripts/life/goals.gd").review(first,2)
	check(first.life.goals.any(func(g): return g.id=="savings" and g.state=="complete"),"goal completion")
	var metrics=preload("res://scripts/adaptive/mass_metrics.gd").new()
	for i in range(125): metrics.record("physics_tick",i*1000)
	var stats: Dictionary=metrics.stats("physics_tick")
	check(stats.count==120 and is_equal_approx(float(stats.avg_ms),64.5) and is_equal_approx(float(stats.p95_ms),118.0) and is_equal_approx(float(stats.max_ms),124.0),"bounded rolling CPU metrics")
	check(metrics.stats("residents").count==0,"empty metrics")
	forest.canopy_wind_elapsed=0.0
	forest.apply_wind(1.0/60.0,Vector2.ZERO)
	check(forest.canopy_wind_elapsed>0.0,"canopy update accumulates")
	forest.apply_wind(1.0/60.0,Vector2.ZERO)
	check(is_zero_approx(forest.canopy_wind_elapsed),"canopy update consumes elapsed time")
	var manager=preload("res://scripts/adaptive/processing_manager.gd").new()
	manager.budget_usec=1
	manager.begin_tick()
	manager.begin_lane("decisions",1,0)
	check(manager.can_run("decisions"),"ready lane guarantees one item")
	manager.take("decisions")
	check(not manager.can_run("decisions"),"lane item limit")
	manager.end_lane("decisions")
	manager.used_usec=10
	manager.begin_lane("virtual",8,0)
	check(manager.can_run("virtual"),"virtual lane gets progress under global overload")
	manager.take("virtual")
	check(not manager.can_run("virtual"),"global soft budget yields")
	manager.defer_item("virtual")
	manager.end_lane("virtual")
	check(manager.periodic_due("canopy",.04,.03,.10)==0.0,"optional work deferred")
	check(is_equal_approx(manager.periodic_due("canopy",.10,.03,.10),.14),"deadline preserves accumulated time")
	check(manager.forced_total.get("canopy",0)==1,"deadline recorded")
	manager.begin_tick()
	check(manager.used_usec==0 and manager.deferred_total.get("virtual",0)==1,"new tick retains diagnostics")
	life_engine.execution_debt[0]=.2
	life_engine.last_virtual_steps=1
	life_engine.defer_virtual({"id":0,"dt":.5,"physical":false})
	check(is_equal_approx(float(life_engine.execution_debt[0]),.7) and life_engine.last_virtual_steps==0,"deferred virtual work refunds time")
	print("INTEGRATION: ",failures," failures")
	quit(0 if failures==0 else 1)
