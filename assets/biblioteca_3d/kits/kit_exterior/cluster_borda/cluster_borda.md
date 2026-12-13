# EXT-ARB-CLU-004 — Cluster de borda 6×6 m

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Volume florestal composto (transição, não-cortável)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-CLU-004 |
| Dimensões medidas (m) | 9.19 × 8.91 × 8.09 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa perimetral única 6×6×5 m (declarada) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **5256** (orçamento ≤7000: ✓ dentro do orçamento) |
| Tris LOD1 | 2399 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 3 |
| GLB LOD0 | 2831960 B |
| GLB LOD1 | 2744432 B |
| GLB impostor | 262340 B |
| Malha `casca_grupo` | 1400 tris · materiais: casca |
| Malha `folha_grupo` | 3856 tris · materiais: folha, folha_card |

## Texturas

- `tex/casca_grupo_casca_ao.png` (672184 B)
- `tex/casca_grupo_casca_normal.png` (39763 B)
- `tex/cluster_borda_impostor_albedo.png` (260606 B)
- `tex/folha_card_albedo.png` (197010 B)
- `tex/folha_card_ao.png` (69156 B)
- `tex/folha_card_normal.png` (83935 B)
- `tex/folha_grupo_folha_ao.png` (302409 B)
- `tex/folha_grupo_folha_normal.png` (37648 B)
- `tex/impostor_ao.png` (70694 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Posições dos troncos (colisores de gameplay)

Offsets (x, z) em coordenadas Godot relativos ao pivô do cluster: (-1.9, 1.4); (0.6, 2.0); (2.2, 0.8); (-1.2, -1.6); (1.8, -1.8).

## Notas de produção

5 troncos largos baixos (5,6–7,8 m), copa aberta em 3 alturas com respiros (transição campo→floresta), sub-mato. Malhas fundidas por material.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_CASCA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_FOLHA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_CASCA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_FOLHA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_IMPOSTOR: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (5256/7000)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `cluster_borda_preview.png` (câmera ortográfica ~45°, Blender).
