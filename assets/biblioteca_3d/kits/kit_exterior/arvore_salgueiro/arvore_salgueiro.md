# EXT-ARB-ARV-003 — Salgueiro de margem (lago)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore hero individual (cortável no futuro)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-003 |
| Dimensões medidas (m) | 4.98 × 5.37 × 5.84 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,38 m, h=3,0 m no tronco (declarado) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **5080** (orçamento ≤5500: ✓ dentro do orçamento) |
| Tris LOD1 | 1899 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 4 |
| GLB LOD0 | 2944168 B |
| GLB LOD1 | 2838608 B |
| GLB impostor | 289044 B |
| Malha `tronco` | 456 tris · materiais: casca |
| Malha `galhos` | 640 tris · materiais: casca |
| Malha `copa` | 3984 tris · materiais: folha, folha_card |

## Texturas

- `tex/arvore_salgueiro_impostor_albedo.png` (287303 B)
- `tex/copa_folha_ao.png` (240487 B)
- `tex/copa_folha_normal.png` (110905 B)
- `tex/folha_card_albedo.png` (197010 B)
- `tex/folha_card_ao.png` (69156 B)
- `tex/folha_card_normal.png` (83935 B)
- `tex/folha_salgueiro_card_albedo.png` (309031 B)
- `tex/folha_salgueiro_card_ao.png` (88639 B)
- `tex/folha_salgueiro_card_normal.png` (186705 B)
- `tex/galhos_casca_ao.png` (15593 B)
- `tex/galhos_casca_normal.png` (17060 B)
- `tex/impostor_ao.png` (79338 B)
- `tex/samambaia_ao.png` (1535 B)
- `tex/tronco_casca_ao.png` (636045 B)
- `tex/tronco_casca_normal.png` (63429 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Tronco inclinado Ø~0,68 m com raízes; copa pendente: massa superior + 8 volumes alongados pendentes + cards de fios de salgueiro. Sub-malhas `tronco`/`galhos`/`copa`.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_IMPOSTOR: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (5080/5500)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `arvore_salgueiro_preview.png` (câmera ortográfica ~45°, Blender).
