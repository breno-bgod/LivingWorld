# EXT-VEG-ARB-001 — Patch de arbustos 1,5×1,5 m

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Vegetação baixa agrupada (patch)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-ARB-001 |
| Dimensões medidas (m) | 1.72 × 1.67 × 0.94 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão (visual; não bloqueia) |
| LOD | LOD0 0–60 m · LOD1 >60 m |
| Variantes | Densidades adicionais: A7. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **844** (orçamento ≤900: ✓ dentro do orçamento) |
| Tris LOD1 | 449 |
| Draw calls (grupos de material) | 3 |
| GLB LOD0 | 2675892 B |
| GLB LOD1 | 2663160 B |
| Malha `arbustos` | 844 tris · materiais: folha, casca, folha_card |

## Texturas

- `tex/arbustos_casca_ao.png` (512×512, 7241 B)
- `tex/arbustos_casca_ao.png.import` (?, 1012 B)
- `tex/arbustos_casca_normal.png` (512×512, 8075 B)
- `tex/arbustos_casca_normal.png.import` (?, 1023 B)
- `tex/arbustos_folha_ao.png` (512×512, 114190 B)
- `tex/arbustos_folha_ao.png.import` (?, 1012 B)
- `tex/arbustos_folha_normal.png` (512×512, 100597 B)
- `tex/arbustos_folha_normal.png.import` (?, 1024 B)
- `tex/folha_card_albedo.png` (512×512, 133395 B)
- `tex/folha_card_albedo.png.import` (?, 1011 B)
- `tex/folha_card_ao.png` (512×512, 50822 B)
- `tex/folha_card_ao.png.import` (?, 1000 B)
- `tex/folha_card_normal.png` (512×512, 83935 B)
- `tex/folha_card_normal.png.import` (?, 1011 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 997 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Patch com 3 arbustos fundidos (volumes de folha agrupados + galhos finos + cards de borda). Shader de flexão `vegetacao_flexao.gdshader` com amplitude fraca (0,3) ao passar.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_ARBUSTOS: occlusion=sim, normal=sim; MAT_CASCA_ARBUSTOS: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_FOLHA_ARBUSTOS: occlusion=sim, normal=sim; MAT_CASCA_ARBUSTOS: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (844/900)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `arbusto_patch_preview.png` (câmera ortográfica ~45° do jogo).
