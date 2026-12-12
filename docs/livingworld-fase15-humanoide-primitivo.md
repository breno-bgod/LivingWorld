# LivingWorld — Fase 15: Fábrica de humanoide primitivo

Personagens montados do jeito que o Breno descreveu: elementos
(cilindros afunilados, esferas e caixas pequenos) + um esqueleto +
animações aplicadas ao esqueleto. Nenhum personagem esculpido,
nenhum asset externo, nenhuma arte copiada. Quando os modelos 3D do
Breno chegarem, eles entram pelo mesmo contrato (nomes de osso e de
clipe) sem mudar raça, combate nem criador de personagem.

Arquivo: `scripts/animation/primitive_humanoid.gd`
Teste: `tests/humanoid_smoke.gd`
(`godot --headless -s res://tests/humanoid_smoke.gd`, esperado
`HUMANOID_SMOKE: 0 failures` — não executado fora do editor).

## Como a fábrica monta um personagem

```
spec (dados) -> Skeleton3D (17 ossos) -> primitivas por osso
             -> poses procedurais por fase -> crossfade curto
```

A spec vem dos campos que já existem: cores de camisa/pele/cabelo,
estilo, sexo e faixa etária do criador, raça de `races.gd`
(proporções altura/largura/membro + traço) e equipamento equipado.

### Árvore de articulações (frente = -Z, medidas em metros)

```
B_Hips (0, 0.96, 0)
├─ B_Spine (+0.12)
│  └─ B_Spine2 (+0.16)          peito
│     ├─ B_Neck (+0.18)
│     │  └─ B_Head (+0.09)      esfera r=0.115 + olhos/nariz/cabelo
│     ├─ B_L_UpperArm (+0.21, +0.14) ─ B_L_Forearm (-0.28) ─ B_L_Hand (-0.26)
│     └─ B_R_UpperArm (-0.21, +0.14) ─ B_R_Forearm (-0.28) ─ B_R_Hand (-0.26)
├─ B_L_Thigh (+0.10, -0.02) ─ B_L_Shin (-0.44) ─ B_L_Foot (-0.42)
└─ B_R_Thigh (-0.10, -0.02) ─ B_R_Shin (-0.44) ─ B_R_Foot (-0.42)
```

Os nomes seguem o rig atual (`B_Head`, `B_Spine2`, `B_L_UpperArm`…)
e são o contrato estável para o provedor GLB futuro.

### Peças por osso

- Tronco/quadril: cilindros afunilados na cor da camisa/calça +
  cinto (caixa fina). Manga no braço, pele no antebraço, caixa na
  mão. Coxa/canela de calça, bota (caixa) apontando para -Z.
- Cabeça: esfera de pele, dois olhos e um nariz em caixinhas na
  frente, calota de cabelo com variação por estilo (coque, costas).
  Criança (faixa etária 0-1) ganha cabeça 18% maior.
- Traços de raça derivados da articulação, não de coordenada
  estimada: orelhas do elfo nascem na superfície da cabeça
  (`HEAD_RADIUS` no eixo X local de `B_Head`, inclinadas para fora);
  barba do anão nasce abaixo do queixo. Isso resolve o risco da
  Fase 13 (offsets estimados no `B_Head` do rig antigo) na medida
  do possível sem o editor: o offset agora é função do raio da
  cabeça e do osso, e o smoke test trava essa relação.
- Ferramentas: machado e vara de pesca primitivos na mão direita,
  visíveis nas atividades de cortar/pescar. Item equipado na mão e
  escudo usam os props existentes (`prop_models.gd`) presos aos
  ossos da mão/antebraço; peça de tronco muda a tintura do torso.

## Clipes procedurais (gerados em código, sem asset)

Poses calculadas por fase em arrays pré-alocados; troca de clipe
faz crossfade de 0.15 s (slerp das rotações), sem "pop". Tempos de
combate idênticos aos da Fase 9.1 (`combat.gd`).

| Clipe | Duração | Contato | Leitura |
|---|---|---|---|
| idle | 2.4 (loop) | — | respiração, balanço leve |
| walk / run / sprint | 0.8 / 0.55 / 0.45 | — | passada por distância, braços opostos, balanço do quadril, inclinação ao correr |
| light_attack | 0.48 | 0.18 | arma o braço, bate rápido, recupera |
| heavy_attack | 0.85 | 0.45 | levanta os dois braços, desce com o tronco |
| dodge | 0.42 | i-frames 0.04–0.34 | rolamento para a frente com queda do quadril |
| block | 0.6 | — | braço do escudo cruzado, leve agachamento |
| parry | 0.3 | 0.12 | varredura do braço do escudo |
| hurt | 0.55 | — | recuo do tronco e da cabeça |
| death | 1.2 | — | cai de costas e fica |
| chop | 0.9 | 0.55 | machado acima da cabeça, desce no tronco |
| gather | 1.1 | — | curva e alcança o chão |
| fish | 1.6 | 0.7 | arremesso da vara e espera |
| carry | 2.4 | — | braços segurando na frente |
| mount_sit | 2.4 | — | sentado: coxas dobradas, quadril desce 0.34 |
| swim / jump / fall / land / trip | 1.0 / 0.4 / 0.4 / 0.28 / 0.62 | — | braçada, salto, queda, aterrissagem agachada, tropeço |

A atividade do jogo mapeia para o clipe na mesma tabela do visual
antigo (`fight`→leve, `chop/build`→machado, `gather`, `fish`,
`swim/dive`, `hurt/trip`, `jump/fall/land`, montado→`mount_sit`).

## Performance

- ~22–26 primitivas por personagem; malhas em cache estático por
  segmento (a mesma malha serve todos os NPCs), materiais
  compartilhados pelo cache de `Geo.material`.
- Pose sem alocação por quadro (arrays pré-alocados de quaternions).
- Teto declarado: `MAX_FACTORY_ACTORS = 24` atores com fábrica na
  zona física da câmera; NPC distante continua dado puro ou no
  caminho barato (VAT/pixel), como nas Fases 8/11.
- Nada foi medido: FPS com multidão na vila é item do checklist.

## Provedor de modelo (troca futura pelos 3D do Breno)

`PrimitiveHumanoid.provide(spec)` devolve um `Node3D` com:

1. `Skeleton3D` com os 17 nomes de osso da tabela acima (ou um
   superconjunto contendo esses nomes);
2. os mesmos nomes de clipe (`idle`, `walk`, `light_attack`, …)
   com os mesmos tempos de contato;
3. altura base de 1.72 m, frente em -Z, pés em y=0;
4. proporções de raça aplicadas por escala de nó
   (largura, altura, largura) + escala de pose Y nos ossos de
   membro, como a fábrica faz.

Para plugar um GLB: criar `scripts/animation/glb_humanoid.gd` com
a mesma interface (`setup`, `set_race`, `animate`, …), carregar a
cena, mapear os ossos do modelo para os nomes `B_*` (renomear no
import ou via tabela), registrar os clipes do modelo nos nomes
acima e trocar o provedor no ator. Nenhum outro sistema muda.

## Integração (feita nesta fase)

1. `scripts/actor.gd`: constante `USE_PRIMITIVE_FACTORY := true`.
   Em `enable_skinned`, o visual com esqueleto passa a ser a
   fábrica (mesma interface); acima de `MAX_FACTORY_ACTORS` atores
   no grupo `primitive_humanoid` — ou com a flag desligada — volta
   ao rig antigo. O jogador sempre usa a fábrica. Caminhos
   pixel/VAT intactos; `rpg_actor_visual.gd` continua no repo como
   fallback.
2. `scripts/ui/character_preview.gd`: o preload `Visual` aponta
   para a fábrica, então a prévia do criador mostra proporções,
   traços e cores ao vivo. Voltar ao visual antigo é trocar uma
   linha de preload (comentado no arquivo).

## Checklist no editor (Breno)

1. Rodar `humanoid_smoke` (esperado `HUMANOID_SMOKE: 0 failures`)
   e os smokes das Fases 9–14.
2. Jogador: andar/correr (passada sem deslizar demais), leve e
   pesado (contato visual em 0.18/0.45), esquiva (rolamento legível,
   i-frames), bloqueio e parry, dano recebido, morte.
3. Cortar árvore, colher, pescar, carregar, nadar, pular/cair.
4. Montar na cabra e no cervo: pose sentada encosta no animal sem
   flutuar nem afundar; desmontar volta ao idle sem pop.
5. NPCs da vila com a fábrica: variedade de cores/raças, orelhas do
   elfo e barba do anão no lugar (agora derivados do osso).
6. Criador de personagem: trocar raça/cor/estilo e ver a prévia
   atualizar ao vivo nas 3 raças.
7. FPS com a vila perto da câmera (multidão de atores físicos) no
   desktop e no moto g04s; comparar com o visual antigo.
8. Fallback: desligar a flag da fábrica e confirmar que o visual
   antigo volta sem erro no Output.

## Adiado

Animação facial, tecido/roupa com física, dedos, provedor GLB
implementado, fábrica de animais (mesma técnica pode vir depois),
shader de molhado por instância na fábrica (materiais
compartilhados; `apply_weather` guarda o valor).
