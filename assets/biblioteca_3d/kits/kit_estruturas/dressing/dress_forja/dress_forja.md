# EST-DRE-FOR-001 — dress_forja

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Modulo de forja: fornalha de tijolo, coifa, fole de couro e brasa; transforma a base em ferreiro.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,16×1,73×2,17 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.45, 0.80, -0.30) +Y; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **800** / orçamento 1200 |
| Tris por grupo | brasa: 12, carvao: 384, couro: 44, ferro: 272, madeira_tabua: 24, madeira_viga: 40, pedra: 12, tijolo: 12 |
| Draw calls | 8 (1 por grupo de material) |
| Colisão | box 1,70×0,80×1,10 em (0.00, 0.40, 0.00); box 1,50×1,40×1,00 em (0.00, 1.50, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_FERRO: occlusion=True, normal=True; MAT_TIJOLO: occlusion=True, normal=True; MAT_BRASA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_CARVAO: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_COURO: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True |
| Fontes | `dress_forja.sculta` (paramétrica), `dress_forja.blend` (acabamento+bake), `dress_forja.glb` (final), `tex/`, `dress_forja_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
