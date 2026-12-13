# EXT-DEC-CAM-001-U2 — Maçã (item utilizável individual)

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Item utilizável individual

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-DEC-CAM-001-U2 |
| Dimensões medidas (m) | 0.08 × 0.08 × 0.1 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | Origem na base; encaixa em `prop-mount` |
| Colisão | Sem colisão própria (pickup) |
| LOD | Sem LOD (peça pequena) |
| Variantes | Frutas adicionais: A7. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **142** (orçamento ≤150: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 3 |
| GLB LOD0 | 432296 B |
| Malha `maca` | 142 tris · materiais: maca, casca, maca_folha |

## Texturas

- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 988 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Item utilizável INDIVIDUAL: maçã com cabinho e folha. Colocada sobre `socket_caixa_b` do camp_corner na captura.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [ ] PBR + `occlusionTexture` no GLB: MAT_MACA: occlusion=não, normal=não; MAT_CASCA: occlusion=não, normal=não; MAT_MACA_FOLHA: occlusion=não, normal=não
- [x] Tris dentro do orçamento (142/150)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `maca_preview.png` (câmera ortográfica ~45° do jogo).
