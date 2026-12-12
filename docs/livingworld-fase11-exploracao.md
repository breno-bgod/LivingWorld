# LivingWorld — Fase 11: Exploração (sair da zona segura e voltar vivo)

Data: 2026-12-12. Head base: `cf0a48303a2c989e398ccabfcb0631300c776a3c`
(main, Fase 10 tutorial). Pedido do Breno: sistema de exploração no
espírito dos jogos de sobrevivência/exploração (sair da zona segura,
ir mais fundo por recompensa maior, descobrir lugares, voltar vivo).

**Originalidade:** só a mecânica genérica foi inspirada. Nomes de
lugares, tabelas, lore, desenhos (primitivas por código) e UI são do
LivingWorld — nenhuma arte, criatura, mapa, texto ou interface de
outro jogo foi copiada. Não há obelisco nem equivalente: o marco do
campo seco são três pedras encostadas, desenho próprio.

**Raças ficam para depois** (registrado na auditoria Steam): esta
fase é exploração; raças/criação de personagem vêm em fase futura.

## O que a Fase 11 entrega

1. **Gradiente perigo/recompensa** (`scripts/exploration_zones.gd`,
   dados + funções puras, sobre o `danger` 0–3 de `regions.gd` sem
   mudar os valores de lá): cada região ganha nome de zona, achados,
   ameaças, equipamento recomendado, nível sugerido, deslocamento de
   temperatura e ritmo de desgaste. Ao entrar em zona perigosa o HUD
   avisa com zona, perigo, equipamento e dica (pt-BR).
2. **Recursos por bioma**: costa/margem = Sal + Junco (+ peixe na
   água), mata = Madeira/Samambaia/frutas, montanha = Pedra +
   Ferramentas raras, campo = Erva/fruta rasteira, lago/praia =
   pesca. Ligado de verdade: a flora da margem agora entrega **Sal**,
   e colher (E) tem **achado extra pela tabela do bioma** (costa
   35% Sal; montanha 10% Ferramentas, 35% Pedra; mata 30% Erva;
   campo 25% Erva). Só nomes de item que já existiam no jogo.
3. **6 lugares descobríveis** (primitivas por código, posição
   determinística pela seed do mundo, procura de terra seca em anéis
   ao redor do ponto — sem terra seca, o lugar não nasce):
   Ruínas do Ribeiro Velho (lago), Acampamento Abandonado e Árvore
   Mãe (mata), Nascente da Pedra Lisa (montanha), Marco das Três
   Pedras (campo seco) e Boca da Gruta Fria (norte). Aproximar a
   18 m descobre (status + lore no diário do save); loot pequeno uma
   vez só com E/toque Pegar/X. A gruta por enquanto é só a entrada —
   interior fica para fase futura.
4. **Mapa de descoberta** (estende o que já existia: fog-of-war,
   minimapa, atlas com M/botão Mapa): lugares descobertos aparecem
   como losango com nome no atlas e ponto no minimapa (não descoberto
   não aparece); regiões já conhecidas mostram ponto colorido por
   perigo (verde→vermelho) e "nome · perigo N"; o cabeçalho mostra
   "% explorado · Lugares X/6". **Controle:** View/Select abre/fecha
   o mapa (nova ação `exploration_map` no `project.godot`, M no
   teclado também por ela).
5. **Pressão do ambiente por zona** (`player_survival.advance` já
   tinha fome/sede/temperatura): norte −6 °C e desgaste ×1,45,
   montanha −4 °C, campo seco +5 °C (sede aperta), mata ×1,3;
   noite em perigo 2+ desgasta mais e avisa uma vez por noite;
   água funda (>1,8 m) desgasta e avisa. **No tutorial nada disso
   aplica** — primeira sessão continua segura.
6. **Fauna por zona** (`population.gd` aceita contagens;
   `ecosystem/engine.gd` pede a tabela pelo perigo do centro do
   habitat): perigo 0 sem lobo e com presa fraca, perigo 3 com
   5 lobos e pouca presa. O tigre continua só por spawn controlado
   (Fase 9, teto 1) — nunca sorteado. **Domar/montar não entra
   nesta fase** (próxima fase candidata, junto ou depois de raças).
7. **4 missões de exploração** (`quests.gd`, antes do tigre):
   Descobrir 3 lugares · Chegar à Pedra Alta · Achar a Boca da
   Gruta Fria · Voltar vivo com um recurso raro (Ferramentas/Sal de
   lugar descoberto ou da montanha, de volta à Vila Central; morrer
   perde a bandeira). Dicas com desktop + toque + controle. O painel
   Objetivos mostra as 2 próximas; "Aventura completa" agora exige
   as 9 missões.
8. **Save** (`world_save.gd`, campo `exploration_zones` validado):
   descobertas, loot recolhido, diário e bandeira do recurso raro.
   Save antigo sem o campo começa sem descobertas.

## Tabela de zonas

| Zona (região) | Perigo | Recompensa | Achados | Ameaças | Recomendado |
|---|---|---|---|---|---|
| Clareira da Vila (central) | 0 | 0 | Erva, Morango, Graveto, Pedra | Coelho, Galinha | Nenhum (nível 1) |
| Margem Salgada (praia) | 0 | 1 | Sal, Junco, peixe | Água funda, maré | Vara de pesca (2) |
| Águas Calmas (lago) | 0 | 1 | Junco, peixe, Erva | Água funda | Vara de pesca (2) |
| Campo Seco (areia) | 1 | 2 | Sal, Pedra, Capim-dourado | Calor, lobo ocasional | Água + capuz (3) |
| Pedra Alta (montanha) | 1 | 2 | Pedra, Capim-dourado, Ferramentas | Frio, lobo | Picareta, casaco, espada (4) |
| Mata Fechada (floresta) | 2 | 3 | Madeira, Samambaia, frutas, Couro | Lobos | Espada, escudo, comida (5) |
| Norte Frio (norte) | 3 | 3 | Ferramentas, Pedra, Couro | Tigre, frio | Armadura, espada, escudo, ração (7) |

## Controles

- **Desktop:** M abre/fecha o mapa · E descobre loot/interage ·
  J objetivos · arrastar/roda no atlas navega e dá zoom.
- **Toque (mobile, ex.: Moto G04s):** botão Mapa abre/fecha ·
  botão Pegar recolhe o loot do lugar · arrastar no atlas navega ·
  botões −/+ e Centralizar no rodapé do mapa.
- **Controle:** View/Select abre/fecha o mapa · X/Quadrado pega o
  loot · analógico esquerdo move (navegação do atlas por analógico
  ainda não existe — arrastar é mouse/toque; registrado como lacuna).

## Arquivos

- Novos: `scripts/exploration_zones.gd`,
  `tests/exploration_smoke.gd`, este documento.
- Editados (cirúrgicos): `scripts/world.gd` (lugares, descoberta,
  loot, pressão, achado de bioma, aviso de zona/noite, mapa no
  controle), `scripts/quests.gd` (4 missões),
  `scripts/world_save.gd` (campo novo), `scripts/flora.gd` (Sal na
  margem), `scripts/ecosystem/population.gd` +
  `scripts/ecosystem/engine.gd` (fauna por perigo),
  `scripts/ui/map_canvas.gd` (marcadores/perigo),
  `scripts/ui/expedition_ui.gd` (legenda/contagem),
  `project.godot` (ação `exploration_map`).

## Teste

`godot --headless -s res://tests/exploration_smoke.gd` — imprime
`EXPLORATION_SMOKE: N failures`. Cobre zona do spawn/norte, tabela
completa, recursos/bônus por bioma, fauna por perigo (sem lobo no
spawn, sem tigre na tabela), pressão (noite/água funda), lugares
(6, ids únicos, posição determinística), terra seca, descoberta/
diário/loot único/recurso raro, validação do save e as 4 missões.

**Não verificado:** não há Godot nesta VM — nada foi compilado,
rodado ou jogado. O smoke test nunca foi executado.

## Lista de verificação no editor (Breno)

1. Rodar o smoke test acima e os das Fases 9/10 (aventura, combate,
   tutorial) — as missões novas mudam o total para 9.
2. Jogo novo: sair da vila para a mata deve avisar "Mata Fechada…
   Recomendado: Espada curta, escudo e comida (nível 5)".
3. Conferir onde os 6 lugares nasceram na sua seed (centros de
   região fora da vila nunca foram verificados no editor): nenhum
   dentro de casa, rio ou morro impossível; Árvore Mãe visível de
   longe; Boca da Gruta Fria legível como entrada escura.
4. Descobrir um lugar (status + lore), recolher o loot com E,
   salvar, carregar: descoberta e loot recolhido persistem; mapa
   (M) mostra losango + nome e "Lugares 1/6".
5. Mapa no controle (View/Select abre/fecha) e no Moto G04s
   (botão Mapa, legenda legível, arrastar o atlas sem travar).
6. Noite na mata avisa uma vez; norte esfria de verdade (barra de
   temperatura/vida); campo seco aperta a sede; tutorial continua
   sem pressão extra nem aviso de perigo.
7. Colher na margem até vir Sal; colher na montanha até vir Pedra
   extra (Ferramentas é raro, 10%).
8. Fauna: perto da vila sem lobo em jogo novo; mata/norte com
   lobos. Performance: checagem de exploração é a cada 0,5 s com
   6 lugares — não deve mudar o FPS; confirmar mesmo assim.
9. Voltar à vila com Ferramentas/Sal de um lugar fecha a missão;
   morrer no caminho, não.

## Lacunas conhecidas / próximas fases

- Interior da gruta, domar/montar animais e raças: fases futuras.
- Navegação do atlas por analógico do controle.
- Lugares não têm colisão (dá para atravessar as primitivas) nem
  nome flutuante — descoberta é por proximidade + mapa.
- Centros de região (exceto vila) seguem não verificados no editor;
  a procura de terra seca mitiga, mas não garante lugar bonito.
