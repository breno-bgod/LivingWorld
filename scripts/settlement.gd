extends RefCounted
## A5.1 — coerência do assentamento (correção pedida pelo Breno em 2026-12-13).
##
## O vilarejo inicial sentava numa encosta de 39°: ruas retas desciam o
## penhasco, frentes de casa não ligavam a rua nenhuma e ninguém respeitava
## o declive. Este módulo planeja o assentamento a partir do terreno:
## praça no chão mais plano, ruas que seguem o contorno (A* com custo de
## declive + reparo de inclinação com zigue-zagues), lotes com a frente
## para a rua, rotas externas caminháveis até POIs e à 2ª vila, e cercas
## nas bordas de penhasco junto a casas/praça/caminhos.
##
## Tudo é derivado de seed+terreno (nada salvo): o mesmo plano nasce num
## jogo novo e é recalculado sobre o terreno restaurado de um save antigo;
## a passagem de coerência (society.apply_settlement_coherence) reloca só
## as casas em posições impossíveis, preservando identidade e metadados.

const Geo = preload("res://scripts/geometry.gd")
const Zones = preload("res://scripts/exploration_zones.gd")
const Regions = preload("res://scripts/regions.gd")

# Limiares de declive (rise/run). Documentados no relatório A5.1.
const BUILD_SLOPE := 0.30       # lote construível (o pad nivela o resto)
const STREET_GRADE := 0.20      # rua pavimentada
const WALK_GRADE := 0.30        # caminho/trilha caminhável
const PATH_BLOCK_GRADE := 0.55  # acima disto o A* trata como parede
const CLIFF_SLOPE := 0.75       # borda de penhasco (cerca + bloqueio)
const PLAZA_HALF := 6.0
const VILLAGE_RADIUS := 85.0
const LOT_SIZE := Vector2(4.8, 4.0)  # pior caso (Sobrado) p/ validar lotes

class SlopeGrid extends AStarGrid2D:
	# Elevações/pesos em arrays planos (índice = (y-oy)*w + (x-ox)):
	# Dictionary com chave Vector2i no _compute_cost era o gargalo do plano.
	var elevations := PackedFloat32Array()
	var weights := PackedFloat32Array()
	var origin := Vector2i.ZERO
	var grid_width := 0
	var cap := PATH_BLOCK_GRADE  # grade acima disto custa x40 (quase parede)

	func _index(id: Vector2i) -> int:
		return (id.y - origin.y) * grid_width + (id.x - origin.x)

	func _estimate_cost(from_id: Vector2i, to_id: Vector2i) -> float:
		return Vector2(from_id - to_id).length() * cell_size.x * 0.9

	func _compute_cost(from_id: Vector2i, to_id: Vector2i) -> float:
		var dist := Vector2(from_id - to_id).length() * cell_size.x
		var rise := absf(elevations[_index(to_id)] - elevations[_index(from_id)])
		var grade := rise / maxf(dist, 0.001)
		var cost := dist * (1.0 + 2.2 * smoothstep(0.10, 0.30, grade) + 9.0 * smoothstep(0.30, 0.55, grade))
		if grade > cap: cost *= 40.0
		return cost * weights[_index(to_id)]

# ---------------------------------------------------------------------------
# Utilidades de declive
# ---------------------------------------------------------------------------

static func _ground_h(terrain, x: float, z: float) -> float:
	# Altura de caminhada: leito ou tabuleiro da ponte, o que estiver
	# mais alto (mesma regra do walk_height dos NPCs). Medir pelo leito
	# criava pitches impossíveis nas travessias de ponte.
	return maxf(terrain.height(x, z), float(terrain.bridge_height(x, z)))

static func _sample_heights(terrain, points: PackedVector2Array, step: float = 0.5) -> PackedFloat32Array:
	# Amostragem por comprimento de arco: amostras exatamente a cada `step`
	# metros ao longo da polilinha (denominadores exatos nas medições).
	var heights := PackedFloat32Array()
	if points.is_empty(): return heights
	var total := 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	var count := int(total / step)
	var seg := 0
	var seg_start := 0.0
	var seg_len := points[0].distance_to(points[1]) if points.size() > 1 else 0.0
	for s in range(count + 1):
		var d := float(s) * step
		while seg < points.size() - 2 and d > seg_start + seg_len:
			seg_start += seg_len
			seg += 1
			seg_len = points[seg].distance_to(points[seg + 1])
		var p := points[seg].lerp(points[seg + 1], clampf((d - seg_start) / maxf(seg_len, 0.001), 0.0, 1.0)) if points.size() > 1 else points[0]
		heights.append(_ground_h(terrain, p.x, p.y))
	return heights

static func max_grade_along(terrain, points: PackedVector2Array, window: float = 4.0) -> float:
	# Grade SUSTENTADA: pior |Δh|/distância numa janela de `window` metros
	# (amostragem 0,5 m). É a definição física de "caminhável": um passo
	# curto sobre uma lombada não é uma parede; 4 m a 30% é uma subida.
	var heights := _sample_heights(terrain, points)
	if heights.size() < 2: return 0.0
	var k := maxi(1, int(window / 0.5))
	var worst := 0.0
	for i in range(heights.size() - 1):
		var j := mini(heights.size() - 1, i + k)
		worst = maxf(worst, absf(heights[j] - heights[i]) / (float(j - i) * 0.5))
	return worst

static func max_pitch_along(terrain, points: PackedVector2Array) -> float:
	# Pior passo de 1 m: acima disto é parede, não caminho.
	var heights := _sample_heights(terrain, points)
	var worst := 0.0
	for i in range(heights.size() - 2):
		worst = maxf(worst, absf(heights[i + 2] - heights[i]) / 1.0)
	return worst

static func _segment_ok(terrain, a: Vector2, b: Vector2, cap: float, pitch_cap: float = 0.60) -> bool:
	var pts := PackedVector2Array([a, b])
	if max_grade_along(terrain, pts) > cap: return false
	if max_pitch_along(terrain, pts) > pitch_cap: return false
	var length := a.distance_to(b)
	var steps := maxi(1, int(length / 1.0))
	for s in range(steps + 1):
		var p := a.lerp(b, float(s) / steps)
		if terrain.walking_depth(p.x, p.y) > 0.12: return false
	return true

static func smooth_path(terrain, points: PackedVector2Array, cap: float, pitch_cap: float = 0.60) -> PackedVector2Array:
	if points.size() <= 2: return points
	# Decima trechos colineares do A* antes do atalho (rotas longas têm
	# centenas de pontos em grade; o atalho quadrático era o gargalo).
	var decimated := PackedVector2Array([points[0]])
	for i in range(1, points.size() - 1):
		var d1 := (points[i] - decimated[decimated.size() - 1]).normalized()
		var d2 := (points[i + 1] - points[i]).normalized()
		if d1.dot(d2) < 0.999:
			decimated.append(points[i])
	decimated.append(points[points.size() - 1])
	# Atalho com janela limitada: do ponto i, tenta o ponto visível mais
	# distante até 40 pontos à frente. O reparo de grade garante o teto.
	var out := PackedVector2Array([decimated[0]])
	var i := 0
	while i < decimated.size() - 1:
		var j := mini(decimated.size() - 1, i + 40)
		while j > i + 1 and not _segment_ok(terrain, decimated[i], decimated[j], cap, pitch_cap):
			j -= 1
		out.append(decimated[j])
		i = j
	return out

# Repara trechos acima do teto inserindo zigue-zagues (switchbacks) na
# pior janela medida da polilinha INTEIRA (janelas atravessam vértices;
# medição por trecho degenera em trechos curtos e não garante nada).
static func _worst_window(heights: PackedFloat32Array, cap: float, pitch_cap: float, ratio_limit: float = INF) -> Dictionary:
	# Pior janela + massa total de violação (soma dos excessos): corrigir
	# uma janela reduz a massa mesmo quando outra janela empata no máximo.
	# ratio_limit: aborta cedo se alguma janela passar do limite (o
	# candidato já perdeu; massa volta INF).
	var worst := {"ratio": 0.0, "i": 0, "j": 0, "mass": 0.0}
	var n := heights.size()
	var mass := 0.0
	for i in range(n - 1):
		var j := mini(n - 1, i + 8)
		var grade := absf(heights[j] - heights[i]) / (float(j - i) * 0.5)
		var ratio := grade / cap
		if ratio > ratio_limit:
			return {"ratio": ratio, "i": i, "j": j, "mass": INF}
		mass += maxf(0.0, ratio - 1.0)
		if ratio > float(worst.ratio):
			worst = {"ratio": ratio, "i": i, "j": j, "mass": 0.0}
	for i in range(n - 2):
		var pitch := absf(heights[i + 2] - heights[i])
		var ratio := pitch / pitch_cap
		if ratio > ratio_limit:
			return {"ratio": ratio, "i": i, "j": i + 2, "mass": INF}
		mass += maxf(0.0, ratio - 1.0)
		if ratio > float(worst.ratio):
			worst = {"ratio": ratio, "i": i, "j": i + 2, "mass": 0.0}
	worst.mass = mass
	return worst

static func _point_at_arc(points: PackedVector2Array, d: float) -> Dictionary:
	var acc := 0.0
	for i in range(points.size() - 1):
		var seg_len := points[i].distance_to(points[i + 1])
		if acc + seg_len >= d or i == points.size() - 2:
			var t := clampf((d - acc) / maxf(seg_len, 0.001), 0.0, 1.0)
			return {"point": points[i].lerp(points[i + 1], t), "seg": i,
				"dir": (points[i + 1] - points[i]) / maxf(seg_len, 0.001)}
		acc += seg_len
	return {"point": points[points.size() - 1], "seg": points.size() - 2, "dir": Vector2.RIGHT}

static func _polyline_length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total

static func _sample_heights_from(terrain, points: PackedVector2Array, k_start: int, step: float = 0.5) -> PackedFloat32Array:
	# Amostras globais k*step para k >= k_start (fase global preservada).
	var heights := PackedFloat32Array()
	if points.size() < 2: return heights
	var total := _polyline_length(points)
	var count := int(total / step)
	if k_start > count: return heights
	var seg := 0
	var seg_start := 0.0
	var seg_len := points[0].distance_to(points[1])
	var d0 := float(k_start) * step
	while seg < points.size() - 2 and d0 > seg_start + seg_len:
		seg_start += seg_len
		seg += 1
		seg_len = points[seg].distance_to(points[seg + 1])
	for k in range(k_start, count + 1):
		var d := float(k) * step
		while seg < points.size() - 2 and d > seg_start + seg_len:
			seg_start += seg_len
			seg += 1
			seg_len = points[seg].distance_to(points[seg + 1])
		var p := points[seg].lerp(points[seg + 1], clampf((d - seg_start) / maxf(seg_len, 0.001), 0.0, 1.0))
		heights.append(_ground_h(terrain, p.x, p.y))
	return heights

static func _arc_of(points: PackedVector2Array, index: int) -> float:
	var acc := 0.0
	for i in range(mini(index, points.size() - 1)):
		acc += points[i].distance_to(points[i + 1])
	return acc

static func _local_reroute(terrain, pts: PackedVector2Array, centre_d: float, cap: float) -> PackedVector2Array:
	# Re-roteia a seção ±9 m da pior janela com A* de 1 m (custo por grade
	# direcional): encontra travessias de contorno que inserções pontuais
	# não alcançam. Devolve a polilinha nova ou vazia se não houver caminho.
	var total := _polyline_length(pts)
	# Ruas (teto 0,20) precisam de seção maior: a travessia de contorno
	# numa faceta íngreme exige pernas longas para sustentar o teto.
	var half := 14.0 if cap <= STREET_GRADE else 9.0
	var margin := 22.0 if cap <= STREET_GRADE else 16.0
	var d0 := maxf(0.0, centre_d - half)
	var d1 := minf(total, centre_d + half)
	var a := _point_at_arc(pts, d0)
	var b := _point_at_arc(pts, d1)
	var lo := Vector2(minf(a.point.x, b.point.x), minf(a.point.y, b.point.y)) - Vector2(margin, margin)
	var hi := Vector2(maxf(a.point.x, b.point.x), maxf(a.point.y, b.point.y)) + Vector2(margin, margin)
	lo = lo.clamp(Vector2(2, 2), Vector2(1020, 1020))
	hi = hi.clamp(Vector2(2, 2), Vector2(1020, 1020))
	var grid := SlopeGrid.new()
	grid.cap = cap
	grid.cell_size = Vector2(1.0, 1.0)
	var origin := Vector2i(floori(lo.x), floori(lo.y))
	var size := Vector2i(int(hi.x - lo.x) + 1, int(hi.y - lo.y) + 1)
	grid.region = Rect2i(origin, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.origin = origin
	grid.grid_width = size.x
	grid.elevations.resize(size.x * size.y)
	grid.weights.resize(size.x * size.y)
	grid.weights.fill(1.0)
	for cz in range(size.y):
		for cx in range(size.x):
			grid.elevations[cz * size.x + cx] = _ground_h(terrain, origin.x + cx + 0.5, origin.y + cz + 0.5)
	for cz in range(size.y):
		for cx in range(size.x):
			var p := Vector2(origin.x + cx + 0.5, origin.y + cz + 0.5)
			var blocked: bool = terrain.walking_depth(p.x, p.y) > 0.12 or _grid_slope(grid, cx, cz, 2, 1.0) > 2.75
			grid.set_point_solid(Vector2i(origin.x + cx, origin.y + cz), blocked)
	var path := _astar(grid, a.point, b.point, 1.0)
	if path.size() < 2:
		return PackedVector2Array()
	var out := PackedVector2Array()
	for i in range(int(a.seg) + 1):
		out.append(pts[i])
	out.append(a.point)
	for i in range(1, path.size() - 1):
		out.append(path[i])
	out.append(b.point)
	for i in range(int(b.seg) + 1, pts.size()):
		out.append(pts[i])
	return out

static func _repair_better(trial_ratio: float, trial_mass: float, best_ratio: float, best_mass: float) -> bool:
	# Massa total de violação manda: corrigir uma janela pode deslocar a
	# fase de amostragem e piorar levemente outra janela distante; a razão
	# pior entra como desempate e como trava contra picos novos grandes.
	if trial_mass < best_mass - 0.001 and trial_ratio <= best_ratio + 0.25:
		return true
	return trial_mass <= best_mass + 0.001 and trial_ratio < best_ratio - 0.001

static func _switchback_section(terrain, pts: PackedVector2Array, centre_d: float, cap: float, leg_len: float, side0: float, grade_factor: float) -> PackedVector2Array:
	# Reconstrói a seção da pior janela como zigue-zague explícito:
	# pernas longas em travessia rasa de contorno com hairpins nas
	# pontas. É a construção que os candidatos locais não alcançam
	# quando a escadaria do A* já dobrou em micro-pernas.
	var total := _polyline_length(pts)
	var half := 14.0 if cap <= STREET_GRADE else 10.0
	var d0 := maxf(0.0, centre_d - half)
	var d1 := minf(total, centre_d + half)
	var a := _point_at_arc(pts, d0)
	var b := _point_at_arc(pts, d1)
	var pa: Vector2 = a.point
	var pb: Vector2 = b.point
	var gx: float = (_ground_h(terrain, pa.x + 2.0, pa.y) - _ground_h(terrain, pa.x - 2.0, pa.y)) / 4.0
	var gz: float = (_ground_h(terrain, pa.x, pa.y + 2.0) - _ground_h(terrain, pa.x, pa.y - 2.0)) / 4.0
	var grad := Vector2(gx, gz)
	var slope := grad.length()
	if slope <= cap * 1.05:
		return PackedVector2Array()
	var ha: float = _ground_h(terrain, pa.x, pa.y)
	var hb: float = _ground_h(terrain, pb.x, pb.y)
	var descending := hb < ha
	var target_grade := cap * grade_factor
	var leg_dir_side := side0
	var section := PackedVector2Array([pa])
	var current := pa
	var guard := 0
	# Pernas que seguem o contorno local em sub-passos de 2 m: a faceta
	# da margem curva com o rio; perna reta atravessa a linha de
	# penhasco e o pitch explode.
	while guard < 40:
		guard += 1
		var h_cur: float = _ground_h(terrain, current.x, current.y)
		var h_remain := (h_cur - hb) if descending else (hb - h_cur)
		if h_remain <= target_grade * leg_len * 0.6:
			break
		var leg_walked := 0.0
		while leg_walked < leg_len:
			# Sub-passos de 1 m com gradiente local de ±1 m: o heightfield
			# bilinear tem selas dentro da célula; passo maior gera pitch
			# de 1 m acima do teto mesmo com grade média boa.
			var lgx: float = (_ground_h(terrain, current.x + 1.0, current.y) - _ground_h(terrain, current.x - 1.0, current.y)) / 2.0
			var lgz: float = (_ground_h(terrain, current.x, current.y + 1.0) - _ground_h(terrain, current.x, current.y - 1.0)) / 2.0
			var lgrad := Vector2(lgx, lgz)
			var lslope := lgrad.length()
			if lslope < 0.02:
				# Chão plano: anda direto para o alvo.
				var to_b: Vector2 = (pb - current).normalized()
				current += to_b * 1.0
				leg_walked += 1.0
				section.append(current)
				continue
			var lfall := -lgrad / lslope
			var travel_fall := lfall if descending else -lfall
			var lcontour := Vector2(-travel_fall.y, travel_fall.x)
			# Mantém o lado da perna consistente com o contorno local.
			var alpha := asin(clampf(target_grade / lslope, 0.05, 0.95))
			var step: Vector2 = (lcontour * leg_dir_side * cos(alpha) + travel_fall * sin(alpha)) * 1.0
			var next: Vector2 = current + step
			if next.x < 3.0 or next.y < 3.0 or next.x > 1021.0 or next.y > 1021.0:
				return PackedVector2Array()
			if terrain.walking_depth(next.x, next.y) > 0.12:
				return PackedVector2Array()
			if terrain.channel_distance(next.x, next.y).y < 5.0 and terrain.bridge_height(next.x, next.y) == -INF:
				return PackedVector2Array()
			current = next
			leg_walked += 1.0
			section.append(current)
		leg_dir_side = -leg_dir_side
	section.append(pb)
	var out := PackedVector2Array()
	for i in range(int(a.seg) + 1):
		out.append(pts[i])
	for i in range(1, section.size() - 1):
		out.append(section[i])
	out.append(pb)
	for i in range(int(b.seg) + 1, pts.size()):
		out.append(pts[i])
	return out

static func repair_grades(terrain, points: PackedVector2Array, cap: float, pitch_cap: float = 0.60) -> Dictionary:
	# Subdivide em peças <=3 m e refina: cada iteração mede a polilinha
	# inteira, acha a pior janela e insere um desvio lateral nela.
	# Candidatos avaliados na medição global exata, reaproveitando as
	# alturas antes do ponto de inserção (splice por fase global).
	var pts := PackedVector2Array()
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var n := maxi(1, int(ceil(a.distance_to(b) / 3.0)))
		for s in range(n):
			pts.append(a.lerp(b, float(s) / n))
	if points.size() > 0: pts.append(points[points.size() - 1])
	var switchbacks := 0
	for iteration in range(800):
		var heights := _sample_heights(terrain, pts)
		var worst := _worst_window(heights, cap, pitch_cap)
		if float(worst.ratio) <= 1.0:
			break
		var centre_d := float(int(worst.i) + int(worst.j)) * 0.25
		var best_pts := PackedVector2Array()
		var best_ratio := float(worst.ratio)
		var best_mass := float(worst.mass)
		# Desvio no centro da janela ou deslocado ao longo do caminho.
		# Direções: contorno do terreno (perpendicular ao gradiente — é o
		# que faz a perna atravessar a faceta suave) e perpendicular ao
		# caminho (útil fora de encosta uniforme).
		for arc_off in [0.0, -4.0, 4.0]:
			var at := _point_at_arc(pts, centre_d + arc_off)
			var p: Vector2 = at.point
			var dir: Vector2 = at.dir
			var perp := Vector2(-dir.y, dir.x)
			var gx: float = (_ground_h(terrain, p.x + 2.0, p.y) - _ground_h(terrain, p.x - 2.0, p.y)) / 4.0
			var gz: float = (_ground_h(terrain, p.x, p.y + 2.0) - _ground_h(terrain, p.x, p.y - 2.0)) / 4.0
			var grad := Vector2(gx, gz)
			var contour := Vector2(-gz, gx).normalized() if grad.length() > 0.05 else perp
			var seg_arc := _arc_of(pts, int(at.seg))
			var k0 := int(seg_arc / 0.5)
			for base_dir in [contour, perp]:
				for w in [4.0, 8.0, 13.0]:
					for side in [1.0, -1.0]:
						var candidate: Vector2 = p + base_dir * w * float(side)
						if candidate.x < 3.0 or candidate.y < 3.0 or candidate.x > 1021.0 or candidate.y > 1021.0: continue
						if terrain.walking_depth(candidate.x, candidate.y) > 0.12: continue
						var trial := PackedVector2Array(pts)
						trial.insert(int(at.seg) + 1, candidate)
						var trial_heights := heights.slice(0, k0 + 1)
						trial_heights.append_array(_sample_heights_from(terrain, trial, k0 + 1))
						var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
						var trial_ratio := float(trial_worst.ratio)
						var trial_mass := float(trial_worst.mass)
						# Massa total manda; razão pior desempata e limita picos novos.
						if _repair_better(trial_ratio, trial_mass, best_ratio, best_mass):
							best_ratio = trial_ratio
							best_mass = trial_mass
							best_pts = trial
		if best_pts.is_empty():
			# Deslocamento de vértice: um pitch no ápice de um hairpin não
			# se corrige inserindo pontos — é preciso reangulação das
			# pernas movendo o próprio vértice ao longo do contorno.
			var at_v := _point_at_arc(pts, centre_d)
			var pv: Vector2 = at_v.point
			var gxv: float = (_ground_h(terrain, pv.x + 2.0, pv.y) - _ground_h(terrain, pv.x - 2.0, pv.y)) / 4.0
			var gzv: float = (_ground_h(terrain, pv.x, pv.y + 2.0) - _ground_h(terrain, pv.x, pv.y - 2.0)) / 4.0
			var contour_v := Vector2(-gzv, gxv).normalized() if Vector2(gxv, gzv).length() > 0.05 else Vector2(-at_v.dir.y, at_v.dir.x)
			var perp_v := Vector2(-at_v.dir.y, at_v.dir.x)
			for vertex in [int(at_v.seg), int(at_v.seg) + 1]:
				if vertex <= 0 or vertex >= pts.size() - 1: continue
				var k0 := int(_arc_of(pts, vertex - 1) / 0.5)
				for base_dir in [contour_v, perp_v]:
					for w in [2.0, 4.0, 7.0, 11.0]:
						for side in [1.0, -1.0]:
							var moved: Vector2 = pts[vertex] + base_dir * w * float(side)
							if moved.x < 3.0 or moved.y < 3.0 or moved.x > 1021.0 or moved.y > 1021.0: continue
							if terrain.walking_depth(moved.x, moved.y) > 0.12: continue
							var trial := PackedVector2Array(pts)
							trial[vertex] = moved
							var trial_heights := heights.slice(0, k0 + 1)
							trial_heights.append_array(_sample_heights_from(terrain, trial, k0 + 1))
							var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
							var trial_ratio := float(trial_worst.ratio)
							var trial_mass := float(trial_worst.mass)
							if _repair_better(trial_ratio, trial_mass, best_ratio, best_mass):
								best_ratio = trial_ratio
								best_mass = trial_mass
								best_pts = trial
		if best_pts.is_empty():
			# Translação do segmento do ápice: move os dois vértices do
			# segmento da pior janela ao longo do contorno, reangulando
			# as duas pernas vizinhas de uma vez (pitch de hairpin).
			var at_s := _point_at_arc(pts, centre_d)
			var ps: Vector2 = at_s.point
			var gxs: float = (_ground_h(terrain, ps.x + 2.0, ps.y) - _ground_h(terrain, ps.x - 2.0, ps.y)) / 4.0
			var gzs: float = (_ground_h(terrain, ps.x, ps.y + 2.0) - _ground_h(terrain, ps.x, ps.y - 2.0)) / 4.0
			var contour_s := Vector2(-gzs, gxs).normalized() if Vector2(gxs, gzs).length() > 0.05 else Vector2(-at_s.dir.y, at_s.dir.x)
			var seg_i := int(at_s.seg)
			if seg_i >= 1 and seg_i + 1 < pts.size():
				var k0 := int(_arc_of(pts, seg_i - 1) / 0.5)
				for w in [4.0, 8.0, 14.0, 20.0]:
					for side in [1.0, -1.0]:
						var m0: Vector2 = pts[seg_i] + contour_s * w * float(side)
						var m1: Vector2 = pts[seg_i + 1] + contour_s * w * float(side)
						if m0.x < 3.0 or m0.y < 3.0 or m0.x > 1021.0 or m0.y > 1021.0: continue
						if m1.x < 3.0 or m1.y < 3.0 or m1.x > 1021.0 or m1.y > 1021.0: continue
						if terrain.walking_depth(m0.x, m0.y) > 0.12 or terrain.walking_depth(m1.x, m1.y) > 0.12: continue
						var trial := PackedVector2Array(pts)
						trial[seg_i] = m0
						trial[seg_i + 1] = m1
						var trial_heights := heights.slice(0, k0 + 1)
						trial_heights.append_array(_sample_heights_from(terrain, trial, k0 + 1))
						var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
						var trial_ratio := float(trial_worst.ratio)
						var trial_mass := float(trial_worst.mass)
						if _repair_better(trial_ratio, trial_mass, best_ratio, best_mass):
							best_ratio = trial_ratio
							best_mass = trial_mass
							best_pts = trial
		if best_pts.is_empty():
			# Substituição de seção: apaga os vértices da escadaria do A*
			# ao redor da pior janela e liga as pontas com uma travessia
			# rasa de contorno (inserir pontos não apaga os cantos velhos).
			var at_r := _point_at_arc(pts, centre_d)
			var pr: Vector2 = at_r.point
			var gxr: float = (_ground_h(terrain, pr.x + 2.0, pr.y) - _ground_h(terrain, pr.x - 2.0, pr.y)) / 4.0
			var gzr: float = (_ground_h(terrain, pr.x, pr.y + 2.0) - _ground_h(terrain, pr.x, pr.y - 2.0)) / 4.0
			var contour_r := Vector2(-gzr, gxr).normalized() if Vector2(gxr, gzr).length() > 0.05 else Vector2(-at_r.dir.y, at_r.dir.x)
			var total_len := _polyline_length(pts)
			for half_r in [5.0, 8.0]:
				var d0 := maxf(0.0, centre_d - half_r)
				var d1 := minf(total_len, centre_d + half_r)
				var a_r := _point_at_arc(pts, d0)
				var b_r := _point_at_arc(pts, d1)
				var dir_r: Vector2 = (b_r.point - a_r.point).normalized()
				var k0 := int(d0 / 0.5)
				for w in [4.0, 8.0, 12.0, 16.0]:
					for side in [1.0, -1.0]:
						var p1: Vector2 = a_r.point + contour_r * w * float(side) + dir_r * 2.5
						var p2: Vector2 = b_r.point + contour_r * w * float(side) - dir_r * 2.5
						if p1.x < 3.0 or p1.y < 3.0 or p1.x > 1021.0 or p1.y > 1021.0: continue
						if p2.x < 3.0 or p2.y < 3.0 or p2.x > 1021.0 or p2.y > 1021.0: continue
						if terrain.walking_depth(p1.x, p1.y) > 0.12 or terrain.walking_depth(p2.x, p2.y) > 0.12: continue
						var trial := PackedVector2Array()
						for i in range(int(a_r.seg) + 1):
							trial.append(pts[i])
						trial.append(a_r.point)
						trial.append(p1)
						trial.append(p2)
						trial.append(b_r.point)
						for i in range(int(b_r.seg) + 1, pts.size()):
							trial.append(pts[i])
						var trial_heights := heights.slice(0, k0 + 1)
						trial_heights.append_array(_sample_heights_from(terrain, trial, k0 + 1))
						var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
						var trial_ratio := float(trial_worst.ratio)
						var trial_mass := float(trial_worst.mass)
						if _repair_better(trial_ratio, trial_mass, best_ratio, best_mass):
							best_ratio = trial_ratio
							best_mass = trial_mass
							best_pts = trial
		if best_pts.is_empty():
			# Zigue-zague explícito na seção da pior janela.
			var sb_half := 14.0 if cap <= STREET_GRADE else 10.0
			var sb_k0 := int(maxf(0.0, centre_d - sb_half) / 0.5)
			for leg_len in [6.0, 9.0, 13.0]:
				for side0 in [1.0, -1.0]:
					for grade_factor in [0.8, 0.95]:
						var rebuilt := _switchback_section(terrain, pts, centre_d, cap, leg_len, side0, grade_factor)
						if rebuilt.size() < 2: continue
						var trial_heights := heights.slice(0, sb_k0 + 1)
						trial_heights.append_array(_sample_heights_from(terrain, rebuilt, sb_k0 + 1))
						var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
						var trial_ratio := float(trial_worst.ratio)
						var trial_mass := float(trial_worst.mass)
						if _repair_better(trial_ratio, trial_mass, best_ratio, best_mass):
							best_ratio = trial_ratio
							best_mass = trial_mass
							best_pts = rebuilt
		if best_pts.is_empty():
			# Re-roteio local da seção da pior janela (A* fino de contorno).
			# Suaviza depois: a escadaria de 1 m do A* tem pernas diagonais
			# com pitch alto; atalhos validados alongam as pernas.
			var rerouted := smooth_path(terrain, _local_reroute(terrain, pts, centre_d, cap), cap, pitch_cap)
			if rerouted.size() >= 2:
				var reroute_half := 14.0 if cap <= STREET_GRADE else 9.0
				var k0 := int(maxf(0.0, centre_d - reroute_half) / 0.5)
				var trial_heights := heights.slice(0, k0 + 1)
				trial_heights.append_array(_sample_heights_from(terrain, rerouted, k0 + 1))
				var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
				if _repair_better(float(trial_worst.ratio), float(trial_worst.mass), best_ratio, best_mass):
					best_ratio = float(trial_worst.ratio)
					best_mass = float(trial_worst.mass)
					best_pts = rerouted
		if best_pts.is_empty():
			# Par de travessia: dois pontos deslocados criam uma perna de
			# contorno de verdade (o V simples pode não bastar).
			var at_c := _point_at_arc(pts, centre_d)
			var pc: Vector2 = at_c.point
			var gx2: float = (_ground_h(terrain, pc.x + 2.0, pc.y) - _ground_h(terrain, pc.x - 2.0, pc.y)) / 4.0
			var gz2: float = (_ground_h(terrain, pc.x, pc.y + 2.0) - _ground_h(terrain, pc.x, pc.y - 2.0)) / 4.0
			var contour2 := Vector2(-gz2, gx2).normalized() if Vector2(gx2, gz2).length() > 0.05 else Vector2(-at_c.dir.y, at_c.dir.x)
			for w in [6.0, 10.0, 15.0]:
				for side in [1.0, -1.0]:
					var at1 := _point_at_arc(pts, centre_d - 2.0)
					var at2 := _point_at_arc(pts, centre_d + 2.0)
					var c1: Vector2 = at1.point + contour2 * w * float(side)
					var c2: Vector2 = at2.point + contour2 * w * float(side)
					if c1.x < 3.0 or c1.y < 3.0 or c1.x > 1021.0 or c1.y > 1021.0: continue
					if c2.x < 3.0 or c2.y < 3.0 or c2.x > 1021.0 or c2.y > 1021.0: continue
					if terrain.walking_depth(c1.x, c1.y) > 0.12 or terrain.walking_depth(c2.x, c2.y) > 0.12: continue
					var trial := PackedVector2Array(pts)
					trial.insert(int(at2.seg) + 1, c2)
					trial.insert(int(at1.seg) + 1, c1)
					var k0 := int(_arc_of(pts, int(at1.seg)) / 0.5)
					var trial_heights := heights.slice(0, k0 + 1)
					trial_heights.append_array(_sample_heights_from(terrain, trial, k0 + 1))
					var trial_worst := _worst_window(trial_heights, cap, pitch_cap)
					var trial_ratio := float(trial_worst.ratio)
					var trial_mass := float(trial_worst.mass)
					if _repair_better(trial_ratio, trial_mass, best_ratio, best_mass):
						best_ratio = trial_ratio
						best_mass = trial_mass
						best_pts = trial
		if best_pts.is_empty():
			break  # nenhum desvio local melhora: devolve o melhor esforço medido
		pts = best_pts
		switchbacks += 1
	return {"points": pts, "switchbacks": switchbacks,
		"max_grade": max_grade_along(terrain, pts), "max_pitch": max_pitch_along(terrain, pts)}

# ---------------------------------------------------------------------------
# Grades A*
# ---------------------------------------------------------------------------

static func _grid_slope(grid: SlopeGrid, cx: int, cz: int, span: int, cell_m: float) -> float:
	# Declive por diferenças centrais sobre o array de elevações
	# (mesma fórmula de terrain.slope_at, sem novas amostragens).
	var w := grid.grid_width
	var h := grid.elevations.size() / w
	var x0 := clampi(cx - span, 0, w - 1)
	var x1 := clampi(cx + span, 0, w - 1)
	var z0 := clampi(cz - span, 0, h - 1)
	var z1 := clampi(cz + span, 0, h - 1)
	var gx := (grid.elevations[cz * w + x1] - grid.elevations[cz * w + x0]) / (float(x1 - x0) * cell_m)
	var gz := (grid.elevations[z1 * w + cx] - grid.elevations[z0 * w + cx]) / (float(z1 - z0) * cell_m)
	return sqrt(gx * gx + gz * gz)

static func _village_grid(terrain, center: Vector2, cap: float = STREET_GRADE) -> SlopeGrid:
	var grid := SlopeGrid.new()
	grid.cap = cap
	grid.cell_size = Vector2(1.0, 1.0)
	var lo := Vector2i(floori(center.x - VILLAGE_RADIUS), floori(center.y - VILLAGE_RADIUS))
	var size := int(VILLAGE_RADIUS * 2.0) + 1
	grid.region = Rect2i(lo, Vector2i(size, size))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.origin = lo
	grid.grid_width = size
	grid.elevations.resize(size * size)
	grid.weights.resize(size * size)
	grid.weights.fill(1.0)
	for cz in range(size):
		for cx in range(size):
			grid.elevations[cz * size + cx] = _ground_h(terrain, lo.x + cx + 0.5, lo.y + cz + 0.5)
	for cz in range(size):
		for cx in range(size):
			var p := Vector2(lo.x + cx + 0.5, lo.y + cz + 0.5)
			# Só parede real bloqueia (declive >2,75): declive alto é
			# atravessável em contorno; o custo de grade + reparo cuidam.
			# walking_depth: o tabuleiro da ponte é caminhável. O canal do
			# rio bloqueia para ruas (a travessia é da rota externa), salvo
			# onde há tabuleiro de ponte.
			var blocked: bool = terrain.walking_depth(p.x, p.y) > 0.12 or _grid_slope(grid, cx, cz, 2, 1.0) > 2.75 or (terrain.channel_distance(p.x, p.y).y < 6.0 and terrain.bridge_height(p.x, p.y) == -INF)
			grid.set_point_solid(Vector2i(lo.x + cx, lo.y + cz), blocked)
	return grid

static func _route_grid(terrain, street_segments: Array) -> SlopeGrid:
	var grid := SlopeGrid.new()
	grid.cap = WALK_GRADE
	grid.cell_size = Vector2(2.0, 2.0)
	grid.region = Rect2i(0, 0, 512, 512)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.origin = Vector2i.ZERO
	grid.grid_width = 512
	grid.elevations.resize(512 * 512)
	grid.weights.resize(512 * 512)
	grid.weights.fill(1.0)
	for cz in range(512):
		for cx in range(512):
			var p := Vector2(cx * 2.0 + 1.0, cz * 2.0 + 1.0)
			var h: float = terrain.height(p.x, p.y)
			h = maxf(h, float(terrain.bridge_height(p.x, p.y)))
			grid.elevations[cz * 512 + cx] = h
	for cz in range(512):
		for cx in range(512):
			var p := Vector2(cx * 2.0 + 1.0, cz * 2.0 + 1.0)
			var depth: float = terrain.walking_depth(p.x, p.y)
			var blocked: bool = depth > 0.35 or _grid_slope(grid, cx, cz, 1, 2.0) > 2.75  # idem: só parede real
			grid.set_point_solid(Vector2i(cx, cz), blocked)
			if depth > 0.05:
				grid.weights[cz * 512 + cx] = 2.5
	# Ruas da vila atraem as rotas (a rota sai pela rua, não pelo mato).
	for seg in street_segments:
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var steps := maxi(1, int(a.distance_to(b) / 1.0))
		for s in range(steps + 1):
			var p := a.lerp(b, float(s) / steps)
			var cell := Vector2i(clampi(floori(p.x / 2.0), 0, 511), clampi(floori(p.y / 2.0), 0, 511))
			grid.weights[cell.y * 512 + cell.x] = 0.55
	return grid

static func _astar(grid: SlopeGrid, from: Vector2, to: Vector2, cell_m: float) -> PackedVector2Array:
	var origin := Vector2i(floori(from.x / cell_m), floori(from.y / cell_m))
	var finish := Vector2i(floori(to.x / cell_m), floori(to.y / cell_m))
	if not grid.region.has_point(origin) or not grid.region.has_point(finish):
		return PackedVector2Array()
	if grid.is_point_solid(origin):
		origin = _nearest_open(grid, origin)
	if grid.is_point_solid(finish):
		finish = _nearest_open(grid, finish)
	if origin.x < 0 or finish.x < 0:
		return PackedVector2Array()
	var cells := grid.get_id_path(origin, finish, true)
	var out := PackedVector2Array()
	out.append(from)
	for cell in cells:
		out.append((Vector2(cell) + Vector2(0.5, 0.5)) * cell_m)
	# Só anexa o alvo se o A* realmente chegou: caminho parcial + reta
	# até o alvo cruzaria mar/penhasco (foi o defeito da rota do Marco).
	if not cells.is_empty() and cells[cells.size() - 1] == finish:
		out.append(to)
	return out

static func _reachable_cells(grid: SlopeGrid, from: Vector2, cell_m: float) -> PackedByteArray:
	# BFS sobre células abertas: onde dá para chegar a pé a partir da praça.
	var w := grid.grid_width
	var h := grid.elevations.size() / w
	var seen := PackedByteArray()
	seen.resize(w * h)
	var start := Vector2i(floori(from.x / cell_m), floori(from.y / cell_m)) - grid.origin
	if start.x < 0 or start.y < 0 or start.x >= w or start.y >= h:
		return seen
	if grid.is_point_solid(start + grid.origin):
		start = _nearest_open(grid, start + grid.origin) - grid.origin
		if start.x < 0: return seen
	var queue: Array[Vector2i] = [start]
	seen[start.y * w + start.x] = 1
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h: continue
			if seen[q.y * w + q.x] == 1: continue
			if grid.is_point_solid(q + grid.origin): continue
			seen[q.y * w + q.x] = 1
			queue.append(q)
	return seen

static func _nearest_open(grid: SlopeGrid, cell: Vector2i) -> Vector2i:
	for ring in range(1, 16):
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring: continue
				var c := cell + Vector2i(dx, dz)
				if grid.region.has_point(c) and not grid.is_point_solid(c):
					return c
	return Vector2i(-1, -1)

static func _route_between(terrain, grid: SlopeGrid, from: Vector2, to: Vector2, cap: float, cell_m: float) -> Dictionary:
	var pitch_cap := 0.40 if cap <= STREET_GRADE else 0.60
	var raw := _astar(grid, from, to, cell_m)
	if raw.size() < 2:
		return {"points": PackedVector2Array(), "switchbacks": 0, "max_grade": 0.0, "max_pitch": 0.0, "length": 0.0}
	var smooth := smooth_path(terrain, raw, cap, pitch_cap)
	var repaired := repair_grades(terrain, smooth, cap, pitch_cap)
	# O reparo pode travar num estado que uma segunda passada (com
	# subdivisão nova) destrava; repete enquanto a pior razão cai.
	for round in range(2):
		var ratio := maxf(float(repaired.max_grade) / cap, float(repaired.max_pitch) / pitch_cap)
		if ratio <= 1.0: break
		var again := repair_grades(terrain, repaired.points, cap, pitch_cap)
		var again_ratio := maxf(float(again.max_grade) / cap, float(again.max_pitch) / pitch_cap)
		if again_ratio >= ratio - 0.001: break
		repaired = again
	var pts: PackedVector2Array = repaired.points
	var length := 0.0
	for i in range(pts.size() - 1):
		length += pts[i].distance_to(pts[i + 1])
	return {"points": pts, "switchbacks": int(repaired.switchbacks),
		"max_grade": float(repaired.max_grade), "max_pitch": float(repaired.max_pitch), "length": length}

# ---------------------------------------------------------------------------
# Plano do assentamento
# ---------------------------------------------------------------------------

static func _find_plaza(terrain, center: Vector2) -> Vector2:
	var best := center
	var best_score := INF
	for zi in range(-28, 29, 2):
		for xi in range(-28, 29, 2):
			var p := center + Vector2(xi, zi)
			var max_slope := 0.0
			var low := INF
			var high := -INF
			var dry := true
			for dz in range(-8, 9, 2):
				for dx in range(-8, 9, 2):
					var q := p + Vector2(dx, dz)
					if terrain.depth(q.x, q.y) > 0.05: dry = false
					max_slope = maxf(max_slope, terrain.slope_at(q.x, q.y))
					var h: float = terrain.height(q.x, q.y)
					low = minf(low, h)
					high = maxf(high, h)
			if not dry: continue
			var score := max_slope * 2.0 + (high - low) * 0.15 + p.distance_to(center) * 0.01
			if score < best_score:
				best_score = score
				best = p
	return best

static func _adjust_anchor(terrain, anchor: Vector2, from: Vector2) -> Vector2:
	# Âncora de saída da vila: fica no lado da vila do bench (declive
	# baixo), nunca atravessando o canal do rio — a rua termina na
	# borda do assentamento e a rota externa cruza pela ponte/vau.
	for slope_cap in [0.40, 0.65, INF]:
		var best := anchor
		var best_score := INF
		for dz in range(-12, 13, 3):
			for dx in range(-12, 13, 3):
				var p := anchor + Vector2(dx, dz)
				if p.x < 6.0 or p.y < 6.0 or p.x > 1018.0 or p.y > 1018.0: continue
				if terrain.depth(p.x, p.y) > 0.12: continue
				var slope: float = terrain.slope_at(p.x, p.y)
				if slope > slope_cap: continue
				if _line_crosses_channel(terrain, from, p): continue
				var score: float = slope * 2.0 + p.distance_to(anchor) * 0.02
				if score < best_score:
					best_score = score
					best = p
		if best_score < INF:
			return best
	return anchor

static func _line_crosses_channel(terrain, a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1, int(a.distance_to(b) / 2.0))
	for s in range(steps + 1):
		var p := a.lerp(b, float(s) / steps)
		if terrain.channel_distance(p.x, p.y).y < 7.0:
			return true
		if terrain.depth(p.x, p.y) > 0.12:
			return true
	return false

static func _point_at_arclength(points: PackedVector2Array, from: Vector2, dist: float) -> Vector2:
	# Ponto da polilinha a `dist` metros de `from` seguindo a ordem dos pontos.
	var acc := 0.0
	var started := false
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		if not started:
			if a.distance_to(from) < 1.5:
				started = true
			else:
				continue
		var seg := a.distance_to(b)
		if acc + seg >= dist:
			return a.lerp(b, (dist - acc) / maxf(seg, 0.001))
		acc += seg
	return points[points.size() - 1]

static func plan(terrain, center: Vector2, seed_value: int) -> Dictionary:
	var grid := _village_grid(terrain, center)
	var plaza := _find_plaza(terrain, center)
	# Eixo principal: o que atravessa a praça com menor custo de declive.
	# Pré-pontuação barata por amostragem da reta; roteia só os 4 melhores.
	var axis_candidates: Array = []
	for k in range(8):
		var ang := float(k) * PI / 8.0
		var dir := Vector2(cos(ang), sin(ang))
		var score := 0.0
		for side in [1.0, -1.0]:
			var worst := 0.0
			var prev: float = terrain.height(plaza.x, plaza.y)
			for s in range(1, 21):
				var p: Vector2 = plaza + dir * float(side) * float(s) * 2.0
				var h: float = terrain.height(p.x, p.y)
				worst = maxf(worst, absf(h - prev) / 2.0)
				if terrain.depth(p.x, p.y) > 0.12: worst = maxf(worst, 2.0)
				prev = h
			score += worst
		axis_candidates.append({"ang": ang, "score": score})
	axis_candidates.sort_custom(func(x, y): return float(x.score) < float(y.score))
	var best_axis := 0.0
	var best_cost := INF
	var best_main := PackedVector2Array()
	var best_exits: Array = []
	for candidate in axis_candidates.slice(0, 4):
		var ang: float = candidate.ang
		var dir := Vector2(cos(ang), sin(ang))
		var a_plus := _adjust_anchor(terrain, plaza + dir * 40.0, plaza)
		var a_minus := _adjust_anchor(terrain, plaza - dir * 40.0, plaza)
		var r_plus := _route_between(terrain, grid, plaza, a_plus, STREET_GRADE, 1.0)
		var r_minus := _route_between(terrain, grid, plaza, a_minus, STREET_GRADE, 1.0)
		if r_plus.points.is_empty() or r_minus.points.is_empty(): continue
		var cost := float(r_plus.length) + float(r_minus.length) + 200.0 * (float(r_plus.max_grade) + float(r_minus.max_grade))
		if cost < best_cost:
			best_cost = cost
			best_axis = ang
			var merged := PackedVector2Array()
			var minus_pts: PackedVector2Array = r_minus.points
			for i in range(minus_pts.size() - 1, -1, -1):
				merged.append(minus_pts[i])
			var plus_pts: PackedVector2Array = r_plus.points
			for i in range(1, plus_pts.size()):
				merged.append(plus_pts[i])
			best_main = merged
			best_exits = [a_minus, a_plus]
	var main_dir := Vector2(cos(best_axis), sin(best_axis))
	var cross_dir := Vector2(-main_dir.y, main_dir.x)
	var c_plus := _adjust_anchor(terrain, plaza + cross_dir * 30.0, plaza)
	var c_minus := _adjust_anchor(terrain, plaza - cross_dir * 30.0, plaza)
	var cross_plus := _route_between(terrain, grid, plaza, c_plus, STREET_GRADE, 1.0)
	var cross_minus := _route_between(terrain, grid, plaza, c_minus, STREET_GRADE, 1.0)
	var cross := PackedVector2Array()
	if not cross_minus.points.is_empty() and not cross_plus.points.is_empty():
		var mp: PackedVector2Array = cross_minus.points
		for i in range(mp.size() - 1, -1, -1):
			cross.append(mp[i])
		var pp: PackedVector2Array = cross_plus.points
		for i in range(1, pp.size()):
			cross.append(pp[i])
	var streets: Array = []
	if best_main.size() > 1: streets.append(best_main)
	if cross.size() > 1: streets.append(cross)
	# Anel: liga os quatro braços a ~20 m da praça (quarteirão ao redor).
	var ring_points: Array = []
	if best_main.size() > 1 and cross.size() > 1:
		var m_plus := _point_at_arclength(best_main, plaza, 20.0)
		var m_minus := _point_at_arclength(_reversed(best_main), plaza, 20.0)
		var c_p := _point_at_arclength(cross, plaza, 20.0)
		var c_m := _point_at_arclength(_reversed(cross), plaza, 20.0)
		ring_points = [m_plus, c_p, m_minus, c_m]
		for i in range(4):
			var r := _route_between(terrain, grid, ring_points[i], ring_points[(i + 1) % 4], STREET_GRADE, 1.0)
			if r.points.size() > 1:
				streets.append(r.points)
	var exits: Array = []
	exits.append_array(best_exits)
	exits.append(c_minus)
	exits.append(c_plus)
	# Lotes ao longo das ruas.
	var lots := _plan_lots(terrain, grid, plaza, best_axis, streets)
	# Serviços junto à praça/ruas (não mais offsets fixos no vazio).
	var services := _plan_services(terrain, plaza, main_dir, cross_dir, streets, lots)
	# Trilha do campo: o campo liga à rua mais próxima (a comida anda
	# casa->campo->rua por trilha, não pelo mato).
	var field_trail := PackedVector2Array()
	var field_point: Vector2 = services.get("field", plaza)
	var nearest_street := Vector2.INF
	var nearest_d := INF
	for line in streets:
		var pts: PackedVector2Array = line
		for i in range(pts.size() - 1):
			var near := Geometry2D.get_closest_point_to_segment(field_point, pts[i], pts[i + 1])
			var d := field_point.distance_to(near)
			if d < nearest_d:
				nearest_d = d
				nearest_street = near
	if nearest_street != Vector2.INF:
		var trail := _spur_route(terrain, grid, field_point, nearest_street)
		field_trail = trail.points
	# Rotas externas (POIs + 2ª vila).
	var street_segments := _street_segments(streets)
	var routes := _plan_routes(terrain, plaza, seed_value, street_segments)
	var segments: Array = []
	segments.append_array(street_segments)
	for route in routes:
		segments.append_array(_segments_of([route.points], "route"))
	for lot in lots.all:
		segments.append_array(_segments_of([lot.spur], "spur"))
	if field_trail.size() > 1:
		segments.append_array(_segments_of([field_trail], "spur"))
	var stats := _plan_stats(terrain, center, streets, routes)
	return {
		"plaza_center": plaza,
		"plaza_half": PLAZA_HALF,
		"plaza_yaw": best_axis,
		"streets": streets,
		"lots": lots.initial,
		"reserve_lots": lots.reserve,
		"services": services,
		"field_trail": field_trail,
		"exits": exits,
		"routes": routes,
		"segments": segments,
		"stats": stats,
		"_grid": grid,
	}

static func _reversed(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(points.size() - 1, -1, -1):
		out.append(points[i])
	return out

static func _segments_of(polylines: Array, kind: String) -> Array:
	var out: Array = []
	for line in polylines:
		var pts: PackedVector2Array = line
		for i in range(pts.size() - 1):
			out.append({"a": pts[i], "b": pts[i + 1], "kind": kind})
	return out

static func _street_segments(streets: Array) -> Array:
	# Hierarquia legível por material: eixo principal + transversal são
	# ruas de pedra ("street"); o anel é viela de terra ("lane").
	var out: Array = []
	for i in range(streets.size()):
		out.append_array(_segments_of([streets[i]], "street" if i < 2 else "lane"))
	return out

static func _plan_lots(terrain, grid: SlopeGrid, plaza: Vector2, plaza_yaw: float, streets: Array) -> Dictionary:
	var candidates: Array = []
	var street_segments := _segments_of(streets, "street")
	for line in streets:
		var pts: PackedVector2Array = line
		var acc := 0.0
		for i in range(pts.size() - 1):
			var a := pts[i]
			var b := pts[i + 1]
			var seg_len := a.distance_to(b)
			var dir := (b - a) / maxf(seg_len, 0.001)
			var normal := Vector2(-dir.y, dir.x)
			var steps := maxi(1, int(seg_len / 1.5))
			for s in range(steps):
				var p := a.lerp(b, float(s) / steps)
				acc += seg_len / steps
				for side in [1.0, -1.0]:
					var front_dir: Vector2 = -normal * float(side)
					var lot_center: Vector2 = p + normal * float(side) * (1.7 + LOT_SIZE.y * 0.5 + 1.6)
					var yaw := atan2(front_dir.x, front_dir.y)
					var lot := _validate_lot(terrain, grid, plaza, plaza_yaw, street_segments, p, lot_center, yaw)
					if not lot.is_empty():
						candidates.append(lot)
	# Anel comercial da praça: lotes de frente para a praça (a frente
	# abre para o centro social; o degrau da porta cai na praça).
	var main_dir := Vector2(cos(plaza_yaw), sin(plaza_yaw))
	var cross_dir := Vector2(-main_dir.y, main_dir.x)
	var service_points := [
		plaza + cross_dir * (PLAZA_HALF + 1.6),
		plaza - cross_dir * (PLAZA_HALF + 1.6),
		plaza + main_dir * 13.0 + cross_dir * 3.4,
	]
	for side_normal in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var tangent := Vector2(-side_normal.y, side_normal.x)
		for t in [-7.5, -5.0, -2.5, 0.0, 2.5, 5.0, 7.5]:
			var local_centre: Vector2 = side_normal * (PLAZA_HALF + 3.25) + tangent * float(t)
			var lot_center: Vector2 = plaza + local_centre.rotated(-plaza_yaw)
			var near_service := false
			for sp in service_points:
				if lot_center.distance_to(sp) < 4.5:
					near_service = true
					break
			if near_service: continue
			var front_dir: Vector2 = (-side_normal).rotated(-plaza_yaw)
			var yaw := atan2(front_dir.x, front_dir.y)
			var edge_point: Vector2 = plaza + (side_normal * PLAZA_HALF + tangent * float(t)).rotated(-plaza_yaw)
			var lot := _validate_lot(terrain, grid, plaza, plaza_yaw, street_segments, edge_point, lot_center, yaw)
			if not lot.is_empty():
				candidates.append(lot)
	candidates.sort_custom(func(x, y): return float(x.score) < float(y.score))
	var picked: Array = []
	for lot in candidates:
		var spaced := true
		for other in picked:
			# 6,5 m: pegada máx. 4,8 m + beco de 1,7 m entre casas;
			# mesmo limiar que a realocação de coerência usa (_free_lot).
			if Vector2(lot.pos).distance_to(Vector2(other.pos)) < 6.5:
				spaced = false
				break
		if spaced:
			picked.append(lot)
	var initial: Array = []
	var reserve: Array = []
	for i in range(picked.size()):
		if i < 6: initial.append(picked[i])
		elif i < 16: reserve.append(picked[i])
	return {"initial": initial, "reserve": reserve, "all": picked}

static func _spur_route(terrain, grid: SlopeGrid, doorstep: Vector2, street_point: Vector2) -> Dictionary:
	# Spur curto: a reta porta->rua quase sempre basta no bench; A* só
	# quando a reta viola grade/declive/água (mesmos critérios de aceite).
	if _segment_ok(terrain, doorstep, street_point, WALK_GRADE, 0.60):
		var pts := PackedVector2Array([doorstep, street_point])
		return {"points": pts, "max_grade": max_grade_along(terrain, pts), "max_pitch": max_pitch_along(terrain, pts)}
	return _route_between(terrain, grid, doorstep, street_point, WALK_GRADE, 1.0)

static func _to_lot_local(basis: Basis, lot_center: Vector2, p: Vector2) -> Vector2:
	var local := basis.inverse() * Vector3(p.x - lot_center.x, 0, p.y - lot_center.y)
	return Vector2(local.x, local.z)

static func _validate_lot(terrain, grid: SlopeGrid, plaza: Vector2, plaza_yaw: float, street_segments: Array, street_point: Vector2, lot_center: Vector2, yaw: float) -> Dictionary:
	# Fora da praça e do seu avental.
	var local := (lot_center - plaza).rotated(plaza_yaw)
	if maxf(absf(local.x), absf(local.y)) < PLAZA_HALF + 3.2: return {}
	if terrain.depth(lot_center.x, lot_center.y) > 0.05: return {}
	if terrain.slope_at(lot_center.x, lot_center.y) > 0.65: return {}
	if not terrain.lot_viable(Vector3(lot_center.x, 0, lot_center.y), yaw, LOT_SIZE): return {}
	# Pegada seca e com desnível que a fundação resolve (mesma amostragem
	# de house_violation, com margem: 2,2 m contra o limite de 2,6 m).
	# O declive no centro sozinho rejeitava lotes bons cuja pegada, na
	# orientação da rua, tem desnível pequeno.
	var lot_basis := Basis(Vector3.UP, yaw)
	var low := INF
	var high := -INF
	for j in range(-2, 3):
		for i in range(-2, 3):
			var off := lot_basis * Vector3(float(i) * LOT_SIZE.x / 4.0, 0, float(j) * LOT_SIZE.y / 4.0)
			var p := lot_center + Vector2(off.x, off.z)
			if terrain.depth(p.x, p.y) > 0.08: return {}
			var h: float = terrain.height(p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
	if high - low > 2.2: return {}
	# Pegada não pode invadir rua nenhuma (jardim da frente >= 1,2 m):
	# testa o retângulo da pegada expandido contra cada segmento de rua
	# (só cantos deixava a rua atravessar o meio da casa).
	var basis := Basis(Vector3.UP, yaw)
	var hx := LOT_SIZE.x * 0.5 + 1.2
	var hz := LOT_SIZE.y * 0.5 + 1.2
	var rect := [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
	for seg in street_segments:
		var la := _to_lot_local(basis, lot_center, seg.a)
		var lb := _to_lot_local(basis, lot_center, seg.b)
		if absf(la.x) <= hx and absf(la.y) <= hz: return {}
		if absf(lb.x) <= hx and absf(lb.y) <= hz: return {}
		for e in range(4):
			if Geometry2D.segment_intersects_segment(la, lb, rect[e], rect[(e + 1) % 4]) != null:
				return {}
	# Frente: degrau da porta -> rua, caminhável.
	var front_dir := Vector2(sin(yaw), cos(yaw))
	var doorstep := lot_center + front_dir * (LOT_SIZE.y * 0.5 + 1.85)
	var spur := _spur_route(terrain, grid, doorstep, street_point)
	if spur.points.is_empty() or float(spur.max_grade) > WALK_GRADE + 0.02 or float(spur.get("max_pitch", 0.0)) > 0.62: return {}
	var score: float = lot_center.distance_to(plaza) + terrain.slope_at(lot_center.x, lot_center.y) * 8.0
	return {"pos": lot_center, "yaw": yaw, "front": doorstep, "street_point": street_point, "spur": spur.points, "score": score}

static func _plan_services(terrain, plaza: Vector2, main_dir: Vector2, cross_dir: Vector2, streets: Array, lots: Dictionary) -> Dictionary:
	var depot := plaza + cross_dir * (PLAZA_HALF + 1.6)
	var granary := plaza - cross_dir * (PLAZA_HALF + 1.6)
	var mill := plaza + main_dir * 13.0 + cross_dir * 3.4
	# Campo: chão gentil e seco fora das ruas, preferindo o lado norte.
	var field := plaza - cross_dir * 26.0
	var best_score := INF
	var street_segments := _segments_of(streets, "street")
	for ring in range(24, 40, 2):
		for k in range(24):
			var ang := float(k) * TAU / 24.0
			var p := plaza + Vector2(cos(ang), sin(ang)) * float(ring)
			if terrain.depth(p.x, p.y) > 0.05: continue
			var slope: float = terrain.slope_at(p.x, p.y)
			if slope > 0.22: continue
			var clear := true
			for seg in street_segments:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg.a, seg.b)) < 4.0:
					clear = false
					break
			if not clear: continue
			for lot in lots.all:
				if p.distance_to(Vector2(lot.pos)) < 6.0:
					clear = false
					break
			if not clear: continue
			var score: float = slope + float(ring) * 0.01 + (0.0 if Vector2(cos(ang), sin(ang)).dot(-cross_dir) > 0.3 else 0.5)
			if score < best_score:
				best_score = score
				field = p
	return {"depot": depot, "mill": mill, "granary": granary, "field": field}

static func _dry_target(terrain, point: Vector2, grid: SlopeGrid = null, reachable: PackedByteArray = PackedByteArray()) -> Vector2:
	# Ponto seco, alcançável a pé e perto do POI: célula aberta na grade
	# de rotas E no conjunto alcançável a partir da praça (um promontório
	# cercado de mar ganha rota até a margem alcançável mais próxima).
	var fallback := point.clamp(Vector2(10, 10), Vector2(1014, 1014))
	var fallback_penalty := INF
	for ring in [0.0, 8.0, 16.0, 26.0, 38.0, 52.0, 68.0, 86.0, 110.0, 140.0]:
		var steps := 1 if ring == 0.0 else 16
		for i in steps:
			var candidate: Vector2 = point + Vector2.from_angle(float(i) * TAU / float(steps)) * float(ring)
			if candidate.x < 8.0 or candidate.y < 8.0 or candidate.x > 1016.0 or candidate.y > 1016.0: continue
			var cell := Vector2i(clampi(floori(candidate.x / 2.0), 0, 511), clampi(floori(candidate.y / 2.0), 0, 511))
			var cell_open := true
			var cell_reachable := true
			if grid != null:
				cell_open = not grid.is_point_solid(cell)
				if not reachable.is_empty():
					cell_reachable = reachable[cell.y * 512 + cell.x] == 1
			var penalty: float = terrain.depth(candidate.x, candidate.y) * 8.0 + terrain.slope_at(candidate.x, candidate.y) + float(ring) * 0.005
			if not cell_open or not cell_reachable:
				penalty += 100.0
			if penalty < fallback_penalty:
				fallback_penalty = penalty
				fallback = candidate
			if terrain.depth(candidate.x, candidate.y) > 0.12 or terrain.slope_at(candidate.x, candidate.y) > 0.6: continue
			if not cell_open or not cell_reachable: continue
			return candidate
	return fallback

static func _plan_routes(terrain, plaza: Vector2, seed_value: int, street_segments: Array) -> Array:
	var grid := _route_grid(terrain, street_segments)
	var reachable := _reachable_cells(grid, plaza, 2.0)
	var routes: Array = []
	var targets: Array = []
	for poi in Zones.POIS:
		targets.append({"name": String(poi["name"]), "point": _dry_target(terrain, Zones.poi_point(poi, seed_value), grid, reachable)})
	targets.append({"name": "Vila da Floresta", "point": _dry_target(terrain, Regions.second_village_center(), grid, reachable)})
	for target in targets:
		var r := _route_between(terrain, grid, plaza, target.point, WALK_GRADE, 2.0)
		r["name"] = target.name
		r["target"] = target.point
		routes.append(r)
	return routes

static func _plan_stats(terrain, center: Vector2, streets: Array, routes: Array) -> Dictionary:
	var slopes: Array[float] = []
	var buildable := 0
	var total := 0
	for zi in range(-60, 61, 2):
		for xi in range(-60, 61, 2):
			var p := center + Vector2(xi, zi)
			if p.distance_to(center) > 60.0: continue
			total += 1
			var s: float = terrain.slope_at(p.x, p.y)
			slopes.append(s)
			if terrain.depth(p.x, p.y) < 0.05 and s <= BUILD_SLOPE: buildable += 1
	slopes.sort()
	var street_worst := 0.0
	var street_pitch := 0.0
	var street_length := 0.0
	for line in streets:
		street_worst = maxf(street_worst, max_grade_along(terrain, line))
		street_pitch = maxf(street_pitch, max_pitch_along(terrain, line))
		var pts: PackedVector2Array = line
		for i in range(pts.size() - 1):
			street_length += pts[i].distance_to(pts[i + 1])
	return {
		"slope_p50": slopes[slopes.size() / 2] if not slopes.is_empty() else 0.0,
		"slope_p90": slopes[int(slopes.size() * 0.9)] if not slopes.is_empty() else 0.0,
		"slope_max": slopes[slopes.size() - 1] if not slopes.is_empty() else 0.0,
		"buildable_pct": 100.0 * float(buildable) / maxf(1.0, float(total)),
		"buildable_m2": float(buildable) * 4.0,
		"street_max_grade": street_worst,
		"street_max_pitch": street_pitch,
		"street_length": street_length,
	}

# ---------------------------------------------------------------------------
# Spurs, cercas e coerência
# ---------------------------------------------------------------------------

static func spurs_for(terrain, plan: Dictionary, houses: Array) -> Dictionary:
	var grid: SlopeGrid = plan.get("_grid")
	var street_segments := _segments_of(plan.get("streets", []), "street")
	var segments: Array = []
	var bad: Array = []
	for idx in range(houses.size()):
		var house: Node3D = houses[idx]
		var door := Geo.doorstep(house)
		var door2 := Vector2(door.x, door.z)
		var best_point := Vector2.INF
		var best_dist := INF
		for seg in street_segments:
			var near := Geometry2D.get_closest_point_to_segment(door2, seg.a, seg.b)
			var d := door2.distance_to(near)
			if d < best_dist:
				best_dist = d
				best_point = near
		if best_point == Vector2.INF:
			bad.append(idx)
			continue
		var spur := _spur_route(terrain, grid, door2, best_point)
		if spur.points.is_empty() or float(spur.max_grade) > WALK_GRADE + 0.02 or float(spur.get("max_pitch", 0.0)) > 0.62:
			bad.append(idx)
			continue
		segments.append_array(_segments_of([spur.points], "spur"))
	return {"segments": segments, "bad": bad}

static func house_violation(terrain, house: Node3D) -> String:
	var size: Vector2 = house.get_meta("footprint", LOT_SIZE)
	var basis := Basis(Vector3.UP, house.rotation.y)
	var low := INF
	var high := -INF
	for j in range(-2, 3):
		for i in range(-2, 3):
			var off := basis * Vector3(float(i) * size.x / 4.0, 0, float(j) * size.y / 4.0)
			var p := Vector2(house.position.x + off.x, house.position.z + off.z)
			var h: float = terrain.height(p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
			if terrain.depth(p.x, p.y) > 0.08: return "agua"
	if high - low > 2.6: return "declive"
	return ""

static func reachable_fronts(terrain, plan: Dictionary, houses: Array) -> Dictionary:
	# Flood fill 0,5 m sobre a rede (rua+spur+praça): toda porta alcançável.
	var center: Vector2 = plan.get("plaza_center", Vector2.ZERO)
	var half := 62.0
	var cell := 0.5
	var n := int(half * 2.0 / cell) + 1
	var walkable := PackedByteArray()
	walkable.resize(n * n)
	for j in range(n):
		for i in range(n):
			var p := center + Vector2(float(i) * cell - half, float(j) * cell - half)
			var ok: bool = terrain.segment_distance(p.x, p.y, ["street", "lane", "spur"]) <= 1.7 or terrain.plaza_outside(p.x, p.y) <= 0.4
			walkable[j * n + i] = 1 if ok else 0
	var seen := PackedByteArray()
	seen.resize(n * n)
	var start := Vector2i(n / 2, n / 2)
	var queue: Array[Vector2i] = [start]
	seen[start.y * n + start.x] = 1
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n: continue
			if seen[q.y * n + q.x] == 1 or walkable[q.y * n + q.x] == 0: continue
			seen[q.y * n + q.x] = 1
			queue.append(q)
	var unreachable: Array = []
	for idx in range(houses.size()):
		var door := Geo.doorstep(houses[idx])
		var ci := int((door.x - center.x + half) / cell)
		var cj := int((door.z - center.y + half) / cell)
		var reached := false
		for dj in range(-2, 3):
			for di in range(-2, 3):
				var q := Vector2i(ci + di, cj + dj)
				if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and seen[q.y * n + q.x] == 1:
					reached = true
		if not reached:
			unreachable.append(idx)
	return {"ok": unreachable.is_empty(), "unreachable": unreachable}

static func build_fences(terrain, plan: Dictionary, houses: Array) -> Dictionary:
	var center: Vector2 = plan.get("plaza_center", Vector2.ZERO)
	var half := 72
	var n := half * 2 + 1
	var hazard := PackedByteArray()
	hazard.resize(n * n)
	var exposed := PackedByteArray()
	exposed.resize(n * n)
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in range(n):
		for i in range(n):
			var p := center + Vector2(float(i - half), float(j - half))
			heights[j * n + i] = terrain.height(p.x, p.y)
	for j in range(n):
		for i in range(n):
			var p := center + Vector2(float(i - half), float(j - half))
			var drop := 0.0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(i + d.x, j + d.y)
				if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n: continue
				drop = maxf(drop, heights[j * n + i] - heights[q.y * n + q.x])
			if terrain.slope_at(p.x, p.y) > CLIFF_SLOPE or drop > 1.15:
				hazard[j * n + i] = 1
	# Exposição: até 3,2 m de casas, praça, ruas, spurs e rotas.
	var mark_disc := func(p: Vector2) -> void:
		var ci := int(round(p.x - center.x)) + half
		var cj := int(round(p.y - center.y)) + half
		for dj in range(-3, 4):
			for di in range(-3, 4):
				var q := Vector2i(ci + di, cj + dj)
				if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n: continue
				if Vector2(di, dj).length() <= 3.2:
					exposed[q.y * n + q.x] = 1
	for seg in plan.get("segments", []):
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		if a.distance_to(center) > 76.0 and b.distance_to(center) > 76.0: continue
		var steps := maxi(1, int(a.distance_to(b) / 0.5))
		for s in range(steps + 1):
			mark_disc.call(a.lerp(b, float(s) / steps))
	for house in houses:
		var size: Vector2 = house.get_meta("footprint", LOT_SIZE)
		var basis := Basis(Vector3.UP, house.rotation.y)
		for j in range(-4, 5):
			for i in range(-4, 5):
				var off := basis * Vector3(float(i) * (size.x + 6.4) / 8.0, 0, float(j) * (size.y + 6.4) / 8.0)
				mark_disc.call(Vector2(house.position.x + off.x, house.position.z + off.z))
	for j in range(-10, 11):
		for i in range(-10, 11):
			var p := center + Vector2(i, j).rotated(float(plan.get("plaza_yaw", 0.0)))
			if terrain.plaza_outside(p.x, p.y) <= 3.2:
				mark_disc.call(p)
	# Arestas: célula de risco vizinha de célula segura exposta.
	var h_edges: Dictionary = {}  # linha y (inteiro) -> Array de [x0,x1]
	var v_edges: Dictionary = {}
	var boundary: Array = []
	for j in range(n):
		for i in range(n):
			if hazard[j * n + i] == 0: continue
			var p := center + Vector2(float(i - half), float(j - half))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(i + d.x, j + d.y)
				if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n: continue
				if hazard[q.y * n + q.x] == 1 or exposed[q.y * n + q.x] == 0: continue
				var mid := p + Vector2(d) * 0.5
				boundary.append(mid)
				if d.x != 0:
					var line := int(round(mid.x - center.x)) + half
					if not v_edges.has(line): v_edges[line] = []
					v_edges[line].append(int(round(mid.y - center.y)) + half)
				else:
					var line := int(round(mid.y - center.y)) + half
					if not h_edges.has(line): h_edges[line] = []
					h_edges[line].append(int(round(mid.x - center.x)) + half)
	var segments: Array = []
	var metres := 0.0
	for line in h_edges:
		var xs: Array = h_edges[line]
		xs.sort()
		var start := int(xs[0])
		var prev := int(xs[0])
		for k in range(1, xs.size() + 1):
			if k == xs.size() or int(xs[k]) > prev + 1:
				var a := center + Vector2(float(start - half) - 0.5, float(int(line) - half))
				var b := center + Vector2(float(prev - half) + 0.5, float(int(line) - half))
				segments.append({"a": a, "b": b, "kind": "fence"})
				metres += a.distance_to(b)
				if k < xs.size():
					start = int(xs[k])
					prev = int(xs[k])
			else:
				prev = int(xs[k])
	for line in v_edges:
		var ys: Array = v_edges[line]
		ys.sort()
		var start := int(ys[0])
		var prev := int(ys[0])
		for k in range(1, ys.size() + 1):
			if k == ys.size() or int(ys[k]) > prev + 1:
				var a := center + Vector2(float(int(line) - half), float(start - half) - 0.5)
				var b := center + Vector2(float(int(line) - half), float(prev - half) + 0.5)
				segments.append({"a": a, "b": b, "kind": "fence"})
				metres += a.distance_to(b)
				if k < ys.size():
					start = int(ys[k])
					prev = int(ys[k])
			else:
				prev = int(ys[k])
	return {"segments": segments, "metres": metres, "boundary": boundary}

static func refresh_segments(terrain, plan: Dictionary, houses: Array) -> Dictionary:
	var spurs := spurs_for(terrain, plan, houses)
	var segments: Array = []
	segments.append_array(_street_segments(plan.get("streets", [])))
	for route in plan.get("routes", []):
		segments.append_array(_segments_of([route.points], "route"))
	segments.append_array(spurs.segments)
	var field_trail: PackedVector2Array = plan.get("field_trail", PackedVector2Array())
	if field_trail.size() > 1:
		segments.append_array(_segments_of([field_trail], "spur"))
	plan["segments"] = segments
	terrain.set_settlement(plan)
	var fences := build_fences(terrain, plan, houses)
	terrain.set_fences(fences.segments)
	plan["fence_metres"] = fences.metres
	plan["fence_boundary"] = fences.boundary
	return {"spur_bad": spurs.bad, "fences": fences}
