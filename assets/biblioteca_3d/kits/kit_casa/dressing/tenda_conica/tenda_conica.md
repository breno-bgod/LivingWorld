# EST-TEN-EST-002 — tenda_conica

**Kit:** Casa (Dressing) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Tenda conica (variante de estilo): cone de lona com faixa listrada, anel de fumaca, cordas e estacas; entrada com aba (frente -Y).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 4,79×4,79×2,82 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `door-frame` (0.00, 0.00, -1.50) -Z; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **896** / orçamento 950 |
| Tris por grupo | couro: 116, madeira_viga: 700, tecido: 44, tecido_listrado: 36 |
| Draw calls | 4 (1 por grupo de material) |
| Colisão | box 2,60×2,30×2,60 em (0.00, 1.15, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_TECIDO: occlusion=True, normal=True; MAT_COURO: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TECIDO-LISTRADO: occlusion=True, normal=True |
| Fontes | `tenda_conica.sculta` (paramétrica), `tenda_conica.blend` (acabamento+bake), `tenda_conica.glb` (final), `tex/`, `tenda_conica_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
