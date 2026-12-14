# CASA-DEP-SET-001 — casa_set_deposito

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Parede de deposito agrupada: prateleira com caixotes, sacos de graos, pote, ferramentas penduradas e lenha; prop-mounts nas prateleiras (x4).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,15×1,02×1,95 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (-0.70, 1.62, 0.00) +Y; `prop-mount` (-0.25, 1.62, 0.00) +Y; `prop-mount` (0.60, 1.62, 0.00) +Y; `prop-mount` (-0.35, 0.98, 0.00) +Y |
| Triângulos (LOD0) | **556** / orçamento 1600 |
| Tris por grupo | casca: 84, ceramica: 144, couro: 12, ferro: 36, madeira_tabua: 72, madeira_viga: 120, tecido: 88 |
| Draw calls | 7 (1 por grupo de material) |
| Colisão | box 2,00×1,90×0,55 em (0.00, 0.95, 0.00) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_CASCA: occlusion=True, normal=True; MAT_CERAMICA: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_TECIDO: occlusion=True, normal=True; MAT_COURO: occlusion=True, normal=True |
| Fontes | `casa_set_deposito.sculta` (paramétrica), `casa_set_deposito.blend` (acabamento+bake), `casa_set_deposito.glb` (final), `tex/`, `casa_set_deposito_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
