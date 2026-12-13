# EXT-CHA-LAD-005 — Buraco 1×1 m (ladrilho faltante)

**Kit:** Exterior (chão) · **Estado:** Em revisão (piloto A4) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md`

> **Clustering (diretriz do proprietário, 2026-12-13):** slabs clusterizados são o padrão de rua/praça; ladrilho avulso 1×1 existe só como filler. O mix de estados vive **dentro** do slab via grupos de material por ladrilho.

## Descrição
Terra exposta ondulada (vértices com jitter determinístico) + 3 fragmentos de ladrilho quebrado nas bordas. Versão avulsa do buraco embutido no slab quebrado.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,0×1,0×0,05–0,10 |
| Pivô | Base-centro (Y=0 na base), frente −Z |
| Grade | 0,5 m (ladrilhos de 1 m; juntas de 0,02 m) |
| Sockets | `floor-edge` nos quatro lados (encaixe slab↔slab/borda na grade de 0,5 m); `ground-contact` na base (assenta em pad nivelado). |
| Triângulos (LOD0) | **88** / orçamento 100 |
| Tris por grupo | ladrilho_quebrado: 40, ladrilho_velho: 20, terra: 28 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | Box 1,0×0,05×1,0 rebaixado (pisável). |
| Materiais | Grupos MAT-LADRILHO-* / MAT-TERRA / MAT-GRAMA / MAT-FOLHA / MAT-PEDRA conforme o mix; mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512², ilhas com escala média normalizada); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_LADRILHO-QUEBRADO: occlusion=True, normal=True; MAT_LADRILHO-VELHO: occlusion=True, normal=True; MAT_TERRA: occlusion=True, normal=True |
| Fontes | `ext_cha_lad_005_buraco.sculta` (paramétrica), `ext_cha_lad_005_buraco.blend` (acabamento+bake), `ext_cha_lad_005_buraco.glb` (final), `tex/`, `ext_cha_lad_005_buraco_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres A3 próprios |
| Variantes/estados | Mix interno por grupo de material; envelhecimento A5 troca o material do grupo (`.tres` mestre triplanar) ou re-assenta a peça |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (detalhe de variante, high-poly bevel+subsurf+displace, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A4)
