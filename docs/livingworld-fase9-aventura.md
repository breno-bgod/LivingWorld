# LivingWorld — Fase 9: Aventura (o loop de 30 minutos)

Data: 2026-12-12. Head base: `307de57c97da54d14dc0927c93cbfa6202623ad6` (main, P0 4/5).
Commits Fase 9: ver `livingworld-steam-audit.md` (lista de SHAs).
P0: 4 de 5 arquivos no main; o 5º (`.github/workflows/godot-integration.yml`)
não pode ser enviado pelo app GitHub — falta a permissão `workflows`
(erro 403). O arquivo atualizado está em `~/workspace/livingworld-push10/`
para o Breno aplicar manualmente (ou liberar a permissão no app).

## O problema (auditoria Steam, seção 2)

- Não existia quest, missão, objetivo ou tutorial — o jogador abria o
  jogo e não sabia o que fazer nos primeiros 2 minutos.
- Não existia combate de verdade: sem monstro com corpo, sem luta, sem
  dano ao jogador, sem loot. O tigre era só um registro em `tiger_state`.
- O loop de decisão dos animais não existia: animais mudavam de lugar
  1 vez por dia (`Population.daily`).

## O que a Fase 9 entrega

1. **5 objetivos iniciais** (`scripts/quests.gd`): cortar 1 árvore,
   colher 3 alimentos, pescar 1 peixe, caçar 1 animal selvagem, trazer
   a pele do tigre. Progresso visível no painel Objetivos (tecla J,
   2 próximas missões + 3 objetivos clássicos), conclusão anunciada em
   `status.text`, progresso guardado no save (`world_save.gd`, campo
   `quests`, validado; save antigo começa do zero).
2. **Tigre com corpo** (primitivas + desenho por código, sem modelo
   3D — decisão do Breno): `SIZE`/`RESPONSE`/`STRIDE` em
   `ecosystem/visuals.gd`, paleta + desenho `tiger`/`tiger_head` em
   `ecosystem/animal_art.gd` (vista lateral e projetada, sem chifres).
   `visuals.tick()` não quebra com o tigre — era o bloqueio da Fase 8.
   Spawn controlado: `Population.spawn_tiger` (teto global 1, habitat
   mais próximo da vila), só quando a visita é agendada
   (`Tiger.should_visit` + `spawn_pending`, persistido no P0).
3. **Loop de decisão dos animais** (`ecosystem/engine.gd tick()`, a
   cada 0,5 s, só nos habitats perto do observador): presa foge do
   jogador e do predador, predador persegue/embosca a presa, tigre e
   lobo caçam — o jogador conta como presa quando chega perto demais.
   O tigre persegue ("stalk") antes de atacar: o aviso é a justiça do
   combate. Dano ao jogador volta como evento e passa por
   `take_combat_hit()` (armadura reduz). Mortes por predação são
   adiadas para depois do laço (não remover durante a iteração).
4. **Combate + loot** (`ecosystem/combat.gd`, `world.gd
   resolve_punch`): o golpe atinge animais à frente (na Fase 9.1 o
   R saiu — ataque leve/pesado estilo Souls, ver seção no fim).
   O animal morre com dano acumulado e deixa uma **carcaça com loot
   para recolher com E** (prioridade no `action_candidate("gather")`):
   carne conforme `species.gd` (coelho 1, cervo 4, tigre 8), couro
   para presa grande/predador, pele de tigre só para o tigre. "Carne"
   virou comida (`player_survival.gd`, +30). Loot não vai para o save
   — a carcaça some ao carregar (documentado, não é bug).
5. **Zonas de perigo** (`scripts/regions.gd`): `danger` 0–3 por
   região (vila 0, montanha/areia 1, floresta 2, norte 3) +
   `danger_at()`/`danger_label()`; o jogo avisa em `status.text` ao
   entrar numa zona perigosa (só quando o nível muda).
6. **Ciclo do tigre fechado**: `society.gd daily()` só agenda a
   visita (`spawn_pending`); `world.gd advance_day()` chama
   `_handle_tiger_visit()`: nasce o tigre ou, após 5 dias vivo, ele
   vai embora e `Tiger.record_attack(survived=true)` fecha a visita.
   Matar o tigre fecha a visita na hora e conclui a 5ª missão. A
   escalada de armas não sobe mais antes da luta existir.

## Arquivos

- Novos: `scripts/quests.gd`, `scripts/ecosystem/combat.gd`,
  `tests/adventure_smoke.gd`, `docs/livingworld-fase9-aventura.md`.
- Editados (cirúrgicos): `scripts/ecosystem/species.gd` (comentário),
  `scripts/ecosystem/population.gd` (`spawn_tiger`, `count_tigers`),
  `scripts/ecosystem/visuals.gd` (tabelas do tigre, sem fuga visual
  do tigre), `scripts/ecosystem/animal_art.gd` (tigre),
  `scripts/ecosystem/engine.gd` (`tick`, `spawn_tiger`, `find_tiger`),
  `scripts/continent/engine.gd` (`tick` devolve eventos),
  `scripts/society.gd` (visita agenda spawn),
  `scripts/world.gd` (quests, loot, combate, tigre, perigo),
  `scripts/regions.gd` (danger), `scripts/player_survival.gd`
  ("Carne"), `scripts/world_save.gd` (campo `quests`),
  `scripts/ui/expedition_ui.gd` (5 linhas de objetivos).
- Preparado, não enviado: `.github/workflows/godot-integration.yml`
  (6 passos de smoke test: 5 do P0 + aventura) — bloqueado pelo 403
  de permissão `workflows` do app GitHub.

## Aceite

- Novo jogador entende o objetivo em 2 min (painel Objetivos + 1ª
  missão "Cortar uma árvore") e completa o primeiro ciclo em ~30 min.
- `godot --headless -s res://tests/adventure_smoke.gd` imprime
  `ADVENTURE_SMOKE: 0 failures`.

## Verificação (sem Godot nesta VM — nada foi compilado ou rodado)

- Checagem estática: delimitadores balanceados e indentação por tabs
  em todos os arquivos novos/editados; referências cruzadas conferidas
  por leitura (nomes de funções, campos e preloads).
- Teste de fumaça NÃO executado aqui. Rodar no editor/CLI (ver acima).

## O que o Breno precisa conferir no editor

1. Rodar `tests/adventure_smoke.gd` headless e os 5 smoke tests do P0.
2. Novo jogo: painel Objetivos mostra as missões; cortar/colher/
   pescar concluem as 3 primeiras; o ataque leve atinge um coelho e a
   carcaça aparece para recolher com E.
3. Avançar o relógio ~30 dias até a visita do tigre: o tigre nasce
   perto da vila, aparece no mapa (laranja, listrado), persegue antes
   de atacar, e morre com golpes de espada deixando pele de tigre.
4. Entrar na floresta/norte: aviso de perigo em `status.text`.
5. Salvar e carregar: progresso das missões preservado; tigre vivo
   preservado (habitat no save); carcaça com loot some no load.
6. Verificar que `visuals.tick()` não gera erro com o tigre visível
   (era o bloqueio da Fase 8) e que o tigre não foge do jogador.

## Riscos conhecidos

- `continent.tick()` agora devolve `Array`; `tests/adaptive_simulation.gd`
  chama `tick()` e ignora o retorno (compatível), mas qualquer outro
  chamador futuro precisa saber.
- O tigre caça presas do habitat onde nasceu; se nascer longe de presas,
  fica em "rest" até o jogador se aproximar.
- O ataque do predador usa `Time.get_ticks_msec()` com cooldown de 2 s
  por motor (não por animal): dois predadores não atacam ao mesmo tempo.
- Zonas de perigo são dados da região mais próxima, não medição de
  fauna real — o norte é "muito perigoso" mesmo sem tigre vivo lá.
- `quests_state` inicializa com `Quests.initial_state()` no `var` de
  `world.gd`; se o Godot reclamar de inicializador, mover para `_ready`.

## Fase 9.1 — Combate estilo Souls (desktop + toque mobile)

Data: 2026-12-12. Decisão do Breno: nada de apertar R para bater —
sistema de jogo Souls, com comandos de controle, toque (mobile) e
teclado+mouse (desktop) ajustados. Mecânicas genéricas apenas; nenhum
asset, nome ou texto copiado.

### Esquema de controles

**Teclado + mouse (desktop)** — ações `[input]` em `project.godot`
(`combat_light/heavy/dodge/sprint/block/parry/lock_on/interact`):

- Ataque leve: botão esquerdo do mouse
- Ataque pesado: botão direito do mouse (wind-up maior, mais dano)
- Esquiva/rolamento: Espaço, na direção do movimento, com i-frames
  (substitui o pulo no Espaço; pular foi para Z)
- Correr: segurar Shift (drena fôlego/stamina)
- Bloquear: segurar F; parry: tocar F no timing do golpe inimigo
- Mira (lock-on): botão do meio do mouse ou Q — predador mais próximo
- Interagir/pegar loot: E
- Remapeamentos: pescar F→R, mergulhar Q→X, pular Espaço→Z.
  R não é mais ataque.

**Toque (mobile)** — joystick virtual à esquerda (já existia, alimenta
`input_vector` e a direção da esquiva) + botões grandes à direita:
Leve, Pesado, Esquiva, Defesa (segurar = bloquear, toque no timing =
parry), Mira, Pegar, Correr (liga/desliga), Cortar, Pescar, Pular,
Mergulhar. Todos chamam os mesmos verbos do desktop
(`world.gd combat_verb()` — input → verbo → combate, sem implementação
paralela). F9 força os controles de toque no desktop para testar.
Câmera por arrastar: NÃO feito — a câmera é ortográfica fixa
(`update_camera`), girar exigiria reescrever o sistema; fica como
lacuna conhecida.

**Controle (gamepad)** — nas mesmas ações de input: RB leve, RT pesado,
B esquiva (segurar = correr), LB bloquear, LT parry, R3 mira,
X interagir. Não verificado no editor (sem Godot nesta VM).

### Feel

- Stamina ("Fôlego" no HUD, barra nova no painel do jogador):
  leve 18, pesado 32, esquiva 24, correr 16/s, bloqueio apanhando 26;
  regenera 38/s após 0,65 s; sem stamina, sem ataque e sem esquiva.
- Leve 0,48 s (contato 0,18 s) × pesado 0,85 s (contato 0,45 s);
  dano espada 30/48, punho 12/20; riposte ×1,8 após parry.
- Esquiva 0,42 s com i-frames de 0,04 s a 0,34 s.
- Bloqueio: dano ×0,25 e drena stamina; sem stamina, quebra.
  Parry: janela de 0,18 s ao apertar, anula o dano e abre riposte.
- Inimigo legível: tigre/lobo têm wind-up de 600 ms com aviso em
  `status.text` antes de bater (`predator_windup` em
  `ecosystem/engine.gd`); dano 12/6 e cooldown de 2 s inalterados.

### Verificação (sem Godot nesta VM)

- Checagem estática apenas; nada compilado/rodado/testado aqui.
- Rodar no editor: `godot --headless -s res://tests/combat_souls_smoke.gd`
  (esperado `COMBAT_SOULS_SMOKE: 0 failures`) e o
  `tests/adventure_smoke.gd` da Fase 9.
- Conferir no editor: ações `[input]` do `project.godot` (serialização
  escrita à mão), captura/clique do mouse sem conflito com a marcação
  de obra da campanha, layout dos botões de toque no moto g04s,
  timing das animações de ataque/esquiva e a barra de Fôlego.
