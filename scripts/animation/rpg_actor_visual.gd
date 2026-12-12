extends Node3D

const Source = preload("res://assets/animation/rpg_character_rig.scn")
const Universal = preload("res://assets/animation/universal_humanoid.res")
const Clothing = preload("res://scripts/animation/rpg_clothing_mesh.gd")
const WetShader = preload("res://shaders/character_wet.gdshader")
const Geo = preload("res://scripts/geometry.gd")
const BodyActions = preload("res://scripts/animation/body_actions.gd")
const Items = preload("res://scripts/inventory/item_catalog.gd")
const GearProps = preload("res://scripts/inventory/prop_models.gd")
const WorkPose = preload("res://scripts/animation/rpg_work_pose.gd")
const Races = preload("res://scripts/life/races.gd")
const SCALE := .625
const IDLE := &"universal/Idle"
const WALK := &"universal/Walk"
const RUN := &"universal/Jog_Fwd"
const SPRINT := &"universal/Sprint"
const WORK_IDLE := &"UnarmedIdle"
const PUNCH_EXTENSION := .33
const ACTION_CLIPS := {
	"gather": &"UnarmedPickup", "fight": &"universal/Punch_Cross", "jump": &"universal/Jump_Start",
	"fall": &"universal/Jump", "land": &"universal/Jump_Land", "hurt": &"universal/Hit_Chest",
	"trip": &"UnarmedGetHitF1",
}
const ACTION_TIMES := {
	"gather": 1.1, "fight": .48, "jump": .4, "fall": .40, "land": .28, "hurt": .55, "trip": .62,
}
const STRIDES := {WALK: 1.28, RUN: 2.12, SPRINT: 2.56}
static var skins: Dictionary = {}

var skeleton: Skeleton3D
var animation: AnimationPlayer
var material: ShaderMaterial
var model: MeshInstance3D
var clip := IDLE
var last_activity := ""
var body_size := 1.0
# Fase 13: proporções da raça sobre o rig existente.
var race_height := 1.0
var race_width := 1.0
var race_limb := 1.0
var race_feature_node: Node3D
var target_yaw := 0.0
var carried_hand: Node3D
var carried_shield: Node3D
var inventory_hand := ""
var inventory_shield := ""
var appearance: Array
var mesh_key := ""
var axe: Node3D
var hammer: Node3D
var rod: Node3D
var fishing_line: MeshInstance3D
var fishing_float: Node3D
var line_mesh: ImmediateMesh
var line_material: StandardMaterial3D
var chest_bone: int
var visual_age := 0.0
var stride_phase := 0.0
var from_rotations: Array[Quaternion] = []
var from_positions := PackedVector3Array()
var transition_length := 0.0
var transition_timer := 0.0
var right_upper: int
var left_upper: int
var lower_arms := PackedInt32Array()
var hands := PackedInt32Array()
var foot_bones := PackedInt32Array()
var soles := PackedVector3Array()

func setup(shirt: Color, skin: Color, hair: Color, style: int, sex: int, age_group: int, factor: float) -> void:
	name = "RPGCharacter"
	var source := Source.instantiate() as Node3D
	add_child(source)
	skeleton = source.get_node("Armature/Skeleton3D") as Skeleton3D
	animation = source.get_node("AnimationPlayer") as AnimationPlayer
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation.add_animation_library(&"universal", Universal)

	appearance = [shirt,skin,hair,style,sex,age_group]
	model = MeshInstance3D.new()
	model.name = "HandcraftedClothes"
	model.skin = skeleton.create_skin_from_rest_transforms()
	model.skeleton = NodePath("..")
	model.custom_aabb = AABB(Vector3(-143, -20, -95), Vector3(286, 325, 190))
	material = ShaderMaterial.new()
	material.shader = WetShader
	material.set_shader_parameter("use_mesh_colors", true)
	model.material_override = material
	skeleton.add_child(model)
	update_clothing({})

	right_upper = skeleton.find_bone("B_R_UpperArm")
	left_upper = skeleton.find_bone("B_L_UpperArm")
	chest_bone = skeleton.find_bone("B_Spine2")
	for side in ["L", "R"]:
		lower_arms.append(skeleton.find_bone("B_%s_Forearm" % side))
		hands.append(skeleton.find_bone("B_%s_Hand" % side))
		var index := skeleton.find_bone("B_%s_Foot" % side)
		var rest := skeleton.get_bone_global_rest(index)
		foot_bones.append(index)
		soles.append(rest.affine_inverse() * Vector3(rest.origin.x, -1.0, rest.origin.z - 11.0))
	add_tools()
	set_body_size(factor)
	animation.play(IDLE)
	animation.advance(0.0)

func set_body_size(factor: float) -> void:
	body_size = factor
	_apply_race_scale()


## Fase 13: aplica as proporções da raça ao rig com esqueleto:
## altura/largura na escala do nó, membros por escala de pose dos
## ossos dos braços/pernas e o traço primitivo (orelhas/barba) num
## BoneAttachment3D da cabeça. Placeholder até os modelos 3D do
## Breno — a tabela de raças não muda quando eles chegarem.
func set_race(race_id: String) -> void:
	var data := Races.data_of(race_id)
	race_height = float(data.get("height", 1.0))
	race_width = float(data.get("width", 1.0))
	race_limb = float(data.get("limb", 1.0))
	_apply_race_scale()
	if skeleton == null:
		return
	for bone_name in ["B_L_UpperArm", "B_R_UpperArm", "B_L_Forearm", "B_R_Forearm", "B_L_Thigh", "B_R_Thigh", "B_L_Shin", "B_R_Shin", "B_L_Calf", "B_R_Calf"]:
		var index := skeleton.find_bone(bone_name)
		if index >= 0:
			skeleton.set_bone_pose_scale(index, Vector3(1.0, race_limb, 1.0))
	if is_instance_valid(race_feature_node):
		race_feature_node.queue_free()
		race_feature_node = null
	var feature := String(data.get("feature", ""))
	if feature == "":
		return
	var head_index := skeleton.find_bone("B_Head")
	if head_index < 0:
		return
	var attachment := BoneAttachment3D.new()
	skeleton.add_child(attachment)
	attachment.bone_name = "B_Head"
	race_feature_node = attachment
	var skin_color: Color = appearance[1] if appearance.size() > 1 else Color("#e5ac7d")
	var hair_color: Color = appearance[2] if appearance.size() > 2 else Color("#382520")
	match feature:
		"ears":
			for side in [-1.0, 1.0]:
				Geo.limb(attachment, Vector3(side * 8.0, 2.0, 0.0), Vector3(side * 16.0, 8.0, -1.0), 1.6, 0.5, skin_color)
		"beard":
			Geo.box(attachment, Vector3(0, -6.0, 6.0), Vector3(11.0, 9.0, 5.0), hair_color)
			Geo.box(attachment, Vector3(0, -12.0, 5.0), Vector3(8.0, 8.0, 4.0), hair_color)


func _apply_race_scale() -> void:
	scale = Vector3(SCALE * body_size * race_width, SCALE * body_size * race_height, SCALE * body_size * race_width)

func orient(direction: Vector3, immediate: bool = false) -> void:
	if direction.length_squared() < .0001:
		return
	target_yaw = atan2(-direction.x, -direction.z)
	if immediate:
		rotation.y = target_yaw

func animate(dt: float, distance: float, running: bool, activity: String, carrying: bool, is_player: bool, progress: float = -1.0, reach: Vector3 = Vector3.INF, work_total: float = 0.0) -> void:
	if not visible:
		return
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-14.0 * dt))
	var moving := distance > maxf(.0001, dt * .09)
	var next: StringName = ACTION_CLIPS.get(activity, IDLE)
	if activity == "fight" and inventory_hand == "Espada curta" and animation.has_animation(&"universal/Sword_Attack"):
		next = &"universal/Sword_Attack"
	if activity in ["chop", "build", "fish", "swim", "dive"]:
		next = WORK_IDLE
	elif activity in ["", "idle"] and moving:
		next = (SPRINT if is_player else RUN) if running else WALK
	var updated_activity := last_activity != activity
	if next != clip or updated_activity:
		var blend := .17
		if STRIDES.has(next) and STRIDES.has(clip):
			blend = .20
		elif activity in ["jump", "fight", "hurt"]:
			blend = .085
		elif activity in ["fall", "land"]:
			blend = .12
		begin_transition(blend)
	if updated_activity:
		visual_age = 0.0
	if next != clip:
		if STRIDES.has(next) and not STRIDES.has(clip):
			stride_phase = 0.0
		skeleton.reset_bone_poses()
		animation.play(next)
		clip = next
		animation.advance(0.0)
	visual_age += dt
	last_activity = activity
	var duration := animation.get_animation(clip).length
	if STRIDES.has(clip):
		var stride: float = STRIDES[clip] * body_size
		stride_phase = fposmod(stride_phase + minf(distance / stride, dt * 2.25 / duration), 1.0)
		animation.seek(stride_phase * duration, true)
	elif ACTION_CLIPS.has(activity):
		var phase := clampf(progress, 0.0, 1.0)
		if progress < 0.0:
			var seconds: float = ACTION_TIMES.get(activity, duration)
			phase = fposmod(visual_age / seconds, 1.0) if activity == "gather" else clampf(visual_age / seconds, 0.0, 1.0)
		if activity == "fight":
			var hit_at := BodyActions.FIGHT_CONTACT / BodyActions.FIGHT_DURATION
			phase = lerpf(0.0, PUNCH_EXTENSION, phase / hit_at) if phase < hit_at else (
				lerpf(PUNCH_EXTENSION, 1.0, (phase - hit_at) / (1.0 - hit_at))
			)
		animation.seek(minf(duration - .0001, phase * duration), true)
	else:
		animation.advance(dt)

	var tool: Node3D = null
	var tool_axis := Vector3.FORWARD
	var fishing_stage := 0.0
	match activity:
		"gather":
			if reach.is_finite():
				var reach_phase := progress if progress >= 0.0 else fposmod(visual_age / 1.1, 1.0)
				var reach_weight := smoothstep(.14, .38, reach_phase) * (1.0 - smoothstep(.52, .84, reach_phase))
				guide_hand(0, skeleton.to_local(reach), reach_weight)
		"chop", "build":
			var phase := WorkPose.chop_phase(progress, work_total, visual_age * (1.55 if activity == "build" else 1.0))
			var swing := WorkPose.chop(phase, activity == "build")
			var bending := smoothstep(.48, .74, phase) * (1.0 - smoothstep(.80, 1.0, phase))
			rotate_upper(chest_bone, Vector3.RIGHT, -.24 * bending)
			guide_hand(1, chest_point() + swing[0], 1.0)
			tool_axis = swing[1]
			if reach.is_finite() and bending > .0:
				var toward := (skeleton.to_local(reach) - hand_position(1)).normalized()
				if not toward.is_zero_approx():
					tool_axis = tool_axis.lerp(toward, bending * .6).normalized()
			if activity == "chop":
				guide_hand(0, hand_position(1) - tool_axis * 17.0, .94)
				tool = axe
			else:
				guide_hand(0, chest_point() + Vector3(-26, -29, -40), .68)
				tool = hammer
		"fish":
			fishing_stage = WorkPose.fishing_phase(progress, work_total, visual_age)
			var cast := WorkPose.fish(fishing_stage, visual_age)
			rotate_upper(chest_bone, Vector3.RIGHT, .17 * maxf(0.0, fishing_stage - WorkPose.CAST_SECONDS))
			guide_hand(1, chest_point() + cast[0], 1.0)
			tool_axis = cast[1]
			guide_hand(0, hand_position(1) - tool_axis * 13.0, .86)
			tool = rod
		"swim", "dive":
			var swing := sin(visual_age * 5.0) * .78
			rotate_upper(right_upper, Vector3.RIGHT, swing)
			rotate_upper(left_upper, Vector3.RIGHT, -swing)
		_:
			if carrying:
				guide_hand(1, chest_point() + Vector3(19, -36, -39), .83)
				guide_hand(0, chest_point() + Vector3(-19, -36, -39), .83)
	apply_transition(dt)
	update_gear(tool, tool_axis)
	update_inventory_pose(tool, tool_axis, activity, carrying)
	update_fishing_line(fishing_stage, reach, tool == rod)

func begin_transition(seconds: float) -> void:
	from_rotations.clear()
	from_positions.clear()
	for i in skeleton.get_bone_count():
		from_rotations.append(skeleton.get_bone_pose_rotation(i))
		from_positions.append(skeleton.get_bone_pose_position(i))
	transition_length = seconds
	transition_timer = 0.0

func apply_transition(dt: float) -> void:
	if transition_timer >= transition_length:
		return
	transition_timer = minf(transition_timer + dt, transition_length)
	var weight := smoothstep(0.0, transition_length, transition_timer)
	for i in from_rotations.size():
		var rotation_pose := skeleton.get_bone_pose_rotation(i)
		var position_pose := skeleton.get_bone_pose_position(i)
		skeleton.set_bone_pose_rotation(i, from_rotations[i].slerp(rotation_pose, weight))
		skeleton.set_bone_pose_position(i, from_positions[i].lerp(position_pose, weight))

func chest_point() -> Vector3:
	return skeleton.get_bone_global_pose(chest_bone).origin

func hand_position(side: int) -> Vector3:
	return skeleton.get_bone_global_pose(hands[side]).origin

func guide_hand(side: int, target: Vector3, weight: float) -> void:
	if weight < .001:
		return
	var upper := left_upper if side == 0 else right_upper
	var lower := lower_arms[side]
	var wrist := hands[side]
	var root := skeleton.get_bone_global_pose(upper).origin
	var elbow := skeleton.get_bone_global_pose(lower).origin
	var hand := hand_position(side)
	var wish := hand.lerp(target, weight)
	var toward := (wish - root).normalized()
	if toward.is_zero_approx():
		return
	var bicep := root.distance_to(elbow)
	var forearm := elbow.distance_to(hand)
	var reach := clampf(root.distance_to(wish), absf(bicep - forearm) + 1.0, bicep + forearm - 1.0)
	var line := (reach * reach + bicep * bicep - forearm * forearm) / (2.0 * reach)
	var outward := -1.0 if side == 0 else 1.0
	var pole := Vector3(outward * .78, -.88, .36)
	var bend := (pole - toward * pole.dot(toward)).normalized()
	var joint := toward * line + bend * sqrt(maxf(0, bicep * bicep - line * line))
	aim_limb(upper, lower, joint, 1.0)
	aim_limb(lower, wrist, root + toward * reach - skeleton.get_bone_global_pose(lower).origin, 1.0)

func aim_limb(index: int, child: int, target: Vector3, weight: float) -> void:
	var pose := skeleton.get_bone_global_pose(index)
	var child_pose := skeleton.get_bone_global_pose(child)
	var direction := (child_pose.origin - pose.origin).normalized()
	if direction.is_zero_approx():
		return
	var adjustment := Quaternion(direction, target.normalized())
	pose.basis = Basis(Quaternion.IDENTITY.slerp(adjustment, weight)) * pose.basis
	skeleton.set_bone_global_pose(index, pose)

func rotate_upper(index: int, axis: Vector3, angle: float) -> void:
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(index, pose)

func adjust_floor(terrain, floor_height: Callable, airborne: bool, dt: float) -> void:
	var lift := 0.0
	if terrain != null and not airborne:
		skeleton.force_update_all_bone_transforms()
		for i in foot_bones.size():
			var foot := skeleton.to_global(skeleton.get_bone_global_pose(foot_bones[i]) * soles[i])
			var ground: float = terrain.height(foot.x, foot.z)
			if floor_height.is_valid():
				ground = maxf(ground, float(floor_height.call(foot.x, foot.z, ground)))
			lift = maxf(lift, ground - foot.y + position.y)
	lift = minf(lift, .18 * body_size)
	position.y = lift if lift > position.y else lerpf(position.y, lift, 1.0 - exp(-14.0 * dt))

func set_inventory_gear(equipped: Dictionary) -> void:
	update_clothing(equipped)
	var hand := String(equipped.get("hand",""))
	var shield := String(equipped.get("shield",""))
	if hand != inventory_hand:
		inventory_hand = hand
		carried_hand = swap_prop(carried_hand, hand, 63.0, -PI*.5)
	if shield != inventory_shield:
		inventory_shield = shield
		carried_shield = swap_prop(carried_shield, shield, 81.0, 0.0)
	update_inventory_pose(null, Vector3.FORWARD, "idle", false)

func update_clothing(equipped: Dictionary) -> void:
	var outfit := {}
	var pieces := PackedStringArray()
	for slot in Items.GARMENT_SLOTS:
		var item := String(equipped.get(slot,""))
		var data: Dictionary = Items.EQUIPMENT.get(item,{})
		if data.get("slot","") == slot:
			outfit[slot] = data
		pieces.append(item if outfit.has(slot) else "")
	var key := str(appearance)+"/"+"/".join(pieces)
	if key == mesh_key:
		return
	if not skins.has(key):
		skins[key] = Clothing.new().build(skeleton, appearance[0], appearance[1], appearance[2],
			appearance[3], appearance[4], appearance[5], outfit)
		if skins.size() > 64:
			skins.erase(skins.keys().front())
	model.mesh = skins[key]
	mesh_key = key

func swap_prop(previous: Node3D, item: String, size_factor: float, tilt: float) -> Node3D:
	if is_instance_valid(previous):
		skeleton.remove_child(previous)
		previous.queue_free()
	return mount_item(item, size_factor, tilt)

func mount_item(item: String, scale_factor: float, tilt: float) -> Node3D:
	var mesh := GearProps.model(item)
	if mesh == null:
		return null
	var attachment := Node3D.new()
	skeleton.add_child(attachment)
	attachment.add_child(mesh)
	mesh.scale *= scale_factor
	mesh.rotation.x += tilt
	return attachment

func update_inventory_pose(tool: Node3D, axis: Vector3, activity: String, carrying: bool) -> void:
	if is_instance_valid(carried_hand):
		var use_axe := tool == axe and inventory_hand == "Machado de lenhador"
		if use_axe:
			axe.hide()
		var aim := axis if use_axe else Vector3(.22, -.8, -.48)
		var lift := Vector3.RIGHT if absf(aim.normalized().dot(Vector3.UP)) > .96 else Vector3.UP
		carried_hand.transform = Transform3D(Basis.looking_at(aim.normalized(), lift), hand_position(1))
		carried_hand.visible = not carrying and (tool == null or use_axe) and activity not in ["swim", "dive"]
		if activity == "fight":
			carried_hand.transform = skeleton.get_bone_global_pose(hands[1])
	if is_instance_valid(carried_shield):
		carried_shield.position = hand_position(0) + Vector3(-13, 7, -6)
		carried_shield.rotation.y = PI + .24
		carried_shield.visible = not carrying and activity not in ["swim", "dive", "fish"]

func update_gear(tool: Node3D, axis: Vector3) -> void:
	axe.visible = tool == axe
	hammer.visible = tool == hammer
	rod.visible = tool == rod
	if tool == null:
		return
	var up := Vector3.RIGHT if absf(axis.dot(Vector3.UP)) > .96 else Vector3.UP
	tool.transform = Transform3D(Basis.looking_at(axis, up), hand_position(1))

func update_fishing_line(stage: float, reach: Vector3, fishing: bool) -> void:
	var show_line := fishing and reach.is_finite() and stage >= .62
	fishing_line.visible = show_line
	fishing_float.visible = show_line
	if not show_line:
		return
	var tip := rod.transform * Vector3(0, 0, -104)
	var water := skeleton.to_local(reach)
	var pull := clampf(stage - WorkPose.CAST_SECONDS, 0.0, 1.0)
	var cast_out := smoothstep(.62, 1.03, stage)
	var end := tip.lerp(water, cast_out * (1.0 - pull * .82))
	end.y += sin(visual_age * 4.5) * 1.3 * (1.0 - pull)
	fishing_float.position = end
	line_mesh.clear_surfaces()
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, line_material)
	for i in range(9):
		var follow := i / 8.0
		var p := tip.lerp(end, follow)
		p.y -= sin(follow * PI) * (7.0 + pull * 5.0)
		line_mesh.surface_add_vertex(p)
	line_mesh.surface_end()

func add_tools() -> void:
	axe = Node3D.new()
	skeleton.add_child(axe)
	Geo.limb(axe, Vector3(0, 0, 21), Vector3(0, 0, -49), 2.2, 1.7, Color("#714c32"))
	Geo.box(axe, Vector3(0, -4, -46), Vector3(4, 14, 11), Color("#8b9b96"))
	Geo.box(axe, Vector3(0, -9, -47), Vector3(3, 4, 15), Color("#b3bfb7"))
	hammer = Node3D.new()
	skeleton.add_child(hammer)
	Geo.limb(hammer, Vector3(0, 0, 8), Vector3(0, 0, -28), 2.0, 1.6, Color("#806045"))
	Geo.box(hammer, Vector3(0, 0, -28), Vector3(7, 13, 6), Color("#a3a99d"))
	rod = Node3D.new()
	skeleton.add_child(rod)
	Geo.limb(rod, Vector3(0, 0, 9), Vector3(0, 0, -10), 2.6, 2.2, Color("#6f4d31"))
	Geo.limb(rod, Vector3(0, 0, -8), Vector3(0, 0, -62), 1.95, 1.05, Color("#9c7346"))
	Geo.limb(rod, Vector3(0, 0, -62), Vector3(0, 0, -104), 1.05, .4, Color("#b49869"))
	fishing_line = MeshInstance3D.new()
	fishing_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line_mesh = ImmediateMesh.new()
	fishing_line.mesh = line_mesh
	line_material = StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color("#e2d9b8")
	skeleton.add_child(fishing_line)
	fishing_float = Node3D.new()
	skeleton.add_child(fishing_float)
	Geo.ball(fishing_float, Vector3.ZERO, 3.2, Color("#c66947"), 7)
	Geo.ball(fishing_float, Vector3(0, 2.2, 0), 1.7, Color("#eed7aa"), 6)
	axe.hide()
	hammer.hide()
	rod.hide()
	fishing_line.hide()
	fishing_float.hide()

func apply_weather(wetness: float, exposure: float, rain: float, time: float, detail: float, daylight: float, origin: Vector3) -> void:
	material.set_shader_parameter("wetness", wetness)
	material.set_shader_parameter("rain_exposure", exposure)
	material.set_shader_parameter("rain_amount", rain)
	material.set_shader_parameter("weather_time", time)
	material.set_shader_parameter("wet_detail", detail)
	material.set_shader_parameter("wet_daylight", daylight)
	material.set_shader_parameter("actor_origin", origin)
