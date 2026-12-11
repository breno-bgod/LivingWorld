extends RefCounted
## LivingWorld — Observador = câmera (Fase 2, dados + lógica pura).
##
## Hoje (world.gd, verificado em 1aee006) o observador é sempre o jogador:
## society.simulate(..., player.position, ...), society.sync_visuals(
## player.position, ...), continent.tick(player.position, ...) e
## update_camera() persegue player.position. Não há câmera livre.
##
## Este módulo NÃO muda o jogo sozinho: ele é a peça que o hook da
## Fase 2 (docs/livingworld-fase2-camera-regioes.md) vai usar para trocar
## o observador de player.position para focus_position(). É lógica pura
## (sem cena, sem nó), para poder ser testada sem abrir o Godot.
##
## Zonas (mesma ideia do life/engine.gd, que já separa perto/longe):
##   0 física ....... até PHYSICAL_RADIUS da câmera: movimento, colisão,
##                    animação e decisão completos.
##   1 perto-virtual  até NEAR_VIRTUAL_RADIUS: decisão simplificada,
##                    sem colisão fina, sem animação detalhada.
##   2 longe-virtual  resto do mapa: só resumo por dia (ver
##                    scripts/adaptive/hibernation.gd, que já faz isso
##                    quando a vila fica inativa).

const PHYSICAL_RADIUS := 72.0
const NEAR_VIRTUAL_RADIUS := 180.0
const FREE_CAMERA_SPEED := 24.0
const MAP_MIN := 2.0
const MAP_MAX := 1022.0
# Centro do mapa, usado no modo visão geral (já existe em world.gd).
const OVERVIEW_FOCUS := Vector3(512.0, 0.0, 512.0)


## Para onde a simulação deve olhar neste frame.
## overview = modo visão geral (camera_overview); free_enabled = câmera
## livre solta do jogador; free_target = ponto para onde a câmera livre
## está olhando. Sem nenhum modo especial, o foco é o jogador.
static func focus_position(player_position: Vector3, free_enabled: bool, free_target: Vector3, overview: bool) -> Vector3:
	if overview:
		return OVERVIEW_FOCUS
	if free_enabled:
		return free_target
	return player_position


## Em que zona um ponto está, em relação ao foco da câmera.
static func zone_of(position: Vector3, focus: Vector3) -> int:
	var gap := Vector2(position.x - focus.x, position.z - focus.z)
	var d2 := gap.length_squared()
	if d2 <= PHYSICAL_RADIUS * PHYSICAL_RADIUS:
		return 0
	if d2 <= NEAR_VIRTUAL_RADIUS * NEAR_VIRTUAL_RADIUS:
		return 1
	return 2


static func zone_name(zone: int) -> String:
	if zone == 0:
		return "fisica"
	if zone == 1:
		return "perto_virtual"
	return "longe_virtual"


## Só a zona física ganha corpo (Actor) e animação. As outras são ficha.
static func needs_actor(zone: int) -> bool:
	return zone == 0


## Move o alvo da câmera livre. input é WASD/setas em (x, z), já
## normalizado por quem chama. O chão (y) é resolvido pelo terreno.
static func move_free_target(target: Vector3, input: Vector2, dt: float) -> Vector3:
	var next := target + Vector3(input.x, 0.0, input.y) * FREE_CAMERA_SPEED * dt
	next.x = clampf(next.x, MAP_MIN, MAP_MAX)
	next.z = clampf(next.z, MAP_MIN, MAP_MAX)
	next.y = 0.0
	return next


## Posição plausível de um morador quando a câmera chega numa vila que
## estava longe: de noite ele está em casa, de dia no trabalho, no resto
## do tempo a meio caminho. É o "acerto rápido" da Fase 2 — ninguém fica
## parado na porta de casa quando você chega.
static func catch_up_position(home: Vector3, work: Vector3, hour: float) -> Vector3:
	if hour < 6.0 or hour >= 21.0:
		return home
	if hour >= 7.0 and hour < 18.0:
		return work
	return home.lerp(work, 0.5)
