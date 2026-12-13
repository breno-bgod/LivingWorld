# EXT-VEG-DET-002C — Galho quebrado C (graveto com folhas secas)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Detalhe de solo / pickup

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-DET-002C |
| Dimensões medidas (m) | 0.84 × 0.28 × 0.16 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **48** (orçamento ≤60: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 2 |
| GLB LOD0 | 670684 B |
| Malha `galho` | 48 tris · materiais: casca, folha_seca |

## Texturas

- `tex/folha_seca_albedo.png` (79967 B)
- `tex/folha_seca_ao.png` (34468 B)
- `tex/folha_seca_normal.png` (70958 B)
- `tex/galho_casca_ao.png` (21321 B)
- `tex/galho_casca_normal.png` (10642 B)
- `tex/galho_folha_seca_ao.png` (8057 B)
- `tex/galho_folha_seca_normal.png` (5053 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Graveto de 0,70 m com bifurcação e 3 folhas secas presas; variante C.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_GALHO: occlusion=sim, normal=sim; MAT_FOLHA_SECA_GALHO: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (48/60)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `galho_quebrado_c_preview.png` (câmera ortográfica ~45°, Blender).
