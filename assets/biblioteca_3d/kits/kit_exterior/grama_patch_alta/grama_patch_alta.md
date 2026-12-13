# EXT-VEG-GRA-002 — Patch de grama alta 1×1 m

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Grama agrupada (patch)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-GRA-002 |
| Dimensões medidas (m) | 1.01 × 1.04 × 0.7 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–50 m · LOD1 >50 m |
| Variantes | Padrão: GRA-001. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **580** (orçamento ≤900: ✓ dentro do orçamento) |
| Tris LOD1 | 319 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 48944 B |
| GLB LOD1 | 37176 B |
| Malha `grama` | 580 tris · materiais: grama_lamina |

## Texturas

- `tex/grama_lamina_albedo.png` (128×256, 2341 B)
- `tex/grama_lamina_albedo.png.import` (?, 1021 B)
- `tex/grama_lamina_ao.png` (128×256, 687 B)
- `tex/grama_lamina_ao.png.import` (?, 1009 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 1000 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Lâminas de 0,45–0,62 m, 3 segmentos (curva mais suave). Flexão amplitude 1,0.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_GRAMA_LAMINA: occlusion=sim, normal=não; MAT_GRAMA_LAMINA: occlusion=sim, normal=não
- [x] Tris dentro do orçamento (580/900)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `grama_patch_alta_preview.png` (câmera ortográfica ~45° do jogo).
