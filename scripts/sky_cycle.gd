extends RefCounted

var daylight := 0.0
var horizon := Color.BLACK
var zenith := Color.BLACK
var sunlight := Color.WHITE
var solar_direction := Vector3.UP
var solar_energy := 0.0
var moon_direction := Vector3.UP
var moon_energy := 0.0
var moon_phase := 0.0

func update(day: int, clock: float, storm: float, moon_enabled: bool) -> void:
	var angle := (clock/60.0-6.0)/12.0*PI
	var altitude := sin(angle)
	daylight = smoothstep(-.16,.22,altitude)
	var twilight := (1.0-smoothstep(.02,.34,absf(altitude)))*smoothstep(-.22,-.02,altitude)
	horizon = Color(.075,.095,.16).lerp(Color(.56,.70,.77),daylight)
	horizon = horizon.lerp(Color(.86,.49,.32),twilight*.70).lerp(Color(.37,.43,.49),storm*.55)
	zenith = Color(.025,.04,.10).lerp(Color(.17,.39,.70),daylight).lerp(Color(.24,.30,.36),storm*.65)
	sunlight = Color(1.0,.94,.84).lerp(Color(1.0,.60,.31),twilight*.75)
	var solar := Vector3(cos(angle)*.85,altitude,sin(angle)*.53).normalized()
	solar_direction = above_horizon(solar)
	solar_energy = smoothstep(0.0,.19,altitude)*(1.0-storm*.76)
	# One 28-day cycle for the time of moonrise, brightness and tides.
	var lunar_angle := (float(day%28)+clock/1440.0)/28.0*TAU
	moon_phase = .5-.5*cos(lunar_angle)
	var orbit := angle-lunar_angle
	var lunar_alt := sin(orbit)
	moon_direction = above_horizon(Vector3(cos(orbit)*.85,lunar_alt,sin(orbit)*.53))
	moon_energy = .24*moon_phase*smoothstep(.02,.25,lunar_alt)*(1.0-smoothstep(-.15,.08,altitude))*(1.0-storm*.85) if moon_enabled else 0.0

func above_horizon(direction: Vector3) -> Vector3:
	var result := Vector3(direction.x,maxf(direction.y,.025),direction.z).normalized()
	if absf(result.dot(Vector3.UP))>.999:
		result = (result+Vector3(.01,0.0,0.0)).normalized()
	return result
