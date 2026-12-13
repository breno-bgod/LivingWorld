# EXT-GEO-ROC-001-M — Pedra grande com musgo (variante)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Variante de material da ROC-001

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-GEO-ROC-001-M |
| Dimensões medidas (m) | 2.34 × 1.8 × 1.28 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa simplificada ~2,3×1,8×1,3 m |
| LOD | LOD0 0–80 m · LOD1 >80 m |
| Variantes | Base: `rocha_grande`. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **320** (orçamento ≤1200: ✓ dentro do orçamento) |
| Tris LOD1 | 176 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 1758244 B |
| GLB LOD1 | 1745288 B |
| Malha `rocha` | 320 tris · materiais: rocha_musgo |

## Texturas

- `tex/musgo_mascara.png` (1024×1024, 354670 B)
- `tex/musgo_mascara.png.import` (?, 1005 B)
- `tex/rocha_musgo_albedo.png` (1024×1024, 711303 B)
- `tex/rocha_musgo_albedo.png.import` (?, 1020 B)
- `tex/rocha_rocha_musgo_ao.png` (1024×1024, 530469 B)
- `tex/rocha_rocha_musgo_ao.png.import` (?, 1026 B)
- `tex/rocha_rocha_musgo_normal.png` (1024×1024, 88687 B)
- `tex/rocha_rocha_musgo_normal.png.import` (?, 1037 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 1001 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Mesma geometria da ROC-001; albedo com musgo por máscara (`tex/musgo_mascara.png`, viés para a base). Tipo quebrável futuro, como a base.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_ROCHA_MUSGO_ROCHA: occlusion=sim, normal=sim; MAT_ROCHA_MUSGO_ROCHA: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (320/1200)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `rocha_grande_musgo_preview.png` (câmera ortográfica ~45° do jogo).
