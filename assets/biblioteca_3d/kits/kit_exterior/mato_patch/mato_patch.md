# EXT-VEG-MAT-001 — Patch de mato denso 2,5×2 m

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Vegetação baixa agrupada (patch)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-MAT-001 |
| Dimensões medidas (m) | 2.61 × 2.05 × 1.2 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão (visual; não bloqueia) |
| LOD | LOD0 0–60 m · LOD1 >60 m |
| Variantes | Densidades 1–3: A7. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1474** (orçamento ≤1800: ✓ dentro do orçamento) |
| Tris LOD1 | 809 |
| Draw calls (grupos de material) | 4 |
| GLB LOD0 | 2711532 B |
| GLB LOD1 | 2689996 B |
| Malha `mato` | 1474 tris · materiais: folha, casca, grama_lamina, folha_card |

## Texturas

- `tex/folha_card_albedo.png` (512×512, 133395 B)
- `tex/folha_card_albedo.png.import` (?, 1009 B)
- `tex/folha_card_ao.png` (512×512, 50822 B)
- `tex/folha_card_ao.png.import` (?, 996 B)
- `tex/folha_card_normal.png` (512×512, 83935 B)
- `tex/folha_card_normal.png.import` (?, 1008 B)
- `tex/grama_lamina_albedo.png` (128×256, 2341 B)
- `tex/grama_lamina_albedo.png.import` (?, 1015 B)
- `tex/grama_lamina_ao.png` (128×256, 687 B)
- `tex/grama_lamina_ao.png.import` (?, 1003 B)
- `tex/mato_casca_ao.png` (512×512, 3693 B)
- `tex/mato_casca_ao.png.import` (?, 997 B)
- `tex/mato_casca_normal.png` (512×512, 6021 B)
- `tex/mato_casca_normal.png.import` (?, 1009 B)
- `tex/mato_folha_ao.png` (512×512, 140295 B)
- `tex/mato_folha_ao.png.import` (?, 996 B)
- `tex/mato_folha_normal.png` (512×512, 84066 B)
- `tex/mato_folha_normal.png.import` (?, 1009 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 993 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

5 arbustos de alturas/formas variadas fundidos + subcrescimento de lâminas de grama na base + cards. Shader de flexão amplitude 0,3 (mato cede menos que grama).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_MATO: occlusion=sim, normal=sim; MAT_CASCA_MATO: occlusion=sim, normal=sim; MAT_GRAMA_LAMINA: occlusion=sim, normal=não; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_FOLHA_MATO: occlusion=sim, normal=sim; MAT_CASCA_MATO: occlusion=sim, normal=sim; MAT_GRAMA_LAMINA: occlusion=sim, normal=não; MAT_FOLHA_CARD: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1474/1800)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `mato_patch_preview.png` (câmera ortográfica ~45° do jogo).
