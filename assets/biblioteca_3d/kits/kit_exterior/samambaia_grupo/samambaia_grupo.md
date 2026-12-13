# EXT-VEG-PLA-001 — Grupo de samambaias (4 plantas)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Vegetação baixa agrupada

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-PLA-001 |
| Dimensões medidas (m) | 1.31 × 1.3 × 0.34 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–50 m · LOD1 >50 m |
| Variantes | — |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **360** (orçamento ≤900: ✓ dentro do orçamento) |
| Tris LOD1 | 198 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 73076 B |
| GLB LOD1 | 68016 B |
| Malha `samambaias` | 360 tris · materiais: samambaia |

## Texturas

- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 999 B)
- `tex/samambaia_fronda_albedo.png` (256×512, 44656 B)
- `tex/samambaia_fronda_albedo.png.import` (?, 1032 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

4 samambaias (9 frondes curvas cada) em patch; frondes são tiras de geometria curvadas com textura alfa de fronda própria. Flexão amplitude 0,5 recomendada.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_SAMAMBAIA: occlusion=sim, normal=não; MAT_SAMAMBAIA: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (360/900)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `samambaia_grupo_preview.png` (câmera ortográfica ~45° do jogo).
