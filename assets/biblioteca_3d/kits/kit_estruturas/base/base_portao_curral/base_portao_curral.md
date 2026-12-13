# EST-BAS-CER-004 — base_portao_curral

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Portao de curral com diagonal e trinco de argola; interativo.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,15×0,18×1,45 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-1.08, 0.00, 0.00) -X; `wall-end` (1.08, 0.00, 0.00) +X; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **376** / orçamento 400 |
| Tris por grupo | casca: 92, ferro: 192, madeira_viga: 92 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 0,16×1,45×0,16 em (-1.00, 0.72, 0.00); box 0,16×1,45×0,16 em (1.00, 0.72, 0.00); box 1,90×1,00×0,08 em (0.00, 0.80, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Sim (interativa) |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_CASCA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True |
| Fontes | `base_portao_curral.sculta` (paramétrica), `base_portao_curral.blend` (acabamento+bake), `base_portao_curral.glb` (final), `tex/`, `base_portao_curral_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
