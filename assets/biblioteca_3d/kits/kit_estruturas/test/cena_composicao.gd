extends Node3D
## Olime Road A6 — cenas de prova do kit de base modular.
## Cada cena monta UMA composicao a partir das mesmas pecas base (montador.gd):
## casa_shell (retangulo 3x2), cura_shell (L 4x2+2x2), ferreiro_shell
## (4x3 vao 6 + patio cruzado), tenda_shell, e os interiores separados
## (casa/cura/ferreiro) com sets agrupados e props em prop-mounts.
## Cena de teste da biblioteca 3D: nao altera sistemas de gameplay.

@export var composicao := "casa_shell"

const Montador := preload("res://assets/biblioteca_3d/kits/kit_estruturas/test/montador.gd")
const MATDIR := "res://assets/biblioteca_3d/materiais/"

var m: MontadorA6


func _ready() -> void:
	_build_env()
	m = Montador.new()
	m.name = "Montador"
	add_child(m)
	match composicao:
		"casa_shell":
			build_casa(m)
		"cura_shell":
			build_cura(m)
		"ferreiro_shell":
			build_ferreiro(m)
		"tenda_shell":
			build_tenda(m)
		"taverna_celeiro":
			build_taverna_celeiro(m)
		"casa_interior":
			build_casa_interior(m)
		"cura_interior":
			build_cura_interior(m)
		"ferreiro_interior":
			build_ferreiro_interior(m)
		"loja_interior":
			build_loja_interior(m)
	print("[A6-CENA] ", composicao, " ", JSON.stringify(m.report()))


func _build_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.74, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.80, 0.92)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -32, 0)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	ground.mesh = pm
	ground.material_override = load(MATDIR + "grama/grama.tres")
	ground.position.y = -0.01
	add_child(ground)


func _apron(cx: float, cz: float, sx: float, sz: float) -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sx, sz)
	g.mesh = pm
	g.material_override = load(MATDIR + "terra/terra.tres")
	g.position = Vector3(cx, 0.005, cz)
	add_child(g)


# ============================ CASA (retangulo 3x2) ============================
func build_casa(m: MontadorA6) -> void:
	_apron(0, 1, 14, 12)
	m.rect_floors(-3, -2, 3, 2)
	m.rect_walls(-3, -2, 3, 2, {
		0: ["base_parede_janela_taipa", "base_parede_porta_taipa", "base_parede_janela_taipa"],
		1: ["base_parede_lisa_taipa", "base_parede_janela_taipa", "base_parede_lisa_taipa"],
		2: ["base_parede_janela_taipa", "base_parede_lisa_taipa"],
		3: ["base_parede_lisa_taipa", "base_parede_janela_taipa"],
	})
	m.gable_roof_x(-3, 3, -2, 2, "terracota", [], [], "base_oitao_taipa")
	m.door_insert(Vector2(0, 2), 0)
	m.window_insert(Vector2(-2, 2), 0, "cruzeta", true)
	m.window_insert(Vector2(2, 2), 0, "cruzeta", true)
	m.window_insert(Vector2(0, -2), 1, "veneziana")
	m.window_insert(Vector2(3, -1), 2, "cruzeta")
	m.window_insert(Vector2(-3, 1), 3, "veneziana")
	# chamine comum sobre a cumeeira (saia embute 0,12)
	m.place("dress_chamine_comum", Vector3(1.5, 4.28, 0))
	# lamparina no prop-mount da parede de porta
	m.place_at_socket("dress_lamparina", "prop-mount", Vector3(0.75, 2.6, 2.16))
	# escada de acesso a porta (fundacao 0,4 -> piso 0,5)
	m.place("base_escada", Vector3(0, 0, 2.85), 180.0)
	# quintal: cerca com portao, pilha de madeira, barril e caixote
	m.place("base_cerca", Vector3(-2, 0, 5.5))
	m.place("base_cerca_portao", Vector3(0, 0, 5.5))
	m.place("base_cerca", Vector3(2, 0, 5.5))
	m.place("base_pilar", Vector3(-1, 0, 5.5))
	m.place("base_pilar", Vector3(1, 0, 5.5))
	m.place("dress_pilha_madeira", Vector3(4.2, 0, 1.5), 90.0)
	m.place("dress_poco", Vector3(-2.2, 0, 4.3))
	m.place("dress_barril", Vector3(1.6, 0, 2.8))
	m.place("dress_caixote", Vector3(2.3, 0, 2.7), 20.0)


# ============================ CASA DE CURA (L) ============================
func build_cura(m: MontadorA6) -> void:
	_apron(0, 2, 18, 16)
	# corpo principal 4x2 (x -4..4, z -2..2)
	m.rect_floors(-4, -2, 4, 2)
	m.rect_walls(-4, -2, 4, 2, {
		0: ["base_parede_janela_pedra_grande", "base_parede_porta_pedra_grande", "base_parede_porta_pedra_grande", "base_parede_lisa_pedra_grande"],
		1: ["base_parede_janela_pedra_grande", "base_parede_lisa_pedra_grande", "base_parede_janela_pedra_grande", "base_parede_lisa_pedra_grande"],
		2: ["base_parede_janela_pedra_grande", "base_parede_lisa_pedra_grande"],
		3: ["base_parede_lisa_pedra_grande", "base_parede_janela_pedra_grande"],
	})
	# anexo 2x2 ao sul (x 0..4, z 2..6) — mesmas paredes base
	m.rect_floors(0, 2, 4, 6)
	m.wall_segment(Vector2(0, 3), 3, "base_parede_janela_pedra_grande")
	m.wall_segment(Vector2(0, 5), 3, "base_parede_lisa_pedra_grande")
	m.wall_segment(Vector2(4, 3), 2, "base_parede_lisa_pedra_grande")
	m.wall_segment(Vector2(4, 5), 2, "base_parede_janela_pedra_grande")
	m.wall_segment(Vector2(1, 6), 0, "base_parede_janela_pedra_grande")
	m.wall_segment(Vector2(3, 6), 0, "base_parede_porta_pedra_grande")
	m.corner_pilar(Vector2(0, 6), -90.0)
	m.corner_pilar(Vector2(4, 6), 0.0)
	# telhados: principal com vao sul no anexo; anexo com vales + juncao
	m.gable_roof_x(-4, 4, -2, 2, "escura", [[0.0, 4.0]], [], "base_oitao_pedra_grande")
	m.gable_roof_z(0, 4, 0, 6, "escura", 1, "base_oitao_pedra_grande")
	m.valley_junction(0, 4, 0.0, "escura")
	m.door_insert(Vector2(-1, 2), 0)
	m.door_insert(Vector2(3, 2), 0)  # porta principal -> anexo (particao)
	m.door_insert(Vector2(3, 6), 0)
	m.window_insert(Vector2(-3, 2), 0, "cruzeta", true)
	m.window_insert(Vector2(-3, -2), 1, "cruzeta")
	m.window_insert(Vector2(1, -2), 1, "veneziana")
	m.window_insert(Vector2(1, 6), 0, "cruzeta", true)
	m.window_insert(Vector2(0, 3), 3, "veneziana")
	m.window_insert(Vector2(4, 5), 2, "cruzeta")
	# simbolo (placeholder) na empena do anexo + placa na entrada
	m.place("dress_simbolo_cura", Vector3(2, 3.35, 6.14))
	var sup := m.place_at_socket("dress_placa_suporte", "prop-mount", Vector3(-0.2, 2.7, 2.82))
	m.place_at_socket("dress_placa", "prop-mount", m.socket_world(sup, "prop-mount"))
	m.place("base_escada", Vector3(-1, 0, 2.85), 180.0)
	# varanda do anexo: pilares + parede baixa + toldo
	m.place("base_pilar", Vector3(0, 0.4, 7))
	m.place("base_pilar", Vector3(2, 0.4, 7))
	m.place("base_pilar", Vector3(4, 0.4, 7))
	m.wall_segment(Vector2(1, 7), 0, "base_parede_baixa")
	m.wall_segment(Vector2(3, 7), 0, "base_parede_baixa")
	m.place_at_socket("dress_toldo", "prop-mount", Vector3(1, 2.9, 6.09))
	m.place_at_socket("dress_toldo", "prop-mount", Vector3(3, 2.9, 6.09))
	m.place("dress_barril", Vector3(-4.8, 0, 2.6))
	m.place("dress_poco", Vector3(-2.6, 0, 5.6))
	m.place("dress_caixote", Vector3(-5.4, 0, 2.4), -15.0)


# ============================ FERREIRO (4x3 + patio) ============================
func build_ferreiro(m: MontadorA6) -> void:
	_apron(0, 2, 18, 18)
	m.rect_floors(-4, -3, 4, 3)
	m.rect_walls(-4, -3, 4, 3, {
		0: ["base_parede_janela_pedra_grande", "base_parede_porta_pedra_grande", "base_parede_lisa_pedra_grande", "base_parede_janela_pedra_grande"],
		1: ["base_parede_lisa_pedra_grande", "base_parede_janela_pedra_grande", "base_parede_lisa_pedra_grande", "base_parede_lisa_pedra_grande"],
		2: ["base_parede_lisa_pedra_grande", "base_parede_janela_pedra_grande", "base_parede_lisa_pedra_grande"],
		3: ["base_parede_janela_pedra_grande", "base_parede_lisa_pedra_grande", "base_parede_lisa_pedra_grande"],
	})
	m.gable_roof_x(-4, 4, -3, 3, "terracota", [[-2.0, 2.0]], [], "base_oitao_pedra_grande")
	# patio cruzado ao sul (x -2..2, z 3..7): cumeeira em Z, vales em z=1
	m.gable_roof_z(-2, 2, 1, 7, "terracota", 1, "base_oitao_pedra_grande")
	m.valley_junction(-2, 2, 1.0, "terracota")
	m.door_insert(Vector2(-1, 3), 0)
	m.window_insert(Vector2(-3, 3), 0, "cruzeta")
	m.window_insert(Vector2(3, 3), 0, "cruzeta")
	m.window_insert(Vector2(-1, -3), 1, "veneziana")
	m.window_insert(Vector2(4, 0), 2, "cruzeta")
	m.window_insert(Vector2(-4, -2), 3, "veneziana")
	# estrutura do patio: pilares + paredes baixas
	m.rect_floors(-2, 3, 2, 7)
	m.place("base_pilar", Vector3(-2, 0.4, 5))
	m.place("base_pilar", Vector3(2, 0.4, 5))
	m.place("base_pilar", Vector3(-2, 0.4, 7))
	m.place("base_pilar", Vector3(2, 0.4, 7))
	m.wall_segment(Vector2(-2, 4), 3, "base_parede_baixa")
	m.wall_segment(Vector2(-2, 6), 3, "base_parede_baixa")
	m.wall_segment(Vector2(2, 4), 2, "base_parede_baixa")
	m.wall_segment(Vector2(2, 6), 2, "base_parede_baixa")
	m.wall_segment(Vector2(-1, 7), 0, "base_parede_baixa")
	# forja sob o patio + chamine atravessando a agua oeste
	m.place("dress_forja", Vector3(0, 0.5, 4.3))
	m.place("dress_chamine_forja", Vector3(-1.0, 3.55, 4.3))
	m.place("dress_bigorna", Vector3(1.1, 0.5, 4.8), -20.0)
	m.place("dress_barril", Vector3(1.7, 0.5, 3.9))
	m.place("dress_pilha_madeira", Vector3(-3.4, 0, 4.6), 90.0)
	m.place("dress_pilha_carvao", Vector3(1.7, 0.5, 5.4))
	m.place("dress_suporte_ferramentas", Vector3(-1.85, 0.5, 5.0), 90.0)
	m.place("dress_expositor_rodas", Vector3(2.9, 0, 7.3), 25.0)
	m.place("dress_caixote", Vector3(3.2, 0, 3.6), 10.0)
	var sup := m.place_at_socket("dress_placa_suporte", "prop-mount", Vector3(2.2, 2.7, 3.82))
	m.place_at_socket("dress_placa", "prop-mount", m.socket_world(sup, "prop-mount"))
	m.place("base_escada", Vector3(-1, 0, 3.85), 180.0)
	# quintal de trabalho: curral fechado de espera + cocho (cavalos de clientes)
	m.place("base_cerca_curral", Vector3(4.5, 0, 4))
	m.place("base_cerca_curral", Vector3(3.5, 0, 5), 90.0)
	m.place("base_cerca_curral", Vector3(3.5, 0, 7), 90.0)
	m.place("base_cerca_curral", Vector3(5.5, 0, 5), 90.0)
	m.place("base_cerca_curral", Vector3(5.5, 0, 7), 90.0)
	m.place("base_portao_curral", Vector3(4.5, 0, 8))
	m.place("dress_cocho", Vector3(4.6, 0, 5.6), 90.0)


# ============================ TENDA ============================
func build_tenda(m: MontadorA6) -> void:
	_apron(0, 1.5, 10, 10)
	m.place("tenda_lona", Vector3(0, 0, 0), 90.0)  # entrada para o sul (+Z)
	m.place("tenda_cama_campanha", Vector3(0.35, 0.02, -0.3), 90.0)
	m.place("tenda_mochila", Vector3(-0.55, 0, 0.55), 30.0)
	m.place("tenda_fogueira", Vector3(0, 0, 3.4), 15.0)
	m.place("dress_caixote", Vector3(1.7, 0, 1.4), -20.0)
	m.place("dress_pilha_madeira", Vector3(-2.4, 0, 3.0), 25.0)



# ============================ TAVERNA + CELEIRO ============================
func build_taverna_celeiro(m: MontadorA6) -> void:
	_apron(0, 2, 24, 16)
	# taverna 4x2 (taipa + telha escura), x -7..1, z -2..2
	m.rect_floors(-7, -2, 1, 2)
	m.rect_walls(-7, -2, 1, 2, {
		0: ["base_parede_janela_taipa", "base_parede_porta_taipa", "base_parede_janela_taipa", "base_parede_lisa_taipa"],
		1: ["base_parede_lisa_taipa", "base_parede_janela_taipa", "base_parede_lisa_taipa", "base_parede_janela_taipa"],
		2: ["base_parede_janela_taipa", "base_parede_lisa_taipa"],
		3: ["base_parede_lisa_taipa", "base_parede_janela_taipa"],
	})
	m.gable_roof_x(-7, 1, -2, 2, "escura", [], [], "base_oitao_taipa")
	m.door_insert(Vector2(-4, 2), 0)
	m.window_insert(Vector2(-6, 2), 0, "cruzeta", true)
	m.window_insert(Vector2(-2, 2), 0, "cruzeta")
	m.window_insert(Vector2(1, -1), 2, "veneziana")
	m.place("dress_chamine_comum", Vector3(-2.5, 4.28, 0))
	# balcao sob toldo na fachada + placa + barris
	m.place_at_socket("dress_toldo", "prop-mount", Vector3(-2, 2.9, 2.09))
	m.place("dress_balcao", Vector3(-2, 0.5, 2.9))
	var sup := m.place_at_socket("dress_placa_suporte", "prop-mount", Vector3(-3.2, 2.7, 2.82))
	m.place_at_socket("dress_placa", "prop-mount", m.socket_world(sup, "prop-mount"))
	m.place("dress_barril", Vector3(0.2, 0, 2.9))
	m.place("dress_barril", Vector3(0.9, 0, 3.1))
	m.place("dress_caixote", Vector3(-5.6, 0, 2.8), 15.0)
	m.place("base_escada", Vector3(-4, 0, 2.85), 180.0)
	# celeiro 2x2 (troncos + palha), x 3..7, z -2..2; portao na empena leste
	m.rect_floors(3, -2, 7, 2)
	m.rect_walls(3, -2, 7, 2, {
		0: ["base_parede_janela_troncos", "base_parede_lisa_troncos"],
		1: ["base_parede_lisa_troncos", "base_parede_janela_troncos"],
		2: ["base_parede_celeiro_portao", "base_parede_lisa_troncos"],
		3: ["base_parede_lisa_troncos", "base_parede_janela_troncos"],
	})
	# empena leste: metade norte com porta de feno sobre o portao
	m.gable_roof_x(3, 7, -2, 2, "palha", [], [], "base_oitao_troncos", true)
	m.place("base_portao_celeiro", Vector3(7, 0.5, -1), 90.0)
	m.window_insert(Vector2(4, 2), 0, "veneziana")
	m.window_insert(Vector2(3, 1), 3, "veneziana")
	# curral circular ao sul do celeiro (referencia Pastoral Village Stables):
	# 7 segmentos curvos de 45 graus + portao no ponto sul, centro (5, 5.5) raio 3
	for k in 8:
		if k == 0:
			continue
		m.place("base_cerca_curral_curva", Vector3(5, 0, 5.5), 45.0 * k)
	m.place("base_portao_curral", Vector3(5, 0, 8.35))
	m.place("dress_cocho", Vector3(5.7, 0, 4.3), -20.0)
	m.place("dress_feno_pilha", Vector3(4.2, 0, 4.5))
	m.place("dress_pilha_madeira", Vector3(2.2, 0, 3.4), 90.0)
	# patio da taverna: carroca, banca de mercado e poco (quadro de referencias)
	m.place("dress_carroca", Vector3(-4.4, 0, 5.4), 18.0)
	m.place("dress_banca_mercado", Vector3(-6.3, 0, 4.4), -8.0)
	m.place("dress_poco", Vector3(-0.6, 0, 5.9))

# ============================ INTERIORES ============================
func _room(m: MontadorA6, x0: float, z0: float, x1: float, z1: float, door_seg := 0) -> void:
	m.rect_floors(x0, z0, x1, z1, "base_piso_tabuas")
	var nx := int(round((x1 - x0) / 2.0))
	var nz := int(round((z1 - z0) / 2.0))
	for i in nx:
		var cx := x0 + 2.0 * i + 1.0
		m.place("int_parede", Vector3(cx, 0.5, z0), 180.0)
		m.place("int_parede_porta" if i == door_seg else "int_parede",
				Vector3(cx, 0.5, z1), 0.0)
	for j in nz:
		var cz := z0 + 2.0 * j + 1.0
		m.place("int_parede", Vector3(x0, 0.5, cz), -90.0)
		m.place("int_parede", Vector3(x1, 0.5, cz), 90.0)
	# transicao de porta (cena de teste): Area3D com meta de destino
	var area := Area3D.new()
	area.name = "TransicaoPorta"
	area.set_meta("target_scene", "shell")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 2.0, 0.6)
	cs.shape = box
	cs.position = Vector3(0, 1.0, 0)
	area.add_child(cs)
	area.position = Vector3(x0 + 2.0 * door_seg + 1.0, 0.5, z1)
	m.add_child(area)


func build_casa_interior(m: MontadorA6) -> void:
	_room(m, -3, -2, 3, 2, 1)
	m.place("dress_lareira", Vector3(0, 0.5, -1.7))
	var mesa := m.place("int_set_mesa_cadeiras", Vector3(-1.2, 0.5, 0.2), 12.0)
	m.place_at_socket("prop_pao", "prop-mount", m.socket_world(mesa, "prop-mount"))
	m.place_at_socket("prop_jarra", "prop-mount",
			m.socket_world(mesa, "prop-mount") + Vector3(0.5, 0, 0.1))
	m.place("int_set_prateleira", Vector3(2.75, 0.5, -1.4), -90.0)
	var bancada := m.place("int_set_bancada", Vector3(2.2, 0.5, 1.35), 180.0)
	m.place_at_socket("prop_panela", "prop-mount", m.socket_world(bancada, "prop-mount"))
	m.place("int_cama", Vector3(-2.3, 0.5, -1.0), 90.0)
	m.place("int_bau", Vector3(-2.3, 0.5, 0.7), 90.0)
	m.place_at_socket("dress_lamparina", "prop-mount", Vector3(0.5, 2.2, -1.9), 180.0)


func build_cura_interior(m: MontadorA6) -> void:
	_room(m, -4, -2, 4, 2, 1)
	m.place("int_set_prateleira", Vector3(-2.5, 0.5, -1.75))
	m.place("int_set_prateleira", Vector3(0.5, 0.5, -1.75))
	m.place("dress_simbolo_cura", Vector3(2.8, 1.6, -1.9))
	m.place("int_cama", Vector3(3.2, 0.5, -0.6), 90.0)
	m.place("int_cama", Vector3(3.2, 0.5, 1.2), 90.0)
	var mesa := m.place("int_set_mesa_cadeiras", Vector3(-0.6, 0.5, 0.4), -8.0)
	m.place_at_socket("prop_jarra", "prop-mount", m.socket_world(mesa, "prop-mount"))
	m.place("dress_balcao", Vector3(-3.2, 0.5, 0.9), 90.0)
	m.place_at_socket("dress_lamparina", "prop-mount", Vector3(-1.5, 2.2, -1.9), 180.0)


func build_ferreiro_interior(m: MontadorA6) -> void:
	_room(m, -4, -3, 4, 3, 1)
	# parede interna em T (x=0): juncoes T nas duas extremidades
	m.place("int_parede", Vector3(0, 0.5, -2), 90.0)
	m.place("int_parede", Vector3(0, 0.5, 0), 90.0)
	m.place("int_parede_porta", Vector3(0, 0.5, 2), 90.0)
	# sala oeste: forja + bigorna + pilha
	m.place("dress_forja", Vector3(-2.2, 0.5, -1.8), 90.0)
	m.place("dress_bigorna", Vector3(-1.4, 0.5, -0.6), 15.0)
	m.place("dress_pilha_madeira", Vector3(-3.2, 0.5, 1.8), 0.0)
	m.place("dress_barril", Vector3(-3.4, 0.5, -2.4))
	# sala leste: bancada, prateleira de ferramentas, balcao de vendas
	var bancada := m.place("int_set_bancada", Vector3(2.2, 0.5, -1.9))
	m.place_at_socket("prop_balde", "prop-mount", m.socket_world(bancada, "prop-mount"))
	m.place("int_set_prateleira", Vector3(3.75, 0.5, 0.2), -90.0)
	m.place("dress_balcao", Vector3(2.0, 0.5, 2.2), 180.0)
	m.place("dress_caixote", Vector3(3.4, 0.5, 2.4), 12.0)
	m.place_at_socket("dress_lamparina", "prop-mount", Vector3(1.5, 2.2, -2.9), 180.0)

func build_loja_interior(m: MontadorA6) -> void:
	# interior de comercio (referencia Heart of the Village): o balcao separa a
	# area do cliente (sul) da estante de fundo (norte), tudo em sets agrupados
	_room(m, -4, -2, 4, 2, 1)
	var loja := m.place("int_set_loja", Vector3(0, 0.5, -1.35))
	m.place_at_socket("prop_pao", "prop-mount", m.socket_world(loja, "prop-mount"))
	m.place_at_socket("prop_jarra", "prop-mount", Vector3(0.7, 1.52, -1.0))
	m.place("int_set_prateleira", Vector3(3.62, 0.5, -0.4), -90.0)
	m.place("int_set_mesa_cadeiras", Vector3(-2.8, 0.5, 0.7))
	m.place("dress_lamparina", Vector3(3.75, 1.9, 1.2), -90.0)
	m.place("dress_caixote", Vector3(2.6, 0.5, 1.4))
	m.place("dress_barril", Vector3(-3.5, 0.5, 1.5))
