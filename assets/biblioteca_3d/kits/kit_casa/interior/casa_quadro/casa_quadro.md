# CASA-SAL-DEC-001 — casa_quadro

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Quadro/tapeçaria de paisagem em moldura de madeira (decoracao de parede, sem colisor).

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 0,84×0,07×1,04 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.00, 0.52, -0.03) -Z |
| Triângulos (LOD0) | **236** / orçamento 260 |
| Tris por grupo | folha: 12, madeira_viga: 12, tecido: 12, tecido_azul: 12, telha: 12, vidro_luz: 176 |
| Draw calls | 6 (1 por grupo de material) |
| Colisão | sem colisor (prop leve) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (256²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_TECIDO: occlusion=True, normal=True; MAT_FOLHA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_VIDRO-LUZ: occlusion=True, normal=True; MAT_TECIDO-AZUL: occlusion=True, normal=True; MAT_TELHA: occlusion=True, normal=True |
| Fontes | `casa_quadro.sculta` (paramétrica), `casa_quadro.blend` (acabamento+bake), `casa_quadro.glb` (final), `tex/`, `casa_quadro_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
