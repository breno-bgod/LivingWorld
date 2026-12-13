# Kit Exterior — Vegetação e Chão (KIT PRIORITÁRIO Nº 1)

**Ordem de produção (decisão do proprietário, 2026-12-13): Exterior → Casa.** O piloto A4 e a primeira produção miram o exterior; o Kit Casa é o segundo kit.
**Estado:** Inventário revisado (A3) · **Referências:** imagens do proprietário (densidade/completude), constituição ART-06/07/08/09, VIS-01.
**Padrões aplicáveis:** `../01-padroes-producao.md` (grade 0,5 m, pivô base-centro, orçamentos, QA).

## 1. O que construir — inventário completo

Convenções: pivô base-centro no contato com o solo; frente −Z quando aplicável; dimensões em metros; tris = orçamento LOD0; "Inst." = estratégia de instanciamento.

### 1.1 Árvores hero (individuais, áreas acessíveis/cortáveis)

| ID | Elemento | Dimensões | Materiais | Tris | Colisão | Inst. | Variações | Estado |
|---|---|---|---|---|---|---|---|---|
| EXT-ARB-ARV-001 | Carvalho/árvore larga (hero) | tronco Ø0,5–0,8, altura 7–10, copa Ø5–7 | MAT-CASCA, MAT-FOLHA | ≤ 6.000 | Cilindro no tronco | MultiMesh por espécie/LOD | 3 alturas × 2 copas × idade (jovem/adulta/velha) | Inventário revisado |
| EXT-ARB-ARV-002 | Pinheiro do norte frio | altura 8–12, copa cônica em andares | MAT-CASCA, MAT-FOLHA (pinho) | ≤ 5.000 | Cilindro | MultiMesh | 3 alturas, neve (A5) | Inventário revisado |
| EXT-ARB-ARV-003 | Salgueiro de margem (lago) | altura 5–7, copa pendente | MAT-CASCA, MAT-FOLHA | ≤ 5.500 | Cilindro | MultiMesh | 2 copas | Inventário revisado |
| EXT-ARB-ARV-004 | Palmeira costeira (Porto das Muralhas) | altura 6–9, tronco curvo | MAT-CASCA, MAT-FOLHA | ≤ 4.000 | Cilindro inclinado | MultiMesh | 2 curvaturas | **A definir** (decisão artística §8) |
| EXT-ARB-ARV-005 | Árvore seca/morta | altura 5–8, sem copa, galhos nus | MAT-CASCA | ≤ 2.500 | Cilindro | MultiMesh | 2 silhuetas | Inventário revisado |
| EXT-ARB-ARV-006 | Toco (pós-corte) | Ø0,5–0,8, altura 0,4 | MAT-CASCA, MAT-MADEIRA-TABUA (topo) | ≤ 400 | Cilindro | MultiMesh | anéis de crescimento no topo | Inventário revisado |
| EXT-ARB-ARV-007 | Tronco caído | comprimento 4–7, Ø0,4–0,6 | MAT-CASCA | ≤ 800 | Caixa | MultiMesh | com/sem galhos, musgo | Inventário revisado |

Requisitos de hero: tronco com raízes expostas e flare na base, galhos primários modelados (não só copa), copa em volumes agrupados com variação (não esfera lisa), tronco/galhos/copa como sub-malhas separáveis (vento, corte, queda — ART-07), estados vivo/morto/caído compatíveis com `trees.gd` (records com species/health/state; corte já existe no sistema).

### 1.2 Clusters de árvores (volume florestal, áreas inacessíveis/não-cortáveis)

Objeto composto único: vários troncos + volume de copa fundido, para criar **volumetria de floresta** onde o jogador não entra nem corta.

| ID | Elemento | Pegada | Altura | Tris LOD0/LOD1/LOD2 | Colisão | Inst. | Estado |
|---|---|---|---|---|---|---|---|
| EXT-ARB-CLU-001 | Cluster largo 8×8 | 8×8 m | 8–11 m | 12.000 / 4.000 / impostor | Caixa perimetral única | MultiMesh por LOD | Inventário revisado |
| EXT-ARB-CLU-002 | Cluster largo 12×12 | 12×12 m | 9–13 m | 16.000 / 5.000 / impostor | Caixa perimetral | MultiMesh | Inventário revisado |
| EXT-ARB-CLU-003 | Cluster pinheiral 10×10 | 10×10 m | 10–14 m | 12.000 / 4.000 / impostor | Caixa perimetral | MultiMesh | Inventário revisado |
| EXT-ARB-CLU-004 | Cluster de borda (transição) | 6×6 m, copa mais baixa/aberta | 5–8 m | 7.000 / 2.500 / impostor | Caixa perimetral | MultiMesh | Inventário revisado |
| EXT-ARB-CLU-005 | Cluster de margem (salgueiros) | 8×6 m | 5–7 m | 9.000 / 3.000 / impostor | Caixa perimetral | MultiMesh | Inventário revisado |

Política LOD/impostor: LOD0 até 60 m, LOD1 60–120 m, **impostor** (cards cruzados com copa assada em textura, 2 quads) além de 120 m e no overview do mapa. Troca por distância com histerese; contagens de instâncias medidas no piloto A4. Clusters nunca substituem árvores hero em área jogável — a fronteira acessível/inacessível é dado de design de nível (regiões de floresta densa fora de alcance, encostas, fundo de mapa).

### 1.3 Vegetação baixa

| ID | Elemento | Dimensões | Materiais | Tris | Colisão | Inst. | Variações | Estado |
|---|---|---|---|---|---|---|---|---|
| EXT-VEG-ARB-001 | Arbusto redondo | Ø0,8–1,2, altura 0,6–1,0 | MAT-FOLHA | ≤ 500 | Não | MultiMesh | 3 formas, flores sazonais (A5) | Inventário revisado |
| EXT-VEG-ARB-002 | Arbusto alto/estreito | Ø0,6, altura 1,2–1,6 | MAT-FOLHA | ≤ 500 | Não | MultiMesh | 2 formas | Inventário revisado |
| EXT-VEG-MAT-001 | Mato denso (moita) | 1,5×1,5, altura 0,8–1,2 | MAT-FOLHA, MAT-CASCA | ≤ 900 | Não (visual) | MultiMesh | 3 densidades | Inventário revisado |
| EXT-VEG-MAT-002 | Mato de borda de caminho | 1,0×0,6, altura 0,4–0,7 | MAT-FOLHA | ≤ 500 | Não | MultiMesh | — | Inventário revisado |
| EXT-VEG-PLA-001 | Samambaia | Ø0,7, altura 0,5 | MAT-FOLHA | ≤ 300 | Não | MultiMesh | 2 | Inventário revisado |
| EXT-VEG-PLA-002 | Planta de folhas largas | Ø0,6, altura 0,4 | MAT-FOLHA | ≤ 250 | Não | MultiMesh | 2 | Inventário revisado |
| EXT-VEG-PLA-003 | Flores silvestres (touceira) | Ø0,5, altura 0,35 | MAT-FOLHA + emissivo leve | ≤ 350 | Não | MultiMesh | 3 cores (branco/amarelo/roxo) | Inventário revisado |
| EXT-VEG-PLA-004 | Cogumelos (grupo) | Ø0,4, altura 0,25 | MAT-FOLHA (variante) | ≤ 200 | Não | MultiMesh | 2 | Inventário revisado |
| EXT-VEG-PLA-005 | Junco de margem | Ø0,5, altura 1,0–1,4 | MAT-FOLHA | ≤ 300 | Não | MultiMesh | — | Inventário revisado |
| EXT-VEG-DET-001 | Folhas secas (mancha) | 1,5×1,5 plana | MAT-TERRA (variante) | ≤ 60 | Não | MultiMesh/decal | 2 tons | Inventário revisado |
| EXT-VEG-DET-002 | Galho quebrado | 1,2 m | MAT-CASCA | ≤ 150 | Não | MultiMesh | 2 | Inventário revisado |
| EXT-VEG-DET-003 | Raízes expostas (peça de solo) | 1,5×1,5 | MAT-CASCA | ≤ 400 | Não | MultiMesh | — | Inventário revisado |

### 1.4 Grama — decisão técnica

**Decisão A3: tufos de geometria esculpida (clumps) como técnica primária; cards alfa apenas como LOD distante.**

| Critério | Clumps de geometria | Cards alfa |
|---|---|---|
| Leitura a 45° (câmera do jogo) | Volume real, sombra própria, lê de todos os ângulos | Achata de cima; cruz de cards visível em ortográfica |
| Custo (medido/estimado) | Tufo ~90 tris (9 lâminas × ~10 tris); 3.000 instâncias = 270k tris em **1 draw call** (MultiMesh) | 4 tris/tufo (12k total), mas overdraw alfa + sorting |
| Vento | Sway por vértice no shader (hook pronto p/ sistema de vento) | Sway igual, mas silhueta quebra |
| Colisão/interação | Sem colisão; achatamento por passagem via instância (futuro) | Idem |

Peças: `EXT-VEG-GRA-001` tufo padrão (Ø0,45, altura 0,35), `EXT-VEG-GRA-002` tufo alto (0,6), `EXT-VEG-GRA-003` mancha de cobertura (1×1 m, tufos fundidos p/ densidade), `EXT-VEG-GRA-004` card LOD (cruz 2 quads, >80 m). Distribuição: densidade guiada pelo campo `ground_cover` já existente no terreno (UV.x) — grama nasce onde o shader já pinta potencial de vegetação, mantendo coerência visual/simulada. Hooks de vento: uniform de tempo/direção compartilhado com o sistema de vento do mundo (A5+); na A4, sway procedural local para validação visual.

### 1.5 Rochas

| ID | Elemento | Dimensões | Materiais | Tris | Colisão | Inst. | Variações | Estado |
|---|---|---|---|---|---|---|---|---|
| EXT-GEO-ROC-001 | Pedra grande (boulder) | 1,5–2,5 m | MAT-ROCHA | ≤ 1.200 | Caixa/esfera simplificada | MultiMesh | 3 silhuetas, musgo | Inventário revisado |
| EXT-GEO-ROC-002 | Pedra média | 0,7–1,2 m | MAT-ROCHA | ≤ 700 | Esfera | MultiMesh | 3 | Inventário revisado |
| EXT-GEO-ROC-003 | Grupo de pedras | 2,5×2,0 m | MAT-ROCHA | ≤ 1.800 | Caixa | MultiMesh | 2 | Inventário revisado |
| EXT-GEO-ROC-004 | Rocha de encosta/penhasco | 3–5 m, face plana | MAT-ROCHA | ≤ 2.500 | Caixa | Instância | 2 | Inventário revisado |
| EXT-GEO-ROC-005 | Pedras pequenas (patch) | 1,5×1,5 m | MAT-ROCHA | ≤ 300 | Não | MultiMesh | 2 | Inventário revisado |
| EXT-GEO-ROC-006 | Pedra gasta de caminho | 0,8 m, topo plano | MAT-ROCHA | ≤ 500 | Não (pisável) | MultiMesh | — | Inventário revisado |

Requisito: desgaste esculpido (facetas, lascas) + variante musgo por máscara; nada de esferas lisas (as esferas da prévia A3 são placeholder de material, não peça).

### 1.6 Chão — camadas e ladrilhos modulares

Camadas de material do terreno (blend §2): **grama** (MAT-GRAMA), **terra** (MAT-TERRA), **areia** (MAT-AREIA), **rocha** (MAT-ROCHA, encostas), **ladrilho** (ruas/praças — peças modulares abaixo, não só shader).

Ladrilhos modulares (grade 0,5 m; espessura 0,12 m; pivô base-centro; assentados sobre pads de lote/terreno nivelado):

| ID | Elemento | Dimensões | Estados | Tris | Colisão | Estado |
|---|---|---|---|---|---|---|
| EXT-CHA-LAD-001 | Ladrilho rua 1×1 | 1×1×0,12 | novo/velho/sujo/quebrado/mato | ≤ 120 | Caixa (pisável) | Inventário revisado |
| EXT-CHA-LAD-002 | Ladrilho praça 2×2 | 2×2×0,12 | idem | ≤ 200 | Caixa | Inventário revisado |
| EXT-CHA-LAD-003 | Ladrilho meio (transição) | 1×0,5×0,12 | idem | ≤ 80 | Caixa | Inventário revisado |
| EXT-CHA-LAD-004 | Canto quebrado | 1×1×0,12 | quebrado | ≤ 160 | Caixa | Inventário revisado |
| EXT-CHA-LAD-005 | Buraco (ladrilho faltante) | 1×1×0,05 (terra exposta) | quebrado/mato | ≤ 100 | Caixa (rebaixado) | Inventário revisado |
| EXT-CHA-LAD-006 | Borda ladrilho→terra | 1×0,5×0,1 | sujo/mato | ≤ 90 | Caixa | Inventário revisado |
| EXT-CHA-LAD-007 | Borda ladrilho→grama | 1×0,5×0,1 | mato | ≤ 90 | Caixa | Inventário revisado |
| EXT-CHA-LAD-008 | Meio-fio/guia | 2×0,25×0,2 | novo/velho | ≤ 120 | Caixa | Inventário revisado |
| EXT-CHA-LAD-009 | Degrau de rua/praça | 2×0,5×0,18 | novo/velho | ≤ 140 | Caixa | Inventário revisado |

Estados (ART-04 aplicado ao chão): **novo** (limpo, juntas nítidas), **velho** (desbotado, bordas gastas), **sujo** (terra/lama sobre a pedra), **quebrado** (fissuras, canto lascado, buraco), **com mato** (grama nas juntas e bordas). Conjuntos de textura dos 5 estados gerados na A3 (`MAT-LADRILHO-*`); variantes de geometria (canto/buraco) são peças próprias.

## 2. Sistema de chão com blend — desenho técnico

### 2.1 Como o terreno renderiza hoje (inspeção de código)

- `scripts/terrain.gd`: heightfield compartilhado 1024×1024 m, grade 96×96 (STEP ≈ 10,67 m); malhas de renderização **setorizadas** (setores de 128 m, streaming por anel ao redor do observador) construídas com `SurfaceTool` em `build_ground_sector` (terrain.gd:513).
- Por vértice: **cor** = `ground_dry_color` (grama por umidade/altura), **UV.x** = `ground_cover` (potencial de vegetação), **UV.y** = profundidade assinada da água, **UV2.x** = fator hidrológico, **UV2.y** = potencial de poça.
- Material: `ShaderMaterial` com `shaders/terrain_cover.gdshader` — overlay procedural em espaço de mundo (toon, sem texturas externas salvo 2 JPGs de pavimentação e a textura de tráfego de pés `ground_traffic`); já faz areia por profundidade, neve por inclinação, poças, chuva, sombras de nuvem.
- Campos de simulação reutilizáveis: `wet()` (umidade), `ground_cover()` (vegetação), `signed_depth()` (margem), `village_path()`/`survey_path()` (caminhos), `record_foot_traffic` (tráfego de pés → textura), `prepare_lot`/`pad_height` (pads nivelados p/ construções), `grade_road` (estradas niveladas).
- Vegetação atual: `trees.gd` (records species/health/state, corte funcional, pinheiro procedural + `.scn` legadas), flora procedural; grade de vértices (10,67 m) é grossa demais para gradientes de borda de estrada — hoje o detalhe vem do shader procedural, não de texturas PBR.

### 2.2 Desenho proposto (splat + height-blend)

- **Splatmap em espaço de mundo por setor**: textura RGBA por setor de 128 m a 512² (4 px/m) gerada dos campos existentes + dados de design (estradas, praças, margens): R=terra/estrada, G=areia/margem, B=ladrilho/rua (base sob as peças modulares), A=rocha/encosta. Geração determinística por seed; regenerada quando o mundo muda (obra, erosão), nunca por frame.
- **Shader de blend** (evolução do `terrain_cover.gdshader`, sem quebrar seus uniforms atuais): amostragem triplanar dos conjuntos mestres (albedo/normal/roughness/height), pesos do splat + **quebra por ruído procedural** (bordas orgânicas: "mato comido misturado com terra") + **height-blend** (a camada mais alta vence nas transições, sem costura dura). Prova de conceito já capturada na A3: `assets/biblioteca_3d/chao/chao_blend.gdshader` + `chao_splat_poc.png` (patch 40×40 m: estrada de terra diagonal, areia→água, rua de ladrilhos).
- **Transições alvo:** terra↔grama (bordas de estrada com gradiente de mato comido, reforçado pelo tráfego de pés), areia↔grama (margem seca), areia↔água (faixa úmida escurecida + espuma do sistema de água), rocha↔grama (inclinação > ~35°), ladrilho↔terra/grama (peças de borda EXT-CHA-LAD-006/007 + splat sob as peças).
- **Ruas/praças modulares:** peças de ladrilho assentadas sobre pads (`prepare_lot` já nivela o lote); o splat sob elas pinta a base (terra/ladrilho gasto) para as juntas e bordas lerem contínuas; estados por peça (novo…mato) escolhidos por idade/uso do trecho (ART-04/A5).
- **Orçamento:** 1 draw call por setor de terreno (como hoje); texturas: 4 camadas × 4 mapas 1024² compartilhados (arrays ou samplers individuais — decidir na A4 por medição); splat 512²/setor residente só nos setores carregados. Sem custo por frame além do shader.

### 2.3 Contrato de integração (A5)

- Preservar: `height()`, `ground_cover()`, `wet()`, `signed_depth()`, `prepare_lot/pad_height`, streaming de setores, save (heights/levels/factors) — o blend é **apresentação** sobre os mesmos campos; nenhum campo de simulação muda de significado.
- O splat é derivado (regenerável de seed + campos + dados de estrada/praça); save guarda apenas os dados-fonte (estradas, lotes, tráfego), não a textura.
- Ladrilhos de rua são apresentação sobre pads; colisão de rua = colisor das peças (pisável), navegação usa o heightfield como hoje.
- Água continua no sistema compartilhado (`water.gdshader` + setores de água); a faixa de areia úmida é blend de chão, não água nova.

### 2.4 Prova no piloto A4

Patch de teste 40×40 m no jogo (não só PoC isolado): grama → estrada de terra com bordas comidas → areia → margem de água; trecho de rua de ladrilhos com os 5 estados + peças de borda; captura a 45°; critérios em `../piloto-a4.md`.

## 3. Como combinar (regras de montagem)

- Floresta legível = clusters (volume) + hero trees nas bordas acessíveis + mato denso na transição + tufos de grama guiados por `ground_cover`. Nunca cluster onde o jogador pode andar/cortar.
- Densidade por bioma (dados): floresta densa (clusters 12×12 + heroes), bosque (heroes + clusters de borda), campo (tufos + arbustos esparsos + rochas), margem (juncos + salgueiros + areia), encosta (rochas + pinheiros esparsos).
- Distribuição determinística por seed com Poisson-disc (distância mínima por classe); proibido intersectar caminhos/lotes/água (máscaras dos campos existentes).
- Estados de conservação do chão seguem idade/uso: rua nova perto de construção nova; mato/quebrado em trechos abandonados (A5 liga ao relógio do mundo).

## 4. Variações

- Espécies por bioma de EIDEN (proposta §8, aguarda aprovação): Floresta dos Sussurros (largas altas), norte frio/Cabo Frio (pinheiros), lago/Vila do Sal (salgueiros, juncos), praia/Porto das Muralhas (costeiras), areia/Buraco Fundo (arbustos secos), montanha/Fortaleza Cinza (pinheiros esparsos + rocha).
- Idade: jovem/adulta/velha/morta por espécie (escala + copa + casca); estação (A5): cores de outono/neve por parâmetro.
- Chão: 5 estados de ladrilho; terra seca/molhada (uniform de umidade já existe no shader); areia seca/molhada.

## 5. Dependências

- Materiais: MAT-GRAMA, MAT-TERRA, MAT-AREIA, MAT-LADRILHO-*, MAT-CASCA, MAT-FOLHA, MAT-ROCHA (prontos na A3).
- Sistemas: `terrain.gd` (campos/streaming), `trees.gd` (records/corte), vento do mundo (sway), água compartilhada, tráfego de pés.
- Ferramentas: Sculta (peças/rochas), Blender (bake/esculpir desgaste), RootCause (espécies/variações — validar na A4), MultiMesh do Godot.

## 6. Substituições (o que este kit aposenta)

| Atual | Substituto | Etapa |
|---|---|---|
| Árvores `.scn` legadas + pinheiro procedural simples | Hero trees + clusters | A4 piloto → A7 |
| Vegetação ilustrada (PNGs) | Vegetação própria deste kit | A7 (loaders já mortos em parte) |
| Chão só com cor de vértice + overlay | Blend PBR (splat+height-blend) | A4 prova → A5 integração |
| Pavimentação JPG antiga | Ladrilhos modulares + splat | A4/A5 |

## 7. Como aprovar

Checklist do kit (ART-09): zonas inventariadas ✓ (árvores/clusters/vegetação baixa/grama/rochas/chão); dependências e compartilhados mapeados ✓; variações/estados definidos ✓; IDs consistentes ✓; referências aprovadas ✓ (imagens do proprietário + constituição); especificações de produção ✓ (dimensões/orçamentos/colisão/instanciamento); regras de montagem ✓; critérios de QA ✓ (`../01-padroes-producao.md` §11 + piloto A4); lacunas registradas §8. Estado do kit: **Pronto para produção** condicionado ao piloto A4.

## 8. Decisões artísticas para o proprietário

1. **Lista de espécies por bioma** (proposta §4): aprovar/ajustar — em especial palmeira costeira no Porto das Muralhas e salgueiro no lago.
2. **Tom da grama**: verde BOTW vivo (atual) × verde mais seco/realista do VIS-01 — o mestre atual pende ao vivo; ajustar é troca de parâmetros, não de geometria.
3. **Densidade de floresta**: clusters até que distância do caminho o jogador pode chegar antes de virar hero tree (fronteira acessível) — afeta gameplay (corte/caça).
4. **Rua de ladrilho × terra batida** por tipo de assentamento (capital rica = ladrilho; vila pobre = terra) — liga ao mapeamento de capitais da U1.

## 9. Integração A5 (executada) e contrato de colheita de árvores

### 9.1 O que a A5 ligou no mundo real

- **Chão anime**: `shaders/terrain_anime.gdshader` + splat-atlas 2048² (2 px/m, tiles de 256²/setor gerados sob demanda dos campos — bioma/altura/profundidade/caminhos/pads; determinístico, nunca salvo). Sistemas dinâmicos preservados com os mesmos uniforms: margem viva por profundidade, tráfego de pés, chuva/poças, neve, sombra de nuvem, AO de contato.
- **Árvores**: records de `trees.gd` inalterados; apresentação por espécie/bioma (largas=hero, frutífera, pinheiro em montanha/espécie 2, salgueiro em margem, jovem por altura, seca p/ mortas). LOD0 <38 m, LOD1 além; copa com fade perto do jogador; vento pelo pivô de copa legado.
- **Clusters**: `scripts/forest_clusters.gd` — colocação determinística por seed (máscaras: bioma/cobertura, água, caminhos, vila, inclinação, troncos/lotes), LOD0/1/impostor por distância, colisores cilíndricos nos troncos (floresta atravessável; desvio documentado do perímetro fechado da A3).
- **Grama**: patches do kit via MultiMesh (anel próximo 1×1+alta, anel distante 2×2), densidade alvo 0,25 patches/m² (equivalente aos 400 do piloto); pushers = jogador + até 7 NPCs + fantasmas de trilha (recuperação com rastro).
- **Flora**: visuais do kit por espécie de coleta (contratos `Rock`/`RockCollision`/`Fruit`/metas preservados) + decoração não-coletável por bioma (mato, rochas, cogumelos, folhas secas, troncos).
- **Vila**: `scripts/village_paving.gd` — praça 5×5 (centro novo → borda gasta), avenida e travessas em slabs com estados por idade, bordas terra/grama comidas, meio-fios; topo ~2 cm sobre o heightfield.
- **PNGs aposentados**: os 50 de vegetação/madeira removidos com loaders mortos (`illustrated_wood.gd`, cards); restam 140 building/mod para a etapa Kit Casa.

### 9.2 Contrato de colheita (pedido do proprietário, 2026-12-13)

Estados da árvore (record + apresentação, compatível com save — campos novos `chops`, `notch_side`, `log_segments` com defaults):

`alive → (entalhe progressivo) → falling → fallen → processed (toco) → decayed/regrowth`

- **Entalhe**: cada golpe de machado (`forest.chop`) aprofunda um entalhe visível no lado do golpe: disco de madeira fresca (claro) + cunha escura crescendo com a fração de golpes, com partículas de lascas. Golpes necessários: 3–6 por altura. **Timing p/ A6/A8 (animação do personagem)**: o entalhe aparece no frame de contato do machado; a ação do jogador distribui os golpes ao longo da duração da ação; NPCs golpeiam a cada ~4 s.
- **Queda**: rotação em torno da base, longe do lenhador, ~1,4 s com ease-in, tremor de copa crescente, explosão de folhas/poeira no impacto e assentamento curto do tronco (squash).
- **Tronco caído**: `tronco_caido_hero` colhível em 5 trechos (+2 Madeira/golpe p/ jogador; NPCs encolhem o tronco visualmente e recolhem os 10 ao fim — economia preservada). `take_log` mantém o contrato (10 de uma vez num tronco fresco).
- **Toco**: `toco_hero` com topo de corte fresco; hook de regeneração no ecossistema (toco vivo pode brotar muda após ~120 dias).
- **Gravetos**: props coletáveis (`galho_quebrado_a/b/c`) + dispersão decorativa sob árvores; recurso próprio **Graveto** (tier de lenha miúda abaixo de Madeira); 4 gravetos → 1 Madeira na bancada.
- **Pilha de madeira**: `pilha_madeira` com 3 níveis (`pilha_nivel1/2/3`) ligada ao estoque real: depósito da vila (por `society.timber`) e canteiros de obra (por `site.delivered/site.wood`).
