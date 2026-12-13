# EXT-GEO-ROC-006 — Pedra gasta de caminho

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Geologia (pisável)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-GEO-ROC-006 |
| Dimensões medidas (m) | 0.79 × 0.71 × 0.22 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão própria (pisável; topo plano a 0,21 m) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **320** (orçamento ≤500: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 1068636 B |
| Malha `pedra` | 320 tris · materiais: rocha |

## Texturas

- `tex/pedra_rocha_ao.png` (85839 B)
- `tex/pedra_rocha_normal.png` (61966 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Pedra de 0,8 m com topo plano (corte por plano) e laterais facetadas; para caminhos de pedra.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_ROCHA_PEDRA: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (320/500)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `pedra_caminho_preview.png` (câmera ortográfica ~45°, Blender).
