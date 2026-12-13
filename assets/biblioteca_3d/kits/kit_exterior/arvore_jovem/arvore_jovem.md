# EXT-ARB-ARV-001-J — Árvore larga jovem (variante)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Variante de idade da hero

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-001-J |
| Dimensões medidas (m) | 3.66 × 3.48 × 6.16 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,22 m, h=2,2 m |
| LOD | LOD0 0–60 m · LOD1 >60 m |
| Variantes | Adulta: `arvore_hero`. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **2430** (orçamento ≤3500: ✓ dentro do orçamento) |
| Tris LOD1 | 1196 |
| Draw calls (grupos de material) | 4 |
| GLB LOD0 | 2784284 B |
| GLB LOD1 | 2746320 B |
| Malha `tronco` | 364 tris · materiais: casca |
| Malha `galhos` | 354 tris · materiais: casca |
| Malha `copa` | 1712 tris · materiais: folha, folha_card |

## Texturas

- `tex/copa_folha_ao.png` (512×512, 74105 B)
- `tex/copa_folha_ao.png.import` (?, 999 B)
- `tex/copa_folha_normal.png` (512×512, 66808 B)
- `tex/copa_folha_normal.png.import` (?, 1011 B)
- `tex/folha_card_albedo.png` (512×512, 133395 B)
- `tex/folha_card_albedo.png.import` (?, 1010 B)
- `tex/folha_card_ao.png` (512×512, 50822 B)
- `tex/folha_card_ao.png.import` (?, 998 B)
- `tex/folha_card_normal.png` (512×512, 83935 B)
- `tex/folha_card_normal.png.import` (?, 1011 B)
- `tex/galhos_casca_ao.png` (512×512, 7930 B)
- `tex/galhos_casca_ao.png.import` (?, 1005 B)
- `tex/galhos_casca_normal.png` (512×512, 9044 B)
- `tex/galhos_casca_normal.png.import` (?, 1017 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 996 B)
- `tex/tronco_casca_ao.png` (512×512, 93920 B)
- `tex/tronco_casca_ao.png.import` (?, 1005 B)
- `tex/tronco_casca_normal.png` (512×512, 24457 B)
- `tex/tronco_casca_normal.png.import` (?, 1017 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Mesma família da hero adulta (casca/copa), porte 4,6 m de tronco, copa menor — prova de variação por idade.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_FOLHA_COPA: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_GALHOS: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (2430/3500)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `arvore_jovem_preview.png` (câmera ortográfica ~45° do jogo).
