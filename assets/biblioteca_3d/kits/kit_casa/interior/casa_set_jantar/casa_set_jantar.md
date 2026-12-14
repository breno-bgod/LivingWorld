# CASA-SAL-SET-001 — casa_set_jantar

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Conjunto de jantar agrupado: mesa 1,8x1,0 com 6 cadeiras; prop-mounts no tampo (x4).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,80×2,13×0,99 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (-0.60, 0.75, 0.00) +Y; `prop-mount` (-0.20, 0.75, 0.00) +Y; `prop-mount` (0.25, 0.75, 0.00) +Y; `prop-mount` (0.65, 0.75, 0.00) +Y |
| Triângulos (LOD0) | **744** / orçamento 2000 |
| Tris por grupo | madeira_tabua: 240, madeira_viga: 504 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 1,90×0,75×2,20 em (0.00, 0.37, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `casa_set_jantar.sculta` (paramétrica), `casa_set_jantar.blend` (acabamento+bake), `casa_set_jantar.glb` (final), `tex/`, `casa_set_jantar_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
