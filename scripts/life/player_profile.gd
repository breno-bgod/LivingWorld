extends RefCounted

const Races = preload("res://scripts/life/races.gd")

const ORIGINS := ["Sem rumo", "Aprendiz de oficina", "Filho das margens", "Mercador de estrada", "Ex-guarda"]
const ORIGIN_LINES := [
	"Você viajou sem ofício fixo. Cada povo vai formar a própria opinião sobre você.",
	"Você cresceu entre ferramentas e aprendeu a reconhecer o trabalho de quem vive de um ofício.",
	"Você cresceu junto à água e conhece as histórias de quem vive da pesca.",
	"Você aprendeu a negociar em estradas que ligam povoados distantes.",
	"Você já protegeu caravanas. Alguns respeitam a experiência, outros desconfiam da autoridade."
]
const TEMPERAMENTS := ["Ponderado", "Acolhedor", "Direto", "Reservado"]
const AMBITIONS := ["Encontrar um lar", "Viver da exploração", "Viver do meu ofício", "Conquistar influência"]
const STYLES := ["Túnica de viagem", "Casaco comprido", "Colete de trabalho"]
const CUTS := ["Curto", "Comprido", "Preso", "Ondulado"]
const SHIRTS := ["#385b79", "#5d724e", "#863f3d", "#8e6b48", "#66547a"]
const SKIN := ["#ead0aa", "#cc986a", "#a5714d", "#754a36", "#4b3026"]
const HAIR := ["#32231e", "#201f25", "#7c412a", "#b8894a", "#afb0a2"]
const ATTRIBUTES := {"vigor":"Vigor", "craft":"Ofício", "field":"Vida ao ar livre", "presence":"Presença"}
const SKILL_LINES := {
	"vigor":"Poupa energia em esforço intenso.",
	"craft":"Acelera corte e trabalho em obras.",
	"field":"Acelera coleta e pesca.",
	"presence":"Ajuda a criar confiança pelo diálogo."
}
const POINTS := 5
const LIMIT := 3

static func blank() -> Dictionary:
	return {"name":"Viajante", "biography":"", "race":0, "origin":0, "temperament":0, "ambition":0, "style":0, "cut":0,
		"body":0, "shirt":0, "skin":0, "hair":0, "skills":{"vigor":0,"craft":0,"field":0,"presence":0}}

static func valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("name") is String:
		return false
	if data.name.strip_edges().is_empty() or data.name.length() > 28:
		return false
	if not data.get("biography","") is String or String(data.get("biography","")).length() > 160:
		return false
	var limits := {"origin":ORIGINS.size(), "temperament":TEMPERAMENTS.size(), "ambition":AMBITIONS.size(),
		"style":STYLES.size(), "cut":CUTS.size(), "body":2, "shirt":SHIRTS.size(), "skin":SKIN.size(), "hair":HAIR.size()}
	for key in limits:
		if not data.get(key) is int or data[key] < 0 or data[key] >= limits[key]:
			return false
	# Fase 13: raça é opcional no save antigo (sem o campo = humano);
	# presente, tem de ser um índice válido.
	if data.has("race") and (not data.get("race") is int or data.race < 0 or data.race >= Races.IDS.size()):
		return false
	if not data.get("skills") is Dictionary:
		return false
	var used := 0
	for key in ATTRIBUTES:
		var rank: Variant = data.skills.get(key)
		if not rank is int or rank < 0 or rank > LIMIT:
			return false
		used += rank
	return used <= POINTS

## Raça do jogador (Fase 13): índice no criador -> id de races.gd.
static func race_id(profile: Dictionary) -> String:
	return Races.id_at(int(profile.get("race", 0)))


static func clothing(profile: Dictionary) -> int:
	# The existing rig reads the cut modulo four. Wardrobe variants occupy their own range.
	return 12+profile.style*4+profile.cut

static func first_impression(profile: Dictionary, person: Dictionary) -> int:
	var career := String(person.get("career",""))
	var reaction := 0
	match int(profile.origin):
		1: reaction = 3 if career in ["artesão","lenhador","pedreiro"] else 0
		2: reaction = 4 if career in ["pescador","coletor","agricultor"] else 0
		3: reaction = 3 if career in ["comerciante","artesão"] else 0
		4: reaction = 3 if float(person.get("vigor",.5)) > .60 else -2
	if profile.temperament == 1 and float(person.get("personality",.5)) < .65:
		reaction += 2
	elif profile.temperament == 2 and float(person.get("personality",.5)) < .35:
		reaction -= 2
	return reaction
