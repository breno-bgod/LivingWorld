# CASA-EST-PAR-002 — base_parede_meia_pedra_grande

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Parede meia (1,0 m) de pedra grande; fecha a corrida de 2 celulas com a porta centrada (meia+porta+meia).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,02×0,23×2,60 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-0.50, 0.00, 0.00) -X; `wall-end` (0.50, 0.00, 0.00) +X; `wall-top` (0.00, 2.60, 0.00) +Y; `foundation-top` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **72** / orçamento 300 |
| Tris por grupo | madeira_viga: 12, pedra: 24, pedra_clara: 24, pedra_grande: 12 |
| Draw calls | 4 (1 por grupo de material) |
| Colisão | box 1,00×2,60×0,20 em (0.00, 1.30, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True; MAT_PEDRA-GRANDE: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `base_parede_meia_pedra_grande.sculta` (paramétrica), `base_parede_meia_pedra_grande.blend` (acabamento+bake), `base_parede_meia_pedra_grande.glb` (final), `tex/`, `base_parede_meia_pedra_grande_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
