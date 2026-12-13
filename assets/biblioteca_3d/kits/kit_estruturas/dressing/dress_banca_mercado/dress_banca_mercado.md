# EST-DRE-COM-003 — dress_banca_mercado

**Kit:** Estruturas (Dressing de estrutura) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Banca de mercado com toldo listrado, balcao e caixas de frutas/paes; prop-mounts para mercadorias utilizaveis.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,30×1,45×2,41 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (-0.60, 1.25, -0.25) +Y; `prop-mount` (0.55, 1.25, -0.25) +Y; `ground-contact` (0.00, 0.00, 0.00) -Y |
| Triângulos (LOD0) | **384** / orçamento 650 |
| Tris por grupo | flor: 88, folha: 44, madeira_tabua: 48, madeira_viga: 60, pao: 132, tecido_listrado: 12 |
| Draw calls | 6 (1 por grupo de material) |
| Colisão | box 2,10×1,00×1,20 em (0.00, 0.50, 0.00) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_FLOR: occlusion=True, normal=True; MAT_FOLHA: occlusion=True, normal=True; MAT_PAO: occlusion=True, normal=True; MAT_TECIDO-LISTRADO: occlusion=True, normal=True |
| Fontes | `dress_banca_mercado.sculta` (paramétrica), `dress_banca_mercado.blend` (acabamento+bake), `dress_banca_mercado.glb` (final), `tex/`, `dress_banca_mercado_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
