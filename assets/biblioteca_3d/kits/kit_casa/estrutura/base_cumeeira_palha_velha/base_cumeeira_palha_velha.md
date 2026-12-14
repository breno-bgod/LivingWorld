# CASA-TEL-EST-012 — base_cumeeira_palha_velha

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Cumeeira de palha envelhecida com musgo; fecha telhados de palha ART-04.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,00×0,60×0,24 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `roof-ridge` (-1.00, 0.00, 0.00) -X; `roof-ridge` (1.00, 0.00, 0.00) +X |
| Triângulos (LOD0) | **170** / orçamento 300 |
| Tris por grupo | musgo: 110, palha_velha: 36, palha_velha_tint: 24 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 2,00×0,25×0,35 em (0.00, 0.10, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MUSGO: occlusion=True, normal=True; MAT_PALHA-VELHA: occlusion=True, normal=True; MAT_PALHA-VELHA-TINT: occlusion=True, normal=True |
| Fontes | `base_cumeeira_palha_velha.sculta` (paramétrica), `base_cumeeira_palha_velha.blend` (acabamento+bake), `base_cumeeira_palha_velha.glb` (final), `tex/`, `base_cumeeira_palha_velha_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
