# EXT-ARB-ARV-002 — Pinheiro do norte frio

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore hero individual (cortável no futuro)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-002 |
| Dimensões medidas (m) | 5.74 × 5.43 × 10.08 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,30 m, h=3,0 m no tronco (declarado; colisor criado na integração A5) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **4684** (orçamento ≤5000: ✓ dentro do orçamento) |
| Tris LOD1 | 1699 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 4 |
| GLB LOD0 | 2909660 B |
| GLB LOD1 | 2816192 B |
| GLB impostor | 211004 B |
| Malha `tronco` | 478 tris · materiais: casca |
| Malha `galhos` | 750 tris · materiais: casca |
| Malha `copa` | 3456 tris · materiais: folha, folha_pinho_card |

## Texturas

- `tex/arvore_pinheiro_impostor_albedo.png` (209261 B)
- `tex/copa_folha_ao.png` (324497 B)
- `tex/copa_folha_normal.png` (78953 B)
- `tex/folha_pinho_card_albedo.png` (129546 B)
- `tex/folha_pinho_card_ao.png` (52161 B)
- `tex/folha_pinho_card_normal.png` (126199 B)
- `tex/galhos_casca_ao.png` (144109 B)
- `tex/galhos_casca_normal.png` (69213 B)
- `tex/impostor_ao.png` (53312 B)
- `tex/samambaia_ao.png` (1535 B)
- `tex/tronco_casca_ao.png` (621230 B)
- `tex/tronco_casca_normal.png` (55825 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Tronco Ø~0,52 m com flare de raízes + 5 raízes expostas; copa cônica em 5 andares (volume achatado + 4 scallops pendentes por andar) + cards de agulhas nas bordas; galhos radiais por andar. Sub-malhas separáveis `tronco`/`galhos`/`copa` (vento/corte/queda, ART-07). Materiais: `casca` no tronco, `folha`/`folha_pinho_card` na copa (família anime por nome).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_PINHO_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_PINHO_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_IMPOSTOR: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (4684/5000)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `arvore_pinheiro_preview.png` (câmera ortográfica ~45°, Blender).
