extends Node3D
## LivingWorld — Fábrica de humanoide primitivo (Fase 15).
##
## O método do Breno, em código: elementos montados (cilindros, esferas
## e caixas pequenos formando formas 3D) + um esqueleto + animações
## aplicadas ao esqueleto. Nenhum personagem esculpido, nenhum asset
## externo: a fábrica recebe uma especificação (spec) em dados —
## proporções da raça (races.gd), cores de pele/camisa/cabelo do
## criador, estilo, sexo, faixa etária e equipamento — e monta:
##
##   spec -> árvore de articulações (Skeleton3D) -> malhas primitivas
##   presas a cada osso (BoneAttachment3D) -> poses procedurais por
##   fase (clipes gerados em código, sem Animation externa).
##
## A interface é a MESMA de rpg_actor_visual.gd (setup, set_race,
## set_body_size, orient, animate, adjust_floor, set_inventory_gear,
## apply_weather), para o ator trocar de visual sem mudar o resto do
## jogo. Os nomes de ossos seguem o rig existente (B_Head, B_Spine2,
## B_L_UpperArm...) e são estáveis: quando o Breno trouxer os modelos
## 3D dele, o provedor GLB usa os mesmos nomes de osso e de clipe
## (ver docs/livingworld-fase15-humanoide-primitivo.md).
##
## Performance (moto g04s): malhas em cache estático por segmento,
## materiais compartilhados via Geo.material, ~22-26 primitivas por
## personagem, poses calculadas em arrays pré-alocados (sem alocação
## por quadro) e animação só para atores físicos/perto da câmera —
## NPC distante continua dado puro ou no caminho barato (VAT/pixel).

const Geo = preload("res://scripts/geometry.gd")
const Races = preload("res://scripts/life/races.gd")
const GearProps = preload("res://scripts/inventory/prop_models.gd")

## Teto de atores com fábrica ativa ao mesmo tempo (zona física da
## câmera). Acima disso o ator usa o visual antigo/barato.
const MAX_FACTORY_ACTORS := 24
## Altura de referência do corpo base, em metros.
const BASE_HEIGHT := 1.72
const HEAD_RADIUS := 0.115
## Quanto o quadril desce na pose de montaria (o ator posiciona o
## corpo sobre o animal; a fábrica só dobra as pernas).
const MOUNT_HIP_DROP := 0.34

## Árvore de articulações: [nome, pai, deslocamento do pai em metros].
## Frente do personagem = -Z (mesma convenção do rig atual).
const JOINTS: Array = [
	["B_Hips", "", Vector3(0.0, 0.96, 0.0)],
	["B_Spine", "B_Hips", Vector3(0.0, 0.12, 0.0)],
	["B_Spine2", "B_Spine", Vector3(0.0, 0.16, 0.0)],
	["B_Neck", "B_Spine2", Vector3(0.0, 0.18, 0.0)],
	["B_Head", "B_Neck", Vector3(0.0, 0.09, 0.0)],
	["B_L_UpperArm", "B_Spine2", Vector3(0.21, 0.14, 0.0)],
	["B_L_Forearm", "B_L_UpperArm", Vector3(0.0, -0.28, 0.0)],
	["B_L_Hand", "B_L_Forearm", Vector3(0.0, -0.26, 0.0)],
	["B_R_UpperArm", "B_Spine2", Vector3(-0.21, 0.14, 0.0)],
	["B_R_Forearm", "B_R_UpperArm", Vector3(0.0, -0.28, 0.0)],
	["B_R_Hand", "B_R_Forearm", Vector3(0.0, -0.26, 0.0)],
	["B_L_Thigh", "B_Hips", Vector3(0.10, -0.02, 0.0)],
	["B_L_Shin", "B_L_Thigh", Vector3(0.0, -0.44, 0.0)],
	["B_L_Foot", "B_L_Shin", Vector3(0.0, -0.42, 0.0)],
	["B_R_Thigh", "B_Hips", Vector3(-0.10, -0.02, 0.0)],
	["B_R_Shin", "B_R_Thigh", Vector3(0.0, -0.44, 0.0)],
	["B_R_Foot", "B_R_Shin", Vector3(0.0, -0.42, 0.0)],
]

## Clipes procedurais: duração (s), contato (s, -1 = sem contato),
## loop. Tempos de combate iguais aos da Fase 9.1 (combat.gd):
## leve 0.48/contato 0.18, pesado 0.85/contato 0.45, esquiva 0.42
## com i-frames 0.04-0.34.
const CLIPS: Dictionary = {
	"idle": {"duration": 2.4, "contact": -1.0, "loop": true},
	"walk": {"duration": 0.8, "contact": -1.0, "loop": true},
	"run": {"duration": 0.55, "contact": -1.0, "loop": true},
	"sprint": {"duration": 0.45, "contact": -1.0, "loop": true},
	"light_attack": {"duration": 0.48, "contact": 0.18, "loop": false},
	"heavy_attack": {"duration": 0.85, "contact": 0.45, "loop": false},
	"dodge": {"duration": 0.42, "contact": -1.0, "loop": false},
	"block": {"duration": 0.6, "contact": -1.0, "loop": true},
	"parry": {"duration": 0.3, "contact": 0.12, "loop": false},
	"hurt": {"duration": 0.55, "contact": -1.0, "loop": false},
	"death": {"duration": 1.2, "contact": -1.0, "loop": false},
	"chop": {"duration": 0.9, "contact": 0.55, "loop": true},
	"gather": {"duration": 1.1, "contact": -1.0, "loop": true},
	"fish": {"duration": 1.6, "contact": 0.7, "loop": true},
	"carry": {"duration": 2.4, "contact": -1.0, "loop": true},
	"mount_sit": {"duration": 2.4, "contact": -1.0, "loop": true},
	"swim": {"duration": 1.0, "contact": -1.0, "loop": true},
	"jump": {"duration": 0.4, "contact": -1.0, "loop": false},
	"fall": {"duration": 0.4, "contact": -1.0, "loop": true},
	"land": {"duration": 0.28, "contact": -1.0, "loop": false},
	"trip": {"duration": 0.62, "contact": -1.0, "loop": false},
}

const DODGE_IFRAME_START := 0.04
const DODGE_IFRAME_END := 0.34

static var _mesh_cache: Dictionary = {}

var skeleton: Skeleton3D
var spec: Dictionary = {}
var body_size := 1.0
var race_id := "human"
var target_yaw := 0.0
var clip := "idle"
var clip_time := 0.0
var last_activity := ""
var stride_phase := 0.0
var visual_age := 0.0
var wetness := 0.0
var equipped: Dictionary = {}

var _bone_index: Dictionary = {}
var _pose_rot: Array[Quaternion] = []
var _from_rot: Array[Quaternion] = []
var _hips_drop := 0.0
var _from_hips_drop := 0.0
var _blend_length := 0.0
var _blend_timer := 0.0
var _trait_node: Node3D
var _hand_prop: Node3D
var _shield_prop: Node3D
var _axe: Node3D
var _rod: Node3D
var _torso_mesh: MeshInstance3D
var _legs_meshes: Array[MeshInstance3D] = []


# ------------------------------------------------------------------
# Funções puras (smoke test usa sem criar nó)
# ------------------------------------------------------------------

static func joint_names() -> Array[String]:
	var names: Array[String] = []
	for joint in JOINTS:
		names.append(String(joint[0]))
	return names


static func joint_count() -> int:
	return JOINTS.size()


static func parent_of(bone_name: String) -> String:
	for joint in JOINTS:
		if String(joint[0]) == bone_name:
			return String(joint[1])
	return ""


static func rest_offset(bone_name: String) -> Vector3:
	for joint in JOINTS:
		if String(joint[0]) == bone_name:
			return joint[2]
	return Vector3.ZERO


## Proporções da raça como Vector3(largura, altura, membro).
static func proportions(race: String) -> Vector3:
	var data := Races.data_of(race)
	return Vector3(float(data.get("width", 1.0)), float(data.get("height", 1.0)), float(data.get("limb", 1.0)))


static func clip_duration(clip_name: String) -> float:
	return float(CLIPS.get(clip_name, {}).get("duration", 0.0))


static func clip_contact(clip_name: String) -> float:
	return float(CLIPS.get(clip_name, {}).get("contact", -1.0))


## Deslocamento do traço racial derivado da articulação da cabeça:
## orelhas nascem na superfície da cabeça (HEAD_RADIUS no eixo X
## local do osso B_Head), barba nasce abaixo do queixo. Nada de
## coordenada de mundo estimada (risco da Fase 13).
static func trait_offset(feature: String, side: float) -> Vector3:
	match feature:
		"ears":
			return Vector3(side * HEAD_RADIUS, HEAD_RADIUS * 0.25, 0.0)
		"beard":
			return Vector3(0.0, -HEAD_RADIUS * 0.85, -HEAD_RADIUS * 0.55)
	return Vector3.ZERO


static func mesh_cache_key(kind: String, a: float, b: float, c: float) -> String:
	return "%s:%.3f:%.3f:%.3f" % [kind, a, b, c]


static func spec_from(shirt: Color, skin: Color, hair: Color, style: int, sex: int, age_group: int, race: String) -> Dictionary:
	return {
		"shirt": shirt, "skin": skin, "hair": hair,
		"style": style, "sex": sex, "age_group": age_group,
		"race": Races.sanitize(race),
	}


## Provedor de modelo: devolve um Node3D com os nomes de osso e de
## clipe estáveis. Hoje o provedor é esta fábrica; o provedor GLB do
## Breno entra aqui depois, com o mesmo contrato (ver doc da fase).
static func provide(model_spec: Dictionary) -> Node3D:
	var visual := new()
	visual.setup_from_spec(model_spec)
	return visual


# ------------------------------------------------------------------
# Construção
# ------------------------------------------------------------------

func setup(shirt: Color, skin: Color, hair: Color, style: int, sex: int, age_group: int, factor: float) -> void:
	body_size = factor
	setup_from_spec(spec_from(shirt, skin, hair, style, sex, age_group, race_id))


func setup_from_spec(model_spec: Dictionary) -> void:
	spec = model_spec.duplicate()
	race_id = Races.sanitize(spec.get("race", "human"))
	name = "PrimitiveHumanoid"
	add_to_group("primitive_humanoid")
	_build_skeleton()
	_build_body()
	_apply_proportions()
	_build_traits()
	_build_tools()
	_pose_rot.resize(skeleton.get_bone_count())
	_from_rot.resize(skeleton.get_bone_count())
	for i in _pose_rot.size():
		_pose_rot[i] = Quaternion.IDENTITY
		_from_rot[i] = Quaternion.IDENTITY
	_compute_pose("idle", 0.0, false)
	_apply_pose()


func _build_skeleton() -> void:
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	add_child(skeleton)
	for joint in JOINTS:
		var bone_name := String(joint[0])
		var index := skeleton.add_bone(bone_name)
		_bone_index[bone_name] = index
		var parent_name := String(joint[1])
		if parent_name != "":
			skeleton.set_bone_parent(index, int(_bone_index[parent_name]))
		skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, joint[2]))


func _attachment(bone_name: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	skeleton.add_child(attachment)
	attachment.bone_name = bone_name
	return attachment


func _cached_cylinder(radius_bottom: float, radius_top: float, height: float) -> CylinderMesh:
	var key := mesh_cache_key("cyl", radius_bottom, radius_top, height)
	if not _mesh_cache.has(key):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = radius_bottom
		mesh.top_radius = radius_top
		mesh.height = height
		mesh.radial_segments = 7
		mesh.rings = 0
		_mesh_cache[key] = mesh
	return _mesh_cache[key]


func _cached_box(size: Vector3) -> BoxMesh:
	var key := mesh_cache_key("box", size.x, size.y, size.z)
	if not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
	return _mesh_cache[key]


func _cached_sphere(radius: float) -> SphereMesh:
	var key := mesh_cache_key("sph", radius, 0.0, 0.0)
	if not _mesh_cache.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = 9
		mesh.rings = 4
		_mesh_cache[key] = mesh
	return _mesh_cache[key]


func _piece(parent: Node3D, mesh: Mesh, offset: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Geo.material(color)
	node.position = offset
	node.set_layer_mask_value(2, true)
	parent.add_child(node)
	return node


## Segmento de membro: cilindro afunilado do osso até o próximo osso
## (deslocamento local -Y nos membros, +Y no tronco).
func _segment(bone_name: String, length: float, radius: float, color: Color, downward: bool) -> MeshInstance3D:
	var attachment := _attachment(bone_name)
	var direction := -1.0 if downward else 1.0
	return _piece(attachment, _cached_cylinder(radius, radius * 0.78, length), Vector3(0.0, direction * length * 0.5, 0.0), color)


func _build_body() -> void:
	var shirt: Color = spec.get("shirt", Color("#4d75a1"))
	var skin: Color = spec.get("skin", Color("#d7a36f"))
	var hair: Color = spec.get("hair", Color("#382520"))
	var pants := shirt.darkened(0.45)
	var boots := Color("#4a3423")
	var sex := int(spec.get("sex", 0))
	var age_group := int(spec.get("age_group", 2))
	var shoulder := 0.92 if sex == 1 else 1.0
	# Quadril e tronco (camisa).
	_segment("B_Hips", 0.14, 0.145, pants, false)
	_torso_mesh = _segment("B_Spine", 0.17, 0.155, shirt, false)
	_segment("B_Spine2", 0.17, 0.165 * shoulder, shirt, false)
	_segment("B_Neck", 0.09, 0.05, skin, false)
	# Cinto: caixa fina no quadril, leitura de "roupa" sem textura.
	_piece(_attachment("B_Hips"), _cached_box(Vector3(0.3, 0.05, 0.22)), Vector3(0.0, 0.1, 0.0), boots)
	# Cabeça: esfera + olhos/nariz pequenos na frente (-Z).
	var head := _attachment("B_Head")
	var head_scale := 1.18 if age_group <= 1 else 1.0
	var head_mesh := _piece(head, _cached_sphere(HEAD_RADIUS), Vector3(0.0, HEAD_RADIUS * 0.55, 0.0), skin)
	head_mesh.scale = Vector3.ONE * head_scale
	var eye_color := Color("#241a14")
	for side in [-1.0, 1.0]:
		_piece(head, _cached_box(Vector3(0.018, 0.024, 0.01)), Vector3(side * 0.042, HEAD_RADIUS * 0.62, -HEAD_RADIUS * 0.96), eye_color)
	_piece(head, _cached_box(Vector3(0.02, 0.03, 0.02)), Vector3(0.0, HEAD_RADIUS * 0.45, -HEAD_RADIUS * 1.02), skin.darkened(0.12))
	# Cabelo: calota + variação por estilo (coque ou costas).
	var hair_mesh := _piece(head, _cached_sphere(HEAD_RADIUS * 1.06), Vector3(0.0, HEAD_RADIUS * 0.78, HEAD_RADIUS * 0.16), hair)
	hair_mesh.scale = Vector3(1.0, 0.72, 1.0) * head_scale
	match posmod(int(spec.get("style", 0)), 3):
		1:
			_piece(head, _cached_sphere(0.045), Vector3(0.0, HEAD_RADIUS * 1.35, HEAD_RADIUS * 0.7), hair)
		2:
			_piece(head, _cached_box(Vector3(0.16, 0.2, 0.05)), Vector3(0.0, HEAD_RADIUS * 0.3, HEAD_RADIUS * 0.95), hair)
	# Braços: manga na parte de cima, pele no antebraço, caixa na mão.
	for side_name in ["L", "R"]:
		_segment("B_%s_UpperArm" % side_name, 0.27, 0.055, shirt, true)
		_segment("B_%s_Forearm" % side_name, 0.25, 0.045, skin, true)
		_piece(_attachment("B_%s_Hand" % side_name), _cached_box(Vector3(0.055, 0.09, 0.03)), Vector3(0.0, -0.04, 0.0), skin)
	# Pernas: calça na coxa/canela, bota no pé apontando para -Z.
	_legs_meshes.clear()
	for side_name in ["L", "R"]:
		_legs_meshes.append(_segment("B_%s_Thigh" % side_name, 0.43, 0.075, pants, true))
		_legs_meshes.append(_segment("B_%s_Shin" % side_name, 0.41, 0.06, pants, true))
		_piece(_attachment("B_%s_Foot" % side_name), _cached_box(Vector3(0.08, 0.05, 0.22)), Vector3(0.0, -0.055, -0.05), boots)


func _build_traits() -> void:
	if is_instance_valid(_trait_node):
		_trait_node.queue_free()
		_trait_node = null
	var feature := String(Races.data_of(race_id).get("feature", ""))
	if feature == "":
		return
	var skin: Color = spec.get("skin", Color("#d7a36f"))
	var hair: Color = spec.get("hair", Color("#382520"))
	var head := _attachment("B_Head")
	_trait_node = head
	match feature:
		"ears":
			for side in [-1.0, 1.0]:
				var ear := _piece(head, _cached_cylinder(0.028, 0.004, 0.13), trait_offset("ears", side) + Vector3(side * 0.05, 0.05, 0.0), skin)
				ear.rotation.z = -side * 0.9
		"beard":
			_piece(head, _cached_box(Vector3(0.15, 0.12, 0.06)), trait_offset("beard", 0.0), hair)
			_piece(head, _cached_box(Vector3(0.11, 0.1, 0.05)), trait_offset("beard", 0.0) + Vector3(0.0, -0.09, 0.01), hair)


func _build_tools() -> void:
	var hand := _attachment("B_R_Hand")
	_axe = Node3D.new()
	hand.add_child(_axe)
	_piece(_axe, _cached_cylinder(0.016, 0.013, 0.62), Vector3(0.0, -0.18, 0.0), Color("#714c32"))
	_piece(_axe, _cached_box(Vector3(0.03, 0.11, 0.16)), Vector3(0.0, -0.44, -0.05), Color("#8b9b96"))
	_axe.hide()
	_rod = Node3D.new()
	hand.add_child(_rod)
	_piece(_rod, _cached_cylinder(0.014, 0.004, 1.5), Vector3(0.0, -0.6, -0.25), Color("#9c7346"))
	_rod.rotation.x = 0.5
	_rod.hide()


func _apply_proportions() -> void:
	var prop := proportions(race_id)
	scale = Vector3(prop.x, prop.y, prop.x) * body_size
	for bone_name in ["B_L_UpperArm", "B_R_UpperArm", "B_L_Forearm", "B_R_Forearm", "B_L_Thigh", "B_R_Thigh", "B_L_Shin", "B_R_Shin"]:
		skeleton.set_bone_pose_scale(int(_bone_index[bone_name]), Vector3(1.0, prop.z, 1.0))


func set_body_size(factor: float) -> void:
	body_size = factor
	_apply_proportions()


func set_race(new_race: String) -> void:
	race_id = Races.sanitize(new_race)
	spec["race"] = race_id
	_apply_proportions()
	_build_traits()


func orient(direction: Vector3, immediate: bool = false) -> void:
	if direction.length_squared() < 0.0001:
		return
	target_yaw = atan2(-direction.x, -direction.z)
	if immediate:
		rotation.y = target_yaw


func set_inventory_gear(new_equipped: Dictionary) -> void:
	equipped = new_equipped.duplicate()
	# Tintura determinística do tronco pelo nome da peça (leitura de
	# roupa trocada sem textura nova); peça vazia volta à camisa.
	var shirt: Color = spec.get("shirt", Color("#4d75a1"))
	var torso_item := String(equipped.get("torso", equipped.get("shirt", "")))
	if is_instance_valid(_torso_mesh):
		_torso_mesh.material_override = Geo.material(shirt if torso_item == "" else Color.from_hsv(fposmod(float(torso_item.hash()) * 0.618, 1.0), 0.35, 0.55))
	if is_instance_valid(_hand_prop):
		_hand_prop.queue_free()
		_hand_prop = null
	var hand_item := String(equipped.get("hand", ""))
	if hand_item != "":
		var prop := GearProps.model(hand_item)
		if prop != null:
			_hand_prop = Node3D.new()
			_attachment("B_R_Hand").add_child(_hand_prop)
			_hand_prop.add_child(prop)
			prop.scale *= 0.01
	if is_instance_valid(_shield_prop):
		_shield_prop.queue_free()
		_shield_prop = null
	var shield_item := String(equipped.get("shield", ""))
	if shield_item != "":
		var shield := GearProps.model(shield_item)
		if shield != null:
			_shield_prop = Node3D.new()
			_attachment("B_L_Forearm").add_child(_shield_prop)
			_shield_prop.add_child(shield)
			shield.scale *= 0.01
			_shield_prop.position = Vector3(0.09, -0.14, 0.0)


func apply_weather(new_wetness: float, _exposure: float, _rain: float, _time: float, _detail: float, _daylight: float, _origin: Vector3) -> void:
	# Materiais compartilhados não aceitam o shader de molhado por
	# instância sem duplicar recurso por NPC; o valor fica guardado
	# para um passe futuro de materiais por instância (ver doc).
	wetness = new_wetness


func adjust_floor(terrain, floor_height: Callable, airborne: bool, dt: float) -> void:
	if terrain == null or airborne:
		position.y = lerpf(position.y, 0.0, 1.0 - exp(-14.0 * dt))
		return
	var base_y := global_position.y - position.y
	var ground: float = terrain.height(global_position.x, global_position.z)
	if floor_height.is_valid():
		ground = maxf(ground, float(floor_height.call(global_position.x, global_position.z, ground)))
	var lift := clampf(ground - base_y, 0.0, 0.18 * body_size)
	position.y = lift if lift > position.y else lerpf(position.y, lift, 1.0 - exp(-14.0 * dt))


# ------------------------------------------------------------------
# Animação procedural
# ------------------------------------------------------------------

func _clip_for(activity: String, moving: bool, running: bool, is_player: bool, carrying: bool) -> String:
	match activity:
		"fight":
			return "light_attack"
		"heavy", "heavy_attack":
			return "heavy_attack"
		"dodge":
			return "dodge"
		"block":
			return "block"
		"parry":
			return "parry"
		"hurt":
			return "hurt"
		"trip":
			return "trip"
		"death", "dead":
			return "death"
		"chop", "build":
			return "chop"
		"gather":
			return "gather"
		"fish":
			return "fish"
		"swim", "dive":
			return "swim"
		"jump":
			return "jump"
		"fall":
			return "fall"
		"land":
			return "land"
		"mount", "ride", "mounted", "sit":
			return "mount_sit"
	if moving:
		return "sprint" if running and is_player else ("run" if running else "walk")
	return "carry" if carrying else "idle"


func animate(dt: float, distance: float, running: bool, activity: String, carrying: bool, is_player: bool, progress: float = -1.0, _reach: Vector3 = Vector3.INF, _work_total: float = 0.0) -> void:
	if not visible or skeleton == null:
		return
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-14.0 * dt))
	visual_age += dt
	var moving := distance > maxf(0.0001, dt * 0.09)
	var next := _clip_for(activity, moving, running, is_player, carrying)
	if next != clip or activity != last_activity:
		_begin_blend(0.15)
		clip = next
		clip_time = 0.0
		stride_phase = 0.0
	last_activity = activity
	var duration := clip_duration(clip)
	var phase := 0.0
	if clip in ["walk", "run", "sprint"]:
		var stride := 0.75 if clip == "walk" else (1.5 if clip == "run" else 1.9)
		stride_phase = fposmod(stride_phase + distance / maxf(stride * body_size, 0.01), 1.0)
		phase = stride_phase
	elif progress >= 0.0 and clip in ["light_attack", "heavy_attack", "dodge", "parry", "hurt", "chop", "gather", "fish"]:
		phase = clampf(progress, 0.0, 1.0)
	else:
		clip_time += dt
		phase = fposmod(clip_time / duration, 1.0) if bool(CLIPS[clip].get("loop", true)) else clampf(clip_time / duration, 0.0, 1.0)
	_compute_pose(clip, phase, carrying)
	_apply_blend(dt)
	_apply_pose()
	_axe.visible = activity in ["chop", "build"]
	_rod.visible = activity == "fish"
	if is_instance_valid(_hand_prop):
		_hand_prop.visible = not carrying and activity not in ["swim", "dive"]
	if is_instance_valid(_shield_prop):
		_shield_prop.visible = not carrying and activity not in ["swim", "dive", "fish"]


func _begin_blend(seconds: float) -> void:
	for i in _pose_rot.size():
		_from_rot[i] = skeleton.get_bone_pose_rotation(i)
	_from_hips_drop = _hips_drop
	_blend_length = seconds
	_blend_timer = 0.0


func _apply_blend(dt: float) -> void:
	if _blend_timer >= _blend_length:
		return
	_blend_timer = minf(_blend_timer + dt, _blend_length)
	var weight := smoothstep(0.0, _blend_length, _blend_timer)
	for i in _pose_rot.size():
		_pose_rot[i] = _from_rot[i].slerp(_pose_rot[i], weight)
	_hips_drop = lerpf(_from_hips_drop, _hips_drop, weight)


func _apply_pose() -> void:
	for i in _pose_rot.size():
		skeleton.set_bone_pose_rotation(i, _pose_rot[i])
	skeleton.set_bone_pose_position(int(_bone_index["B_Hips"]), Vector3(0.0, -_hips_drop, 0.0))


func _rot(bone_name: String, axis: Vector3, angle: float) -> void:
	var index := int(_bone_index[bone_name])
	_pose_rot[index] = Quaternion(axis, angle) * _pose_rot[index]


func _compute_pose(clip_name: String, phase: float, carrying: bool) -> void:
	for i in _pose_rot.size():
		_pose_rot[i] = Quaternion.IDENTITY
	_hips_drop = 0.0
	var swing := sin(phase * TAU)
	var swing2 := sin(phase * TAU * 2.0)
	match clip_name:
		"idle", "carry":
			var breath := sin(visual_age * 1.6) * 0.03
			_rot("B_Spine2", Vector3.RIGHT, breath)
			_rot("B_L_UpperArm", Vector3.RIGHT, breath * 0.6)
			_rot("B_R_UpperArm", Vector3.RIGHT, -breath * 0.6)
			if clip_name == "carry":
				_carry_arms()
		"walk", "run", "sprint":
			var amp := 0.5 if clip_name == "walk" else (0.75 if clip_name == "run" else 0.9)
			_rot("B_L_Thigh", Vector3.RIGHT, swing * amp)
			_rot("B_R_Thigh", Vector3.RIGHT, -swing * amp)
			_rot("B_L_Shin", Vector3.RIGHT, -maxf(0.0, -swing) * amp * 1.1)
			_rot("B_R_Shin", Vector3.RIGHT, -maxf(0.0, swing) * amp * 1.1)
			_rot("B_L_Foot", Vector3.RIGHT, swing * 0.25)
			_rot("B_R_Foot", Vector3.RIGHT, -swing * 0.25)
			if carrying:
				_carry_arms()
			else:
				_rot("B_L_UpperArm", Vector3.RIGHT, -swing * amp * 0.75)
				_rot("B_R_UpperArm", Vector3.RIGHT, swing * amp * 0.75)
				_rot("B_L_Forearm", Vector3.RIGHT, 0.25 + maxf(0.0, swing) * 0.3)
				_rot("B_R_Forearm", Vector3.RIGHT, 0.25 + maxf(0.0, -swing) * 0.3)
			_rot("B_Spine2", Vector3.UP, swing * 0.08)
			_rot("B_Spine", Vector3.RIGHT, -0.06 if clip_name == "walk" else -0.18)
			_hips_drop = -absf(cos(phase * TAU)) * (0.025 if clip_name == "walk" else 0.05)
		"light_attack":
			var hit := clip_contact("light_attack") / clip_duration("light_attack")
			var arm := lerpf(-0.7, 1.7, smoothstep(0.0, hit, phase)) if phase < hit else lerpf(1.7, 0.1, smoothstep(hit, 1.0, phase))
			_rot("B_R_UpperArm", Vector3.RIGHT, arm)
			_rot("B_R_Forearm", Vector3.RIGHT, lerpf(0.9, 0.1, smoothstep(0.0, hit, phase)))
			_rot("B_Spine2", Vector3.UP, lerpf(0.25, -0.35, smoothstep(0.0, hit, phase)) if phase < hit else lerpf(-0.35, 0.0, smoothstep(hit, 1.0, phase)))
			_rot("B_L_UpperArm", Vector3.RIGHT, -0.4)
			_hips_drop = 0.04
		"heavy_attack":
			var hit := clip_contact("heavy_attack") / clip_duration("heavy_attack")
			var raise := smoothstep(0.0, hit * 0.8, phase)
			var strike := smoothstep(hit * 0.8, hit, phase) if phase < hit else 1.0 - smoothstep(hit, 1.0, phase)
			var arm := lerpf(-2.4 * raise, 1.5, strike)
			_rot("B_R_UpperArm", Vector3.RIGHT, arm)
			_rot("B_L_UpperArm", Vector3.RIGHT, arm * 0.9)
			_rot("B_Spine", Vector3.RIGHT, lerpf(0.22, -0.3, strike))
			_hips_drop = lerpf(0.02, 0.1, strike)
		"dodge":
			_rot("B_Hips", Vector3.RIGHT, -phase * TAU)
			_hips_drop = sin(phase * PI) * 0.45
			_rot("B_L_Thigh", Vector3.RIGHT, 0.8)
			_rot("B_R_Thigh", Vector3.RIGHT, 0.8)
			_rot("B_L_Shin", Vector3.RIGHT, -1.2)
			_rot("B_R_Shin", Vector3.RIGHT, -1.2)
		"block":
			_rot("B_L_UpperArm", Vector3.RIGHT, 0.9)
			_rot("B_L_Forearm", Vector3.RIGHT, 0.7)
			_rot("B_Spine2", Vector3.UP, 0.3)
			_hips_drop = 0.07
		"parry":
			var sweep := sin(clampf(phase, 0.0, 1.0) * PI)
			_rot("B_L_UpperArm", Vector3.UP, -sweep * 1.1)
			_rot("B_L_UpperArm", Vector3.RIGHT, 0.8)
			_rot("B_Spine2", Vector3.UP, sweep * 0.35)
		"hurt":
			var recoil := sin(clampf(phase, 0.0, 1.0) * PI)
			_rot("B_Spine", Vector3.RIGHT, recoil * 0.35)
			_rot("B_Head", Vector3.RIGHT, recoil * 0.3)
			_rot("B_L_UpperArm", Vector3.RIGHT, -recoil * 0.5)
			_rot("B_R_UpperArm", Vector3.RIGHT, -recoil * 0.5)
		"death":
			var fall := smoothstep(0.0, 0.55, phase)
			_rot("B_Hips", Vector3.RIGHT, -fall * PI * 0.5)
			_hips_drop = fall * 0.8
			_rot("B_L_UpperArm", Vector3.RIGHT, fall * 0.6)
			_rot("B_R_UpperArm", Vector3.RIGHT, -fall * 0.4)
		"chop":
			var raise := smoothstep(0.0, 0.45, phase)
			var strike := smoothstep(0.45, 0.58, phase)
			var arm := lerpf(-2.2 * raise, 0.9, strike)
			_rot("B_R_UpperArm", Vector3.RIGHT, arm)
			_rot("B_L_UpperArm", Vector3.RIGHT, arm * 0.92)
			_rot("B_Spine", Vector3.RIGHT, lerpf(0.15, -0.28, strike))
			_hips_drop = 0.05 + strike * 0.05
		"gather":
			var bend := smoothstep(0.15, 0.45, phase) * (1.0 - smoothstep(0.6, 0.9, phase))
			_rot("B_Spine", Vector3.RIGHT, -bend * 0.7)
			_rot("B_R_UpperArm", Vector3.RIGHT, bend * 1.1)
			_rot("B_L_Thigh", Vector3.RIGHT, bend * 0.3)
		"fish":
			var cast := smoothstep(0.25, 0.45, phase)
			_rot("B_R_UpperArm", Vector3.RIGHT, lerpf(-1.6, 1.2, cast))
			_rot("B_R_Forearm", Vector3.RIGHT, lerpf(0.6, 0.15, cast))
			_rot("B_L_UpperArm", Vector3.RIGHT, lerpf(-1.2, 0.8, cast))
			_rot("B_Spine", Vector3.RIGHT, -0.08)
		"mount_sit":
			_rot("B_L_Thigh", Vector3.RIGHT, 1.25)
			_rot("B_R_Thigh", Vector3.RIGHT, 1.25)
			_rot("B_L_Shin", Vector3.RIGHT, -1.15)
			_rot("B_R_Shin", Vector3.RIGHT, -1.15)
			_rot("B_L_UpperArm", Vector3.RIGHT, 0.35 + swing2 * 0.03)
			_rot("B_R_UpperArm", Vector3.RIGHT, 0.35 - swing2 * 0.03)
			_hips_drop = MOUNT_HIP_DROP
		"swim":
			_rot("B_L_UpperArm", Vector3.RIGHT, swing * 1.4)
			_rot("B_R_UpperArm", Vector3.RIGHT, -swing * 1.4)
			_rot("B_L_Thigh", Vector3.RIGHT, swing2 * 0.35)
			_rot("B_R_Thigh", Vector3.RIGHT, -swing2 * 0.35)
			_rot("B_Spine", Vector3.RIGHT, -0.5)
		"jump":
			_rot("B_L_Thigh", Vector3.RIGHT, 0.5)
			_rot("B_R_Thigh", Vector3.RIGHT, 0.35)
			_rot("B_L_UpperArm", Vector3.RIGHT, -1.8)
			_rot("B_R_UpperArm", Vector3.RIGHT, -1.8)
		"fall":
			_rot("B_L_Thigh", Vector3.RIGHT, 0.25)
			_rot("B_R_Thigh", Vector3.RIGHT, -0.2)
			_rot("B_L_UpperArm", Vector3.RIGHT, -2.4)
			_rot("B_R_UpperArm", Vector3.RIGHT, -2.4)
		"land":
			var crouch := sin(clampf(phase, 0.0, 1.0) * PI)
			_hips_drop = crouch * 0.22
			_rot("B_L_Thigh", Vector3.RIGHT, crouch * 0.7)
			_rot("B_R_Thigh", Vector3.RIGHT, crouch * 0.7)
			_rot("B_L_Shin", Vector3.RIGHT, -crouch * 0.9)
			_rot("B_R_Shin", Vector3.RIGHT, -crouch * 0.9)
		"trip":
			var fall := smoothstep(0.0, 0.5, phase) * (1.0 - smoothstep(0.7, 1.0, phase))
			_rot("B_Hips", Vector3.RIGHT, -fall * 0.9)
			_hips_drop = fall * 0.35
			_rot("B_L_UpperArm", Vector3.RIGHT, -fall * 1.6)
			_rot("B_R_UpperArm", Vector3.RIGHT, -fall * 1.6)


func _carry_arms() -> void:
	_rot("B_L_UpperArm", Vector3.RIGHT, 0.55)
	_rot("B_R_UpperArm", Vector3.RIGHT, 0.55)
	_rot("B_L_Forearm", Vector3.RIGHT, 1.15)
	_rot("B_R_Forearm", Vector3.RIGHT, 1.15)
