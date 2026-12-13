extends Node3D
## QA do piloto A4 (integracao): spot-check de pivos base-centro e tris reais
## dos GLBs principais, via AABB local unificado das malhas importadas.
## Imprime linhas [QA] e sai. Rodar headless: ver test/README.md.
const KIT := "res://assets/biblioteca_3d/kits/kit_exterior/"
const ASSETS := [
	"arvore_hero", "arvore_jovem", "cluster_arvores",
	"grama_patch_1x1", "grama_patch_alta", "grama_patch_2x2",
	"mato_patch", "arbusto_patch", "rochas_grupo_a", "rochas_grupo_b",
	"samambaia_grupo", "flores_patch", "tronco_caido_set", "camp_corner",
	"ext_cha_lad_001_novo", "ext_cha_lad_002_praca", "ext_cha_lad_008_meiofio",
]

func _mesh_tris(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = idx_v if idx_v != null else PackedInt32Array()
		if idx.size() > 0:
			total += idx.size() / 3
		else:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			total += verts.size() / 3
	return total

func _ready() -> void:
	for asset in ASSETS:
		var ps := load(KIT + asset + "/" + asset + ".glb") as PackedScene
		if ps == null:
			print("[QA] %s FALHA: GLB nao carregou" % asset)
			continue
		var root := ps.instantiate() as Node3D
		add_child(root)
		var aabb := AABB()
		var first := true
		var tris := 0
		var stack: Array = [root]
		while stack.size() > 0:
			var node: Node = stack.pop_back()
			for c in node.get_children():
				stack.append(c)
			if node is MeshInstance3D:
				var mi := node as MeshInstance3D
				tris += _mesh_tris(mi.mesh)
				var rel := Transform3D.IDENTITY
				var anc: Node = mi
				while anc != null and anc != root:
					if anc is Node3D:
						rel = (anc as Node3D).transform * rel
					anc = anc.get_parent()
				var box: AABB = rel * mi.mesh.get_aabb()
				if first:
					aabb = box
					first = false
				else:
					aabb = aabb.merge(box)
		var pivot_ok := aabb.position.y > -0.06 and aabb.position.y < 0.06
		print("[QA] %s tris=%d aabb_min=(%.2f, %.2f, %.2f) aabb_size=(%.2f, %.2f, %.2f) pivo_base_centro=%s" % [
			asset, tris, aabb.position.x, aabb.position.y, aabb.position.z,
			aabb.size.x, aabb.size.y, aabb.size.z, "OK" if pivot_ok else "VERIFICAR"])
		root.queue_free()
	print("[QA] fim")
	get_tree().quit()
