# EST-DRE-FOR-002 — dress_chamine_forja

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Chamine alta da forja (tijolo); atravessa a agua do patio com saia de ferro.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,04×1,04×2,21 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `roof-ridge` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **60** / orçamento 400 |
| Tris por grupo | carvao: 12, ferro: 24, pedra_clara: 12, tijolo: 12 |
| Draw calls | 4 (1 por grupo de material) |
| Colisão | box 0,80×2,20×0,80 em (0.00, 1.10, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_CARVAO: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_TIJOLO: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True |
| Fontes | `dress_chamine_forja.sculta` (paramétrica), `dress_chamine_forja.blend` (acabamento+bake), `dress_chamine_forja.glb` (final), `tex/`, `dress_chamine_forja_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
