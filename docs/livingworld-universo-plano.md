# LivingWorld — Universo primeiro: auditoria e plano

Data: 2026-12-12 · Base: main `ba75d0a6` (Fase 15) · Estado: **plano aguardando o livro-jogo do Breno**

## 0. A virada (decisão do Breno, 2026-12-12)

A ordem de construção muda. Até aqui o jogo cresceu mecânica primeiro:
humanos, alguns animais, batalha, coleta, mineração, construção, comércio
e socialização. A partir de agora o **universo vem primeiro**: o Breno tem
uma base própria, um documento de aproximadamente 400 páginas (o
livro-jogo), e as ideias desse livro é que vão definir povos, regiões,
cidades, castelos e regras do mundo. O jogo passa a ser a tradução desse
universo, não o contrário.

Consequências imediatas:

- As raças genéricas da Fase 13 (Humano / Elfo da Mata / Anão da Pedra)
  são **placeholders**. Quando o livro definir os povos, elas serão
  substituídas/renomeadas e redistribuídas pelas áreas conforme o livro.
- A fila de áudio/exportação fica **pausada** atrás do trabalho de universo.
- Nenhum conteúdo de universo é inventado neste documento. Onde o plano
  precisa de nome, estilo ou história, está marcado **[livro]**.

O que o Breno quer ver no mundo (palavras dele, em substância): castelos,
masmorras e uma cidade grande; cada região com seu próprio castelo, cada
castelo da sua própria forma — uma extremamente rica, outra mais pobrezinha,
outra mais de comércio cheia de cabanas, outras vilarejos mais afastados —
dividido assim, com as estruturas de cada uma. Ele também afirmou ter
colocado nos arquivos do repositório os assets que constroem isso. A
auditoria abaixo confere o que de fato existe.

---

## 1. Auditoria — o que existe hoje (verificado em `ba75d0a6`)

### 1.1 Sistema modular de construções: código real, uso demonstrativo

| Arquivo | O que é | Estado |
|---|---|---|
| `scripts/modular_parts.gd` (163 linhas) | Biblioteca de 82 peças em 10 kits (mercado, padaria, doca, igreja, mosteiro, casa azul, enfermaria, conselho, termas, herbalista), nomes de exibição, alturas em `scripts/world_scale.gd` | Código real; peças são cards PNG (`mod_*.png`) + barril 3D |
| `scripts/modular_recipes.gd` (132 linhas) | 3 receitas montáveis (mercado, padaria, doca) com geometria 3D real: `piece()`, `gabled_roof()`, `beams()`, fases de obra 0–4, colisão nas peças estruturais | Código real; **demonstrativo** — sem produção, vendas ou NPCs |
| `scripts/illustrated_buildings.gd` (201 linhas) | 58 modelos ilustrados (6 defesa, 25 residências, 5 especiais, 21 comércio, 1 decoração); `attach_house()` troca a casa completa por card ilustrado; `build_exhibit()` monta vitrine com `block/facade/tower/add_wagon` | Código real, ligado nas casas da vila |
| `scripts/building_district.gd` (115 linhas) | Distrito de demonstração: reserva lotes secos em grade de 16 m fora da vila, instancia só o que está perto (`refresh(observer, radius)`) | **Ligado** em `world.gd` (`setup` + `refresh` por frame) |
| `scripts/building_catalog.gd` (69 linhas) | Menu "Catálogo de construções": filtro por categoria, prévia, "Visitar no mapa" | **Ligado** no menu |

Leitura honesta: o Breno tinha razão — os assets de construção estão nos
arquivos e há um sistema modular de verdade (peças, receitas com fases,
catálogo, distrito com streaming por distância). O que ele **não** é ainda:
um sistema de cidades. O distrito é uma exposição ao ar livre, distinta da
simulação da vila; os 7 kits sem receita são só biblioteca; castelos,
igrejas, moinho e forja do catálogo são modelos estáticos demonstrativos,
sem sistema funcional por trás.

### 1.2 Assets ilustrados: 190 PNGs no repo, licença NÃO verificada ⚠️

- `assets/vegetation_local/`: 190 PNGs no repositório — 58 `building_*.png`
  (inclui `building_castle_keep.png` e `building_castle_royal.png`),
  82 `mod_*.png` (peças modulares) e texturas de vegetação/madeira.
- `docs/assets_integrados.md` diz que os PNGs foram incluídos "com
  autorização do proprietário do projeto" e que **"a origem/licença de cada
  referência não foi verificada independentemente"**.
- `docs/modular_buildings.md` e `docs/illustrated_buildings.md` repetem:
  **"Licença(s) não verificada(s), uso de avaliação local; não redistribua
  sem autorização."**

**Risco Steam (bloqueante):** enquanto a origem dessas 190 imagens não for
documentada (autor, licença, direito de uso comercial), elas não podem ir
num build pago. São cards 2D pintados — ótimos como referência visual e
para o distrito de demonstração, mas o plano de cidades abaixo usa
**primitivas 3D geradas por código** como base, justamente para o jogo não
depender de imagem sem licença. Se o Breno confirmar a origem (arte
própria? pacote comprado? IA?), os cards podem voltar como camada visual.

### 1.3 Assets 3D com licença clara

| Asset | Licença | Uso hoje |
|---|---|---|
| `assets/village/barrel.scn`, `workbench.scn` (Quaternius Fantasy Props) | CC0 (`CREDITS.md`) | Ligados: `village_economy.gd` e `modular_parts.gd` |
| `assets/village/tree_0..5.scn` (Cosmo Tree Gen) | MIT | Ligados: `trees.gd` |
| `assets/third_party/quaternius_fantasy_props/` (machado, picareta, espada, escudo, baú, mesa, banco em glTF) | CC0 (versão FREE do MegaKit, `LICENSE.txt`) | No repo; uso parcial via props/equipamento |
| `assets/third_party/pixel_rpg_starter/` (tiles/tilemap) | MIT (Morbidember) | Caminho pixel |
| `assets/third_party/admurins_freebies/` (ícones) | Uso comercial permitido (`License.txt`) | UI/ícones |
| `assets/third_party/kenney_ui/` | Kenney (CC0) | UI |

Ou seja: a base 3D licenciada existe e está ligada, mas é de **props**, não
de arquitetura. Não há kit 3D de castelo/cidade licenciado no repo — por
isso o gerador de estruturas em primitivas (seção 3) é o caminho.

### 1.4 Casas e assentamentos: sistema real, escala de vila

- `scripts/society.gd`: `build_house()` / `add_house_at()` criam casas de
  verdade — 3 variantes (`Geo.HOUSE_WIDTHS` 3,8/4,8/3,6 m em
  `scripts/geometry.gd`), busca de lote seco e plano em anéis
  (`find_initial_house_lot`, profundidade < 0,05, desnível pontuado),
  fundação adaptada ao terreno, fases de obra, integridade/ruína/alagamento,
  teto de 14 casas na vila inicial, construção nova consome tábuas da
  economia. Casa completa ganha o card ilustrado via `BuildingArt`.
- `scripts/continent/streaming.gd`: `spawn_house()` instancia casas dos
  assentamentos regionais perto da câmera (72 m entra / 92 m sai, limite de
  moradores visuais), com ruína e fases. `scripts/continent/residents.gd` e
  `scripts/civilization/*` (rotas, comércio semanal, migração, expansão até
  8 assentamentos, 12 casas por comunidade) e `scripts/politics/*`
  (conselhos/monarquia, legitimidade, diplomacia) já simulam **povos com
  território, economia e governo** — em dados, com casas 3D simples no
  terreno.
- Save: `scripts/world_save.gd` guarda registros de casa (posição, yaw,
  estilo, metas) com validação; assentamentos e política viajam no save do
  continente.

Leitura: já existe "povo com território, casas, economia e governo". O que
não existe é a **forma** desse povo no mapa: capital, castelo, muralha,
mercado, cabanas. Hoje todo assentamento é um punhado de casas iguais.

### 1.5 Regiões, POIs e masmorra: os ganchos prontos

- `scripts/regions.gd`: 7 regiões com tribo, profissão, sobrenome e perigo
  (central/Ribeiros, floresta/Silvas, praia/Costas, montanha/Pedrosas,
  lago/Lagos, areia/Areias, norte/Frias). Centros fora da vila inicial
  **não verificados** no editor (aviso no próprio arquivo).
- `scripts/exploration_zones.gd`: gradiente de perigo/recompensa, recursos
  por bioma, 6 POIs com siting em anéis de terra seca, descoberta a 18 m,
  mapa de descoberta.
- `scripts/cave.gd` (Fase 14): masmorra funcional — interior 36×28 m em
  primitivas com colisão, câmaras por perigo, escuridão/tocha, layout
  determinístico por seed, save próprio. **É o precedente direto** para
  masmorras por região: o padrão "entrada no POI → interior em primitivas →
  câmaras → loot → voltar vivo" já está provado em código.

### 1.6 Resumo da auditoria

Existe: sistema modular (peças + 3 receitas + catálogo + distrito),
58 modelos ilustrados com castelos em imagem, props 3D CC0 ligados, casas
procedurais com lote/fundação/fases, assentamentos regionais com economia,
política e streaming, 7 regiões em dados, POIs e uma masmorra completa.

Não existe: castelo/cidade como estrutura jogável, muralhas, mercado
funcional por região, interiores de castelo, qualquer nome/estilo vindo do
livro do Breno. E há um bloqueio de licença nas 190 imagens ilustradas
para qualquer build comercial.

---

## 2. Como o livro-jogo (~400 páginas) será processado

**Este plano espera o documento.** Nada abaixo inventa conteúdo: o livro
ainda não foi enviado. Quando o Breno enviar (arquivo no chat, Drive ou
pasta do workspace — formato a confirmar, seção 5), o processamento é:

1. **Leitura em blocos** — o documento é lido em partes (capítulos/seções),
   com índice do que foi lido; nada é resumido de memória.
2. **Bíblia do universo** — extração estruturada para
   `docs/livingworld-universo-biblia.md`, uma seção por domínio, cada item
   com referência à página/capítulo de origem:
   - Mundo e cosmologia (origem, leis físicas/mágicas, eras)
   - Geografia e regiões (nomes, fronteiras, clima, recursos)
   - Povos/raças (aparência, cultura, línguas/nomes, relações)
   - Cidades e castelos (quais, onde, riqueza, função, governante)
   - Facções e política (reinos, guildas, religiões, conflitos)
   - História e linha do tempo (eventos que o jogo pode ecoar)
   - Criaturas e perigos (o que substitui/expande a fauna atual)
   - Magia e regras especiais (se houver; como vira gatilho/biblioteca)
   - Economia (moedas, comércio, o que cada região produz)
   - Nomes próprios (pessoas, lugares, itens — grafia exata do livro)
3. **Mapa livro → sistema** — cada elemento da bíblia é ligado ao sistema
   que já existe ou ao que falta criar:

   | Livro | Sistema atual | O que muda |
   |---|---|---|
   | Regiões/reinos | `regions.gd`, `continent/territories.gd` | Nomes, centros e fronteiras do livro |
   | Povos/raças | `life/races.gd` (placeholders Fase 13) | Substituídos pelos povos do livro; proporções, traços, bibliotecas iniciais e nomes refeitos |
   | Cidades/castelos | `building_district.gd`, `modular_recipes.gd` (demonstrativo) | Gerador de capitais (seção 3) com estilos do livro |
   | Facções/governo | `politics/*` (conselhos, monarquia, diplomacia) | Facções e governos nomeados do livro |
   | Criaturas | `ecosystem/species.gd` + tigre | Espécies do livro entram na tabela; genéricas saem ou viram fauna comum |
   | Magia/regras | bibliotecas + gatilhos (`life/`) | Biblioteca nova só se o livro tiver sistema de magia; regra = gatilho |
   | História | `world_chronicles`, quests | Eventos do livro viram missões/lore de POI |
   | Economia | `continent/local_economy.gd`, rotas/caravanas | Produtos e preços por região conforme o livro |
   | Masmorras/lugares | `cave.gd`, POIs | Entradas e temas por região (seção 3.4) |

4. **Fases** — a bíblia vira a lista de fases U1–U5 (seção 4). Cada fase
   cita a seção da bíblia que implementa. O que o livro não disser, o jogo
   mantém genérico e marcado como tal — nunca preenchido com invenção
   apresentada como cânone.

Regras de fidelidade: grafia de nomes próprios copiada do livro; quando o
livro for ambíguo, a bíblia registra a ambiguidade e a pergunta vai para o
Breno (seção 5), não vira decisão silenciosa.

---

## 3. Sistema de cidades e castelos (estrutura pronta, livro preenche)

O desenho abaixo é **independente do livro na estrutura** e dependente dele
em nomes, estilos e distribuição. Ele reaproveita o que a auditoria achou:
receitas modulares com fases, siting em terra seca, streaming por
distância e a masmorra da Fase 14.

### 3.1 Níveis de capital por região

Cada uma das 7 regiões ganha um assentamento-capital com um **nível**
(tier). O nível é dado em `regions.gd` (campo novo `capital_tier`), e o
livro decide qual região é qual **[livro]**. Estrutura proposta:

| Nível | Forma | Estruturas (primitivas) | Quem vive lá |
|---|---|---|---|
| **Capital rica** | Castelo de pedra com muralha, torres e mercado | Keep de 2 andares, muralha com portão e 4 torres, casas de pedra, mercado com bancas, poço/fonte, estábulo | Governante **[livro]**, guardas, mercadores, artesãos |
| **Castelo pobre** | Torreão pequeno, paliçada de madeira | Keep de 1 andar, paliçada, 4–6 casas de madeira, fogueira/poço simples | Senhor local ou ancião, 1–2 guardas, agricultores |
| **Cidade comercial de cabanas** | Sem castelo: mercado é o centro | Praça de mercado com bancas (kits do `modular_parts`), 8–12 cabanas, armazém, doca se for costa | Mercadores, carregadores, pescadores **[livro]** |
| **Vilarejo afastado** | Poucas casas, nenhum castelo | 3–5 casas, poço, cerca, fogueira | Famílias, caçador/coletor |

A vila inicial (Clareira da Vila) continua sendo o começo seguro — o livro
diz o que ela é no universo **[livro]**; se o livro tiver uma capital
principal, ela é a capital rica de uma das regiões, alcançável a pé/montaria
pelas rotas que a Civilization Engine já simula.

### 3.2 Gerador de estruturas modulares (primitivas, por seed)

Novo módulo `scripts/structures/capital_generator.gd` (nome final na fase
U3), seguindo o padrão das receitas atuais (`modular_recipes.gd`:
`piece()`, telhado, vigas, fases):

- **Peças-base em primitivas**: parede de pedra/madeira, torre cilíndrica,
  keep (caixa com telhado), portão, paliçada, casa (reusa `Geo.house`),
  cabana, banca de mercado (kits existentes), poço, cerca, ponte simples
  se houver água no caminho. Materiais compartilhados, malhas em cache —
  mesmo orçamento da fábrica de humanoide (Fase 15).
- **Layout determinístico por seed + região**: anel de muralha/paliçada
  (se o nível tiver), keep no ponto alto, praça no centro, casas em lotes
  ao redor das ruas, mercado junto ao portão. Mesma seed = mesma capital,
  como a gruta.
- **Siting**: reusa as regras provadas — anéis de terra seca
  (`terrain.depth < 0,05`), desnível pontuado, distância mínima entre
  estruturas, fora de caminho de vila — as mesmas de
  `find_initial_house_lot` e dos POIs. Centro da capital = centro da região
  ajustado pelo siting; centros atuais de `regions.gd` seguem não
  verificados até o Breno conferir no editor.
- **Fases de construção**: reaproveita as fases 0–4 das receitas para a
  capital nascer/crescer com a expansão da Civilization Engine (colônia
  nova começa como vilarejo e pode subir de nível — decisão de design na
  fase U4, marcada como proposta, não cânone).

### 3.3 Streaming e performance (moto g04s)

- **Longe**: a capital é só dado + silhueta (blocos simples de keep/torres,
  sem colisão detalhada) — o jogador vê o castelo no horizonte sem custo.
- **Perto** (zona física da câmera, 72 m): estruturas completas com
  colisão, props e NPCs físicos; fora, volta a dado/silhueta. Mesmo
  padrão de `building_district.refresh()` e `continent/streaming.gd`
  (72 m entra / 92 m sai).
- **Orçamento**: teto de primitivas por capital declarado na fase U3
  (meta: capital rica completa na casa das centenas de primitivas, não
  milhares), materiais/malhas compartilhados, nada de alocação por frame.
  FPS medido pelo Breno no editor antes de qualquer escala — nada aqui é
  medido nesta VM.

### 3.4 Gameplay da capital

- **Papéis via bibliotecas/gatilhos**: guarda (biblioteca de armas,
  patrulha do portão), mercador (comércio; loja com preços por nível de
  capital — capital rica paga mais e vende itens raros **[livro]**),
  ancião/governante (missões e lore), artesão (reparo/ferramentas).
  Nenhum sistema novo de IA: são ações novas nas bibliotecas existentes,
  desbloqueadas por gatilhos (chegar à capital, falar com o mercador...).
- **Mercado**: a praça usa as bancas dos kits modulares; comprar/vender
  reusa a economia local do continente, com multiplicador por nível.
  Caravanas da Civilization Engine já ligam os assentamentos — a capital
  vira o nó visível dessa rota.
- **Missões**: 2–3 por capital no padrão atual (chegar à capital, falar
  com o governante, levar mercadoria entre capitais, voltar vivo com item
  da região). Total de missões atualizado em todos os lugares.
- **Masmorras por região**: cada região ganha uma entrada de masmorra no
  padrão da Gruta Fria (POI → interior em primitivas → câmaras por perigo →
  recurso raro → voltar vivo), com tema do livro **[livro]** (mina, ruína,
  tumba, covil...). A Gruta Fria vira a masmorra da sua região; as outras
  reusam o gerador com tabelas próprias.

### 3.5 Save e compatibilidade

- Capitais são derivadas de seed + dados de região (como o distrito e a
  gruta): o save guarda só o estado mutável (nível atual, estruturas
  danificadas, missões, estoque do mercado) em campo novo validado.
  Save antigo carrega com capitais geradas no estado inicial.
- Jogador salvo dentro de uma capital carrega na praça (ponto seguro),
  mesmo padrão do "acorda na boca" da gruta.

---

## 4. Sequência de fases proposta

| Fase | Entrega | Critério de aceitação |
|---|---|---|
| **U1 — Ingestão do livro** | `docs/livingworld-universo-biblia.md` completa, com referências de origem e lista de ambiguidades | Breno confirma que a bíblia representa o livro; nenhuma seção inventada |
| **U2 — Dados das capitais** | `regions.gd` com nomes/povos/níveis do livro; `races.gd` refeito com os povos do livro (placeholders aposentados); centros verificados no editor pelo Breno | Criador mostra os povos do livro; save antigo migra; smokes de raças/regiões verdes no editor |
| **U3 — Gerador de estruturas** | `capital_generator.gd`: peças, layout por seed, siting, silhueta distante, streaming 72/92 m; capitais visíveis no mapa | Chegar a pé a cada capital; FPS no moto g04s dentro do orçamento; mesma seed = mesmo layout |
| **U4 — Gameplay de capital** | Papéis (guarda/mercador/governante), mercado com preços por nível, missões de capital, caravanas visíveis no portão | Comprar/vender em 2 capitais com preços diferentes; missão de entrega entre capitais completa |
| **U5 — Masmorras por região** | 1 entrada por região no padrão da Gruta Fria, temas do livro, recurso raro por região | Entrar, chegar ao fundo e voltar vivo em cada masmorra; save/load dentro e fora |
| **Retomada** | Áudio → polish/performance → exportação → página Steam | Como já estava na auditoria |

Cada fase: um commit snapshot na main, smoke test próprio, doc de fase com
checklist de editor, e a seção da bíblia que ela implementa citada no doc.

---

## 5. Perguntas abertas para o Breno

1. **O documento**: em que formato está (Word, PDF, Google Docs, papel
   fotografado?) e como você prefere enviar — aqui no chat, link, ou pasta
   no workspace? São ~400 páginas: posso ler em blocos e ir montando a
   bíblia por capítulo, te mostrando o progresso.
2. **A capital rica**: no teu livro, qual região/cidade é a extremamente
   rica, e qual é a pobrezinha? Ou prefere que eu proponha a distribuição
   depois de ler o livro?
3. **Interior do castelo**: o jogador entra no castelo (salão, quartos) ou
   o castelo é só estrutura externa com praça e mercado em volta? Interior
   navegável é uma fase a mais; exterior primeiro é mais rápido.
4. **Tamanho da cidade grande**: quantas casas/estruturas você imagina na
   capital principal — um vilarejo grande (15–20 casas) ou cidade mesmo
   (40+)? Isso decide o orçamento de performance.
5. **As imagens ilustradas** (castelos, casas, kits em PNG): são arte tua,
   pacote comprado ou geradas? Preciso saber a origem para decidir se elas
   podem ir no jogo comercial ou ficam só como referência visual.
6. **Os povos genéricos atuais** (Elfo da Mata, Anão da Pedra): quando o
   livro chegar, aposento os três placeholders de uma vez ou mantenho algum
   que coincida com um povo do livro?

---

## 6. O que este plano NÃO faz

- Não inventa nomes, povos, cidades ou história do universo — tudo que é
  **[livro]** espera o documento.
- Não muda código de gameplay: esta fase é auditoria + plano, um commit de
  documentação.
- Não promete FPS, visual ou comportamento: nada foi compilado ou rodado
  em Godot neste ambiente. Os checklists de editor das fases U2–U5 são
  parte de cada entrega.
