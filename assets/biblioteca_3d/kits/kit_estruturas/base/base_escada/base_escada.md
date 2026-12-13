# EST-BAS-ESC-001 — base_escada

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Escada externa de pedra (3 degraus ate o nivel do piso 0,4 m); encosta em qualquer floor-edge.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,36×1,01×0,46 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `stair-landing` (0.00, 0.40, 0.47) -Z; `ground-contact` (0.00, 0.00, -0.53) -Y |
| Triângulos (LOD0) | **84** / orçamento 300 |
| Tris por grupo | pedra: 64, pedra_clara: 20 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 1,20×0,40×0,34 em (0.00, 0.20, 0.30); box 1,20×0,27×0,34 em (0.00, 0.14, -0.03); box 1,20×0,13×0,34 em (0.00, 0.07, -0.36) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True |
| Fontes | `base_escada.sculta` (paramétrica), `base_escada.blend` (acabamento+bake), `base_escada.glb` (final), `tex/`, `base_escada_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
