# EXT-ARB-ARV-007H — Tronco caído hero (colhível)

**Estado:** Em revisão (produção A5, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Árvore caída (harvest)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-ARV-007H |
| Dimensões medidas (m) | 7.69 × 2.0 × 1.45 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Extremidade da base (x=0 no contato com o solo; tronco ao longo de +X, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa 7,3×1,5×1,0 m (declarada; alinhada ao eixo local +X) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m (quando presente) |
| Licença/origem | Produção própria Olime Road (script `build_a5_veg.py`, Blender 5.2.5; materiais mestres próprios A3 repintados anime A4.1; sprites próprios A5). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **1162** (orçamento ≤1800: ✓ dentro do orçamento) |
| Tris LOD1 | 637 |
| Draw calls (grupos de material) | 4 |
| GLB LOD0 | 3060404 B |
| GLB LOD1 | 3044380 B |
| Malha `tronco` | 706 tris · materiais: casca, madeira_corte |
| Malha `copa_remanescente` | 456 tris · materiais: folha, folha_card |

## Texturas

- `tex/copa_remanescente_folha_ao.png` (482710 B)
- `tex/copa_remanescente_folha_normal.png` (129855 B)
- `tex/folha_card_albedo.png` (197010 B)
- `tex/folha_card_ao.png` (69156 B)
- `tex/folha_card_normal.png` (83935 B)
- `tex/madeira_corte_albedo.png` (170753 B)
- `tex/madeira_corte_ao.png` (22914 B)
- `tex/madeira_corte_normal.png` (126425 B)
- `tex/samambaia_ao.png` (1535 B)
- `tex/tronco_casca_ao.png` (709961 B)
- `tex/tronco_casca_normal.png` (39056 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

Tronco hero deitado ao longo de **+X** (7 m, r 0,32→0,18), **pivô na extremidade da base** (o jogo rotaciona para a direção da queda). Placa de raízes na base, face de corte fresca `madeira_corte` na ponta, 3 tocos de galhos, resto de copa esparso na extremidade (`copa_remanescente`, separável). Malha colhível pós-queda (→ `toco_hero`).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres (albedos anime: mestres repintados A4.1 + sprites A5) → GLB + injeção de `occlusionTexture` (método A2) + suavização de fatores anime (occlusion 0,5; normal ×0,45; roughness 1,0) → prévia Blender 45°. Fontes editáveis: `.blend` + script gerador (`~/workspace/olime-road/a5-build/build_a5_veg.py`) + `.sculta` estrutural. Importação/captura Godot: etapa do agente pai (A5).

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_FOLHA_COPA_REMANESCENTE: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_MADEIRA_CORTE: occlusion=sim, normal=sim; MAT_FOLHA_COPA_REMANESCENTE: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_TRONCO: occlusion=sim, normal=sim; MAT_MADEIRA_CORTE: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (1162/1800)
- [x] Pivô e escala em metros (conferido na prévia Blender 45°)
- [ ] Importação Godot sem erro (agente pai, A5)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento A5)

Prévia: `tronco_caido_hero_preview.png` (câmera ortográfica ~45°, Blender).
