# EXT-CHA-LAD-002C — Slab de canto 2×2 m — VELHO com canto QUEBRADO

**Kit:** Exterior (chão) · **Estado:** Em revisão (produção A5) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md`

> **Clustering (diretriz do proprietário, 2026-12-13):** slabs clusterizados são o padrão de rua/praça; ladrilho avulso 1×1 existe só como filler. O mix de estados vive **dentro** do slab via grupos de material por ladrilho.

## Descrição
Slab de canto de praça/rua: 2× velho, 1× sujo, 1× quebrado no canto externo (corte diagonal ~0,22 m + fissura radial + entulho) e 8 lâminas de franja nas juntas. Arranjo em L de leitura: o canto danificado marca a esquina do slab.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,0×2,0×0,12 |
| Pivô | Base-centro (Y=0 na base), frente −Z |
| Grade | 0,5 m (ladrilhos de 1 m; juntas de 0,02 m) |
| Sockets | `floor-edge` nos quatro lados (encaixe slab↔slab/borda na grade de 0,5 m); `ground-contact` na base (assenta em pad nivelado). |
| Triângulos (LOD0) | **156** / orçamento 1200 |
| Tris por grupo | fissura: 24, folha: 16, ladrilho_quebrado: 56, ladrilho_sujo: 20, ladrilho_velho: 40 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | Box 2,0×0,12×2,0 (pisável). |
| Materiais | Grupos MAT-LADRILHO-* / MAT-TERRA / MAT-GRAMA / MAT-FOLHA / MAT-PEDRA conforme o mix; mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024², ilhas com escala média normalizada); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_LADRILHO-VELHO: occlusion=True, normal=True; MAT_LADRILHO-SUJO: occlusion=True, normal=True; MAT_LADRILHO-QUEBRADO: occlusion=True, normal=True; MAT_FISSURA: occlusion=True, normal=True; MAT_FOLHA: occlusion=True, normal=True |
| Fontes | `ext_cha_lad_002_canto.sculta` (paramétrica), `ext_cha_lad_002_canto.blend` (acabamento+bake), `ext_cha_lad_002_canto.glb` (final), `tex/`, `ext_cha_lad_002_canto_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres A3 próprios |
| Variantes/estados | Mix interno por grupo de material; envelhecimento troca o material do grupo (`.tres` mestre triplanar) ou re-assenta a peça |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (detalhe de variante, high-poly bevel+displace, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → prévia Blender 45°. Importação Godot: agente pai (A5).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Importação Godot + julgamento visual do proprietário (A5)
