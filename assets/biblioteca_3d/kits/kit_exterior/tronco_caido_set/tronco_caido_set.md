# EXT-ARB-ARV-007 — Conjunto tronco caído (set)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Conjunto agrupado (set-dressing)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-007 |
| Dimensões medidas (m) | 6.0 × 1.61 × 0.84 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa única ~5,6×1,6×0,6 m |
| LOD | LOD0 0–70 m · LOD1 >70 m |
| Variantes | Musgo: `tronco_caido_set_musgo`. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1084** (orçamento ≤1400: ✓ dentro do orçamento) |
| Tris LOD1 | 596 |
| Draw calls (grupos de material) | 6 |
| GLB LOD0 | 1696936 B |
| GLB LOD1 | 1672948 B |
| Malha `tronco_set` | 1084 tris · materiais: casca, tronco_topo, cogumelo, cogumelo_pe, samambaia, rocha |

## Texturas

- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 1000 B)
- `tex/samambaia_fronda_albedo.png` (256×512, 44656 B)
- `tex/samambaia_fronda_albedo.png.import` (?, 1032 B)
- `tex/tronco_set_casca_ao.png` (512×512, 174464 B)
- `tex/tronco_set_casca_ao.png.import` (?, 1021 B)
- `tex/tronco_set_casca_normal.png` (512×512, 21082 B)
- `tex/tronco_set_casca_normal.png.import` (?, 1033 B)
- `tex/tronco_set_rocha_ao.png` (512×512, 3693 B)
- `tex/tronco_set_rocha_ao.png.import` (?, 1020 B)
- `tex/tronco_set_rocha_normal.png` (512×512, 4588 B)
- `tex/tronco_set_rocha_normal.png.import` (?, 1033 B)
- `tex/tronco_set_tronco_topo_ao.png` (512×512, 3693 B)
- `tex/tronco_set_tronco_topo_ao.png.import` (?, 1038 B)
- `tex/tronco_set_tronco_topo_normal.png` (512×512, 4588 B)
- `tex/tronco_set_tronco_topo_normal.png.import` (?, 1051 B)
- `tex/tronco_topo_albedo.png` (512×512, 33731 B)
- `tex/tronco_topo_albedo.png.import` (?, 1018 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

SET agrupado: tronco caído (casca + anéis de corte nas pontas + galhos quebrados) + grupo de 7 cogumelos + samambaia + 3 pedras pequenas — um asset, um colisor. Padrão de set-dressing não-interativo (mesma regra de interiores/masmorras).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_TRONCO_SET: occlusion=sim, normal=sim; MAT_TRONCO_TOPO_TRONCO_SET: occlusion=sim, normal=sim; MAT_COGUMELO: occlusion=não, normal=não; MAT_COGUMELO_PE: occlusion=não, normal=não; MAT_SAMAMBAIA: occlusion=sim, normal=não; MAT_ROCHA_TRONCO_SET: occlusion=sim, normal=sim; MAT_CASCA_TRONCO_SET: occlusion=sim, normal=sim; MAT_TRONCO_TOPO_TRONCO_SET: occlusion=sim, normal=sim; MAT_COGUMELO: occlusion=não, normal=não; MAT_COGUMELO_PE: occlusion=não, normal=não; MAT_SAMAMBAIA: occlusion=sim, normal=não; MAT_ROCHA_TRONCO_SET: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1084/1400)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `tronco_caido_set_preview.png` (câmera ortográfica ~45° do jogo).
