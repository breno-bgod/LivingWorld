# EXT-VEG-PLA-002 — Planta de folhas largas

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Vegetação baixa

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-PLA-002 |
| Dimensões medidas (m) | 0.77 × 0.72 × 0.37 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **212** (orçamento ≤250: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 3 |
| GLB LOD0 | 2308104 B |
| Malha `planta` | 212 tris · materiais: folha_larga, casca, folha |

## Texturas

- `tex/folha_larga_albedo.png` (7512 B)
- `tex/folha_larga_ao.png` (4293 B)
- `tex/folha_larga_normal.png` (8546 B)
- `tex/planta_casca_ao.png` (4729 B)
- `tex/planta_casca_normal.png` (6053 B)
- `tex/planta_folha_ao.png` (8924 B)
- `tex/planta_folha_normal.png` (9183 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

9 folhas largas arqueadas (Ø~0,6 m) sobre volume central e caules curtos.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_LARGA: occlusion=sim, normal=sim; MAT_CASCA_PLANTA: occlusion=sim, normal=sim; MAT_FOLHA_PLANTA: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (212/250)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `planta_folhas_largas_preview.png` (câmera ortográfica ~45°, Blender).
