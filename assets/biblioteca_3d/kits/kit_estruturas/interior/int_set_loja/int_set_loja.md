# EST-INT-SET-004 — int_set_loja

**Kit:** Estruturas (Base de interior) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Set de loja agrupado: balcao com paineis + estante de fundo com potes, tecidos e jarras; prop-mounts no tampo.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,75×1,33×2,05 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (-0.70, 1.02, -0.35) +Y; `prop-mount` (0.70, 1.02, -0.35) +Y; `prop-mount` (0.00, 1.68, 0.42) +Y |
| Triângulos (LOD0) | **448** / orçamento 800 |
| Tris por grupo | ceramica: 256, madeira_tabua: 60, madeira_viga: 96, tecido: 12, tecido_azul: 12, tecido_vermelho: 12 |
| Draw calls | 6 (1 por grupo de material) |
| Colisão | box 2,75×1,05×0,70 em (0.00, 0.52, 0.35); box 2,70×2,05×0,50 em (0.00, 1.02, -0.42) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_CERAMICA: occlusion=True, normal=True; MAT_TECIDO-VERMELHO: occlusion=True, normal=True; MAT_TECIDO-AZUL: occlusion=True, normal=True; MAT_TECIDO: occlusion=True, normal=True |
| Fontes | `int_set_loja.sculta` (paramétrica), `int_set_loja.blend` (acabamento+bake), `int_set_loja.glb` (final), `tex/`, `int_set_loja_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
