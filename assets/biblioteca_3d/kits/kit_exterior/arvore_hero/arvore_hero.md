# EXT-ARB-ARV-001 — Árvore hero larga (carvalho)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore hero individual (cortável no futuro)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-001 |
| Dimensões medidas (m) | 5.68 × 5.74 × 9.4 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,35 m, h=3,0 m no tronco (declarado; colisor criado na integração A5) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m |
| Variantes | Jovem: `arvore_jovem`. Velha/morta: produção A7. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **3536** (orçamento ≤6000: ✓ dentro do orçamento) |
| Tris LOD1 | 1897 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 4 |
| GLB LOD0 | 3547460 B |
| GLB LOD1 | 3497972 B |
| GLB impostor | 1296 B |
| Malha `tronco` | 488 tris · materiais: casca |
| Malha `galhos` | 552 tris · materiais: casca |
| Malha `copa` | 2496 tris · materiais: folha, folha_card |

## Texturas

- `tex/arvore_hero_impostor_albedo.png` (512×512, 169631 B)
- `tex/arvore_hero_impostor_albedo.png.import` (?, 1040 B)
- `tex/copa_folha_ao.png` (1024×1024, 325208 B)
- `tex/copa_folha_ao.png.import` (?, 998 B)
- `tex/copa_folha_normal.png` (1024×1024, 82281 B)
- `tex/copa_folha_normal.png.import` (?, 1010 B)
- `tex/folha_card_albedo.png` (512×512, 133395 B)
- `tex/folha_card_albedo.png.import` (?, 1010 B)
- `tex/folha_card_ao.png` (512×512, 50822 B)
- `tex/folha_card_ao.png.import` (?, 998 B)
- `tex/folha_card_normal.png` (512×512, 83935 B)
- `tex/folha_card_normal.png.import` (?, 1010 B)
- `tex/galhos_casca_ao.png` (1024×1024, 20016 B)
- `tex/galhos_casca_ao.png.import` (?, 1004 B)
- `tex/galhos_casca_normal.png` (1024×1024, 18627 B)
- `tex/galhos_casca_normal.png.import` (?, 1016 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 995 B)
- `tex/tronco_casca_ao.png` (1024×1024, 485929 B)
- `tex/tronco_casca_ao.png.import` (?, 1004 B)
- `tex/tronco_casca_normal.png` (1024×1024, 59133 B)
- `tex/tronco_casca_normal.png.import` (?, 1016 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Sub-malhas separáveis `tronco`/`galhos`/`copa` (vento/corte/queda, ART-07). Tronco Ø~0,6 m com flare de raízes + 5 raízes expostas; 4 galhos primários + secundários; copa de 7 volumes deslocados agrupados + cards de folha nas bordas (não é esfera lisa). Compatível com `trees.gd` (species/health/state; corte → toco EXT-ARB-ARV-006 futuro).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (3536/6000)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `arvore_hero_preview.png` (câmera ortográfica ~45° do jogo).
