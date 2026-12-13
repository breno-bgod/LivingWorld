# EXT-VEG-PLA-005 — Junco de margem

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Vegetação baixa de margem

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-PLA-005 |
| Dimensões medidas (m) | 0.97 × 0.76 × 1.42 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **242** (orçamento ≤300: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 2 |
| GLB LOD0 | 28652 B |
| Malha `junco` | 242 tris · materiais: folha_junco, taboa |

## Texturas

- `tex/folha_junco_albedo.png` (1508 B)
- `tex/folha_junco_ao.png` (688 B)
- `tex/junco_taboa_ao.png` (38705 B)
- `tex/junco_taboa_normal.png` (8768 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Touceira de 22 lâminas (1,0–1,4 m, material `folha_junco`) + 4 taboas (espiga marrom `taboa`). Para margens de lago/rio.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_JUNCO: occlusion=sim, normal=não; MAT_TABOA_JUNCO: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (242/300)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `junco_preview.png` (câmera ortográfica ~45°, Blender).
