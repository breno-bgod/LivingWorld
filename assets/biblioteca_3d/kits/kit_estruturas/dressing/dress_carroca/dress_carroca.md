# EST-DRE-UTN-006 — dress_carroca

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Carroca de carga com rodas raiadas, varas e carga de feno; patio de taverna/celeiro/carroceiro.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 3,21×1,37×1,16 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 1.00, 0.00) +Y; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **912** / orçamento 950 |
| Tris por grupo | feno: 88, madeira_tabua: 132, madeira_viga: 692 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 2,90×1,15×1,35 em (0.35, 0.57, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FENO: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `dress_carroca.sculta` (paramétrica), `dress_carroca.blend` (acabamento+bake), `dress_carroca.glb` (final), `tex/`, `dress_carroca_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
