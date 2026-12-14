# CASA-EST-PAR-005 — base_parede_janela_tabuas

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Parede de tabuas com vao de janela 0,5x0,65 (peitoril a 1,2); completa o par porta/janela das tabuas.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,02×0,25×2,60 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-1.00, 0.00, 0.00) -X; `wall-end` (1.00, 0.00, 0.00) +X; `wall-top` (0.00, 2.60, 0.00) +Y; `foundation-top` (0.00, 0.00, 0.00) -Y; `window-frame` (0.00, 1.52, 0.00) -Z |
| Triângulos (LOD0) | **236** / orçamento 400 |
| Tris por grupo | madeira_tabua: 120, madeira_viga: 104, pedra: 12 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 2,00×1,20×0,20 em (0.00, 0.60, 0.00); box 0,70×1,40×0,20 em (-0.65, 1.90, 0.00); box 0,70×1,40×0,20 em (0.65, 1.90, 0.00); box 0,60×0,75×0,20 em (0.00, 2.22, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_parede_janela_tabuas.sculta` (paramétrica), `base_parede_janela_tabuas.blend` (acabamento+bake), `base_parede_janela_tabuas.glb` (final), `tex/`, `base_parede_janela_tabuas_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
