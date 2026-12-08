extends RefCounted

const Weather = preload("res://scripts/weather_cycle.gd")
const CROPS = {
	"Feijão": {"seasons":[0,2],"days":2,"rain":.35,"yield":18},
	"Abóbora": {"seasons":[0,1],"days":3,"rain":.65,"yield":23},
	"Nabo": {"seasons":[2,3],"days":2,"rain":.45,"yield":19},
}
const FIELDS = ["crop","growth","next_crop","preserved","salt","last_yield"]

var crop := ""
var growth := 0.0
var next_crop := ""
var preserved := 0
var salt := 2
var last_yield := 0

func suitability(name: String, day: int) -> bool:
	return CROPS.has(name) and Weather.season(day) in CROPS[name].seasons

func choose(name: String, day: int) -> String:
	if not suitability(name,day):
		return "%s está fora da época de plantio." % name
	next_crop = name
	return "%s reservado para o próximo plantio." % name

func advance(day: int, rain: float, flooded: bool, farmers: int) -> int:
	last_yield = 0
	if not crop.is_empty() and not suitability(crop,day):
		crop = ""
		growth = 0.0
	if flooded or farmers<1: return 0
	if crop.is_empty():
		if suitability(next_crop,day):
			crop = next_crop
		else:
			var distance := INF
			for candidate in CROPS:
				var gap := absf(rain-CROPS[candidate].rain)
				if suitability(candidate,day) and gap<distance:
					crop = candidate
					distance = gap
		next_crop = ""
	var current: Dictionary = CROPS[crop]
	var moisture := clampf(1.0-absf(rain-current.rain)*.90,.30,1.0)
	if rain<.12: moisture *= .60
	growth += (1.0 + mini(farmers,4)*.50) * moisture
	if growth<current.days: return 0
	last_yield = roundi(current.yield * mini(farmers,4) * moisture)
	crop = ""
	growth = 0.0
	return last_yield

func conserve(economy, bag: Dictionary, from_public_salt: bool = false) -> String:
	if economy.village.food<4: return "São necessárias 4 porções frescas no celeiro."
	if not economy.dry(economy.granary_position): return "O celeiro está alagado."
	if from_public_salt:
		if salt<1: return "O celeiro ficou sem sal."
		salt -= 1
	else:
		if int(bag.get("Sal",0))<1: return "Você precisa de 1 sal. O Posto da Salina vende sal."
		bag["Sal"] -= 1
	economy.village.food -= 4
	preserved += 4
	return "Quatro porções foram guardadas em conserva."

func description() -> String:
	var planting := "Aguardando plantio" if crop.is_empty() else "%s %.0f%%" % [crop,100.0*growth/float(CROPS[crop].days)]
	return planting if next_crop.is_empty() else planting + " · próximo: " + next_crop
