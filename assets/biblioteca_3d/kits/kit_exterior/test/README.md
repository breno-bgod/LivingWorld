# Cenas de teste — Kit Exterior / chão + vegetação (A4, integração final)

## patch_chao.tscn
Patch 40×40 m: chão com blend (`chao_blend_v2.gdshader`), splat RGBA **gerado
em cena** a partir dos campos de layout (estrada de terra diagonal, margem de
areia/água, pads de rua/praça, rocha por inclinação/afloramento), rua de slabs
clusterizados com os 5 estados + bordas + meio-fio, praça 4×4 e a **vegetação
real do piloto** sob o nó `Vegetacao`:

- grama: 150 patches MultiMesh (GRA-001 ×56, GRA-002 ×48, GRA-003 ×46, mistura
  por seed) nas posições de `tuft_positions.json`, com o shader
  `vegetacao_flexao.gdshader` (`bend_strength` 1.0);
- mato/arbusto (MAT-001/ARB-001) nas bordas da estrada, borda florestal e leste
  da rua, flexão 0.3;
- rochas ROC-003 A/B + musgo, samambaias na margem da água e bordas da estrada,
  flores nas bordas da estrada e sul da praça;
- borda florestal oeste: 4 clusters + 3 árvores hero + 1 jovem (colisores das
  fichas), troncos caídos (set + musgo);
- camp corner perto da estrada com poção e maçã sobre os `prop-mount`.

**Contrato do pusher:** `PUSHER_TEST` (animação `pusher_cross`) escreve a cada
frame `pushers[0] = (x, z, raio 1.2, força 1.0)` nos materiais de flexão
compartilhados; a amplitude por tipo vem do `bend_strength` do material
(grama/samambaia 1.0, mato 0.3). Em A5/A8 o gameplay escreve os 8 slots.

Ao rodar, a cena reexporta `tuft_positions.json` (determinístico, seed fixa) e
salva uma cópia do splat em `~/workspace/olime-road/a4-piloto/splat_gerado.png`
(evidência; o splat é sempre regenerado dos campos, nunca lido de PNG).

## medicao.tscn
Instancia o patch **sem** o nó `Vegetacao` (chão + slabs) + slots MultiMesh com
os GLBs reais: hero ×30, cluster ×6, grama ×150 (posições do
`tuft_positions.json`), mato ×100, rochas ×60. Imprime o relatório `[MEDICAO]`
(instâncias, tris reais por slot e total, draw calls monitor + estrutural,
memória de textura, frame time de 120 frames em renderização por software —
valor relativo — e o comparativo de clustering com tris medidos) e grava
`~/workspace/olime-road/a4-piloto/medicao_final.txt`. Com
`MEDICAO_SHOT=/caminho.png`, salva também o overview da cena no frame 40.

## qa_piloto.tscn
Spot-check de QA: tris reais e AABB local (pivô base-centro) dos GLBs
principais do piloto. Imprime linhas `[QA]` e sai.

## Comandos (da raiz do repo)

```bash
GODOT=~/workspace/livingworld-ci-fix/godot-bin/Godot_v4.7.2-stable_linux.x86_64

# importação/validação
$GODOT --headless --path . --import

# QA (pivôs + tris)
$GODOT --headless --path . res://assets/biblioteca_3d/kits/kit_exterior/test/qa_piloto.tscn

# medição final + captura da cena de medição
MEDICAO_SHOT=$HOME/workspace/olime-road/a4-piloto/medicao_final_overview.png \
  xvfb-run -a $GODOT --path . --rendering-driver opengl3 \
  res://assets/biblioteca_3d/kits/kit_exterior/test/medicao.tscn

# capturas finais do patch + hero/cluster solos
xvfb-run -a $GODOT --path . --rendering-driver opengl3 res://captures/a4_final/capture.tscn
```

Saídas: `~/workspace/olime-road/a4-piloto/{patch_final_overview,
patch_final_estrada_close,patch_final_ladrilhos_close,medicao_final_overview,
heroi_close,cluster_close}.png`, `medicao_final.txt`, `integracao-resumo.md`.
