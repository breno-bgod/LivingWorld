# CASA-EST-VIG-001 — base_tesoura_vao4

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Tesoura de cobertura vao 4 m: linha, pernas a 35 graus, pendural e escoras; apoia no wall-top sob as aguas.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,22×4,50×1,76 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `beam-seat` (0.00, 0.00, -2.00) -Z; `beam-seat` (0.00, 0.00, 2.00) +Z; `roof-ridge` (0.00, 1.60, 0.00) +Y |
| Triângulos (LOD0) | **128** / orçamento 500 |
| Tris por grupo | madeira_corte: 56, madeira_viga: 72 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 0,20×0,20×4,00 em (0.00, 0.10, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-CORTE: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `base_tesoura_vao4.sculta` (paramétrica), `base_tesoura_vao4.blend` (acabamento+bake), `base_tesoura_vao4.glb` (final), `tex/`, `base_tesoura_vao4_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
