# EST-BAS-PIL-002 — base_pilar_canto

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Poste de canto em pedra (quinas alternadas); envolve a junta de canto de duas corridas de parede.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,34×0,34×2,60 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-corner` (0.00, 0.00, 0.00) +Y; `wall-end` (-0.15, 0.00, 0.00) -X; `wall-end` (0.15, 0.00, 0.00) +X; `wall-end` (0.00, 0.00, -0.15) -Z; `wall-end` (0.00, 0.00, 0.15) +Z; `beam-seat` (0.00, 2.60, 0.00) +Y |
| Triângulos (LOD0) | **84** / orçamento 350 |
| Tris por grupo | pedra: 36, pedra_clara: 48 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 0,32×2,60×0,32 em (0.00, 1.30, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True |
| Fontes | `base_pilar_canto.sculta` (paramétrica), `base_pilar_canto.blend` (acabamento+bake), `base_pilar_canto.glb` (final), `tex/`, `base_pilar_canto_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
