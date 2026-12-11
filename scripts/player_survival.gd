extends RefCounted

const CAPACITY := 100.0
const FIELDS := ["health", "energy", "food", "hydration"]
const ENERGY_COST := {"gather": 3.0, "chop": 13.0, "fish": 5.0, "jump": 8.0, "dive": 10.0, "fight": 9.0}
const FOOD := {"Morango silvestre": 18.0, "Amora": 20.0, "Araçá": 25.0, "Ração de viagem": 29.0, "Hortaliças": 22.0, "Maçã": 24.0, "Sopa de hortaliças": 41.0}
const WATER_ITEM := "Água"

var health := CAPACITY
var energy := CAPACITY
var food := CAPACITY
var hydration := CAPACITY

func advance(minutes: float, effort: float, resting: bool, temperature: float) -> void:
	if health <= 0.0:
		return
	food = maxf(0.0, food - minutes * (.085 + effort * .22))
	hydration = maxf(0.0, hydration - minutes * (.135 + effort * .44 + maxf(0.0, temperature - 23.0) * .012))
	if effort > 0.0:
		energy = maxf(0.0, energy - minutes * effort * 7.0)
	elif resting:
		var recovery := 5.6 if hydrated_and_fed() else 2.2
		energy = minf(CAPACITY, energy + minutes * recovery)
	var harm := (1.15 if hydration <= 0.0 else 0.0) + (.48 if food <= 0.0 else 0.0)
	if harm > 0.0:
		health = maxf(0.0, health - minutes * harm)
	elif resting and hydrated_and_fed():
		health = minf(CAPACITY, health + minutes * .37)

func hydrated_and_fed() -> bool:
	return food >= 35.0 and hydration >= 35.0

func spend(kind: String) -> bool:
	var cost: float = ENERGY_COST[kind]
	if energy < cost:
		return false
	energy -= cost
	return true

func can_sprint() -> bool:
	return energy >= 8.0

func land(vertical_speed: float) -> int:
	var impact := maxi(0, roundi(pow(maxf(0.0, -vertical_speed - 6.0), 1.25) * 5.5))
	health = maxf(0.0, health - impact)
	return impact

func eat(item: String) -> void:
	food = minf(CAPACITY, food + float(FOOD[item]))

func drink() -> void:
	hydration = minf(CAPACITY, hydration + 42.0)

func sleep(minutes: float) -> void:
	food = maxf(0.0, food - minutes * .016)
	hydration = maxf(0.0, hydration - minutes * .022)
	energy = CAPACITY
	if hydrated_and_fed():
		health = minf(CAPACITY, health + 28.0)

func recover_after_collapse() -> void:
	health = 40.0
	energy = 55.0
	food = maxf(food, 38.0)
	hydration = maxf(hydration, 42.0)

func snapshot() -> Dictionary:
	return {"health": health, "energy": energy, "food": food, "hydration": hydration}

static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in FIELDS:
		var value: Variant = data.get(key)
		if not (value is float or value is int):
			return false
		if not is_finite(float(value)) or value < 0.0 or value > CAPACITY:
			return false
	return true

func restore(data: Dictionary) -> void:
	health = float(data.get("health", CAPACITY))
	energy = float(data.get("energy", CAPACITY))
	food = float(data.get("food", CAPACITY))
	hydration = float(data.get("hydration", CAPACITY))
