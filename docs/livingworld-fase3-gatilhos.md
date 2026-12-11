# LivingWorld — Fase 3: Travas, gatilhos e aprendizado

**Status: módulos prontos + smoke test. Hook de decisão pendente (ver abaixo).**
**Base verificada:** main em `1aee006` — `life/profile.gd` (48 linhas),
`life/engine.gd`, `resident_mind.gd` (111 linhas), `life/goals.gd`,
`life/chronicle.gd` e `life/needs.gd` lidos do GitHub.

## O que esta fase entregou

| Arquivo | O que é |
|---|---|
| `scripts/life/knowledge.gd` | Ficha de conhecimento: bibliotecas abertas, XP/nível, teto de 3 habilidades, mestre/ensinar, ancião |
| `scripts/life/decision_filter.gd` | Filtro (só biblioteca aberta entra no cardápio), 10 primeiros gatilhos, peso v1 e sorteio ponderado |
| `tests/knowledge_smoke.gd` | Smoke test no padrão do repo (`godot --headless -s res://tests/knowledge_smoke.gd`) |

## O que mudou no comportamento do jogo

**Nada ainda.** Nenhum arquivo existente foi alterado. Os módulos novos só
existem; ninguém os chama. Isso é proposital: o hook abaixo mexe no coração
da decisão do NPC e precisa ser testado no editor.

## Por que o hook não foi aplicado direto aqui

1. **`life/profile.gd` já tem o lugar certo.** `Profile.ensure()` cria
   `person.life` com `skills`, `known`, `learning` e `region_id`.
   `Knowledge.ensure_knowledge()` foi escrito para **somar** campos a esse
   `life` existente (bibliotecas, XP, título), não para substituí-lo.
   Mas `Profile.ensure()` tem um retorno antecipado: se
   `person.life.version == 1`, ele sai sem tocar em nada (profile.gd).
   Ou seja, NPCs de saves antigos nunca ganhariam os campos novos sem
   uma migração — e migração de save sem testar no Godot é como apagar
   save dos outros.
2. **`resident_mind.decide()` já é um sistema de ofertas com score**
   (`offer()` só aceita score maior que o atual). O filtro certo é
   **antes** de cada `offer()`: descartar a oferta se a ação não estiver
   em `DecisionFilter.available_action_ids(person)`. São ~15 pontos de
   `offer()` para filtrar — um por um, com teste. Fazer isso às cegas,
   sem rodar o jogo, arrisca deixar o NPC sem nenhuma oferta válida
   (tarefa "wander" para sempre) ou quebrar o `decide()` da fronteira,
   que retorna antes (`if village.frontier != null: return ...`).
3. **Os gatilhos precisam de quem dispare.** Hoje não existe nenhum lugar
   no código que diga "este NPC foi roubado" ou "esta vila foi atacada"
   de forma centralizada. O disparo tem que nascer nos eventos que já
   existem (roubo no comércio, ataque de predador, fome em `needs.daily`),
   um por vez, com teste.

## Hook da Fase 3 (para fazer no editor, com o jogo rodando)

### Passo 1 — migrar a ficha (life/profile.gd, função `ensure()`)

Depois do retorno antecipado de `version == 1`, chamar
`Knowledge.ensure_knowledge(person)`. Assim NPCs novos **e** de saves
antigos ganham os campos, sem apagar `skills`/`known` existentes.

### Passo 2 — filtrar as ofertas (scripts/resident_mind.gd, função `decide()`)

No início de `decide()`, depois do retorno da fronteira:

```gdscript
var allowed: Array = DecisionFilter.available_action_ids(person)
```

E em cada `offer(...)`, só oferecer se a tarefa existir na tabela de
ações **e** estiver em `allowed`. Tarefas que não são ações da biblioteca
(`rest`, `eat`, `shelter`, `wander`, `avoid_player`, `thank_player`)
continuam como estão — elas são necessidades, não habilidades.
Mapear só as tarefas que são ações: `wood` → `cortar_arvore`,
`fish` → `pescar`, `farm` → `plantar`/`colher`, `site` → `construir_casa`,
`study` → aprendizado (dá XP na biblioteca que está estudando).

### Passo 3 — disparar os 10 gatilhos, um por vez

| Gatilho | Onde disparar (lugar que já existe) |
|---|---|
| `foi_roubado` | onde o roubo tira moedas da vítima (comércio) |
| `vila_atacada` | onde o predador ataca um morador da vila |
| `viu_luta` | em `life/engine.gd` `tick()`, quando dois NPCs se encontram a < 10 m de uma luta |
| `passou_fome` | em `life/needs.gd` `daily()`, quando `hunger` passa de 90 por 2 dias |
| `viu_cozinhar` / `viu_plantar` / `viu_construir` | em `life/engine.gd` `tick()`, por proximidade da ação |
| `vendeu_1_item` / `venda_falhou_3x` | onde a venda é concluída / recusada |
| `alguem_doente` | em `life/needs.gd` `daily()`, quando `person.ill` vira true num parente |

Cada disparo é uma linha: `DecisionFilter.apply_trigger(vitima, "foi_roubado", day)`.

## Testes da Fase 3 (no editor, antes de considerar pronta)

1. `godot --headless -s res://tests/knowledge_smoke.gd` → `KNOWLEDGE_SMOKE: 0 failures`.
2. Forçar um roubo no jogo: a vítima desbloqueia Armas Brancas em até 1 dia.
3. Forçar fome 2 dias: o NPC desbloqueia Cozinha.
4. NPC com 3 habilidades de sobrevivência vira "Mestre Sobrevivente" e pode ensinar.
5. Nenhum NPC nasce sabendo lutar, cozinhar ou negociar (só sobrevivência/trabalho/social).
