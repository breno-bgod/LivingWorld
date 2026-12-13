# EXT-ARB-ARV-005 — Árvore seca/morta

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore hero individual (estado morto)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-005 |
| Dimensões medidas (m) | 4.63 × 3.48 × 7.4 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,34 m, h=3,0 m no tronco (declarado) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1506** (orçamento ≤2500: ✓ dentro do orçamento) |
| Tris LOD1 | 827 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 705144 B |
| GLB LOD1 | 681496 B |
| Malha `tronco` | 1506 tris · materiais: casca |

## Texturas

- `tex/samambaia_ao.png` (1535 B)
- `tex/tronco_casca_ao.png` (602132 B)
- `tex/tronco_casca_normal.png` (70054 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Tronco nodoso com sulcos fortes e topo quebrado; 6 galhos primários retorcidos com secundários e gravetos, sem copa. Malha única `tronco` (casca). Compatível com o estado morto de `trees.gd`.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1506/2500)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `arvore_seca_preview.png` (câmera ortográfica ~45°, Blender).
