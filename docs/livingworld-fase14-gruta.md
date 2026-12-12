# Fase 14 — Interior da Gruta Fria

A Boca da Gruta Fria (Fase 11) ganha um interior jogável: três
câmaras ligadas por passagens, um covil de lobos, frio que cresce
com a profundidade e um Cristal no fundo para trazer vivo à Vila
Central. Tudo por código com primitivas (caixas, cilindros e
esferas), sem modelo esculpido e sem arte de outro jogo — mecânica
genérica de exploração em versão própria do LivingWorld.

## Como se entra e se sai

- Na boca (o monte de pedra do lugar descoberto), o verbo de
  interagir — **E no teclado, toque Pegar, X no controle** —
  atravessa o entulho para a Câmara da Entrada. O loot da boca da
  Fase 11 (Ferramentas/Pedra) continua tendo prioridade no
  primeiro E.
- Dentro, o mesmo verbo no ponto de saída (sul da câmara de
  entrada) volta para fora, na boca.
- **Montaria não entra**: entrar montado desmonta na boca com
  aviso; a montaria e os companheiros esperam do lado de fora,
  onde ficaram, até o jogador sair.
- Durante o tutorial a gruta não abre (a dica nem aparece) — a
  primeira sessão continua segura.
- Morrer dentro da gruta encerra a jornada como qualquer morte
  fora do tutorial; quem salvou dentro acorda na boca ao carregar
  (ver Save).

## Câmera e escuridão

A câmera ortográfica não foi reescrita. As paredes do lado da
câmera (+X/+Z) são baixas (recorte/cutaway) e as do fundo são
altas, então o interior se lê de cima sem esconder o jogador.
Dentro da gruta o ambiente escurece e o sol quase some
(`update_atmosphere`): quem ilumina é a **tocha que já existia**
— **T no teclado, botão Tocha na barra/toque** — com a luz local
real de 6 m (`local_lights.gd`). Sem tocha, o raio útil cai para
1,6 m: o loot só pode ser recolhido de perto e o aviso de ataque
do lobo vira só som ("Você ouve garras na pedra..."), sem o
telegraph legível. Não é morte instantânea — é o risco de andar
no escuro. Se as luzes locais estiverem desligadas no menu, a
gruta força o modo mínimo de luz para a tocha funcionar.

## Câmaras

Layout determinístico pela seed do mundo (espelho leste/oeste e
posição de estalagmites/cristais variam; mesma seed, mesma
gruta). Pegada total: 36 × 28 m atrás da boca.

| Câmara | Perigo | Frio | Desgaste | Fauna | Loot (uma vez) |
|---|---|---|---|---|---|
| Câmara da Entrada | 1 | −4 °C | ×1,15 | — | Erva ×2, Hortaliças ×1 (cogumelos) |
| Câmara do Covil | 2 | −6 °C | ×1,30 | 2 lobos + 1 coelho | Couro ×1, Pedra ×2 |
| Passagem do Fundo | 2 | −7 °C | ×1,35 | — | — |
| Câmara do Fundo | 3 | −9 °C | ×1,50 | — | **Cristal ×2**, Ferramentas ×1 |

- Os lobos são animais de verdade do ecossistema (habitat
  `gruta_fria`): perseguem, atacam com o wind-up de 600 ms do
  combate Souls (dano 6, cooldown global de 2 s) e morrem com
  loot de carcaça da Fase 9. Eles ficam presos aos limites da
  gruta — o covil é o território deles. O tigre nunca entra.
- O frio e o desgaste reusam o sistema de pressão da Fase 11
  (`drain` multiplica o esforço, `temp_offset` entra na
  temperatura do `player_survival.advance`).
- O Cristal é um item novo de material (categoria Materiais,
  ícone de pedra) e o recurso raro da gruta: pegar marca
  `carrying_crystal`; morrer perde a marca.

## Missões (total: 16)

- **Chegar ao fundo da Gruta Fria** (`cave_deep`): entrar na
  Câmara do Fundo pela primeira vez. Escreve a lore no diário e
  marca o lugar como **explorado** no mapa (losango dourado +
  "· explorada").
- **Voltar vivo com o Cristal da gruta** (`cave_return`):
  recolher o Cristal, sair e chegar à Vila Central sem morrer —
  mesma regra de "voltar vivo" da Fase 11.

## Save

- Campo novo `cave` no save: entrou, fundo alcançado, loot por
  câmara, carregando Cristal e dentro/fora. Validado na carga
  (`Cave.valid`); save da Fase 13 carrega com a gruta
  inexplorada.
- **Quem salva dentro acorda na boca**: ao carregar, se o estado
  diz "dentro" ou a posição salva cai dentro dos limites da
  gruta, o jogador é reposicionado na boca, do lado de fora.
  Opção segura e determinística — nunca nasce preso numa parede.
- Os lobos do covil viajam nos habitats do ecossistema como
  qualquer animal: lobo morto continua morto depois do load.

## O que o editor precisa conferir (não verificado aqui)

Nada foi compilado ou rodado no Godot nesta VM. Rodar
`godot --headless -s res://tests/cave_smoke.gd` (esperado:
`CAVE_SMOKE: 0 failures`) e os smokes das Fases 9–13, e conferir
em jogo:

1. Entrar e sair da gruta nos 3 controles (E, toque Pegar, X);
   dica "Entrar na Gruta Fria" aparece na boca depois do loot da
   Fase 11 recolhido.
2. Câmera dentro das 3 câmaras: paredes baixas não escondem o
   jogador; paredes altas e divisórias bloqueiam de verdade
   (bater nelas não atravessa).
3. Escuridão: sem tocha quase não se vê; com a tocha (T) o raio
   de 6 m ilumina; aviso de ataque do lobo muda sem tocha.
4. Luta no covil: os 2 lobos perseguem/atacam com wind-up,
   esquiva/parry funcionam, carcaça rende loot; os lobos não
   saem da gruta nem atravessam para a entrada em massa.
5. Frio por câmara: desgaste visível maior no fundo; aviso ao
   trocar de câmara.
6. Montaria/companheiro: entrar montado desmonta na boca;
   companheiro espera fora e volta a seguir ao sair.
7. Morte dentro da gruta: fim da jornada normal; Cristal não
   fecha a missão; ao carregar, acorda na boca.
8. Save/load: salvar dentro → acorda na boca; save da Fase 13
   carrega com a gruta inexplorada e os lobos vivos.
9. Missões: fundo alcançado fecha `cave_deep` e marca o mapa
   como explorado; voltar à Vila Central com o Cristal fecha
   `cave_return`.
10. Seed: recarregar a mesma seed mostra a mesma gruta; conferir
    se árvores/plantas da superfície nasceram dentro da pegada
    da gruta na sua seed (a Fase 14 não limpa a vegetação da
    pegada — se houver árvore dentro, reportar para a Fase 15
    limpar).
11. FPS no moto g04s dentro da gruta (paredes ~12 colisores,
    ~60 azulejos de chão, fauna de 3 animais).

## Adiado (não nesta fase)

- Segunda gruta / grutas em outras regiões.
- Morcegos ambientes (ficaram de fora: animação de voo própria
  pede um sistema pequeno à parte).
- Moradores entrando na gruta, veios de mineração, rio
  subterrâneo e chefe de gruta.
- Limpeza automática de árvores/plantas dentro da pegada da
  gruta (ver item 10 do checklist).
