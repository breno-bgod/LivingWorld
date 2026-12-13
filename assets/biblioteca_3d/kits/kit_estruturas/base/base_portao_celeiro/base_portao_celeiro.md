# EST-BAS-PAR-027 — base_portao_celeiro

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Portao duplo de celeiro (duas folhas com diagonais e bandas); interativo.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,76×0,12×2,08 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `door-frame` (0.00, 0.00, 0.00) -Z |
| Triângulos (LOD0) | **576** / orçamento 600 |
| Tris por grupo | ferro: 432, madeira_tabua: 24, madeira_viga: 120 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 1,70×2,10×0,06 em (0.00, 1.05, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Sim (interativa) |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_FERRO: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_portao_celeiro.sculta` (paramétrica), `base_portao_celeiro.blend` (acabamento+bake), `base_portao_celeiro.glb` (final), `tex/`, `base_portao_celeiro_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
