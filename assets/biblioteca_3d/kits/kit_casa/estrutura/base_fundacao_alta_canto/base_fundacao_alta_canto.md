# CASA-EST-FUN-005 — base_fundacao_alta_canto

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Fundacao de canto alta (0,8 m); fecha o encontro de duas corridas em declive.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,56×0,56×0,82 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `foundation-top` (0.00, 0.80, 0.00) +Y; `wall-corner` (0.00, 0.00, 0.00) +Y; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **116** / orçamento 250 |
| Tris por grupo | pedra: 104, pedra_clara: 12 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 0,50×0,80×0,50 em (0.00, 0.40, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True |
| Fontes | `base_fundacao_alta_canto.sculta` (paramétrica), `base_fundacao_alta_canto.blend` (acabamento+bake), `base_fundacao_alta_canto.glb` (final), `tex/`, `base_fundacao_alta_canto_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
