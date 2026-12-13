# EXT-ARB-CLU-001 — Cluster de árvores 8×8 m

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Volume florestal composto (não-cortável)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-ARB-CLU-001 |
| Dimensões medidas (m) | 10.23 × 9.0 × 12.9 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa perimetral única 8×8×6 m (declarada) |
| LOD | LOD0 0–60 m · LOD1 60–120 m · impostor >120 m |
| Variantes | CLU-002..005 (12×12, pinheiral, borda, margem): A7. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **6664** (orçamento ≤12000: ✓ dentro do orçamento) |
| Tris LOD1 | 3664 |
| Tris impostor | 4 (2 quads cruzados, copa assada) |
| Draw calls (grupos de material) | 3 |
| GLB LOD0 | 3804504 B |
| GLB LOD1 | 3713740 B |
| GLB impostor | 1304 B |
| Malha `casca_grupo` | 1960 tris · materiais: casca |
| Malha `folha_grupo` | 4704 tris · materiais: folha, folha_card |

## Texturas

- `tex/casca_grupo_casca_ao.png` (1024×1024, 725361 B)
- `tex/casca_grupo_casca_ao.png.import` (?, 1023 B)
- `tex/casca_grupo_casca_normal.png` (1024×1024, 43956 B)
- `tex/casca_grupo_casca_normal.png.import` (?, 1034 B)
- `tex/cluster_arvores_impostor_albedo.png` (512×512, 268290 B)
- `tex/cluster_arvores_impostor_albedo.png.import` (?, 1056 B)
- `tex/folha_card_albedo.png` (512×512, 133395 B)
- `tex/folha_card_albedo.png.import` (?, 1014 B)
- `tex/folha_card_ao.png` (512×512, 50822 B)
- `tex/folha_card_ao.png.import` (?, 1002 B)
- `tex/folha_card_normal.png` (512×512, 83935 B)
- `tex/folha_card_normal.png.import` (?, 1014 B)
- `tex/folha_grupo_folha_ao.png` (1024×1024, 314572 B)
- `tex/folha_grupo_folha_ao.png.import` (?, 1023 B)
- `tex/folha_grupo_folha_normal.png` (1024×1024, 41019 B)
- `tex/folha_grupo_folha_normal.png.import` (?, 1035 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 999 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

7 troncos (6,6–10,8 m) da família hero, copa fundida em 3 alturas (copas individuais + camada média de preenchimento), sub-mato na base. Um objeto: malhas fundidas por material (`casca_grupo`, `folha_grupo`). Nunca usar em área jogável/cortável — fronteira acessível é dado de nível.

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_CASCA_CASCA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_FOLHA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim; MAT_CASCA_CASCA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_FOLHA_GRUPO: occlusion=sim, normal=sim; MAT_FOLHA_CARD: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (6664/12000)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `cluster_arvores_preview.png` (câmera ortográfica ~45° do jogo).
