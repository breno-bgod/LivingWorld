# EST-BAS-PIS-002 — base_piso_tabuas

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Piso de tabuas 2x2 m com batentes e pregos; piso interno padrao.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,00×2,00×0,10 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `floor-edge` (-1.00, 0.00, 0.00) -X; `floor-edge` (1.00, 0.00, 0.00) +X; `floor-edge` (0.00, 0.00, -1.00) -Z; `floor-edge` (0.00, 0.00, 1.00) +Z |
| Triângulos (LOD0) | **168** / orçamento 200 |
| Tris por grupo | ferro: 72, madeira_tabua: 72, madeira_viga: 24 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 2,00×0,10×2,00 em (0.00, 0.05, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_piso_tabuas.sculta` (paramétrica), `base_piso_tabuas.blend` (acabamento+bake), `base_piso_tabuas.glb` (final), `tex/`, `base_piso_tabuas_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
