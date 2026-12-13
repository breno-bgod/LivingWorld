# EST-BAS-PAR-012 — base_oitao_centro

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Oitao central (trapezio 1,4->2,1); entre dois meios-oitoes fecha a empena de vao 6 m.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,20×0,33×2,23 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-top` (0.00, 0.00, 0.00) -Y; `roof-ridge` (0.00, 2.10, 0.00) +Y; `roof-eave` (-1.00, 1.75, 0.00) -X; `roof-eave` (1.00, 1.75, 0.00) +X |
| Triângulos (LOD0) | **112** / orçamento 400 |
| Tris por grupo | madeira_viga: 96, taipa: 16 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 2,00×1,40×0,18 em (0.00, 0.70, 0.00); box 1,20×0,70×0,18 em (0.00, 1.75, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TAIPA: occlusion=True, normal=True |
| Fontes | `base_oitao_centro.sculta` (paramétrica), `base_oitao_centro.blend` (acabamento+bake), `base_oitao_centro.glb` (final), `tex/`, `base_oitao_centro_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
