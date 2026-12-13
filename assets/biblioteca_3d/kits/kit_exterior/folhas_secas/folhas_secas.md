# EXT-VEG-DET-001 — Folhas secas (mancha)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Detalhe de solo (decal-like)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-DET-001 |
| Dimensões medidas (m) | 1.73 × 1.96 × 0.02 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Sem colisão |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **36** (orçamento ≤60: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 90812 B |
| Malha `folhas_secas` | 36 tris · materiais: folha_seca |

## Texturas

- `tex/folha_seca_albedo.png` (79967 B)
- `tex/folha_seca_ao.png` (34468 B)
- `tex/folha_seca_normal.png` (70958 B)
- `tex/folhas_secas_folha_seca_ao.png` (13718 B)
- `tex/folhas_secas_folha_seca_normal.png` (6690 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

6 faixas levemente onduladas sobrepostas a 0,6–2,2 cm do solo (1,5×1,5 m), textura de folhas caídas com recorte alfa; lê como serapilheira sem custo de decal.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_SECA_FOLHAS_SECAS: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (36/60)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `folhas_secas_preview.png` (câmera ortográfica ~45°, Blender).
