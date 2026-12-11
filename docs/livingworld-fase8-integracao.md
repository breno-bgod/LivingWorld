# LivingWorld — Fase 8: Integração (hooks das Fases 1–7 ligados ao jogo)

Data: 2026-12-11. Godot não estava disponível aqui; nada foi compilado,
rodado nem testado no editor. Tudo abaixo foi validado só por leitura:
delimitadores equilibrados, indentação por tabs, preloads apontando para
arquivos que existem na main, nomes de API conferidos no código atual.

## Commits (main, em ordem)

| # | Commit | Hook |
|---|--------|------|
| 1 | `29abff78` | Câmera observadora + câmera livre (tecla O) |
| 2 | `9c35757c` | Filtro de decisão + oferta de ensinar + gatilhos fome/doença |
| 3 | `86d10350` | Migração de perfil v1 → v2 |
| 4 | `996c51f2` | Caso "teach" em `society.gd act()` |
| 5 | `c0baf15c` | 2ª vila (desligada por padrão) + nomes nome+sobrenome |
| 6 | `85ba39a6` | Floresta densa ligada na geração (chave desligada) |
| 7 | `24810b94` | Tigre: dado da espécie + visita abstrata |
| 8 | este | Este documento |

## 1. Câmera observadora — APLICADO (`29abff78`, `scripts/world.gd`)

- `observer_position()`: usa `CameraObserver.focus_position()` — jogador
  por padrão, centro do mapa em visão geral, alvo solto com câmera livre.
- `update_camera()` persegue o observador; `society.simulate()`,
  `society.sync_visuals()`, `continent.tick()`, `terrain.refresh_sectors()`,
  `ground_cover.refresh()` e `flora.refresh()` recebem o observador em
  vez de `player.position`.
- Tecla **O** liga/desliga a câmera livre (`toggle_free_camera()`):
  WASD move o foco da câmera (24 m/s, `CameraObserver.move_free_target`)
  e o jogador fica parado. O não estava em uso.
- Comportamento padrão inalterado: câmera livre desligada, o observador
  é o jogador, como antes.

## 2. Filtro de decisão + ensinar + gatilhos — APLICADO (`9c35757c`)

- `scripts/life/engine.gd decide_batch()`: as ofertas passam por
  `DecisionBridge.filtered_decide()` — só bibliotecas desbloqueadas
  entram no sorteio. Se a decisão for "teach", a habilidade vai para
  `person["teach_skill"]` (sem isso o caso "teach" falhava sem erro).
- `scripts/resident_mind.gd decide()`: quem desbloqueou "ensinar"
  oferece aula a um aluno vivo a até 18 m; a habilidade vai em
  `result["skill"]`. Correção ao doc da Fase 4: `decide()` devolve um
  `Dictionary`, não um `ResidentChoice`.
- `scripts/life/needs.gd daily()`: `passou_fome` dispara com 2 dias
  seguidos de fome >= 90 (desbloqueia "cozinha" nível 0);
  `alguem_doente` dispara quando o NPC adoece (desbloqueia "cura"
  nível 0 para o próprio NPC).

## 3. Migração de perfil — APLICADO (`86d10350`)

- `scripts/life/engine.gd register()`: chama
  `ProfileMigration.migrate_person()` DEPOIS de `Profile.ensure()`.
  Correção ao doc da Fase 4 (que dizia "antes"): `ensure()` recriava a
  ficha do zero quando `version != 1`, então migrar antes seria apagado.
- `scripts/life/profile.gd ensure()`: retorna cedo para `version >= 1`
  (antes só `== 1`) — registrar um NPC v2 de novo não apaga os campos
  de conhecimento.
- `register()` é o único ponto por onde passam `add_person()` e
  `restore_resident()`, então saves antigos e NPCs novos migram juntos.

## 4. Caso "teach" — APLICADO (`996c51f2`, `scripts/society.gd act()`)

- O NPC anda até o aluno (1,9 m), chama
  `Teaching.teach_session(person, student, person["teach_skill"], day)`
  e volta a decidir. Sem habilidade, aluno morto ou alvo inválido, a
  aula falha sem erro (volta a `reconsider()`).

## 5. 2ª vila + nomes — APLICADO (`c0baf15c`)

- `scripts/society.gd add_person()`: nome gerado por
  `NameGenerator.full_name(rng, tribe_key)` — nome + sobrenome, sem
  "Ana 2". Duplicatas são evitadas com `used_names` (20 tentativas) e,
  em último caso, com o apelido da profissão. Nomes restaurados do save
  também entram no controle.
- 2ª vila: `world.gd spawn_second_village()` cria um segundo `Society`
  (13 moradores + 12 lenhadores, 2 casas extras, sobrenomes da tribo
  "floresta", seed +1000), com `simulate()` e `daily()` ligados.
- **DESLIGADA POR PADRÃO** (`@export var second_village_enabled = false`).
  O centro (682, 423) é uma proposta de `scripts/regions.gd` **não
  verificada no editor** — pode estar em água ou morro. Ligue no
  inspetor da cena Main só depois de confirmar terreno seco e plano.
- A 2ª vila **não é salva**: `WorldSave` só restaura a vila inicial;
  ao carregar, ela reaparece do zero com a mesma seed.

## 6. Floresta densa — APLICADO (`85ba39a6`)

- `scripts/trees.gd setup()`: segue o Hook 1 de
  `docs/livingworld-fase6-floresta.md`. Com a chave desligada, o sorteio
  é exatamente o de antes (3000 tentativas uniformes, teto 1150,
  floresta 100% / campo 14%). `daily()` usa `ForestDensity.tree_cap()`
  no lugar do `2000` fixo.
- `scripts/ground_cover.gd`: capacidade e raio vêm de
  `ForestDensity.grass_settings()` (1600/25 m desligado, 6000/40 m
  ligado). Diferente do Hook 2 do doc (que trocava as constantes direto),
  aqui nada muda enquanto a chave estiver desligada.
- **Chave continua desligada**: `DENSE_FOREST_ENABLED = false` em
  `scripts/forest_density.gd`. Para ligar, mudar para `true` lá e medir
  o FPS antes/depois (meta: não cair mais que 20%).

## 7. Tigre e animais — APLICADO EM PARTE (`24810b94`)

- `scripts/ecosystem/species.gd`: entrada "tiger" só em `DATA`
  (cap 1, nunca nasce). **Não** está em `WILD`, então
  `Population.seed()` nunca o sorteia.
- `scripts/society.gd daily()`: visita do tigre a cada ~30 dias
  (`Tiger.should_visit` / `record_attack`). É um **evento abstrato**:
  aparece no log, desbloqueia "armas_brancas" nível 0 para todos os
  moradores vivos e sobe o estágio de armas da vila. Não há tigre com
  corpo no mapa, nem morte, nem luta real.
- **NÃO APLICADO — loop de decisão dos animais** (`animal_triggers.gd`
  `decide_animal()`): não existe loop por frame de movimento de animais
  no jogo. As posições são pontos de habitat atualizados 1x por dia
  (`Population.daily()`), e a fuga já existe na renderização
  (`visuals.gd` tem lógica de "flee" quando o observador chega perto).
  Não há onde plugar `decide_animal()` sem inventar um sistema novo de
  movimento — fica como passo no editor.
- **NÃO APLICADO — tigre com corpo**: `visuals.gd` (`SIZE`, `RESPONSE`,
  `STRIDE`) e `animal_art.gd` não têm entrada "tiger". Gerar um animal
  tigre hoje quebraria `visuals.tick()`. Antes de gerar, adicionar a
  arte do tigre nesses dois arquivos.

## O que testar no editor (ordem)

1. `godot --headless -s res://tests/knowledge_smoke.gd` → 0 failures.
2. `godot --headless -s res://tests/teaching_smoke.gd` → 0 failures.
3. `godot --headless -s res://tests/animal_smoke.gd` → 0 failures.
4. `godot --headless -s res://tests/forest_smoke.gd` → 0 failures.
5. `godot --headless -s res://tests/tribe_smoke.gd` → 0 failures.
6. Abrir o jogo novo: tem que estar igual a antes (13 moradores com
   nomes completos novos, ex.: "Ana Ribeiro" em vez de "Ana 1").
7. Tecla O: câmera livre anda com WASD e o jogador fica parado; O de
   novo volta ao jogador.
8. Deixar o jogo rodar 30+ dias: o log tem que mostrar a visita do
   tigre e os moradores ganham "armas_brancas".
9. 2ª vila: confirmar o centro (682, 423) seco e plano no editor,
   ligar `second_village_enabled` no inspetor e abrir o jogo.
10. Floresta: medir FPS com a chave desligada, ligar
    `DENSE_FOREST_ENABLED` e medir de novo.

## Riscos conhecidos / o que olhar primeiro no editor

- `load()` dentro de função (`teaching.gd`, `decision_bridge.gd`) e
  chamada dinâmica `mind.decide(...)` em `decision_bridge.gd` são
  idiomas GDScript não testados aqui — se o editor reclamar, são os
  primeiros suspeitos.
- `String.hash()` em `tribe_manager.gd` e indexação de string `text[i]`
  em `tribe_smoke.gd` também não foram compilados aqui.
- A 2ª vila não é salva nem restaurada; o centro não foi verificado.
- O tigre é só um evento no log — não aparece nenhum animal tigre.
- A escala para 80 NPCs por tribo continua pendente de FPS (ver Fase 7).
