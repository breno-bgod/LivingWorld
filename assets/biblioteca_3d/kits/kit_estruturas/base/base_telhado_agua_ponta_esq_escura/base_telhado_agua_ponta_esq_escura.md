# EST-BAS-TEL-007 — base_telhado_agua_ponta_esq_escura

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Agua de ponta esquerda em telha escura; mesmo encaixe.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,35×2,50×1,84 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `roof-eave` (0.00, 0.00, 0.00) -Z; `roof-ridge` (0.00, 1.40, 2.00) +Z; `roof-seat` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **156** / orçamento 550 |
| Tris por grupo | madeira_tabua: 48, madeira_viga: 12, telha_escura: 48, telha_escura_tint: 48 |
| Draw calls | 4 (1 por grupo de material) |
| Colisão | box 2,30×0,50×2,40 em (-0.15, 0.70, 0.80) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_TELHA-ESCURA: occlusion=True, normal=True; MAT_TELHA-ESCURA-TINT: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `base_telhado_agua_ponta_esq_escura.sculta` (paramétrica), `base_telhado_agua_ponta_esq_escura.blend` (acabamento+bake), `base_telhado_agua_ponta_esq_escura.glb` (final), `tex/`, `base_telhado_agua_ponta_esq_escura_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
