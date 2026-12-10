extends SceneTree
const Save=preload("res://scripts/world_save.gd")
const FileSave=preload("res://scripts/save_file.gd")
const Activation=preload("res://scripts/adaptive/activation.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var v=world.society
	var t=world.terrain
	var counts: Dictionary={}
	var natures: Array=[]
	var activation:=Activation.new()
	for x in range(8):
		for z in range(8):
			activation.active.clear()
			activation.update(Vector2((x+.5)*128,(z+.5)*128),e.regions,e.home)
			var count: int=activation.active.size()
			counts[count]=int(counts.get(count,0))+1
			natures.append(activation.active_sectors.size())
	print("RUNTIME COVERAGE ",JSON.stringify({"counts":counts,"nature_min":natures.min(),"nature_max":natures.max(),"samples":64}))
	var baseline: Dictionary=Save.snapshot(world)
	var positions: Array=[Vector3(32,0,32),Vector3(510,0,510),Vector3(990,0,990),Vector3(990,0,32),Vector3(32,0,990)]
	for r in e.regions.values(): positions.append(Vector3(r.center.x,0,r.center.y))
	var max_us:=0
	var total_us:=0
	var before:=Time.get_ticks_usec()
	for i in range(positions.size()*3):
		var pos: Vector3=positions[i%positions.size()]
		var start:=Time.get_ticks_usec()
		world.player.position=pos
		world.refresh_simulation_activity()
		t.refresh_sectors(pos,false)
		e.tick(pos,.4,false,12.0,.8)
		var elapsed:=Time.get_ticks_usec()-start
		max_us=maxi(max_us,elapsed)
		total_us+=elapsed
		await process_frame
	print("RUNTIME TRANSITIONS ",JSON.stringify({"samples":positions.size()*3,"max_us":max_us,"mean_us":float(total_us)/(positions.size()*3),"total_wall_us":Time.get_ticks_usec()-before,"loads":t.sector_loads,"unloads":t.sector_unloads,"resident":t.resident_sectors.size(),"valid":Save.valid(Save.snapshot(world))}))
	var cycles:=300
	for mode in ["near","far"]:
		var observer: Vector3=v.people[0].actor.position if mode=="near" else Vector3(2,0,2)
		var elapsed:=0
		var physical:=0
		var virtual:=0
		var peak:=0
		for i in range(cycles):
			var start:=Time.get_ticks_usec()
			v.simulate(1.0/60.0,12.0,observer,0.0,60.0)
			var spent:=Time.get_ticks_usec()-start
			elapsed+=spent
			peak=maxi(peak,spent)
			physical+=v.life.last_physical_steps
			virtual+=v.life.last_virtual_steps
		print("RUNTIME TASKS ",JSON.stringify({"mode":mode,"cycles":cycles,"mean_us":float(elapsed)/cycles,"peak_us":peak,"physical":physical,"virtual":virtual,"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}))
	# The tests run in CI's isolated user directory.
	var good: Dictionary=baseline.duplicate(true)
	var bad: Dictionary=good.duplicate(true)
	bad.continent.regions.values()[0].erase("food")
	FileSave.write(good)
	FileSave.write(good)
	FileSave.write(bad)
	var fallback: Dictionary=Save.read()
	print("RUNTIME BACKUP ",JSON.stringify({"bad_structural":not Save.valid(bad),"fallback_ok":fallback.get("backup",false),"fallback_exact":fallback.get("data",{})==good}))
	# A checksum-valid but structurally invalid primary can overwrite a valid backup.
	FileSave.write(bad)
	print("RUNTIME BACKUP_LOSS ",JSON.stringify({"primary_valid":Save.valid(FileSave.read_file(FileSave.PATH)),"backup_valid":Save.valid(FileSave.read_file(FileSave.PATH+".bak")),"recoverable":not Save.read().is_empty()}))
	print("AUDIT COMPLETE")
	quit(0)
