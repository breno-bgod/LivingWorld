# EXT-GEO-ROC-004 — Rocha de encosta/penhasco

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Geologia (instância)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-GEO-ROC-004 |
| Dimensões medidas (m) | 4.8 × 2.75 × 2.42 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa ~3,8×2,7×2,6 m (declarada) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **2240** (orçamento ≤2500: ✓ dentro do orçamento) |
| Tris LOD1 | 900 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 1190364 B |
| GLB LOD1 | 1094396 B |
| Malha `rocha` | 2240 tris · materiais: rocha |

## Texturas

- `tex/rocha_rocha_ao.png` (715605 B)
- `tex/rocha_rocha_normal.png` (27593 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Massa principal de 3–5 m com uma face plana (corte por plano) + facetas esculpidas e 3 rochas satélites na base; AO de contato assado.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_ROCHA_ROCHA: occlusion=sim, normal=sim; MAT_ROCHA_ROCHA: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (2240/2500)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `rocha_encosta_preview.png` (câmera ortográfica ~45°, Blender).
