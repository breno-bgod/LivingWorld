# EST-DRE-DEC-001 — dress_floreira

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Caixa de flores para peitoril (prop-mount sob a janela).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,62×0,27×0,37 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 0.00, 0.11) +Z |
| Triângulos (LOD0) | **268** / orçamento 300 |
| Tris por grupo | ferro: 24, flor: 132, folha: 88, madeira_tabua: 12, terra: 12 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | sem colisor (prop leve) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (256²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_FLOR: occlusion=True, normal=True; MAT_FOLHA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_TERRA: occlusion=True, normal=True |
| Fontes | `dress_floreira.sculta` (paramétrica), `dress_floreira.blend` (acabamento+bake), `dress_floreira.glb` (final), `tex/`, `dress_floreira_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
