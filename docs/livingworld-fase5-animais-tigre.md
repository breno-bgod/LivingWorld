# LivingWorld — Fase 5: Animais + Tigre

Data: 2026-12-11. Módulos novos, nenhum arquivo antigo modificado — o jogo
continua funcionando igual até os hooks abaixo serem aplicados no editor.
Godot não estava disponível aqui; nada foi compilado nem rodado.

## Arquivos novos

- `scripts/ecosystem/animal_triggers.gd` — papéis (presa/predador),
  `decide_animal()`, `record_escape()`, `record_failed_hunt()`,
  `ensure_animal_fields()`, `cap_for()`.
- `scripts/ecosystem/tiger.gd` — `initial_state()`, `should_visit()`,
  `record_attack()`, `stage_for_visit()`, `is_prepared()`.
- `tests/animal_smoke.gd` — rodar: `godot --headless -s res://tests/animal_smoke.gd`
  (esperado: `ANIMAL_SMOKE: 0 failures`).

## Regras implementadas

- **Presa** (coelho, cervo, cabra, galinha): predador a menos de 15 m -> fugir.
  3 fugas sobrevividas -> "fuga melhorada": passa a se esconder em vez de
  correr em campo aberto.
- **Predador** (lobo): presa a menos de 10 m -> caçar; a menos de 30 m ->
  espreitar. 3 caçadas falhadas -> "caça adaptada" (em grupo / à noite).
- **Jogador:** conta como predador para a presa e como presa para o predador.
- **Tigre:** volta a cada 30 dias. Visita 1 = mãos e paus (Armas Brancas 0),
  2 = espadas (nível 2), 3 = escudos (nível 3), 4+ = arma de fogo ou magia
  (nível 4). O estado da vila é um dicionário simples
  (`tiger_visits`, `last_tiger_day`, `weapons_level`, `survived_attacks`)
  — guardar no save junto com a vila.

## Hook 1 — decisão dos animais

Onde hoje o ecossistema move os animais (o loop que atualiza
`h.animals` em `ecosystem/`), antes de mover cada animal:

```gdscript
const AnimalTriggers = preload("res://scripts/ecosystem/animal_triggers.gd")
# ...
AnimalTriggers.ensure_animal_fields(animal)
var decision: Dictionary = AnimalTriggers.decide_animal(
    animal, distancia_ate_predador_mais_proximo,
    distancia_ate_presa_mais_proxima, rng)
# "flee" / "hide" -> mover para longe do predador
# "hunt" / "stalk" -> mover em direção à presa
# "graze" / "rest" -> comportamento atual, sem mudança
```

Quando uma presa escapa de um ataque, chamar
`AnimalTriggers.record_escape(animal)`; quando um predador falha,
`AnimalTriggers.record_failed_hunt(animal)`.

## Hook 2 — o tigre

O tigre ainda não existe como espécie em `species.gd` (só há coelho, cervo,
lobo, cabra e galinha). Para adicioná-lo:

1. Em `species.gd`, adicionar à DATA:
   `"tiger": {"label": "Tigre", "adult": 900, "life": 5400, "gestation": 100,
   "chance": 0.0, "litter": 1, "feed": 0.0, "cap": 1, "meat": 8}`
   e incluir `"tiger"` em `PREDATORS` de `animal_triggers.gd` (já está lá).
   O `cap: 1` garante que só existe um tigre por vez.
2. No tick diário da vila, verificar `Tiger.should_visit(estado, dia)`; se
   sim, gerar o evento de ataque e chamar
   `Tiger.record_attack(estado, dia, sobreviveu)`.
3. O `unlock_level` devolvido por `record_attack()` deve ser aplicado aos
   moradores da vila via `DecisionFilter.apply_trigger(pessoa, "vila_atacada", dia)`
   — isso desbloqueia Armas Brancas para quem ainda não tem.

## Hook 3 — bandos por bioma (densidade)

O spawn atual (`population.gd`, `seed()`) espalha 47 animais pelo mapa
inteiro. Para o mundo parecer vivo, trocar o ponto de spawn
(`Habitat.point()`) por bandos: coelhos em grupo de 4–5 no campo, cervos
em grupo de 3–4 na floresta, cabras/galinhas perto da vila. Os tetos de
`species.gd` (coelho 32, cervo 18, lobo 6, cabra 16, galinha 20) não mudam.

## O que testar no editor (ordem)

1. `godot --headless -s res://tests/animal_smoke.gd` -> 0 failures.
2. Com o Hook 1 aplicado, chegar perto de um coelho: ele deve fugir;
   chegar perto de um lobo com fome: ele deve se aproximar.
3. Simular 2 ataques do tigre (Hook 2): na 2ª visita a vila deve ter
   desbloqueado Armas Brancas nível 2.
