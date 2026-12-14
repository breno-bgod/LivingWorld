# CASA-EXT-ILU-001 — casa_poste_lamparina

**Kit:** Casa (Exterior da casa) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Poste de lamparina de ferro com vidro aceso; ancora de luz da rua/quintal.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,26×0,66×2,60 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **392** / orçamento 400 |
| Tris por grupo | ferro: 380, vidro_luz: 12 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 0,12×2,60×0,12 em (0.00, 1.30, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (256²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_FERRO: occlusion=True, normal=True; MAT_VIDRO-LUZ: occlusion=True, normal=True |
| Fontes | `casa_poste_lamparina.sculta` (paramétrica), `casa_poste_lamparina.blend` (acabamento+bake), `casa_poste_lamparina.glb` (final), `tex/`, `casa_poste_lamparina_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
