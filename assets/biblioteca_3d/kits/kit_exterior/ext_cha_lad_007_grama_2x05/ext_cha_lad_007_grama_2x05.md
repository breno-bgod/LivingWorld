# EXT-CHA-LAD-007 — Borda ladrilho→grama 2×0,5 m

**Kit:** Exterior (chão) · **Estado:** Em revisão (piloto A4) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md`

> **Clustering (diretriz do proprietário, 2026-12-13):** slabs clusterizados são o padrão de rua/praça; ladrilho avulso 1×1 existe só como filler. O mix de estados vive **dentro** do slab via grupos de material por ladrilho.

## Descrição
Dois meios ladrilhos (mato/velho) + faixa de grama + 18 lâminas de franja.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,0×0,5(+0,25 de grama)×0,12 |
| Pivô | Base-centro (Y=0 na base), frente −Z |
| Grade | 0,5 m (ladrilhos de 1 m; juntas de 0,02 m) |
| Sockets | `floor-edge` nos quatro lados (encaixe slab↔slab/borda na grade de 0,5 m); `ground-contact` na base (assenta em pad nivelado). |
| Triângulos (LOD0) | **88** / orçamento 160 |
| Tris por grupo | folha: 36, grama: 12, ladrilho_mato: 20, ladrilho_velho: 20 |
| Draw calls | 4 (1 por grupo de material) |
| Colisão | Box 2,0×0,12×0,5 no ladrilho; franja sem colisão. |
| Materiais | Grupos MAT-LADRILHO-* / MAT-TERRA / MAT-GRAMA / MAT-FOLHA / MAT-PEDRA conforme o mix; mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024², ilhas com escala média normalizada); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_GRAMA: occlusion=True, normal=True; MAT_LADRILHO-MATO: occlusion=True, normal=True; MAT_LADRILHO-VELHO: occlusion=True, normal=True; MAT_FOLHA: occlusion=True, normal=True |
| Fontes | `ext_cha_lad_007_grama_2x05.sculta` (paramétrica), `ext_cha_lad_007_grama_2x05.blend` (acabamento+bake), `ext_cha_lad_007_grama_2x05.glb` (final), `tex/`, `ext_cha_lad_007_grama_2x05_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres A3 próprios |
| Variantes/estados | Mix interno por grupo de material; envelhecimento A5 troca o material do grupo (`.tres` mestre triplanar) ou re-assenta a peça |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (detalhe de variante, high-poly bevel+subsurf+displace, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A4)
