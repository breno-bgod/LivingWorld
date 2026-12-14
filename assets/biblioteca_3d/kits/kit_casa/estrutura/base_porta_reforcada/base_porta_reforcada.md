# CASA-ABE-POR-002 — base_porta_reforcada

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Porta reforçada: tabuas com diagonal, 3 bandas de ferro com pregos, argola e dobradicas; folha individual (abre/fecha).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,96×0,11×2,00 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `door-frame` (0.00, 0.00, 0.00) -Z |
| Triângulos (LOD0) | **528** / orçamento 550 |
| Tris por grupo | ferro: 456, madeira_tabua: 60, madeira_viga: 12 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 0,90×2,00×0,08 em (0.00, 1.00, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Sim (interativa) |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_FERRO: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_porta_reforcada.sculta` (paramétrica), `base_porta_reforcada.blend` (acabamento+bake), `base_porta_reforcada.glb` (final), `tex/`, `base_porta_reforcada_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
