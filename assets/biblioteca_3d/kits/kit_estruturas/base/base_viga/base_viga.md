# EST-BAS-VIG-001 — base_viga

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Viga de 2 m; apoia em beam-seat (topo de parede/poste) — tetos, varandas, apoio de toldo.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,02×0,24×0,20 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `beam-seat` (-1.00, 0.00, 0.00) -X; `beam-seat` (1.00, 0.00, 0.00) +X |
| Triângulos (LOD0) | **100** / orçamento 150 |
| Tris por grupo | madeira_corte: 56, madeira_viga: 44 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 2,00×0,20×0,20 em (0.00, 0.10, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-CORTE: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `base_viga.sculta` (paramétrica), `base_viga.blend` (acabamento+bake), `base_viga.glb` (final), `tex/`, `base_viga_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
