# EXT-GEO-ROC-003B-M — Grupo de rochas B com musgo

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Variante de material

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-GEO-ROC-003B-M |
| Dimensões medidas (m) | 2.95 × 2.23 × 1.33 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa única ~3,0×2,2×1,2 m |
| LOD | LOD0 0–80 m · LOD1 >80 m |
| Variantes | Base: `rochas_grupo_b`. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1280** (orçamento ≤1800: ✓ dentro do orçamento) |
| Tris LOD1 | 704 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 1821756 B |
| GLB LOD1 | 1774336 B |
| Malha `rochas` | 1280 tris · materiais: rocha_musgo |

## Texturas

- `tex/musgo_mascara.png` (1024×1024, 354670 B)
- `tex/musgo_mascara.png.import` (?, 1007 B)
- `tex/rocha_musgo_albedo.png` (1024×1024, 711303 B)
- `tex/rocha_musgo_albedo.png.import` (?, 1022 B)
- `tex/rochas_rocha_musgo_ao.png` (1024×1024, 457784 B)
- `tex/rochas_rocha_musgo_ao.png.import` (?, 1031 B)
- `tex/rochas_rocha_musgo_normal.png` (1024×1024, 136555 B)
- `tex/rochas_rocha_musgo_normal.png.import` (?, 1043 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 1004 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Geometria do grupo B com albedo musgo por máscara.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_ROCHA_MUSGO_ROCHAS: occlusion=sim, normal=sim; MAT_ROCHA_MUSGO_ROCHAS: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1280/1800)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `rochas_grupo_b_musgo_preview.png` (câmera ortográfica ~45° do jogo).
