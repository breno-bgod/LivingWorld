# 04 — Direção de arte anime (A4.1, 2026-12-13)

Adendo à Biblioteca 3D após o veredito do proprietário sobre o piloto A4:
"Ficou muito legal, mas o visual não tá batendo, eu quero algo mais no
estilo de anime e não realista." Geometria, orçamentos, clustering e o
sistema de flexão da vegetação do A4 permanecem; muda a **linguagem
visual**: de PBR semi-realista para anime-forward (espírito
Genshin/BOTW, referência permanente do proprietário desde 2026-12-12).

## Emenda VIS-01

A direção artística passa a ser **anime primeiro**: sombreamento em
bandas (toon/cel), paleta saturada, albedo pintado com formas grandes.
O **detalhe modelado permanece** (bevels, entalhes, pregos, dobradiças,
desgaste, musgo — ART-05/§1 da constituição): o anime muda como a luz
responde e como a cor é pintada, não a qualidade da modelagem. A
constituição (AGENTS.md §1) registra a emenda na tabela de decisões.

## Sombreamento toon (família única)

Shader compartilhado `assets/biblioteca_3d/anime_toon.gdshader`
(+ variante de chão `chao/chao_blend_anime.gdshader` e a vegetação
flexível `kits/kit_exterior/vegetacao_flexao.gdshader`, mesma rampa).
Coesão: uma família, parâmetros por material — nunca um shader por asset.

- **Bandas:** 3 degraus de luz com terminador suave.
  `band_shadow_end=0.32`, `band_mid_end=0.68`, `band_softness=0.09`,
  nível médio `mid_level=0.72`. Rochas usam `band_softness=0.05`
  (bandas mais marcadas).
- **Sombra quente:** a banda de sombra multiplica por `shadow_tint`
  colorido, nunca cinza-preto: padrão (0.60, 0.47, 0.43); folha/copa
  (0.52, 0.60, 0.42); rocha/pedra (0.52, 0.47, 0.46); ladrilho/telha
  (0.62, 0.46, 0.40); casca/madeira (0.55, 0.42, 0.34).
- **Rim + luz de topo:** rim sutil (`rim_strength` 0.18; copa 0.22;
  ferro 0.28) e brilho quente em faces voltadas para cima
  (`top_light_strength` 0.12; copa 0.30) — é o "topo iluminado" da copa.
- **AO assado suave:** entra com contraste reduzido (`ao_strength=0.5`,
  `AO_LIGHT_AFFECT=0.35`) só como grounding; nos GLBs o
  `occlusionTexture.strength` foi para 0.5.
- **Normal map como relevo pintado:** `NORMAL_MAP_DEPTH` 0.45 padrão
  (copa 0.35; rocha 0.55; ladrilho 0.5) e `normalTexture.scale` ×0.45
  nos GLBs — o detalhe lê como relevo pintado, não fotografia.
- **Superfícies foscas:** roughness alto e achatado (`roughness_flat`
  0.9; ferro 0.55 com metal mantido, especular curto).
- **Alpha:** `ALPHA_SCISSOR_THRESHOLD` sempre ativo (≥0.001) mantém o
  material na passagem opaca; cards de folha usam recorte 0.45.
  (Sem isso, malhas de GLB somem na fila transparente no Compatibility.)
- **Canais UV:** o importador glTF do Godot coloca o texcoord do
  baseColor no canal UV; o UV2, quando existe, é o UV de bake (AO).
  Albedo/normal/rough amostram UV; AO amostra UV2 quando presente.
- Compatível com Compatibility/Mobile (moto g04s) e Forward+; as
  capturas da VM são OpenGL/Compatibility — no editor do proprietário
  (Forward+) a luz será mais rica, mas o visual não depende disso.

Conversão GLB → toon: `assets/biblioteca_3d/anime_materiais.gd`
(`AnimeMateriais.apply(instancia)`; cache por material fonte; parâmetros
por família pelo nome do material). Materiais mestres `.tres` já são
ShaderMaterial toon (triplanar 0.5 m⁻¹).

## Paleta anime

Médias medidas dos albedos mestres repintados (sRGB) + tints do shader:

| Família | Hex (média albedo) | Papel |
|---|---|---|
| Grama | `#488023` | base viva; luzes amarelo-verdes via tint (0.93, 1.03, 0.87) e manchas |
| Folha/copa | `#33731D` | camadas: sombra profunda → médio → topo amarelo-verde |
| Terra (estrada) | `#7B4D23` | terra quente; centro da estrada mais claro/quente no shader de chão |
| Areia | `#D7BA82` | areia clara; faixa úmida suave junto à água |
| Ladrilho novo | `#AA9984` | creme quente; variação por ladrilho + realce de borda |
| Ladrilho velho/sujo/quebrado/mato | `#968774` / `#9E8D78` / `#A1917D` / `#9C927B` | 5 estados legíveis, mesma família |
| Telha | `#B32403` | terracota saturada |
| Pedra | `#998E7D` | pedra quente clara (tint 1.10, 1.04, 0.95 na fábrica) |
| Rocha | `#7F796D` | rocha quente dessaturada |
| Casca | `#643F1F` | casca quente |
| Madeira tábua/viga | `#774315` / `#6C3910` | madeiras quentes |
| Reboco | `#DAC79F` | reboco claro quente |
| Ferro | `#2E2E31` | ferro escuro, metal mantido |
| Água (cena) | `#2EB3E8` aprox. | azul-céu saturado, leve emissão |
| Céu (fundo) | `#7DC7F7` aprox. | azul claro; ambiente azul-céu (0.58, 0.70, 0.88) × 0.42 |

Luz da cena de referência: sol quente (1.0, 0.90, 0.72) × 1.05,
ambiente azul-céu, névoa leve (densidade 0.0012), AgX com saturação
1.12. Total de luz ≈ 1.1–1.2× o albedo — anime claro sem estourar.

## Regras de albedo pintado

Repintura determinística (`scripts/repaint_anime.py`, PIL+numpy) sobre
os albedos existentes — estrutura PBR e orçamentos intactos:

1. **Formas grandes:** mistura 62% original + 38% versão suavizada
   (down/up 4×) — sai o ruído fotográfico fino, ficam massas pintadas.
2. **Posterização suave de valor:** 8 bandas (rocha 6), mistura 65%
   com o valor original — bandas de cor anime sem banding duro.
3. **Saturação:** ×1.30 base; verdes ×1.08 extra; quentes ×1.12;
   terracota ×1.18; rocha ×0.72 (dessaturada quente); areia ×0.92.
4. **Verdes em camadas:** luzes puxam para amarelo-verde (matiz
   −0.018), sombras aprofundam (×0.88 abaixo de 0.32).
5. **Pincelada:** variação larga de baixa frequência (±4.5%) +
   estrias suaves — nada de grão fino fotográfico.
6. **Ladrilho:** realce de borda a partir do height/normal (juntas e
   quinas claras, leitura pintada por ladrilho).
7. Backups versionados: mestres em `<mat>_albedo_realista.png`;
   embutidos em `<asset>/tex_realista/`. Nada foi apagado.

## Regras de copa

- Massas em camadas com silhueta recortada (scallops) da geometria
  existente; o shader adiciona a banda de topo iluminado
  (`top_light_strength` 0.30 na copa) e rim mais forte.
- Albedo de copa/cards repintado em 4 camadas de verde por faixa de
  valor (0.20 / 0.42 / 0.62 / 0.82, mistura 40%) com topo puxando
  para amarelo-verde — sombra profunda embaixo, topo ensolarado.
- Cards de folha: recorte alpha 0.45 (formas de folha pintadas leem
  como clusters, sem franja transparente).

## Contorno (outline) — decisão

Testado com casca invertida (`anime_outline.gdshader`, largura 0.035):

- **Rochas:** linha fina e limpa a 45° — funciona.
- **Hero/copa:** a casca explode nas normais facetadas e nos cards
  (manchas pretas dentro da copa) — **não lê limpo**.
- **Decisão:** contorno **desligado por padrão**; disponível via
  `AnimeMateriais.apply_outline()` apenas para props duros (rochas,
  futura arquitetura) se o proprietário aprovar. Custo medido: +1 draw
  call por superfície contornada e +tris iguais aos da malha (hero:
  +3.536 tris e +4 draw calls; grupo de rochas: +3 superfícies).
  Capturas com/sem: `heroi_close_anime{,_outline}.png`,
  `rochas_close_anime{,_outline}.png`.

## Densidade de grama (decisão do proprietário)

Patch capturado com 150 e 400 patches de grama (MultiMesh):

- 150 patches = **80.994 tris** de grama; 400 patches = **210.260 tris**
  (Δ +129.266 tris, **0 draw calls novos** — mesmos 3 MultiMesh).
- Visual: 400 lê mais denso/rico no overview; 150 já funciona e é o
  padrão atual. Escolha do proprietário na aprovação do piloto.

## O que continua valendo do A3/A4

Padrões de produção (grade 0.5 m, pivôs, sockets, orçamentos de
tris/segmentos, UV ~512 px/m), clustering, kits e contratos de
substituição do A5 não mudam. Mudam: shader de sombreamento, paleta,
tratamento de albedo e parâmetros de luz de cena. Assets futuros
nascem já nesta linguagem: modelar detalhado, pintar em massas
grandes, validar na câmera de 45°.
