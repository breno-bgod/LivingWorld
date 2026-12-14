# CASA-EXT-SET-001 — casa_set_poco

**Kit:** Casa (Exterior da casa) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Conjunto do poco agrupado: anel de pedra grande, sarilho com balde, telhadinho de palha e pedras de caminho; prop-mount na borda.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,74×3,32×2,41 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.68, 0.92, 0.00) +Y; `ground-contact` (0.00, 0.00, 2.30) -Y |
| Triângulos (LOD0) | **696** / orçamento 900 |
| Tris por grupo | couro: 20, ferro: 300, madeira_tabua: 36, madeira_viga: 72, palha: 12, palha_tint: 12, pedra: 148, pedra_grande: 52, vidro: 44 |
| Draw calls | 9 (1 por grupo de material) |
| Colisão | box 1,35×0,90×1,35 em (0.00, 0.45, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_VIDRO: occlusion=True, normal=True; MAT_PEDRA-GRANDE: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True; MAT_COURO: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_PALHA: occlusion=True, normal=True; MAT_PALHA-TINT: occlusion=True, normal=True |
| Fontes | `casa_set_poco.sculta` (paramétrica), `casa_set_poco.blend` (acabamento+bake), `casa_set_poco.glb` (final), `tex/`, `casa_set_poco_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
