extends RefCounted

const SEASON_NAMES = ["Primavera","Verão","Outono","Inverno"]
const DAYS_PER_SEASON := 90
const DAYS_PER_YEAR := DAYS_PER_SEASON * 4

var climate := 0
var storm := 0.0
var rain_amount := 0.0
var soil_wetness := 0.0
var puddle_storage := 0.0

static func season(day: int) -> int:
	return floori(posmod(day,DAYS_PER_YEAR)/float(DAYS_PER_SEASON))

func rainfall(day: int) -> float:
	return .015 if climate==1 else (.92 if climate in [2,3] else [.68,.27,.52,.42][season(day)])

func temperature(day: int) -> float:
	return [22.,34.,19.,7.][season(day)]+(8. if climate==1 else (-3. if climate in [2,3] else 0.))

func rain_target(day: int, clock: float, terrain, seed_value: int) -> float:
	if climate>0:
		return [0.0,0.0,.72,1.0][climate]
	# Keep repeatable rain episodes within the seasonal average.
	var slot := floori(clock/180.0)
	var chance: float = terrain.rand_at(day,slot,seed_value+923)
	if chance>=rainfall(day): return 0.0
	var phase := fmod(clock,180.0)
	return (.35+chance*.55)*smoothstep(0.0,8.0,phase)*(1.0-smoothstep(130.0,175.0,phase))

func update(dt: float, simulated_dt: float, day: int, clock: float, terrain, seed_value: int) -> void:
	storm=lerpf(storm,1.0 if climate==3 else 0.0,minf(1.,simulated_dt*.5))
	rain_amount=lerpf(rain_amount,rain_target(day,clock,terrain,seed_value),1.0-exp(-dt*.85))
	var heat := maxf(0.0,temperature(day)-15.0)
	var dry_rate := .012+heat*.0015
	soil_wetness=clampf(soil_wetness+dt*(rain_amount*.23*(1.0-soil_wetness)-dry_rate*(1.0-rain_amount)*soil_wetness),0.0,1.0)
	var saturation := smoothstep(.42,.82,soil_wetness)
	var inflow := rain_amount*saturation*.12
	var evaporation := (.004+heat*.0007)*(1.0-rain_amount)
	var drainage := .004*(1.0-saturation)
	puddle_storage=clampf(puddle_storage+dt*(inflow*(1.0-puddle_storage)-(evaporation+drainage)*puddle_storage),0.0,1.0)
