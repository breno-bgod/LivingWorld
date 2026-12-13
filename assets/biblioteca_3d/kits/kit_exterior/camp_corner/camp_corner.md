# EXT-DEC-CAM-001 — Canto de acampamento (conjunto demo)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Conjunto agrupado demonstrativo (set-dressing)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-DEC-CAM-001 |
| Dimensões medidas (m) | 3.13 × 1.74 × 0.83 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) · `prop-mount` socket_caixa_a (0.73, 0.55, -0.65) · `prop-mount` socket_caixa_b (0.99, 0.55, -0.47) · `prop-mount` socket_toco ( -0.15, 0.34, -0.75) — coordenadas Godot (Y-up), origem na base do set |
| Colisão | Conjunto simplificado: caixa fogueira 1,5×1,5×0,4 · caixa banco 1,6×0,4×0,5 · caixa caixote 0,6×0,6×0,6 · cilindro toco r=0,21 h=0,34 |
| LOD | LOD0 0–70 m · LOD1 >70 m |
| Variantes | — |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1274** (orçamento ≤2000: ✓ dentro do orçamento) |
| Tris LOD1 | 700 |
| Draw calls (grupos de material) | 9 |
| GLB LOD0 | 3315900 B |
| GLB LOD1 | 3293076 B |
| Malha `camp_corner` | 1274 tris · materiais: rocha, casca, madeira, madeira_tabua, cinza, carvao, vidro_verde, vidro_ambar, tronco_topo |

## Texturas

- `tex/camp_corner_casca_ao.png` (512×512, 64098 B)
- `tex/camp_corner_casca_ao.png.import` (?, 1018 B)
- `tex/camp_corner_casca_normal.png` (512×512, 13277 B)
- `tex/camp_corner_casca_normal.png.import` (?, 1031 B)
- `tex/camp_corner_madeira_ao.png` (512×512, 3693 B)
- `tex/camp_corner_madeira_ao.png.import` (?, 1025 B)
- `tex/camp_corner_madeira_normal.png` (512×512, 4588 B)
- `tex/camp_corner_madeira_normal.png.import` (?, 1036 B)
- `tex/camp_corner_madeira_tabua_ao.png` (512×512, 28425 B)
- `tex/camp_corner_madeira_tabua_ao.png.import` (?, 1043 B)
- `tex/camp_corner_madeira_tabua_normal.png` (512×512, 5314 B)
- `tex/camp_corner_madeira_tabua_normal.png.import` (?, 1055 B)
- `tex/camp_corner_rocha_ao.png` (512×512, 5167 B)
- `tex/camp_corner_rocha_ao.png.import` (?, 1019 B)
- `tex/camp_corner_rocha_normal.png` (512×512, 5826 B)
- `tex/camp_corner_rocha_normal.png.import` (?, 1031 B)
- `tex/camp_corner_tronco_topo_ao.png` (512×512, 3693 B)
- `tex/camp_corner_tronco_topo_ao.png.import` (?, 1036 B)
- `tex/camp_corner_tronco_topo_normal.png` (512×512, 4588 B)
- `tex/camp_corner_tronco_topo_normal.png.import` (?, 1049 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 995 B)
- `tex/tronco_topo_albedo.png` (512×512, 33731 B)
- `tex/tronco_topo_albedo.png.import` (?, 1012 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

DEMONSTRAÇÃO do padrão de camadas: set-dressing não-interativo agrupado (anel de fogueira com pedras+lenha+cinza, banco de tronco, caixote com garrafas decorativas fundidas, toco de sentar) = 1 asset. Itens utilizáveis pequenos ficam INDIVIDUAIS e são colocados sobre os `prop-mount`: poção (`pocao`) e maçã (`maca`). Móveis interativos (cama, baú) ficam individuais — regra para interiores/masmorras.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_ROCHA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_CASCA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_MADEIRA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_MADEIRA_TABUA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_CINZA: occlusion=não, normal=não; MAT_CARVAO: occlusion=não, normal=não; MAT_VIDRO_VERDE: occlusion=não, normal=não; MAT_VIDRO_AMBAR: occlusion=não, normal=não; MAT_TRONCO_TOPO_CAMP_CORNER: occlusion=sim, normal=sim; MAT_ROCHA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_CASCA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_MADEIRA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_MADEIRA_TABUA_CAMP_CORNER: occlusion=sim, normal=sim; MAT_CINZA: occlusion=não, normal=não; MAT_CARVAO: occlusion=não, normal=não; MAT_VIDRO_VERDE: occlusion=não, normal=não; MAT_VIDRO_AMBAR: occlusion=não, normal=não; MAT_TRONCO_TOPO_CAMP_CORNER: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1274/2000)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `camp_corner_preview.png` (câmera ortográfica ~45° do jogo).
