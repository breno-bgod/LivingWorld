# CASA-EXT-DEC-002 — casa_varanda

**Kit:** Casa (Exterior da casa) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Varanda/alpendre modular 2,0x1,2 m: deck, pilares e telhadinho de telha; encosta na fachada (origem na linha da parede, frente -Y).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,30×1,63×2,76 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-top` (0.00, 2.60, 0.00) +Z; `prop-mount` (0.90, 1.90, 1.10) +Z; `ground-contact` (0.00, 0.00, 1.35) -Y |
| Triângulos (LOD0) | **224** / orçamento 600 |
| Tris por grupo | madeira_tabua: 12, madeira_viga: 128, pedra: 36, telha: 36, telha_tint: 12 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | box 2,00×0,12×1,20 em (0.00, 0.42, 0.60); box 0,16×2,30×0,16 em (-0.90, 1.15, 1.10); box 0,16×2,30×0,16 em (0.90, 1.15, 1.10) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_TELHA: occlusion=True, normal=True; MAT_TELHA-TINT: occlusion=True, normal=True |
| Fontes | `casa_varanda.sculta` (paramétrica), `casa_varanda.blend` (acabamento+bake), `casa_varanda.glb` (final), `tex/`, `casa_varanda_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
