# LivingWorld — Fase 10: Tutorial (os primeiros 2 minutos)

Data: 2026-12-12. Head base: `be16c1bc3303b4fca4fc8d30443b1d5fceeba6fc`
(main, Fase 9.1 combate Souls). Breno aprovou a Fase 10.

## O problema

A Fase 9 deu objetivos e combate, mas um jogador novo ainda abria o
jogo sem saber mover, atacar, esquivar ou onde ficam os objetivos.
A auditoria de mercado é clara: os primeiros 30 minutos precisam de
tarefas guiadas, e os primeiros 2 minutos precisam ensinar os
verbos um de cada vez, sem ameaça letal.

## O que a Fase 10 entrega

1. **Cadeia guiada de 9 passos** (`scripts/tutorial.gd`, dados +
   estado puro, sem nós de cena): mover → ver objetivos → ataque
   leve → ataque pesado → esquiva → defesa/parry/fôlego → mirar →
   pegar → entrega ("você está livre, primeiro objetivo: cortar
   uma árvore"). Passo feito fora de ordem também conta; o passo
   atual é sempre o primeiro ainda não feito.
2. **Prompt no topo da tela** (`scripts/ui/expedition_ui.gd`,
   painel abaixo da bússola, sem cobrir objetivos/minimapa/
   joystick/botões de toque): título com passo X/9, instrução em
   pt-BR com o controle certo para o dispositivo — desktop
   (teclado+mouse), toque (mobile) ou controle — seguindo o
   último dispositivo usado (toque forçado com F9 mostra toque).
   Botão **Pular tutorial** sempre visível; botão **Concluir** só
   no passo final. Abrir os objetivos (J/painel) também conclui o
   passo final.
3. **Alvo seguro + guia**: mira de treino e placa-guia ("Guia da
   clareira") feitas de primitivas por código perto do spawn, só
   enquanto o tutorial dura. Não foi criado um NPC-guia novo na
   sociedade — isso mexeria em save, família e economia; a placa
   + o prompt fazem o papel de guia sem reescrever moradores.
   Ao lado da mira fica um feixe de treino (loot de verdade,
   1 Madeira) para o passo Pegar usar o mesmo caminho das
   carcaças da Fase 9 (E/toque Pegar).
4. **Detecção por ação de verdade**: andar conta por distância
   acumulada (2 m); leve/pesado/esquiva/defesa contam pelo verbo
   de combate (`combat_verb()`, o mesmo do desktop/toque/
   controle) e acertar a mira de treino também conta; mirar sem
   predador por perto trava na mira de treino; pegar conta ao
   recolher o loot ou interagir.
5. **Progresso no save** (`world_save.gd`, campo `tutorial`,
   validado): carregar retoma no passo certo e não repete o
   tutorial. Save antigo, sem o campo, marca o tutorial como
   concluído — quem já jogava não é obrigado a refazer.
   **Repetir tutorial** no menu da partida (aba Partida) reinicia
   a cadeia e recria mira/placa/feixe.
6. **Primeira sessão segura**: nenhuma visita do tigre durante o
   tutorial (o `spawn_pending` fica guardado e a visita acontece
   depois); predador avisa com o wind-up de 600 ms mas não fere
   o jogador durante o tutorial; morrer no tutorial volta ao
   spawn com metade da vida, sem perder progresso de quests nem
   do tutorial. Fora do tutorial, a morte continua como antes
   (fim da jornada).

## Controles ensinados

**Desktop (teclado + mouse):** WASD/setas mover · J objetivos ·
botão esquerdo leve · botão direito pesado · Espaço esquiva
(i-frames) · segurar F bloquear, tocar F parry · botão do meio/Q
mirar · E pegar/interagir. Correr é Shift e gasta Fôlego (passo
da defesa explica a barra).

**Toque (mobile):** joystick à esquerda · Objetivos/Diário ·
Leve · Pesado · Esquiva · Defesa (segurar/tocar) · Mira · Pegar.

**Controle:** analógico esquerdo · RB/R1 leve · RT/R2 pesado ·
B/Círculo esquiva · LB/L1 bloquear, LT/L2 parry · R3 mirar ·
X/Quadrado pegar.

## Arquivos

- Novos: `scripts/tutorial.gd`, `tests/tutorial_smoke.gd`,
  `docs/livingworld-fase10-tutorial.md`.
- Editados (cirúrgicos): `scripts/world.gd` (estado, mira/placa,
  eventos, segurança, respawn, menu Repetir tutorial, detecção
  de dispositivo), `scripts/ui/expedition_ui.gd` (painel do
  tutorial, botões Pular/Concluir, evento de objetivos),
  `scripts/world_save.gd` (campo `tutorial`).
- Não enviado: `.github/workflows/godot-integration.yml` — segue
  bloqueado pela falta da permissão `workflows` no app GitHub.

## Aceite

- Jogador novo, sem ajuda prévia, completa os 9 passos em ~2 min
  e sai sabendo o primeiro objetivo (cortar uma árvore).
- `godot --headless -s res://tests/tutorial_smoke.gd` imprime
  `TUTORIAL_SMOKE: 0 failures`.

## Verificação (sem Godot nesta VM — nada foi compilado ou rodado)

- Checagem estática: delimitadores balanceados e indentação por
  tabs nos arquivos novos/editados; referências cruzadas por
  leitura (funções, campos e preloads).
- Teste de fumaça NÃO executado aqui. Rodar no editor/CLI.

## O que o Breno precisa conferir no editor

1. Rodar `tests/tutorial_smoke.gd` headless (e os smoke tests das
   Fases 9/9.1).
2. Novo jogo no desktop: painel do tutorial no topo, mira de
   treino e placa-guia perto do spawn, passos avançando na ordem
   (andar 2 m, J, clique esquerdo/direito na mira, Espaço, F,
   Q/botão do meio, E no feixe, Concluir).
3. Novo jogo no moto g04s (toque): painel sem cobrir joystick,
   botões de toque nem objetivos; prompts falando dos botões
   Leve/Pesado/Esquiva/Defesa/Mira/Pegar. F9 no desktop força o
   layout de toque para conferir sem celular.
4. Pular tutorial some com painel, mira, placa e feixe; salvar e
   carregar no meio do tutorial retoma no passo certo; carregar
   save antigo não mostra o tutorial; Repetir tutorial no menu
   reinicia a cadeia.
5. Durante o tutorial: tigre não nasce, lobo avisa mas não fere,
   e morrer (ex.: queda) volta ao spawn sem perder progresso.
   Depois do tutorial, a visita do tigre e o dano voltam ao normal.

## Riscos conhecidos

- A mira/placa nascem a ~3,4 m do spawn procurando ponto seco;
  em terreno estranho podem ficar em morro ou perto de água —
  conferir visualmente em sementes diferentes.
- O painel do tutorial fica no centro-topo; em telas muito
  estreitas pode encostar no painel de objetivos/minimapa.
- Acertar o ar com leve/pesado também conclui o passo (ação
  realizada conta); acertar a mira é o caminho ensinado, não uma
  trava.
- O feixe de treino é loot comum: se o jogador pular o tutorial
  sem pegar, o feixe é removido junto com a mira/placa.
