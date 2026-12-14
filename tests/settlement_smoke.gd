extends SceneTree
## A5.1 smoke: coerência do assentamento inicial.
## Prova: praça no chão plano, ruas <= teto de inclinação, toda frente de
## casa ligada à rede e alcançável a partir da praça, rotas externas
## caminháveis (com zigue-zagues onde o terreno exige), cercas cobrindo
## as bordas de penhasco expostas, e save antigo (casa no penhasco)
## relocado sem perder identidade.
##   godot --headless -s res://tests/settlement_smoke.gd

const Terrain = preload("res://scripts/terrain.gd")
const Trees = preload("res://scripts/trees.gd")
const Society = preload("res://scripts/society.gd")
const Settlement = preload("res://scripts/settlement.gd")
const Geo = preload("res://scripts/geometry.gd")

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)

func run() -> void:
	var t0 := Time.get_ticks_msec()
	var t := Terrain.new()
	root.add_child(t)
	t.generate(7241)
	var plan := Settlement.plan(t, Terrain.VILLAGE, 7241)
	t.set_settlement(plan)
	print("SETTLEMENT plan_ms=", Time.get_ticks_msec() - t0)
	var stats: Dictionary = plan.stats
	print("SETTLEMENT: plaza=", plan.plaza_center, " buildable=", stats.buildable_pct,
		"% slope_p50=", stats.slope_p50, " street_max_grade=", stats.street_max_grade,
		" street_len=", stats.street_length)
	# Praça em chão plano e seco.
	check(t.slope_at(plan.plaza_center.x, plan.plaza_center.y) <= 0.12, "praca em chao plano")
	check(t.depth(plan.plaza_center.x, plan.plaza_center.y) < 0.05, "praca seca")
	# Bench: o centro da vila não é mais uma encosta de 39 graus.
	check(t.slope_at(512.0, 533.0) <= 0.15, "centro da vila nivelado (bench)")
	check(float(stats.buildable_m2) >= 1500.0, "area construivel recuperada (m2)")
	# Lotes suficientes e determinísticos.
	check(plan.lots.size() >= 6, "6 lotes iniciais")
	check(plan.reserve_lots.size() >= 4, "lotes de reserva p/ crescimento")
	var plan2 := Settlement.plan(t, Terrain.VILLAGE, 7241)
	print("SETTLEMENT plan2_ms=", Time.get_ticks_msec() - t0)
	check(plan2.plaza_center == plan.plaza_center, "plano deterministico (praca)")
	check(Vector2(plan2.lots[0].pos) == Vector2(plan.lots[0].pos), "plano deterministico (lote)")
	# Ruas dentro do teto (grade sustentada 4 m + pitch 1 m).
	check(float(stats.street_max_grade) <= Settlement.STREET_GRADE + 0.02, "ruas dentro do teto")
	check(float(stats.street_max_pitch) <= 0.42, "ruas sem degrau de parede")
	# Rotas externas caminháveis; pelo menos uma precisou de zigue-zague
	# ou a reta equivalente era impossível (prova de que o reparo atua).
	var any_switchback := false
	for route in plan.routes:
		check(not route.points.is_empty(), "rota existe: " + String(route.name))
		if not route.points.is_empty():
			var endp: Vector2 = route.points[route.points.size() - 1]
			check(endp.distance_to(Vector2(route.target)) <= 8.0, "rota chega ao alvo: " + String(route.name))
		check(float(route.max_grade) <= Settlement.WALK_GRADE + 0.02, "rota caminhavel: " + String(route.name))
		check(float(route.max_pitch) <= 0.62, "rota sem parede: " + String(route.name))
		if int(route.switchbacks) > 0: any_switchback = true
		print("SETTLEMENT route ", route.name, " len=", route.length, " max_grade=", route.max_grade, " max_pitch=", route.max_pitch, " switchbacks=", route.switchbacks)
	check(any_switchback, "pelo menos uma rota com zigue-zague")
	# Sociedade real: casas nos lotes, frentes ligadas e alcançáveis.
	var forest := Trees.new()
	root.add_child(forest)
	forest.setup(t, 7241)
	var society := Society.new()
	root.add_child(society)
	society.setup(t, forest, Vector3(512, t.height(512, 533), 533), 7241, false)
	check(society.houses.size() == 6, "6 casas iniciais")
	society.apply_settlement_coherence()
	print("SETTLEMENT coherence_ms=", Time.get_ticks_msec() - t0)
	check(society.coherence_report.moved.is_empty(), "jogo novo nao reloca casas")
	var reach := Settlement.reachable_fronts(t, plan, society.houses)
	check(reach.ok, "todas as frentes alcancaveis da praca")
	for house in society.houses:
		check(Settlement.house_violation(t, house) == "", "casa em lote viavel")
		# Frente virada para a rua: a porta está do lado da rua/viela/
		# praça em relação ao centro da casa (a ligação física é provada
		# pelo flood fill).
		var door := Geo.doorstep(house)
		var d_door := minf(t.segment_distance(door.x, door.z, ["street", "lane"]), t.plaza_outside(door.x, door.z))
		var d_centre := minf(t.segment_distance(house.position.x, house.position.z, ["street", "lane"]), t.plaza_outside(house.position.x, house.position.z))
		check(d_door < d_centre, "frente virada para a rua")
	# Cercas cobrem as bordas de penhasco expostas.
	var fences := Settlement.build_fences(t, plan, society.houses)
	check(fences.metres > 10.0, "cercas instaladas (m)")
	var uncovered := 0
	for p in fences.boundary:
		if t.fence_distance(p.x, p.y) > 1.6:
			uncovered += 1
	check(uncovered == 0, "cobertura de cercas nas bordas expostas")
	print("SETTLEMENT fences metres=", fences.metres, " boundary=", fences.boundary.size(), " uncovered=", uncovered)
	# Save antigo: casa plantada na encosta sul fora do bench (impossível).
	var victim: Node3D = society.houses[0]
	var owner_before = victim.get_meta("owner_id", -1)
	var style_before := String(victim.get_meta("style"))
	victim.position = Vector3(512.0, t.height(512.0, 620.0), 620.0)
	victim.rotation.y = 0.0
	check(Settlement.house_violation(t, victim) != "", "casa no penhasco e violacao")
	society.apply_settlement_coherence()
	check(society.coherence_report.moved.size() == 1, "save antigo reloca a casa impossivel")
	check(victim.get_meta("owner_id", -1) == owner_before, "identidade preservada (owner)")
	check(String(victim.get_meta("style")) == style_before, "identidade preservada (estilo)")
	check(Settlement.house_violation(t, victim) == "", "casa relocada em lote viavel")
	var reach2 := Settlement.reachable_fronts(t, plan, society.houses)
	check(reach2.ok, "frentes alcancaveis apos relocacao")
	# Movimento respeita declive e cerca.
	var person: Dictionary = society.people[0]
	var actor: Node3D = person.actor
	# Procura um passo de penhasco real ao sul e prova que ele é barrado.
	var cliff_found := false
	for z in range(560, 700):
		var g := absf(t.height(512.0, float(z + 1)) - t.height(512.0, float(z)))
		if g > 0.95:
			cliff_found = true
			actor.position = Vector3(512.0, t.height(512.0, float(z)), float(z))
			var cliff_step := Vector3(512.0, t.height(512.0, float(z + 1)), float(z + 1))
			check(not society.clear_step(person, cliff_step), "passo de penhasco bloqueado")
			break
	check(cliff_found, "existe passo de penhasco ao sul para barrar")
	if not t.fence_segments.is_empty():
		var seg: Dictionary = t.fence_segments[0]
		var mid: Vector2 = seg.a.lerp(seg.b, 0.5)
		var dir := (Vector2(seg.b) - Vector2(seg.a)).normalized()
		var normal := Vector2(-dir.y, dir.x)
		var a := mid - normal * 0.8
		var b := mid + normal * 0.8
		check(t.fence_blocks(a, b), "cerca bloqueia travessia")
	print("SETTLEMENT_SMOKE: ", failures, " failures")
	quit(1 if failures > 0 else 0)
