# EXT-GEO-ROC-001 — Pedra grande (boulder) — TIPO QUEBRÁVEL FUTURO

**Estado:** Em revisão (piloto A4, aguarda julgamento do proprietário) · **Kit:** Exterior · **Classe:** Rocha individual (interativa futura)

## Ficha

| Campo | Valor |
|---|---|
| ID | EXT-GEO-ROC-001 |
| Dimensões medidas (m) | 2.34 × 1.8 × 1.28 (X×Y×Z Blender; Godot: X×Z×Y) |
| Pivô | Base-centro (origem no contato com o solo, Y=0 no Godot) |
| Sockets | `ground-contact` (0,0,0) |
| Colisão | Caixa simplificada ~2,3×1,8×1,3 m |
| LOD | LOD0 0–80 m · LOD1 >80 m |
| Variantes | Musgo: `rocha_grande_musgo`. |
| Licença/origem | Produção própria Olime Road (script `build_veg.py`, Blender 5.2.5; materiais mestres próprios A3; texturas sprite próprias). Sem assets de terceiros. |

## Orçamento medido

| Medida | Valor |
|---|---|
| Tris LOD0 | **320** (orçamento ≤1200: ✓ dentro do orçamento) |
| Tris LOD1 | 176 |
| Draw calls (grupos de material) | 1 |
| GLB LOD0 | 1559992 B |
| GLB LOD1 | 1547036 B |
| Malha `rocha` | 320 tris · materiais: rocha |

## Texturas

- `tex/rocha_ao.png` (1024×1024, 638170 B)
- `tex/rocha_ao.png.import` (?, 984 B)
- `tex/rocha_normal.png` (1024×1024, 88687 B)
- `tex/rocha_normal.png.import` (?, 996 B)
- `tex/rocha_rocha_ao.png` (1024×1024, 530469 B)
- `tex/rocha_rocha_ao.png.import` (?, 1002 B)
- `tex/rocha_rocha_normal.png` (1024×1024, 88687 B)
- `tex/rocha_rocha_normal.png.import` (?, 1014 B)
- `tex/samambaia_ao.png` (256×512, 1535 B)
- `tex/samambaia_ao.png.import` (?, 995 B)
- Mestres compartilhados: `assets/biblioteca_3d/materiais/` (casca/folha/rocha/grama/madeira, 1024², triplanar no Godot). Densidade UV alvo ~512 px/m (1 UV ≈ 2 m, ±25%).

## Notas de produção

**Exceção deliberada ao agrupamento:** esta rocha permanece INDIVIDUAL porque é o tipo quebrável futuro (mineração/interação) — precisa de identidade própria para dano/quebra. Desgaste esculpido: deslocamento facetado + 4 planos de corte; bake normal/AO de high-poly com plano de chão (AO de contato).

Pipeline: geometria procedural própria (Blender/bpy, seeds determinísticas) → UV (cilíndrica autoral em tubos; smart-project + normalização de densidade em volumes) → bake normal+AO selected-to-active de high-poly (Cycles CPU) → materiais PBR mestres → GLB + injeção de `occlusionTexture` (método A2) → importação Godot + captura 45°. Fontes editáveis: `.blend` + script gerador (repositório de trabalho A4) + `.sculta` estrutural.

## QA (§11 dos padrões)

- [x] PBR + `occlusionTexture` no GLB: MAT_ROCHA_ROCHA: occlusion=sim, normal=sim; MAT_ROCHA_ROCHA: occlusion=sim, normal=sim
- [x] Tris dentro do orçamento (320/1200)
- [x] Pivô base-centro, escala em metros (conferido na captura 45°)
- [x] Importação Godot sem erro (ver resumo A4)
- [x] Fontes editáveis + prévia 45° registradas
- [ ] Leitura/coesão visual aprovadas pelo proprietário (julgamento do piloto)

Prévia: `rocha_grande_preview.png` (câmera ortográfica ~45° do jogo).
