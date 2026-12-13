# EST-DRE-UTN-010 — dress_poco

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Poco de pedra grande com sarilho, corda, balde e telhadinho de palha; ancora de agua da praca/fazenda.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,64×1,26×2,35 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 0.80, -0.55) -Z; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **380** / orçamento 500 |
| Tris por grupo | carvao: 44, couro: 20, ferro: 24, madeira_tabua: 80, madeira_viga: 68, palha: 24, pedra_grande: 120 |
| Draw calls | 7 (1 por grupo de material) |
| Colisão | box 1,15×0,80×1,15 em (0.00, 0.40, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Sim (interativa) |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_CARVAO: occlusion=True, normal=True; MAT_PEDRA-GRANDE: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_COURO: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_PALHA: occlusion=True, normal=True |
| Fontes | `dress_poco.sculta` (paramétrica), `dress_poco.blend` (acabamento+bake), `dress_poco.glb` (final), `tex/`, `dress_poco_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
