# EST-BAS-PAR-014 — base_parede_janela_taipa

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Parede de taipa com janela medieval 0,5x0,65 e verga pesada.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,02×0,25×2,60 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-1.00, 0.00, 0.00) -X; `wall-end` (1.00, 0.00, 0.00) +X; `wall-top` (0.00, 2.60, 0.00) +Y; `roof-seat` (0.00, 2.60, 0.00) +Y; `beam-seat` (0.00, 2.60, 0.00) +Y; `foundation-top` (0.00, 0.00, 0.00) -Y; `window-frame` (0.00, 1.20, 0.00) -Z; `prop-mount` (0.00, 1.12, -0.16) -Z |
| Triângulos (LOD0) | **400** / orçamento 600 |
| Tris por grupo | madeira_corte: 160, madeira_viga: 132, pedra: 12, pedra_clara: 24, taipa: 72 |
| Draw calls | 5 (1 por grupo de material) |
| Colisão | box 0,76×2,60×0,18 em (-0.63, 1.30, 0.00); box 0,76×2,60×0,18 em (0.63, 1.30, 0.00); box 0,50×1,20×0,18 em (0.00, 0.60, 0.00); box 0,50×0,75×0,18 em (0.00, 2.23, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_PEDRA-CLARA: occlusion=True, normal=True; MAT_MADEIRA-CORTE: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TAIPA: occlusion=True, normal=True; MAT_PEDRA: occlusion=True, normal=True |
| Fontes | `base_parede_janela_taipa.sculta` (paramétrica), `base_parede_janela_taipa.blend` (acabamento+bake), `base_parede_janela_taipa.glb` (final), `tex/`, `base_parede_janela_taipa_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
