# CASA-COZ-SET-001 — casa_set_cozinha

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Canto de cozinha medieval agrupado: fogao a lenha com peito de pedra, prateleira com potes, mesa com 2 bancos e caixa de lenha; prop-mounts na mesa (x3), prateleira (x4) e fogao.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 3,30×2,31×2,00 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.10, 0.75, 0.35) +Y; `prop-mount` (0.55, 0.75, 0.35) +Y; `prop-mount` (1.00, 0.75, 0.35) +Y; `prop-mount` (0.35, 1.37, -0.82) +Y; `prop-mount` (0.85, 1.37, -0.82) +Y; `prop-mount` (1.25, 1.77, -0.82) +Y; `prop-mount` (1.45, 1.77, -0.82) +Y; `prop-mount` (-1.15, 0.83, -0.45) +Y |
| Triângulos (LOD0) | **964** / orçamento 2200 |
| Tris por grupo | brasa: 12, carvao: 12, casca: 84, ceramica: 444, ferro: 100, madeira_tabua: 84, madeira_viga: 192, pedra: 24, pedra_clara: 12 |
| Draw calls | 9 (1 por grupo de material) |
| Colisão | box 1,70×0,75×1,00 em (0.55, 0.37, 0.35); box 1,30×1,90×0,90 em (-0.90, 0.95, -0.55); box 1,70×0,45×0,35 em (0.55, 0.22, 1.15); box 1,70×0,45×0,35 em (0.55, 0.22, -0.42); box 0,50×0,30×0,40 em (-0.55, 0.15, 0.35) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True; MAT_CARVAO: occlusion=True, normal=True; MAT_BRASA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True; MAT_CASCA: occlusion=True, normal=True; MAT_CERAMICA: occlusion=True, normal=True |
| Fontes | `casa_set_cozinha.sculta` (paramétrica), `casa_set_cozinha.blend` (acabamento+bake), `casa_set_cozinha.glb` (final), `tex/`, `casa_set_cozinha_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
