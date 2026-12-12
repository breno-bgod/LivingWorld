extends SceneTree
## Fase 15: smoke test da fábrica de humanoide primitivo (só funções
## puras de primitive_humanoid.gd e races.gd — não cria nó nem cena).
## Rodar: godot --headless -s res://tests/humanoid_smoke.gd
## Imprime "HUMANOID_SMOKE: N failures" e sai 0 (ok) ou 1.

const Humanoid = preload("res://scripts/animation/primitive_humanoid.gd")
const Races = preload("res://scripts/life/races.gd")

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	# Árvore de articulações: 17 ossos, nomes únicos, pai antes do filho.
	check(Humanoid.joint_count() == 17, "17 articulacoes")
	var names := Humanoid.joint_names()
	var seen := {}
	for bone_name in names:
		check(not seen.has(bone_name), "nome unico: " + bone_name)
		seen[bone_name] = true
	for bone_name in names:
		var parent := Humanoid.parent_of(bone_name)
		if parent != "":
			check(names.find(parent) >= 0 and names.find(parent) < names.find(bone_name), "pai antes do filho: " + bone_name)
	check(Humanoid.parent_of("B_Hips") == "", "quadril e a raiz")
	check(Humanoid.parent_of("B_Head") == "B_Neck", "cabeca filha do pescoco")
	# Altura montada a partir dos deslocamentos: perna + tronco ~ base.
	var leg := -Humanoid.rest_offset("B_L_Thigh").y - Humanoid.rest_offset("B_L_Shin").y - Humanoid.rest_offset("B_L_Foot").y
	check(absf(leg - 0.88) < 0.001, "perna soma 0.88m")
	var hips_y := Humanoid.rest_offset("B_Hips").y
	check(absf(hips_y - leg - 0.08) < 0.001, "pe toca o chao (quadril 0.96, perna 0.88)")
	# Proporções por raça vêm da tabela da Fase 13, sem número novo.
	var human := Humanoid.proportions("human")
	var elf := Humanoid.proportions("elf")
	var dwarf := Humanoid.proportions("dwarf")
	check(human == Vector3.ONE, "humano e a base 1.0")
	check(elf.y > human.y and human.y > dwarf.y, "altura elfo > humano > anao")
	check(elf.x < human.x and dwarf.x > human.x, "largura elfo < humano < anao")
	check(elf.z > 1.0 and dwarf.z < 1.0, "membros elfo longos, anao curtos")
	check(Humanoid.proportions("desconhecida") == Vector3.ONE, "raca desconhecida vira humano")
	# Clipes: durações positivas e contatos dentro da duração.
	for clip_name in Humanoid.CLIPS:
		check(Humanoid.clip_duration(clip_name) > 0.0, "duracao positiva: " + clip_name)
		var contact := Humanoid.clip_contact(clip_name)
		check(contact < 0.0 or contact < Humanoid.clip_duration(clip_name), "contato dentro do clipe: " + clip_name)
	# Tempos Souls iguais aos da Fase 9.1 (combat.gd).
	check(Humanoid.clip_duration("light_attack") == 0.48 and Humanoid.clip_contact("light_attack") == 0.18, "leve 0.48/0.18")
	check(Humanoid.clip_duration("heavy_attack") == 0.85 and Humanoid.clip_contact("heavy_attack") == 0.45, "pesado 0.85/0.45")
	check(Humanoid.clip_contact("light_attack") < Humanoid.clip_contact("heavy_attack"), "leve bate antes do pesado")
	check(Humanoid.DODGE_IFRAME_START >= 0.0 and Humanoid.DODGE_IFRAME_END <= Humanoid.clip_duration("dodge"), "i-frames dentro da esquiva")
	check(Humanoid.DODGE_IFRAME_START < Humanoid.DODGE_IFRAME_END, "janela de i-frames valida")
	# Traços derivados da articulação: orelha nasce na superfície da
	# cabeça, barba abaixo do queixo — nada de coordenada estimada.
	var ear_l := Humanoid.trait_offset("ears", -1.0)
	var ear_r := Humanoid.trait_offset("ears", 1.0)
	check(absf(absf(ear_l.x) - Humanoid.HEAD_RADIUS) < 0.001 and absf(absf(ear_r.x) - Humanoid.HEAD_RADIUS) < 0.001, "orelhas na superficie da cabeca")
	check(ear_l.x < 0.0 and ear_r.x > 0.0, "orelhas em lados opostos")
	check(Humanoid.trait_offset("beard", 0.0).y < 0.0, "barba abaixo do queixo")
	check(Humanoid.trait_offset("", 0.0) == Vector3.ZERO, "sem traco, sem deslocamento")
	# Chaves do cache de malhas: únicas por segmento, estáveis.
	var keys := {}
	for args in [["cyl", 0.055, 0.043, 0.27], ["cyl", 0.075, 0.059, 0.43], ["box", 0.08, 0.05, 0.22], ["sph", 0.115, 0.0, 0.0]]:
		var key := Humanoid.mesh_cache_key(args[0], args[1], args[2], args[3])
		check(not keys.has(key), "chave unica: " + key)
		keys[key] = true
	check(Humanoid.mesh_cache_key("cyl", 0.055, 0.043, 0.27) == Humanoid.mesh_cache_key("cyl", 0.055, 0.043, 0.27), "chave estavel")
	# Spec: raça saneada e cores preservadas.
	var spec := Humanoid.spec_from(Color.RED, Color.GREEN, Color.BLUE, 1, 0, 2, "elf")
	check(spec["race"] == "elf" and spec["shirt"] == Color.RED, "spec guarda raca e cores")
	check(Humanoid.spec_from(Color.RED, Color.GREEN, Color.BLUE, 0, 0, 2, "x")["race"] == Races.DEFAULT_ID, "spec saneia raca")
	# Orçamento de performance declarado.
	check(Humanoid.MAX_FACTORY_ACTORS > 0 and Humanoid.MAX_FACTORY_ACTORS <= 32, "teto de atores com fabrica")
	check(Humanoid.MOUNT_HIP_DROP > 0.0 and Humanoid.MOUNT_HIP_DROP < 0.6, "queda do quadril na montaria")
	print("HUMANOID_SMOKE: %d failures" % failures)
	quit(0 if failures == 0 else 1)
