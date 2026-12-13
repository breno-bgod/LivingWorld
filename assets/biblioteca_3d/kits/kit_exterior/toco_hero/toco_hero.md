# EXT-ARB-ARV-006 — Toco hero (pós-corte)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore cortada (estado toco)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-006 |
| Dimensões medidas (m) | 1.65 × 1.72 × 0.59 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Cilindro r=0,40 m, h=0,45 m (declarado) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **267** (orçamento ≤400: ✓ dentro do orçamento) |
| Draw calls (grupos de material) | 2 |
| GLB LOD0 | 925304 B |
| Malha `toco` | 267 tris · materiais: casca, madeira_corte |

## Texturas

- `tex/madeira_corte_albedo.png` (170753 B)
- `tex/madeira_corte_ao.png` (22914 B)
- `tex/madeira_corte_normal.png` (126425 B)
- `tex/samambaia_ao.png` (1535 B)
- `tex/toco_casca_ao.png` (132684 B)
- `tex/toco_casca_normal.png` (44288 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Toco r=0,35 m, h=0,45 m combinando com o tronco hero; topo de corte fresco `madeira_corte` com anéis concêntricos pintados no albedo; flare de raízes + 5 raízes expostas. Gancho de rebrota: troca de malha por estágio no gameplay.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_TOCO: occlusion=sim, normal=sim; MAT_MADEIRA_CORTE: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (267/400)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `toco_hero_preview.png` (câmera ortográfica ~45°, Blender).
