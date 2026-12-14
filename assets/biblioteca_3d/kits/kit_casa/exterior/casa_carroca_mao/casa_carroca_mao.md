# CASA-EXT-UTN-002 — casa_carroca_mao

**Kit:** Casa (Exterior da casa) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Carroca de mao (carrinho) com carga de feno; individual utilizavel (transporte).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,16×1,82×0,91 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 0.62, 0.00) +Y; `ground-contact` (0.00, 0.00, -0.62) -Y |
| Triângulos (LOD0) | **408** / orçamento 520 |
| Tris por grupo | feno: 44, ferro: 240, madeira_tabua: 12, madeira_viga: 112 |
| Draw calls | 4 (1 por grupo de material) |
| Colisão | box 1,15×0,65×1,30 em (0.00, 0.35, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Sim (interativa) |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FENO: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True |
| Fontes | `casa_carroca_mao.sculta` (paramétrica), `casa_carroca_mao.blend` (acabamento+bake), `casa_carroca_mao.glb` (final), `tex/`, `casa_carroca_mao_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
