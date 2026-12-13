# EXT-ARB-CLU-003 — Cluster pinheiral 10×10 m

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Volume florestal composto (não-cortável)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-CLU-003 |
| Dimensões medidas (m) | 11.46 × 11.09 × 13.89 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa perimetral única 10×10×7 m (declarada) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **7784** (orçamento ≤12000: ✓ dentro do orçamento) |
| Tris LOD1 | 3797 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 3 |
| GLB LOD0 | 2902416 B |
| GLB LOD1 | 2781808 B |
| GLB impostor | 319828 B |
| Malha `casca_grupo` | 2520 tris · materiais: casca |
| Malha `folha_grupo` | 5264 tris · materiais: folha, folha_pinho_card |

## Texturas

- `tex/casca_grupo_casca_ao.png` (673320 B)
- `tex/casca_grupo_casca_normal.png` (49016 B)
- `tex/cluster_pinheiral_impostor_albedo.png` (318084 B)
- `tex/folha_grupo_folha_ao.png` (117550 B)
- `tex/folha_grupo_folha_normal.png` (22014 B)
- `tex/folha_pinho_card_albedo.png` (129546 B)
- `tex/folha_pinho_card_ao.png` (52161 B)
- `tex/folha_pinho_card_normal.png` (126199 B)
- `tex/impostor_ao.png` (91642 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Posições dos troncos (colisores de gameplay)

Offsets (x, z) em coordenadas Godot relativos ao pivô do cluster: (-3.4, 2.8); (-0.6, 3.6); (2.8, 3.0); (-3.8, -0.6); (0.2, 0.4); (3.6, -0.8); (-2.2, -3.2); (1.2, -3.4); (4.0, -3.6).

## Notas de produção

9 pinheiros (9,4–13,0 m) com copas em andares fundidas por material (`casca_grupo`/`folha_grupo`), sub-mato na base. Nunca usar em área jogável/cortável.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_CASCA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_FOLHA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_PINHO_CARD: occlusion=sim, normal=sim; MAT_CASCA_CASCA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_FOLHA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_PINHO_CARD: occlusion=sim, normal=sim; MAT_IMPOSTOR: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (7784/12000)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `cluster_pinheiral_preview.png` (câmera ortográfica ~45°, Blender).
