# CASA-TEL-DOR-002 — base_dormer_escura

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Agua-furtada em telha escura; mesmo encaixe.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,29×1,55×1,29 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `roof-seat` (0.00, 0.00, 0.00) -Y; `roof-eave` (0.00, 0.00, -0.10) -Z; `window-frame` (0.00, 0.45, 0.05) -Z |
| Triângulos (LOD0) | **316** / orçamento 700 |
| Tris por grupo | ferro: 24, madeira_tabua: 112, madeira_viga: 48, telha_escura: 72, telha_escura_tint: 48, vidro_luz: 12 |
| Draw calls | 6 (1 por grupo de material) |
| Colisão | box 1,10×1,00×1,40 em (0.00, 0.60, 0.60) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TELHA-ESCURA: occlusion=True, normal=True; MAT_TELHA-ESCURA-TINT: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_VIDRO-LUZ: occlusion=True, normal=True |
| Fontes | `base_dormer_escura.sculta` (paramétrica), `base_dormer_escura.blend` (acabamento+bake), `base_dormer_escura.glb` (final), `tex/`, `base_dormer_escura_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
