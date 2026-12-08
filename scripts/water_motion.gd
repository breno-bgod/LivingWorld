extends RefCounted

# x/y: inland and sea wave numbers; z/w: inland and sea amplitudes.
const SWELL := Vector4(1.1,.39,.025,.22)
const CROSS := Vector4(1.9,.71,.018,.105)
# x/y: phase speeds; z/w: crest sharpening at sea.
const TIMING := Vector4(.95,1.37,.22,.16)
# x: wave number; y/z: still/river amplitudes; w: crest sharpening.
const RIPPLE := Vector4(2.3,.012,.045,.06)
const RIPPLE_SPEED := Vector2(1.0,2.4)
const DIRECTION_A := Vector2(.866,.5)
const DIRECTION_B := Vector2(-.342,.940)

static func zones(factor: float) -> Vector2:
	return Vector2(1.0-smoothstep(.15,.65,factor),smoothstep(.35,.75,factor)*(1.0-smoothstep(.82,.98,factor)))

static func apply_profile(material: ShaderMaterial) -> void:
	material.set_shader_parameter("swell_profile",SWELL)
	material.set_shader_parameter("cross_profile",CROSS)
	material.set_shader_parameter("wave_timing",TIMING)
	material.set_shader_parameter("ripple_profile",RIPPLE)
	material.set_shader_parameter("ripple_speed",RIPPLE_SPEED)
	material.set_shader_parameter("wave_direction_a",DIRECTION_A)
	material.set_shader_parameter("wave_direction_b",DIRECTION_B)

static func lift(point: Vector2, depth: float, factor: float, time: float, storm: float) -> float:
	var weights := zones(factor)
	var sea := weights.x
	var river := weights.y
	var a := sin(point.dot(DIRECTION_A)*lerpf(SWELL.x,SWELL.y,sea)-time*TIMING.x)
	var b := sin(point.dot(DIRECTION_B)*lerpf(CROSS.x,CROSS.y,sea)-time*TIMING.y)
	var c := sin(point.y*RIPPLE.x-time*lerpf(RIPPLE_SPEED.x,RIPPLE_SPEED.y,river))
	var h := (a+TIMING.z*sea*(a*a-.5))*lerpf(SWELL.z,SWELL.w,sea)
	h += (b+TIMING.w*sea*(b*b-.5))*lerpf(CROSS.z,CROSS.w,sea)
	h += (c+RIPPLE.w*(c*c-.5))*lerpf(RIPPLE.y,RIPPLE.z,river)
	return clampf(h*(1.0+storm*1.9),-.28,.28)*smoothstep(0.0,lerpf(.65,2.1,sea),depth)*.48

static func current(point: Vector2, depth: float, factor: float, terrain, time: float, storm: float) -> Vector3:
	if depth<.12: return Vector3.ZERO
	var weights := zones(factor)
	var along := clampf((point.y-terrain.lake.y)/(1000.0-terrain.lake.y),0.0,1.0)
	var derivative: float = 28.0*(sin(along*8.0)+8.0*along*cos(along*8.0))/(1000.0-terrain.lake.y)
	var downstream := Vector3(derivative,0,1).normalized()
	if terrain.lake_level<.8: downstream=-downstream
	var gradient := absf(terrain.water_level(point.x,point.y+2.0)-terrain.water_level(point.x,point.y-2.0))/4.0
	var flow := downstream*weights.y*(.30+maxf(terrain.water_offset,0.0)*.18+storm*.22+minf(1.1,gradient*2.8))
	var crest := sin(point.dot(DIRECTION_A)*SWELL.y-time*TIMING.x)
	flow += Vector3(DIRECTION_A.x,0,DIRECTION_A.y)*crest*weights.x*(.14+storm*.36)
	return flow*smoothstep(.12,1.2,depth)
