# EST-BAS-CER-005 — base_cerca_curral_curva

**Kit:** Estruturas (Base modular) · **Estado:** Em revisão (piloto A6) · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2

## Descrição
Segmento curvo de curral (arco de 45 graus, raio 3 m); 8 segmentos fecham o curral circular, origem no centro.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,41×0,37×1,35 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `wall-end` (-1.15, 0.00, -2.77) -X; `wall-end` (1.15, 0.00, -2.77) +X; `ground-contact` (0.00, 0.00, -3.00) -Y |
| Triângulos (LOD0) | **172** / orçamento 350 |
| Tris por grupo | casca: 112, madeira_viga: 60 |
| Draw calls | 2 (1 por grupo de material) |
| Colisão | box 0,85×1,35×0,35 em (-0.77, 0.67, 2.87); box 0,90×1,35×0,14 em (0.00, 0.67, 3.00); box 0,85×1,35×0,35 em (0.77, 0.67, 2.87) (coordenadas do manifesto, frente −Z; montador espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (512²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_CASCA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True |
| Fontes | `base_cerca_curral_curva.sculta` (paramétrica), `base_cerca_curral_curva.blend` (acabamento+bake), `base_cerca_curral_curva.glb` (final), `tex/`, `base_cerca_curral_curva_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-estruturas.md` (variantes de material da mesma geometria onde aplicável); envelhecimento ART-04 em etapa posterior |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (piloto A6)
