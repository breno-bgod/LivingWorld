# CASA-QTO-SET-001 — casa_set_quarto

**Kit:** Casa (Interior (conjuntos e props)) · **Estado:** Produzida na A7, aguardando julgamento · **Padrões:** `docs/biblioteca-3d/01-padroes-producao.md` · **Contrato de conexão:** `docs/biblioteca-3d/kits/kit-estruturas.md` §2 (base A6) + `kit-casa.md` §9

## Descrição
Canto de quarto agrupado: guarda-roupa com porta entreaberta, mesinha com vela acesa e tapete; prop-mount na mesinha.

## Especificação
| Campo | Valor |
|---|---|
| Dimensões (m) | 2,48×2,48×2,06 (L×A×P no espaço Godot) |
| Pivô | Base-centro (Y=0 na base de apoio), frente +Z no GLB; grade de montagem 2,0 m |
| Sockets | `prop-mount` (0.95, 0.62, -0.90) +Y |
| Triângulos (LOD0) | **376** / orçamento 1200 |
| Tris por grupo | ferro: 168, madeira_tabua: 24, madeira_viga: 84, tecido: 64, tecido_azul: 12, tecido_vermelho: 12, vidro_luz: 12 |
| Draw calls | 7 (1 por grupo de material) |
| Colisão | box 1,30×2,00×0,70 em (-0.75, 1.00, -0.75); box 0,50×0,60×0,50 em (0.85, 0.30, -0.80) (coordenadas do manifesto, frente −Z; KitCasa espelha Z) |
| Interativa | Não |
| Materiais | Grupos MAT-* dos mestres da Biblioteca (A3/A6); mapas assados da peça em `tex/` |
| UV | UV0 atlas de bake (1024²); UV1 box-project 1 UV = 2 m (~512 px/m) para amostragem dos mestres |
| PBR | Albedo/normal/roughness assados (normal = geometria high-poly ⊕ normal mestre); AO assado e injetado como `occlusionTexture` no GLB |
| Verificação GLB | MAT_MADEIRA-TABUA: occlusion=True, normal=True; MAT_MADEIRA-VIGA: occlusion=True, normal=True; MAT_TECIDO-AZUL: occlusion=True, normal=True; MAT_FERRO: occlusion=True, normal=True; MAT_VIDRO-LUZ: occlusion=True, normal=True; MAT_TECIDO-VERMELHO: occlusion=True, normal=True; MAT_TECIDO: occlusion=True, normal=True |
| Fontes | `casa_set_quarto.sculta` (paramétrica), `casa_set_quarto.blend` (acabamento+bake), `casa_set_quarto.glb` (final), `tex/`, `casa_set_quarto_preview.png` |
| Licença/origem | Produção própria (Sculta GPL-3.0 ferramenta; modelo nosso) + materiais mestres próprios |
| Variantes/estados | Ver catálogo em `kit-casa.md` §9; estados ART-04 do telhado produzidos na A7 |

## Pipeline
Sculta (geometria paramétrica) → Blender 5.2.5 headless (high-poly bevel+displace+weighted normals, bakes Cycles NORMAL/AO/DIFFUSE + EMIT de normal/roughness mestres, composição de normais) → GLB + injeção de `occlusionTexture` → Godot (câmera ~45°, materiais anime via `AnimeMateriais`).

## QA (01-padroes-producao §11)
- [x] Ficha completa · [x] Orçamento de tris · [x] PBR + occlusionTexture · [x] Colisor declarado · [x] Fontes + prévia
- [ ] Julgamento visual do proprietário na câmera do jogo (A7)
