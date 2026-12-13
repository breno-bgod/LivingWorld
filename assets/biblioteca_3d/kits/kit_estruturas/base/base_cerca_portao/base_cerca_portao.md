# EST-BAS-CER-002 — base_cerca_portao

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Portao de cerca com diagonal e trinco de argola (folha interativa).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,32×0,12×1,20 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-0.66, 0.00, 0.00) -X; `wall-end` (0.66, 0.00, 0.00) +X; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **320** / orçamento 320 Sim — decimada no Blender até o orçamento (tori pequenos). |
| Tris por grupo | ferro: 236, madeira_tabua: 24, madeira_viga: 60 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 0,12×1,20×0,12 em (-0.60, 0.60, 0.00); box 0,12×1,20×0,12 em (0.60, 0.60, 0.00); box 1,05×1,00×0,06 em (0.00, 0.55, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Sim (interativa) |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_cerca_portao.sculta` (paramétrica), `base_cerca_portao.blend` (acabamento+bake), `base_cerca_portao.glb` (final), `tex/`, `base_cerca_portao_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
