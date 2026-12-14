# CASA-EST-LAJ-001 — base_laje_piso2

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Laje de 2o piso 2x2 m: tabuas sobre barrotes (teto com vigas aparentes); apoia no wall-top e recebe paredes do andar superior em floor-top.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,02×2,04×0,17 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `floor-edge` (-1.00, 0.00, 0.00) -X; `floor-edge` (1.00, 0.00, 0.00) +X; `floor-edge` (0.00, 0.00, -1.00) -Z; `floor-edge` (0.00, 0.00, 1.00) +Z; `floor-top` (0.00, 0.15, 0.00) +Y; `wall-top` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **192** / orçamento 250 |
| Tris por grupo | ferro: 48, madeira_tabua: 72, madeira_viga: 72 |
| Draw calls | 3 (1 por grupo de material) |
| Colisão | box 2,00×0,15×2,00 em (0.00, 0.07, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_laje_piso2.sculta` (paramétrica), `base_laje_piso2.blend` (acabamento+bake), `base_laje_piso2.glb` (final), `tex/`, `base_laje_piso2_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
