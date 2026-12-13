# EST-TEN-EXT-001 — tenda_fogueira

**Kit:** Estruturas (Tenda) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Fogueira com anel de pedras, tripe e panela pendurada + tronco-banco.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,22×1,67×1,04 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 0.50, 0.00) +Y; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **640** / orçamento 650 |
| Tris por grupo | brasa: 44, casca: 132, ferro: 368, pedra: 48, rocha: 48 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | box 1,20×0,30×1,20 em (0.00, 0.15, 0.00); box 1,10×0,28×0,30 em (0.00, 0.14, 0.95) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_FERRO: occlusion=True, normal=True; MAT_CASCA: occlusion=True, normal=True; MAT_BRASA: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True; MAT_ROCHA: occlusion=True, normal=True |
| Fontes | `tenda_fogueira.sculta` (paramétrica), `tenda_fogueira.blend` (acabamento+bake), `tenda_fogueira.glb` (final), `tex/`, `tenda_fogueira_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
