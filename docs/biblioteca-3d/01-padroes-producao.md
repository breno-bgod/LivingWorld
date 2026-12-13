# Padrões de Produção 3D

**Etapa:** A3 · **Base de evidência:** A2 (módulo parede frontal: 8.164 tris, pipeline 131 s, bakes reais) · **Normas:** ART-02/03/04/05/09, VIS-01/02.

Estes padrões são o contrato que toda peça da biblioteca cumpre antes de ser marcada **Aprovado**. Valores marcados `[medido A2]` vêm de medição; valores `[padrão A3]` são decisões desta etapa, revisáveis com evidência nova registrada.

## 1. Grade, escala e eixos

| Item | Padrão |
|---|---|
| Unidade | 1 unidade Godot = 1 m |
| Grade modular | **0,5 m** `[padrão A3]` — dimensões de peças estruturais são múltiplos de 0,5 m; detalhes finos (ferragens, relevos) podem sair da grade |
| Módulo de parede | **2,0 m (largura) × 2,6 m (altura) × 0,18 m (espessura)** `[medido A2]` |
| Pé-direito | 2,6 m por pavimento; sobrado = 2 módulos empilhados + piso intermediário |
| Pivô | **Base-centro**: origem no centro da base da peça, no plano do piso (Y=0 na base). Peças de parede: centro da base da parede |
| Orientação (Godot) | Y-up; frente da peça voltada para **−Z**; largura em X, profundidade em Z |
| Conversão Sculta | Sculta é Z-up; a exportação GLB converte para Y-up. Receitas `.sculta` documentam a frente como −Y local (= −Z no Godot). Conferir na importação: porta/janela devem olhar para −Z |
| Tolerância de encaixe | ≤ 0,01 m entre módulos vizinhos; sem frestas visíveis a 45° |
| Escala humana de referência | Personagem placeholder 1,72 m (contrato Fase 15); porta livre 0,9×2,0 m; mesa 0,75 m de altura |

## 2. Sockets (pontos de conexão)

Toda peça estrutural declara sockets na ficha. Socket = nome + tipo + posição/rotação local (relativa ao pivô).

| Tipo | Uso | Peças típicas |
|---|---|---|
| `wall-join-l` / `wall-join-r` | Encaixe lateral parede↔parede (contínuo ou canto) | Paredes, cantos |
| `wall-top` | Topo da parede recebe piso/telhado/viga | Paredes, pilares |
| `floor-edge` | Borda de piso/fundação | Pisos, fundações |
| `door-frame` | Vão recebe batente+porta (0,9×2,0 m livres) | Parede com porta |
| `window-frame` | Vão recebe janela (0,6×0,8 m padrão; variantes declaradas) | Parede com janela |
| `roof-eave` | Beiral: parede→telhado | Paredes de empena, telhados |
| `roof-ridge` | Cumeeira: encontro das águas | Telhados |
| `prop-mount` | Ponto de montagem de prop (lanterna, floreira, placa) | Paredes, postes |
| `ground-contact` | Contato com o terreno (fundação, cerca, poço) | Fundações, cercas |

Regras: sockets de mesmo tipo são compatíveis entre si; a montagem alinha socket↔socket sem escala; peça sem socket declarado não entra em receita. O teste de encaixe do piloto A4 (duas paredes + canto) valida este contrato.

## 3. Geometria e detalhe

- Silhueta convincente e proporções coerentes antes de detalhe fino; detalhe com propósito (chanfros, entalhes, junções, pregos, dobradiças, desgaste, musgo) — ruído indiscriminado é defeito.
- Sem interseções indesejadas; espessuras fisicamente plausíveis (parede 0,18 m; tábua 0,03–0,05 m; telha 0,02 m visual).
- Normais ponderadas (weighted normals) no acabamento Blender; bordas vivas apenas onde o material pede (pedra cortada, ferro).
- Primitivas só como base de modelagem (CSG/bevel/subsurf); peça aprovada não pode ler como "caixas e cilindros lisos" na câmera do jogo.
- High-poly de bake: subdivisão + relevos modelados (sulcos, argamassa, lascas); o low-poly final recebe o detalhe via normal assado.

## 4. Orçamentos (triângulos, texturas, draw calls)

`[medido A2]`: o módulo parede somou 8.164 tris, mas **ferro (4.900) + flor (2.880) = 95%** — a estrutura (pedra+reboco+madeira) somou 360. Orçamento é por classe, com teto de segmentos para peças curvas:

| Classe | Tris (peça típica) | Segmentos máx. (curvas) | Textura |
|---|---|---|---|
| Estrutural (parede, telhado, fundação) | ≤ 1.500 | cilindro ≤ 18, torus ≤ 12×8 | Mestres 1024² compartilhados |
| Mobiliário (mesa, cama, baú) | ≤ 2.000 | cilindro ≤ 14, esfera ≤ 12×8 | Mestres 1024² |
| Decorativo (lanterna, floreira, placa) | ≤ 600 | esfera ≤ 8×6, torus ≤ 10×6 | Mestres; emissivo próprio ≤ 256² |
| Acabamento/ferragem (argola, pregos, dobradiça) | ≤ 300 | torus ≤ 10×6, esfera ≤ 8×6 | Material ferro mestre |
| Vegetação (árvore hero) | ≤ 6.000 (LOD0) | — | Atlas/mestre 1024² |
| Props pequenos (barril, caixote, saco) | ≤ 500 | cilindro ≤ 14 | Mestres |

- **Draw calls:** 1 por grupo de material da peça (módulo A2: 6). Peças do kit devem reusar os materiais mestres para permitir batching/instanciamento; material novo por peça exige justificativa na ficha.
- **Texturas:** mestres 1024² (tileáveis). Mapas assados por peça (normal/AO de geometria) 1024² por grupo de material no mestre; perfis derivados podem reduzir (A9). Memória estimada por conjunto 1024² completo ≈ 6–7 MB sem compressão com mips; Godot comprime na importação.
- **LOD:** toda peça aprovada guarda o **mestre** (geometria completa + fontes). LOD1/LOD2 são derivados (decimação meshoptimizer/Hullyeah, a validar) gerados sem destruir o mestre; distâncias de troca medidas na A9. Peças estruturais instanciadas usam MultiMesh/instâncias quando a cena pede muitas cópias.

## 5. UV e densidade de textura

- **Densidade alvo:** 1 unidade UV ≈ **2,0 m** de superfície `[medido A2]` (textura 1024² cobre 2×2 m → ~512 px/m). Desvio tolerado: ±25% da mediana do kit (critério `kit_check` da skill de kits).
- Arquitetura: **box-project / seams manuais** nos cantos; `smart_project` sozinho é proibido em peça aprovada (densidade inconsistente medida na A2).
- Normalização de densidade obrigatória no acabamento (escala de ilhas proporcional à área real).
- Mapas de dados (normal/roughness/AO/metallic/height) importam como **lineares** (não-sRGB); só albedo/emissivo são sRGB. Sufixos de arquivo `_normal`, `_roughness`, `_ao`, `_metallic`, `_height` para detecção correta na importação.
- Tileáveis mestres repetem sem costura (verificação 3×3 na prévia); repetição perceptível a 45° é defeito a corrigir com variação (máscaras/seed), não com textura maior.

## 6. Colisão e interação

| Classe | Colisão |
|---|---|
| Estrutural | Caixa simplificada por peça (BoxShape3D alinhada ao módulo); vãos de porta/janela livres de colisão no vão |
| Mobiliário grande (mesa, cama, baú) | Caixa simplificada |
| Decorativo/acabamento | Sem colisão (exceto se bloqueia caminho: poste, poço → cilindro/caixa) |
| Telhado/fundação | Caixa; fundação em declive estende a caixa até o terreno |
| Portas/portões | Colisor próprio na folha + área de interação (sistema existente decide abertura) |

Colisor nunca é a malha visual completa. Bounds declarados na ficha; peça sem colisor declarado não entra em cena jogável.

## 7. Materiais (resumo — catálogo em 02)

- Toda peça usa materiais mestres (`MAT-*`) por nome; o GLB exporta fatores PBR e os mapas assados da peça; no Godot, o material final referencia os mapas mestres + mapas assados.
- Albedo de reboco ≈ 0,80–0,85 sRGB `[medido A2]` (acima disso estoura sob sol+AgX).
- Madeira precisa ler como madeira, pedra como pedra, ferro como ferro: roughness/metallic por família (valores em `02-materiais-mestres.md`).
- Variações de desgaste por máscara/seed (sujeira, umidade, musgo, descoloração) — nunca textura única gigante por casa.

## 8. Pipeline oficial (travado na A2)

1. **Geometria** — Sculta: receita `.sculta` versionada (CSG + bevel + detalhe modelado); avaliação estrita; lint/inspect limpos. Fonte paramétrica é a verdade geométrica.
2. **Acabamento** — Blender 5.2.5 headless (script próprio a partir das skills): importar GLB, juntar por grupo de material, normais ponderadas, UV (box-project/seams + normalização de densidade), high-poly (subsurf + relevos) → **bake normal + AO** selected-to-active, materiais PBR da biblioteca.
3. **Exportação** — GLB (glTF 2.0, Y-up, metros) + **injeção do canal `occlusionTexture`** por script (o exportador do Blender 5.2.5 descarta o canal via nós Mix — achado A2; reavaliar no 5.3/ORM). Verificação: JSON do GLB contém `occlusionTexture` em todos os materiais com AO.
4. **QA de export** — reimportar o GLB no Blender/Godot e conferir canais, escala, pivô e nomes (skill `blender-interchange-qa`/`blender-asset-qa`).
5. **Integração Godot** — importação, colisor, instância em cena de teste, captura na câmera real ~45° com luz do jogo; leitura de silhueta/materiais aprovada antes do estado **Aprovado**.
6. **Registro** — ficha técnica completa, fontes (`.sculta` + `.blend`), GLB, texturas, prévia PNG a 45°, licença/origem, estado no catálogo.

Rota rápida (blockout/peças menores): Sculta-only + mapas procedurais derivados (normal por Sobel, AO por cavidade) — marcada como tal na ficha; peça de kit aprovada usa bake real.

## 9. Layout de arquivos por asset

```text
assets/biblioteca_3d/
├── materiais/<material>/     <material>_{albedo,normal,roughness,ao,height[,metallic]}.png + <material>.tres
└── kits/<kit>/<peca>/
    ├── <peca>.sculta         fonte paramétrica
    ├── <peca>.blend          fonte de acabamento
    ├── <peca>.glb            asset final (mestre)
    ├── <peca>_lod1.glb       derivados (quando existirem)
    ├── tex/                  mapas assados da peça (normal/AO por grupo)
    ├── <peca>_preview.png    prévia 45° no Godot
    └── <peca>.md             ficha técnica (modelo ART-09)
```

Fontes editáveis nunca são descartadas; o GLB final é regenerável a partir delas. Executáveis de autoria não entram no jogo distribuído.

## 10. Envelhecimento e variantes (ART-04)

Estados de conservação são **camada sobre a geometria base**, não modelos separados:

- **Nova** — materiais mestres limpos.
- **Envelhecida** — máscaras de sujeira/descoloração/musgo (variação por seed e exposição), desgaste de borda reforçado no normal/AO, telhas com variação maior.
- **Abandonada** — dano estrutural por módulos substituíveis (telha faltante, tábua quebrada, viga caída como peças variantes), vegetação invasora; colisão/navegação só mudam se o dano de fato bloqueia.
- **Ruína** — extensão prevista (A5+).

Persistência (idade/integridade por construção) é sistema da A5; na A3/A4 as variantes são produzidas como conjuntos de material + peças de dano catalogadas.

## 11. Checklist de aprovação de peça (QA)

- [ ] Ficha completa (ID, dimensões, pivô, sockets, materiais, orçamento, licença, estado)
- [ ] Importação Godot sem erro; escala/pivô/orientação conferidos (base em Y=0, frente −Z)
- [ ] Encaixe com vizinhas sem frestas/interseções (teste de montagem, incl. rotação 90°)
- [ ] Tris/draw calls/texturas dentro do orçamento da classe
- [ ] PBR completo: albedo, normal, roughness, AO (+metallic/height quando aplicável); `occlusionTexture` presente no GLB
- [ ] Densidade UV dentro de ±25% da mediana do kit; sem esticamento visível a 45°
- [ ] Colisor simplificado presente e correto (vãos livres)
- [ ] Leitura a 45° na câmera real: silhueta, materiais e detalhe legíveis; não lê como primitiva lisa nem colagem de estilos
- [ ] Fontes editáveis + prévia + licença registradas
- [ ] Variantes/estados declarados (ou "A definir" explícito)

## 12. Adendo A4 — Regra de agrupamento (clustering) [decisão do proprietário, 2026-12-13]

**Regra:** tudo o que pode ser agrupado, é agrupado. Peças individuais existem apenas quando há razão funcional (interação, uso, quebra, construção modular).

### 12.1 Exterior
- **Ladrilhos:** placas agrupadas (2×2 m e 4×4 m na grade) como peça única, com mistura de estados dentro da placa (estado dominante + minoria de outros; fissura/buraco como geometria na placa). Ruas/praças montam por placas; ladrilho 1×1 só como preenchimento/borda.
- **Grama/mato:** patches (manchas de muitas lâminas/arbustos fundidos, alturas variadas), instanciados via MultiMesh como patches — nunca plantas individuais.
- **Rochas decorativas:** conjuntos multi-pedra (grande + médias/pequenas, embutidas no solo com AO de contato assado para peso). Apenas a rocha **quebrável** (interação futura de mineração) permanece individual e é marcada como tal na ficha.
- **Árvores:** hero individuais (corte futuro); clusters de volume já compostos (muitos troncos + copa fundida = um objeto).
- **Abertura da vegetação:** grama e mato dobram/abrem caminho quando o personagem passa (shader de dobra por posição do "empurrador": ponta dobra mais, recuperação suave; vento como movimento secundário no mesmo shader). Contrato A5/A8: personagem/NPCs/animais escrevem posições de empurradores (array de uniforms no piloto; textura de dados se o nº crescer).

### 12.2 Interiores e masmorras
- **Cenário não-interativo = conjuntos agrupados (um objeto):** mesa de jantar + 6 cadeiras; prateleira cheia de garrafas/bebidas; canto inteiro de cozinha medieval (mesa + bancos + lareira/fogão antigo + prateleira + potes); conjuntos de masmorra (altar, cela, escombros, decoração).
- **Itens pequenos utilizáveis = individuais:** frutas, comida, poções, ferramentas, itens coletáveis (loot) — colocados **sobre** os conjuntos agrupados via sockets `prop-mount` declarados nos tampos/prateleiras.
- **Mobiliário interativo = individual** com seu contrato de interação (cama para dormir, baú para abrir, cadeira para sentar se um dia houver). Sem interatividade → agrupado.
- **Colisão:** um colisor simplificado por conjunto (ou poucas caixas), nunca por peça.
- **Direção de estilo:** cozinha medieval/antiga (lareira, fogão a lenha antigo) conforme direção do proprietário.

### 12.3 Efeito em números
O agrupamento deve aparecer medido na cena de medição de cada etapa: instâncias e draw calls antes/depois (placas × ladrilhos soltos; patches × tufos; conjuntos × peças de cenário). Inventários de kit contam **conjuntos/patches** como componentes, com as peças individuais funcionais listadas à parte.
