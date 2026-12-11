# LivingWorld — Fase 6: Floresta densa

Data: 2026-12-11. Módulo novo, nenhum arquivo antigo modificado — o jogo
continua funcionando igual até o hook abaixo ser aplicado no editor.
Godot não estava disponível aqui; nada foi compilado nem rodado.

## Arquivos novos

- `scripts/forest_density.gd` — `cluster_centers()`, `density_at()`,
  `clustered_position()`, `should_spawn_tree()`, `tree_cap()`,
  `grass_settings()`, chave `DENSE_FOREST_ENABLED` (false por padrão).
- `tests/forest_smoke.gd` — rodar: `godot --headless -s res://tests/forest_smoke.gd`
  (esperado: `FOREST_SMOKE: 0 failures`).

## O problema (números verificados)

- `trees.gd`, `setup()`: 3.000 tentativas uniformes, teto de 1.150 árvores
  em 1024x1024 m = 1 árvore a cada ~900 m², ~30 m uma da outra.
- `trees.gd`: raio de visualização de 65 m — o jogador vê umas 10-15
  árvores soltas, nunca uma floresta.
- `ground_cover.gd`: `CAPACITY = 1600` tufos, `grass_radius = 25` m.

## A solução

14 manchas de 40–60 m de raio, densidade 5–8x maior dentro e quase nada
fora. Teto de árvores 1.150 -> 3.500, só dentro das manchas. Grama
1.600 -> 6.000 tufos, raio 25 -> 40 m. O índice por setor e o raio de
65 m de `trees.gd` NÃO mudam — é o que impede o jogo de pesar.

## Hook 1 — ligar a floresta densa (trees.gd)

Em `scripts/trees.gd`, no início do arquivo, adicionar:

```gdscript
const ForestDensity = preload("res://scripts/forest_density.gd")
```

E em `setup()`, trocar o sorteio uniforme por sorteio em mancha, mantendo
todas as outras checagens (caminho da vila, distância da vila, bioma):

```gdscript
func setup(t: Node3D, seed_number: int) -> void:
    terrain = t
    seed_value = seed_number
    rng.seed = seed_number
    var cap: int = ForestDensity.tree_cap()
    var tries: int = ForestDensity.TREE_TRIES if ForestDensity.DENSE_FOREST_ENABLED else 3000
    for i in range(tries):
        if records.size() >= cap:
            break
        var point: Vector2
        if ForestDensity.DENSE_FOREST_ENABLED:
            point = ForestDensity.clustered_position(rng, seed_number)
        else:
            point = Vector2(rng.randf() * 1024, rng.randf() * 1024)
        var x: float = point.x
        var z: float = point.y
        var b = terrain.biome(x, z)
        if terrain.village_path(x, z) > 0.05 or Vector2(x, z).distance_to(terrain.VILLAGE) < 17.5:
            continue
        if ForestDensity.DENSE_FOREST_ENABLED:
            if not ForestDensity.should_spawn_tree(x, z, b, rng, seed_number):
                continue
        elif not (b == "forest" or (b == "field" and rng.randf() < .14)):
            continue
        records.append({"id": records.size(), "x": x, "z": z, "age": rng.randf_range(2, 65), "species": rng.randi_range(0, 2), "health": 100.0, "water": terrain.wet(x, z), "state": "alive", "direction": Vector2.RIGHT, "angle": 0.0, "broken": 0, "death": -1})
```

Depois, ligar a chave em `forest_density.gd`:
`const DENSE_FOREST_ENABLED := true`.

Atenção: com a chave ligada, o crescimento diário de árvores
(`trees.gd`, `daily()`, que já limita novos brotos a 2.000 registros)
precisa do mesmo teto — trocar o `2000` de lá por
`ForestDensity.tree_cap()` no mesmo passo.

## Hook 2 — grama densa (ground_cover.gd)

Em `scripts/ground_cover.gd`, trocar as duas constantes:

```gdscript
const CAPACITY := 6000
# ...
var grass_radius := 40
```

O `mm.instance_count = CAPACITY` e o `set_detail()` já usam a constante,
então nada mais precisa mudar. Se o FPS cair, voltar `grass_radius` para
25 antes de mexer em qualquer outra coisa — a grama é o primeiro custo
a cortar (plano, seção 13).

## O que testar no editor (ordem)

1. `godot --headless -s res://tests/forest_smoke.gd` -> 0 failures.
2. Com a chave DESLIGADA, abrir o jogo: a floresta tem que estar igual
   a antes (mesmas árvores, mesmo FPS).
3. Ligar a chave e abrir de novo: andar 1 minuto tem que entrar numa
   mancha densa de árvores. Medir o FPS antes e depois — a meta é não
   cair mais que 20%.
4. Aplicar o Hook 2 e repetir o teste de FPS.
