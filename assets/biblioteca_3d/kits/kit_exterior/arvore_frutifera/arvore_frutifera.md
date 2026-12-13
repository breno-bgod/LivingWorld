# EXT-ARB-ARV-001F — Árvore frutífera (maçã, espécie 1)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore hero individual (cortável; frutos colhíveis)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-001F |
| Dimensões medidas (m) | 6.31 × 6.42 × 5.91 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,35 m, h=2,6 m no tronco (declarado) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **5154** (orçamento ≤6000: ✓ dentro do orçamento) |
| Tris LOD1 | 2097 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 5 |
| GLB LOD0 | 2955452 B |
| GLB LOD1 | 2857680 B |
| GLB impostor | 237996 B |
| Malha `tronco` | 434 tris · materiais: casca |
| Malha `galhos` | 640 tris · materiais: casca |
| Malha `copa` | 2736 tris · materiais: folha, folha_card |
| Malha `frutos` | 1344 tris · materiais: maca |

## Texturas

- `tex/arvore_frutifera_impostor_albedo.png` (236149 B)
- `tex/copa_folha_ao.png` (327391 B)
- `tex/copa_folha_normal.png` (61717 B)
- `tex/folha_card_albedo.png` (197251 B)
- `tex/folha_card_ao.png` (69007 B)
- `tex/folha_card_normal.png` (83935 B)
- `tex/frutos_maca_ao.png` (13995 B)
- `tex/frutos_maca_normal.png` (45201 B)
- `tex/galhos_casca_ao.png` (32449 B)
- `tex/galhos_casca_normal.png` (41515 B)
- `tex/impostor_ao.png` (64993 B)
- `tex/samambaia_ao.png` (1535 B)
- `tex/tronco_casca_ao.png` (535866 B)
- `tex/tronco_casca_normal.png` (60923 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Silhueta larga e baixa (distinta do carvalho hero): tronco curto, 5 galhos primários, copa de 8 volumes + cards. Malha separada **`frutos`** com 24 maçãs (material `maca`) — o gameplay alterna a visibilidade por estação/colheita. Impostor sem frutos.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_MACA_FRUTOS: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_MACA_FRUTOS: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_IMPOSTOR: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (5154/6000)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `arvore_frutifera_preview.png` (câmera ortográfica ~45°, Blender).
