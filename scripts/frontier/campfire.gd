extends RefCounted

const Geo = preload("res://scripts/geometry.gd")

static func build(root: Node3D, origin: Vector3) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	ring.position = origin
	Geo.box_collider(ring, Vector3(0, .10, 0), Vector3(.85, .20, .85))
	for i in range(9):
		var point := Vector2.from_angle(TAU*float(i)/9.0) * .46
		var rock := Geo.box(ring, Vector3(point.x, .09, point.y), Vector3(.20, .16, .17), Color("#8a8372").lightened((i%3)*.07))
		rock.rotation.y = float(i)*.88
	var coal := Color("#453127")
	for i in range(3):
		var angle := float(i)*TAU/3.0
		var tip := Vector3(cos(angle)*.30, .09, sin(angle)*.30)
		Geo.limb(ring, tip, Vector3(0, .28, 0), .071, .055, coal)
	var fire := StandardMaterial3D.new()
	fire.albedo_color = Color("#ffbd62")
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var flame := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = .13
	mesh.height = .55
	mesh.radial_segments = 7
	mesh.rings = 3
	flame.mesh = mesh
	flame.material_override = fire
	flame.position.y = .38
	ring.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffa14d")
	light.light_energy = .85
	light.omni_range = 3.7
	light.position.y = .56
	ring.add_child(light)
