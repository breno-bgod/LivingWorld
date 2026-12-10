extends RefCounted
# Local optional artwork; all simulation, terrain contact and colliders remain independent.
const Illustrated = preload("res://scripts/illustrated_vegetation.gd")

static func view_basis() -> Basis:
	return Basis(Vector3.UP,PI*.25) * Basis(Vector3.RIGHT,-PI*.25)

static func stump_name(id: int) -> String:
	return "stump_%02d" % (posmod(id,7)+1)

static func log_name(id: int, species: int) -> String:
	var choices: Array = [3,6,8,9,12,7]
	if species==1: choices = [5,11]
	elif species==2: choices = [1,2,4,6,10]
	return "log_fallen_%02d" % int(choices[posmod(id,choices.size())])

static func upright(parent: Node3D, name: String, anchor: Vector3, height: float, width_factor: float) -> MeshInstance3D:
	var card := Illustrated.card(parent,name,Vector3.ZERO,height,width_factor,Color.WHITE,false,true)
	if card == null: return null
	var frame := view_basis()
	var scale_basis := Basis.from_scale(Vector3(height*width_factor,height,height))
	card.global_transform = Transform3D(frame*scale_basis,anchor+frame.y*height*.5)
	return card

static func log_card(parent: Node3D, name: String, center: Vector3, length: float, diameter: float, direction: Vector2) -> MeshInstance3D:
	var card := Illustrated.card(parent,name,Vector3.ZERO,1.0,1.0,Color.WHITE,false,true)
	if card != null:
		orient_log(card,name,center,length,diameter,direction)
	return card

static func orient_log(card: MeshInstance3D, name: String, center: Vector3, length: float, diameter: float, direction: Vector2) -> void:
	var tex := Illustrated.art(name)
	if tex == null: return
	var frame := view_basis()
	var world_dir := Vector3(direction.x,0,direction.y).normalized()
	if world_dir.length_squared()<.01: world_dir=Vector3.RIGHT
	var projected := Vector2(world_dir.dot(frame.x),world_dir.dot(frame.y))
	# The original art is drawn diagonally up to the right. Fit its long axis
	# to the projected fall direction without rotating the physical body.
	if projected.x<0: projected=-projected
	var height := maxf(diameter*1.30,length*.18)
	var width := maxf(diameter*1.4,length*projected.length()/.90)
	var ratio := float(tex.get_width())/float(tex.get_height())
	var painted_angle := atan2(height*.35,width*.90)
	var turn := Basis(Vector3.FORWARD,-(projected.angle()-painted_angle))
	var scale_basis := Basis.from_scale(Vector3(width/ratio,height,height))
	card.global_transform = Transform3D(frame*turn*scale_basis,center)

static func hide_procedural_meshes(parent: Node3D, except: MeshInstance3D) -> void:
	# Keep existing collision shapes, canopy node and all logical state.
	for child in parent.get_children():
		if child is MeshInstance3D and child!=except:
			child.hide()
