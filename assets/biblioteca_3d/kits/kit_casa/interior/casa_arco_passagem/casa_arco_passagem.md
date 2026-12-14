# CASA-ABE-ARC-001 — casa_arco_passagem

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Arco de passagem interno de pedra (vao 1,2x2,2): ombreiras, aduelas e pedra-chave; substitui um segmento de parede interna.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,90×0,30×2,92 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-1.00, 0.00, 0.00) -X; `wall-end` (1.00, 0.00, 0.00) +X; `door-frame` (0.00, 0.00, 0.00) -Z |
| Triângulos (LOD0) | **156** / orçamento 500 |
| Tris por grupo | pedra: 84, pedra_clara: 48, pedra_grande: 24 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 0,32×2,20×0,26 em (-0.75, 1.10, 0.00); box 0,32×2,20×0,26 em (0.75, 1.10, 0.00); box 1,80×0,50×0,26 em (0.00, 2.55, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True; MAT_PEDRA-GRANDE: occlusion=True, normal=True |
| Fontes | `casa_arco_passagem.sculta` (paramétrica), `casa_arco_passagem.blend` (acabamento+bake), `casa_arco_passagem.glb` (final), `tex/`, `casa_arco_passagem_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
