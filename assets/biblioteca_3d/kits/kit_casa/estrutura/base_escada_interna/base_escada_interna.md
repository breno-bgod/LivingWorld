# CASA-EST-ESC-002 — base_escada_interna

**Kit:** Casa (Estrutura) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Escada interna de madeira: 10 degraus, sobe 2,65 m em 2,6 m de corrida, corrimao de um lado; liga o piso (0,5) a laje do 2o andar (3,15).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 1,10×3,02×3,63 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `stair-landing` (0.00, 2.65, 1.62) -Z; `ground-contact` (0.00, 0.00, -1.30) -Y; `floor-edge` (0.00, 0.00, -1.30) -Z |
| Triângulos (LOD0) | **400** / orçamento 500 |
| Tris por grupo | madeira_tabua: 132, madeira_viga: 268 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 1,00×0,80×0,90 em (0.00, 0.40, -0.90); box 1,00×0,80×0,90 em (0.00, 1.20, 0.00); box 1,00×0,80×0,90 em (0.00, 2.00, 0.90); box 1,00×0,70×0,50 em (0.00, 2.30, 1.45) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_MADEIRA-TABUA: occlusion=True, normal=True |
| Fontes | `base_escada_interna.sculta` (paramétrica), `base_escada_interna.blend` (acabamento+bake), `base_escada_interna.glb` (final), `tex/`, `base_escada_interna_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
