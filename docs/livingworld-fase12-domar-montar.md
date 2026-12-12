# LivingWorld — Fase 12: Domar e montar animais

Data: 2026-12-12. Head base: `333ecc5bb25e84db970dfd0889f2535148e305b5`
(main, Fase 11 exploração).

**Originalidade:** só a mecânica genérica de sobrevivência/exploração
foi inspirada (alimentar com calma, ganhar confiança, montar para
viajar mais rápido). Tabelas, nomes, regras e textos são do
LivingWorld; os animais continuam sendo os sprites de primitivas por
código que já existiam (`animal_art.gd`). Nenhuma arte, criatura,
mapa, texto ou interface de outro jogo foi copiada.

## O que a Fase 12 entrega

1. **Doma por paciência** (`scripts/ecosystem/taming.gd`, dados +
   funções puras): oferecer a comida certa da espécie várias vezes,
   aproximando devagar. Chegar correndo (velocidade recente alta) ou
   com a mira travada quase sempre espanta o animal: ele foge, perde
   1 de progresso e fica 10 s sem aceitar oferta. Com aproximação
   calma a chance de fuga cai conforme a confiança sobe.
2. **Gatilho de desbloqueio** (filosofia do jogo — tudo por gatilho):
   domar só abre depois de concluir **"Colher 3 alimentos"** ou
   **"Caçar um animal selvagem"**. Antes disso o verbo explica o que
   falta. Durante o tutorial, domar fica desligado (primeira sessão
   continua segura e sem prompts novos).
3. **Montaria com compromisso Souls**: montado anda mais rápido que
   o jogador a pé e galopa drenando o **fôlego próprio da montaria**
   (a barra de Fôlego do HUD mostra o fôlego da montaria enquanto
   montado). Montado **não ataca, não bloqueia, não mira, não pula
   nem mergulha**; esquiva montado apenas desmonta, sem i-frames.
   Qualquer dano recebido derruba o jogador, com 5 s de espera para
   remontar. Água funda (>1,1 m) desmonta automaticamente.
4. **Companhia**: até 3 animais domados. Eles seguem o jogador a
   ~2,4 m atrás (com velocidade de alcance quando ficam para trás)
   ou esperam onde foram deixados (verbo seguir/esperar). Não entram
   sozinhos em água funda (param na margem) nem na zona de perigo 3
   (esperam na fronteira). Se ficarem a mais de 40 m, alcançam o
   jogador por um ponto seco próximo — coleira simples, sem
   pathfinding novo nesta fase.
5. **Persistência**: o estado do jogador (montaria atual,
   seguir/esperar, fôlego, espera de remontar) vai no campo `taming`
   do save; cada animal guarda `tamed`, `tame_name`, `tame_feeds` e
   `mounted` na própria ficha dentro dos habitats do ecossistema
   (que já eram salvos). Save antigo sem o campo começa sem montaria;
   campos de animal com tipo errado são saneados no load (voltam a
   selvagem) em vez de quebrar o save. Montaria salva que não existe
   mais é limpa no primeiro frame.
6. **Morte permanente**: animal domado morto por predador deixa
   carcaça com o mesmo loot da Fase 9 (Carne/Couro) e o HUD avisa.
   Domar marca `domestic=true`, então a caça dos moradores e a
   predação diária já o ignoram — o risco real é o predador em cena.
   O jogador não consegue atacar o próprio companheiro (trava
   explícita em `combat.gd`).
7. **3 missões novas** (total agora **12**): "Domar seu primeiro
   animal", "Chegar longe montado" (descobrir um lugar ou chegar à
   Pedra Alta montado) e "Voltar vivo com sua montaria" (sair da
   Vila Central montado e voltar montado; morrer não fecha).

## Tabela de doma

| Espécie | Comida (itens que já existem) | Ofertas p/ domar | Montável | Trote | Galope | Fôlego | Onde vive |
|---|---|---|---|---|---|---|---|
| Cabra | Hortaliças, Maçã, Morango silvestre | 3 | Sim | 3,4 m/s | 6,4 m/s | drena 10/s | campo/mata, perto da vila |
| Cervo | Maçã, Amora, Araçá | 4 | Sim | 3,9 m/s | 7,6 m/s | drena 12/s | mata e campo, mais fundo |
| Galinha | Morango silvestre, Amora | 2 | Não (companhia) | — | — | — | perto da vila |
| Coelho | Hortaliças, Morango silvestre | 2 | Não (companhia) | — | — | — | zonas seguras |

Referência: jogador a pé anda 2,0 m/s e corre 4,6 m/s. Só animais
**adultos e selvagens** aceitam oferta (filhote e animal doméstico
da vila, não). Lobo e tigre **não** são domáveis nesta fase.

O animal domado ganha um primeiro nome do gerador de nomes (sem
número), que aparece nas dicas e avisos.

## Controles

| Verbo | Desktop | Toque | Controle |
|---|---|---|---|
| Oferecer comida (domar) | U, ou E perto do animal | botão contextual "Oferecer" | Y |
| Montar / desmontar | Y, ou E perto da montaria | botão contextual "Montar" | A |
| Seguir / esperar | N | botão contextual "Seguir/esperar" | DPad cima |
| Galopar | Shift (correr) | botão Correr | B segurado |

Tudo passa pela mesma camada de verbos (`combat_verb()` em
`world.gd`) — não há implementação de input paralela. A dica
contextual no centro da tela mostra o animal, a comida e o
progresso de confiança (ex.: "Cabra selvagem — oferecer Maçã
(1/3)").

## Arquivos

- `scripts/ecosystem/taming.gd` (novo) — tabela, gatilho, matemática
  de oferta/fuga, montaria, companhia, validação e saneamento.
- `scripts/world.gd` — verbos, movimento montado, companhia por
  frame, dica contextual, missões de montaria, queda por dano.
- `scripts/quests.gd` — 3 missões novas (12 no total).
- `scripts/ecosystem/engine.gd` — domado não decide sozinho no tick;
  morte de domado vira evento com carcaça; saneamento no restore.
- `scripts/ecosystem/population.gd` — domado não é teleportado pela
  rotina diária, não reproduz nesta fase, fome sob cuidado.
- `scripts/ecosystem/combat.gd` — golpe nunca acerta animal domado.
- `scripts/ecosystem/visuals.gd` — domado segue o ponto real (sem
  passeio aleatório, sem fugir do jogador).
- `scripts/world_save.gd` — campo `taming` (snapshot/validação/
  restore; save antigo carrega limpo).
- `scripts/ui/expedition_ui.gd` — barra de Fôlego mostra o fôlego
  da montaria quando montado.
- `project.godot` — ações `tame_feed` (U/Y), `tame_mount` (Y/A),
  `tame_companion` (N/DPad cima).
- `tests/taming_smoke.gd` (novo) — smoke test puro:
  `godot --headless -s res://tests/taming_smoke.gd` deve imprimir
  `TAMING_SMOKE: 0 failures`.

## Checklist no editor (o que só o Godot confirma)

1. Rodar `taming_smoke.gd` e os smoke tests das Fases 9–11
   (o total de missões mudou para 12).
2. Domar uma cabra: aproximar correndo espanta; andando devagar,
   3 ofertas de Hortaliças/Maçã domam; a comida sai da mochila.
3. Montar/desmontar com Y, E, botão de toque e A no controle;
   galope com Shift drena a barra de Fôlego (agora da montaria);
   sem fôlego volta ao trote.
4. Montado: ataque/bloqueio/mira/pulo mostram o aviso de desmontar;
   esquiva desmonta; levar dano de lobo derruba e bloqueia remontar
   por 5 s.
5. Companhia: seguir/esperar com N; parar na margem de rio; esperar
   na fronteira do Norte Frio; teleporte de coleira ao voltar.
6. Save/load: salvar no meio da doma (confiança 1/3), montado e com
   companheiro esperando; carregar e conferir tudo no lugar. Save
   antigo (Fase 11) carrega sem erro.
7. Missões: domar fecha "Domar seu primeiro animal"; descobrir um
   lugar montado fecha "Chegar longe montado"; sair e voltar montado
   fecha "Voltar vivo com sua montaria".
8. Visual: altura do jogador sobre cabra/cervo (0,55/0,85 m),
   sprite da montaria acompanhando o galope sem ficar para trás,
   layout do botão contextual no moto g04s (F9 força toque).
9. FPS com 3 companheiros seguindo em mata densa (switch de
   floresta ligado) — a busca de montaria roda por frame.

## Adiado (não entra nesta fase)

- Domar predadores (lobo/tigre).
- Reprodução/criação de animais domados.
- Selas e tiers de equipamento de montaria (crafting).
- Montaria voadora; inventário extra carregado pelo animal.
- Pathfinding da companhia (coleira simples cobre esta fase).
- Interior da gruta, raças, personagem procedural, áudio e
  exportação continuam nas fases seguintes.
