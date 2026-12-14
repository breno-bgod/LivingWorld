# CASA-TEL-EST-009 — base_telhado_agua_ponta_esq_palha_velha

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Agua de ponta de palha envelhecida (barge em -X); mesmo encaixe.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,35×2,50×1,84 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `roof-eave` (0.00, 0.00, 0.00) -Z; `roof-ridge` (0.00, 1.40, 2.00) +Z; `roof-seat` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **608** / orçamento 800 |
| Tris por grupo | madeira_tabua: 48, madeira_viga: 12, musgo: 440, palha_velha: 48, palha_velha_tint: 60 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | box 2,30×0,50×2,40 em (-0.15, 0.70, 0.80) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_PALHA-VELHA: occlusion=True, normal=True; MAT_PALHA-VELHA-TINT: occlusion=True, normal=True; MAT_MUSGO: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `base_telhado_agua_ponta_esq_palha_velha.sculta` (paramétrica), `base_telhado_agua_ponta_esq_palha_velha.blend` (acabamento+bake), `base_telhado_agua_ponta_esq_palha_velha.glb` (final), `tex/`, `base_telhado_agua_ponta_esq_palha_velha_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
