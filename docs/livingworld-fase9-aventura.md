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
   resolve_punch`): o soco (R) agora atinge animais à frente, com o
   mesmo alcance do soco em moradores; espada 30 de dano, soco 12.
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
   pescar concluem as 3 primeiras; o soco (R) atinge um coelho e a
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
