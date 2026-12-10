extends RefCounted
const WINDOW := 120
const CHANNELS := ["physics_tick","player_world","residents","environment","streaming","presentation"]
var samples: Dictionary={}
var cursor: Dictionary={}
var sums: Dictionary={}
func record(channel: String, usec: int) -> void:
	if channel not in CHANNELS: return
	var value:=maxi(0,usec)
	if not samples.has(channel):
		samples[channel]=PackedInt64Array()
		cursor[channel]=0
		sums[channel]=0
	var values: PackedInt64Array=samples[channel]
	var slot: int=cursor[channel]
	if values.size()<WINDOW:
		values.append(value)
	else:
		sums[channel]=int(sums[channel])-values[slot]
		values[slot]=value
	sums[channel]=int(sums[channel])+value
	cursor[channel]=(slot+1)%WINDOW
	samples[channel]=values
func stats(channel: String) -> Dictionary:
	var values: PackedInt64Array=samples.get(channel,PackedInt64Array())
	if values.is_empty(): return {"count":0,"avg_ms":0.0,"p95_ms":0.0,"max_ms":0.0}
	var sorted:=values.duplicate()
	sorted.sort()
	var index:=clampi(ceili(sorted.size()*.95)-1,0,sorted.size()-1)
	return {"count":values.size(),"avg_ms":float(sums[channel])/values.size()/1000.0,"p95_ms":float(sorted[index])/1000.0,"max_ms":float(sorted[-1])/1000.0}
func report() -> String:
	var lines: Array[String]=["Olime Road · CPU (últimos %d passos físicos)" % WINDOW]
	for channel in CHANNELS:
		var s:=stats(channel)
		if s.count>0: lines.append("%s: média %.2f · p95 %.2f · pico %.2f ms" % [channel,s.avg_ms,s.p95_ms,s.max_ms])
	lines.append("FPS %d · física %.2f ms · objetos desenhados %d · draw calls %d" % [Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0,int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	lines.append("Medições CPU locais; não representam tempo GPU nem FPS garantido.")
	return "\n".join(lines)
