# EST-INT-PAR-002 — int_parede_porta

**Kit:** Estruturas (Base de interior) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Parede interna com vao de porta 0,9x2,0; recebe a folha base_porta_tabuas.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,02×0,16×2,60 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-1.00, 0.00, 0.00) -X; `wall-end` (1.00, 0.00, 0.00) +X; `wall-top` (0.00, 2.60, 0.00) +Y; `door-frame` (0.00, 0.00, 0.00) -Z |
| Triângulos (LOD0) | **108** / orçamento 400 |
| Tris por grupo | madeira_tabua: 24, madeira_viga: 48, taipa: 36 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 0,56×2,60×0,12 em (-0.73, 1.30, 0.00); box 0,56×2,60×0,12 em (0.73, 1.30, 0.00); box 0,90×0,60×0,12 em (0.00, 2.30, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TAIPA: occlusion=True, normal=True |
| Fontes | `int_parede_porta.sculta` (paramétrica), `int_parede_porta.blend` (acabamento+bake), `int_parede_porta.glb` (final), `tex/`, `int_parede_porta_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
