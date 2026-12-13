# EXT-VEG-DEP-001 — Pilha de madeira (depósito de obra)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Depósito NPC de construção

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-VEG-DEP-001 |
| Dimensões medidas (m) | 2.28 × 1.2 × 1.2 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa 2,3×1,3×1,0 m (declarada) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1032** (orçamento ≤1500: ✓ dentro do orçamento) |
| Tris LOD1 | 498 |
| Draw calls (grupos de material) | 6 |
| GLB LOD0 | 981352 B |
| GLB LOD1 | 963384 B |
| Malha `pilha_nivel1` | 184 tris · materiais: casca, madeira_corte |
| Malha `pilha_nivel2` | 328 tris · materiais: casca, madeira_corte |
| Malha `pilha_nivel3` | 520 tris · materiais: casca, madeira_corte |

## Texturas

- `tex/madeira_corte_albedo.png` (170753 B)
- `tex/madeira_corte_ao.png` (22914 B)
- `tex/madeira_corte_normal.png` (126425 B)
- `tex/pilha_nivel1_casca_ao.png` (14030 B)
- `tex/pilha_nivel1_casca_normal.png` (24473 B)
- `tex/pilha_nivel2_casca_ao.png` (46754 B)
- `tex/pilha_nivel2_casca_normal.png` (17071 B)
- `tex/pilha_nivel3_casca_ao.png` (106813 B)
- `tex/pilha_nivel3_casca_normal.png` (19282 B)
- `tex/samambaia_ao.png` (1535 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Um GLB com **três malhas**: `pilha_nivel1` (3 toras: 2+1), `pilha_nivel2` (6 toras: 3+2+1), `pilha_nivel3` (10 toras: 4+3+2+1). Toras de 2,2 m, r≈0,14 m, laterais `casca`, pontas cortadas `madeira_corte` (anéis claros de madeira fresca), 2 estacas laterais por nível. O gameplay mostra uma malha por nível de estoque da obra.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_PILHA_NIVEL1: occlusion=sim, normal=sim; MAT_MADEIRA_CORTE: occlusion=sim, normal=sim; MAT_CASCA_PILHA_NIVEL2: occlusion=sim, normal=sim; MAT_CASCA_PILHA_NIVEL3: occlusion=sim, normal=sim; MAT_CASCA_PILHA_NIVEL1: occlusion=sim, normal=sim; MAT_MADEIRA_CORTE: occlusion=sim, normal=sim; MAT_CASCA_PILHA_NIVEL2: occlusion=sim, normal=sim; MAT_CASCA_PILHA_NIVEL3: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1032/1500)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `pilha_madeira_preview.png` (câmera ortográfica ~45°, Blender).
