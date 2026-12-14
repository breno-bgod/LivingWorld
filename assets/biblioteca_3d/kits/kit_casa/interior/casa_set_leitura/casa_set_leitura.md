# CASA-SAL-SET-003 — casa_set_leitura

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Canto de leitura agrupado: estante com livros coloridos, quadro de paisagem e cadeira; prop-mounts na prateleira alta (x3).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,47×1,21×1,95 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (-0.40, 1.57, 0.00) +Y; `prop-mount` (0.10, 1.57, 0.00) +Y; `prop-mount` (0.50, 1.57, 0.00) +Y |
| Triângulos (LOD0) | **944** / orçamento 1500 |
| Tris por grupo | ceramica: 108, couro: 144, folha: 12, madeira_tabua: 108, madeira_viga: 96, tecido: 96, tecido_azul: 108, tecido_vermelho: 96, vidro_luz: 176 |
| Draw calls | 9 (1 por grupo de material) |
| Colisão | box 1,40×1,90×0,40 em (0.00, 0.95, 0.00); box 0,50×0,95×0,50 em (0.35, 0.47, 0.75) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TECIDO-VERMELHO: occlusion=True, normal=True; MAT_TECIDO-AZUL: occlusion=True, normal=True; MAT_COURO: occlusion=True, normal=True; MAT_CERAMICA: occlusion=True, normal=True; MAT_TECIDO: occlusion=True, normal=True; MAT_FOLHA: occlusion=True, normal=True; MAT_VIDRO-LUZ: occlusion=True, normal=True |
| Fontes | `casa_set_leitura.sculta` (paramétrica), `casa_set_leitura.blend` (acabamento+bake), `casa_set_leitura.glb` (final), `tex/`, `casa_set_leitura_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
