# LivingWorld — Fase 4: Mestre / Ensinar em jogo

Data: 2026-12-11. Commit da Fase 4 na main. Módulos novos, nenhum arquivo
antigo modificado — o jogo continua funcionando igual até os hooks abaixo
serem aplicados no editor. Godot não estava disponível aqui; nada foi
compilado nem rodado. Breno testa no editor.

## Arquivos novos

- `scripts/life/teaching.gd` — `can_teach()`, `teach_session()`,
  `choose_skill_to_teach()`, `find_student()`.
- `scripts/life/profile_migration.gd` — `migrate_person()` (v1 -> v2),
  `migrate_people()`, `version_of()`.
- `scripts/life/decision_bridge.gd` — `library_for_task()`,
  `task_allowed()`, `filtered_decide()`, `teach_offer()`.
- `tests/teaching_smoke.gd` — rodar: `godot --headless -s res://tests/teaching_smoke.gd`
  (esperado: `TEACHING_SMOKE: 0 failures`).

## Regras implementadas

- 3 habilidades numa mesma biblioteca -> Ensinar + título de Mestre
  (reaproveita `Knowledge.check_master()` da Fase 3).
- Ensinar 10 NPCs -> título de Ancião.
- Aprender com mestre abre a biblioteca no nível 0 (gatilho "foi_ensinado").
- Teto de 3 habilidades continua valendo para o aluno.

## Hook 1 — migração do save (obrigatório antes de qualquer outro)

`Profile.ensure()` (scripts/life/profile.gd, linha 13) retorna cedo quando
`life.version == 1`. Por isso a migração tem que rodar ANTES dele.

Em `society.gd`, no início de `setup()` e de `restore_resident()`, antes de
qualquer chamada a `Profile.ensure()` / `life.register()`:

```gdscript
const ProfileMigration = preload("res://scripts/life/profile_migration.gd")
# ...
for person in people:
    ProfileMigration.migrate_person(person)
```

E no carregamento do save (`world_save.gd` / `save_file.gd`, onde os moradores
são restaurados), a mesma chamada por morador, antes de `restore_resident()`.

Sem isso, saves antigos ficam na v1 e nunca ganham os campos de conhecimento.

## Hook 2 — filtrar a decisão (resident_mind.gd)

`decide()` devolve uma única melhor oferta e não conhece bibliotecas. A ponte
é `DecisionBridge.filtered_decide(mind, person, village, hour, observer, storm, sawyer)`.

Em `life/engine.gd`, em `decide_batch()`, onde hoje é chamado
`village.mind.decide(p, village, hour, observer, storm, sawyer)`, trocar por:

```gdscript
const DecisionBridge = preload("res://scripts/life/decision_bridge.gd")
# ...
var result: Dictionary = DecisionBridge.filtered_decide(village.mind, p, village, hour, observer, storm, sawyer)
```

Se a tarefa vencedora for de uma biblioteca trancada, o NPC volta a vagar
com o motivo "Ainda não aprendi a fazer isso." — nunca executa algo que não
aprendeu.

## Hook 3 — a tarefa "teach" (society.gd)

`resident_mind.decide()` ainda não oferece "teach". Para o mestre ensinar em
jogo, adicionar antes do `return result` de `decide()`:

```gdscript
# Oferta de ensino (Fase 4): só se for mestre e houver aluno por perto.
if Knowledge.is_unlocked(person, "ensinar"):
    for id in village.life.spatial.query(origin, 18.0, 10):
        if id == person.id:
            continue
        var student: Dictionary = village.people[id]
        if not student.alive:
            continue
        var offer_teach: Dictionary = DecisionBridge.teach_offer(person, student, id)
        if not offer_teach.is_empty():
            offer(result, "teach", float(offer_teach["score"]), String(offer_teach["reason"]), id)
            break
```

E em `society.gd`, em `act()`, adicionar o caso (o `match` tem um caso
padrão `_:` que hoje faria o mestre apenas vagar com a tarefa "teach"):

```gdscript
"teach":
    var student: Dictionary = people[person.decision_target]
    if not student.alive:
        return reconsider(person)
    if flat_distance(actor.position, student.actor.position) > 1.9:
        return move(person, student.actor.position, dt, 1.65)
    Teaching.teach_session(person, student, String(person.get("teach_skill", "")), day)
    return reconsider(person)
```

Atenção: o `decision_target` precisa guardar o id do aluno e a habilidade
escolhida precisa ir para `person["teach_skill"]` — o `teach_offer()` já
devolve `"skill"`, então quem chamar o `offer()` precisa copiar
`offer_teach["skill"]` para `person["teach_skill"]` no mesmo lugar onde
`p.decision_target` é gravado em `life/engine.gd` (`decide_batch()`).

## O que testar no editor (ordem)

1. `godot --headless -s res://tests/teaching_smoke.gd` -> 0 failures.
2. Carregar um save antigo: moradores devem migrar para v2 sem perder
   nome, traits, goals ou biography.
3. Forçar um roubo e ver a vítima desbloquear defesa; forçar um NPC a
   aprender 3 habilidades e ver o título de Mestre aparecer.
4. Com os hooks 2 e 3 aplicados, um mestre parado perto de um aluno deve
   receber a tarefa "teach" e o aluno deve aprender a habilidade.
