# EST-DRE-CUR-002 — dress_simbolo_cura_pilao

**Kit:** Casa (Dressing) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Simbolo da casa de cura VARIANTE pilao-e-soquete (almofariz entalhado); alternativa ao placeholder folha — escolha do proprietario.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,92×0,33×0,92 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 0.40, -0.05) -Z |
| Triângulos (LOD0) | **384** / orçamento 400 |
| Tris por grupo | folha: 176, madeira_corte: 28, madeira_tabua: 12, madeira_viga: 48, pedra_clara: 120 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | sem colisor (prop leve) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (256²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_FOLHA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_PEDRA-CLARA: occlusion=True, normal=True; MAT_MADEIRA-CORTE: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `dress_simbolo_cura_pilao.sculta` (paramétrica), `dress_simbolo_cura_pilao.blend` (acabamento+bake), `dress_simbolo_cura_pilao.glb` (final), `tex/`, `dress_simbolo_cura_pilao_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
