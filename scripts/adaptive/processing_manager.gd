extends RefCounted
# Cooperative main-thread scheduling; never preempts an executing job.
# Time budgets are soft, not a cap on the entire engine or GPU.
var budget_usec: int=3500
var used_usec: int=0
var lanes: Dictionary={}
var pending: Dictionary={}
var deferred_total: Dictionary={}
var forced_total: Dictionary={}
var cycles: int=0

func begin_tick() -> void:
	used_usec=0
	lanes.clear()
	cycles+=1

func begin_lane(key: String,limit: int,time_limit: int) -> void:
	lanes[key]={"start":Time.get_ticks_usec(),"limit":maxi(1,limit),"time_limit":maxi(0,time_limit),"items":0,"elapsed":0,"deferred":0}

func can_run(key: String) -> bool:
	var lane: Dictionary=lanes[key]
	if int(lane.items)==0: return true # each ready lane makes progress
	if int(lane.items)>=int(lane.limit): return false
	var elapsed: int=Time.get_ticks_usec()-int(lane.start)
	if int(lane.time_limit)>0 and elapsed>=int(lane.time_limit): return false
	return budget_usec<=0 or used_usec+elapsed<budget_usec

func take(key: String) -> void:
	lanes[key].items+=1

func defer_item(key: String) -> void:
	lanes[key].deferred+=1
	deferred_total[key]=int(deferred_total.get(key,0))+1

func end_lane(key: String) -> void:
	var lane: Dictionary=lanes[key]
	lane.elapsed=Time.get_ticks_usec()-int(lane.start)
	used_usec+=int(lane.elapsed)

# Periodic presentation jobs retain their elapsed time when deferred.
# Deadline forces eventual execution even on overloaded machines.
func periodic_due(key: String,dt: float,interval: float,max_delay: float) -> float:
	var elapsed: float=float(pending.get(key,0.0))+maxf(0.0,dt)
	pending[key]=elapsed
	if elapsed+.000001<interval: return 0.0
	if budget_usec>0 and used_usec>=budget_usec:
		if elapsed+.000001<interval+max_delay:
			deferred_total[key]=int(deferred_total.get(key,0))+1
			return 0.0
		forced_total[key]=int(forced_total.get(key,0))+1
	pending[key]=0.0
	return elapsed

func report() -> String:
	var lines: Array[String]=["Gerenciador CPU · último ciclo: %.2f / %.2f ms (limite suave)" % [float(used_usec)/1000.0,float(budget_usec)/1000.0]]
	for key in ["decisions","virtual","canopy","hud"]:
		var lane: Dictionary=lanes.get(key,{})
		lines.append("%s: %d tarefas · %.2f ms · adiamentos acumulados %d · prazo forçado %d" % [key,int(lane.get("items",0)),float(lane.get("elapsed",0))/1000.0,int(deferred_total.get(key,0)),int(forced_total.get(key,0))])
	return "\n".join(lines)
