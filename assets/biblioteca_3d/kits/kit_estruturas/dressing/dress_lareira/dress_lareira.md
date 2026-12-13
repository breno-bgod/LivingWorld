# EST-DRE-LAR-001 — dress_lareira

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Lareira de pedra com brasa acesa e prateleira; encosta em parede interna/externa.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,80×0,88×2,46 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (-0.50, 1.52, -0.05) +Y; `prop-mount` (0.50, 1.52, -0.05) +Y; `wall-end` (0.00, 0.00, 0.25) +Z |
| Triângulos (LOD0) | **184** / orçamento 900 |
| Tris por grupo | brasa: 12, carvao: 12, casca: 64, madeira_tabua: 12, pedra: 48, pedra_clara: 36 |
| Draw calls | 6 (1 por grupo de material) |
| Colisão | box 1,60×1,50×0,50 em (0.00, 0.75, 0.00); box 1,80×0,06×0,75 em (0.00, 0.03, -0.25) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA-CLARA: occlusion=True, normal=True; MAT_BRASA: occlusion=True, normal=True; MAT_CARVAO: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_CASCA: occlusion=True, normal=True |
| Fontes | `dress_lareira.sculta` (paramétrica), `dress_lareira.blend` (acabamento+bake), `dress_lareira.glb` (final), `tex/`, `dress_lareira_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
