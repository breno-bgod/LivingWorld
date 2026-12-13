# EXT-VEG-PLA-003 — Patch de flores silvestres

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Vegetação baixa agrupada

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-PLA-003 |
| Dimensões medidas (m) | 0.94 × 1.06 × 0.43 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–50 m · LOD1 >50 m |
| Variantes | Cores sazonais: A5+. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **758** (orçamento ≤800: ✓ dentro do orçamento) |
| Tris LOD1 | 400 |
| Draw calls (grupos de material) | 5 |
| GLB LOD0 | 504384 B |
| GLB LOD1 | 484100 B |
| Malha `flores` | 758 tris · materiais: casca, grama_lamina, flor_branca, flor_amarela, flor_roxa |

## Texturas

- `tex/flores_casca_ao.png` (512×512, 10640 B)
- `tex/flores_casca_ao.png.import` (?, 1005 B)
- `tex/flores_casca_normal.png` (512×512, 7585 B)
- `tex/flores_casca_normal.png.import` (?, 1016 B)
- `tex/grama_lamina_albedo.png` (128×256, 2341 B)
- `tex/grama_lamina_albedo.png.import` (?, 1017 B)
- `tex/grama_lamina_ao.png` (128×256, 687 B)
- `tex/grama_lamina_ao.png.import` (?, 1004 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 995 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

13 flores de cores mistas (branco/amarelo/roxo, emissivo leve) + folhas + lâminas de preenchimento, num patch ~1×1 m. Cabeças ≤7×5 segmentos (orçamento de esfera decorativa).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_FLORES: occlusion=sim, normal=sim; MAT_GRAMA_LAMINA: occlusion=sim, normal=não; MAT_FLOR_BRANCA: occlusion=não, normal=não; MAT_FLOR_AMARELA: occlusion=não, normal=não; MAT_FLOR_ROXA: occlusion=não, normal=não; MAT_CASCA_FLORES: occlusion=sim, normal=sim; MAT_GRAMA_LAMINA: occlusion=sim, normal=não; MAT_FLOR_BRANCA: occlusion=não, normal=não; MAT_FLOR_AMARELA: occlusion=não, normal=não; MAT_FLOR_ROXA: occlusion=não, normal=não
- [x] Tris dentro do orçamento (758/800)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `flores_patch_preview.png` (câmera ortográfica ~45° do jogo).
