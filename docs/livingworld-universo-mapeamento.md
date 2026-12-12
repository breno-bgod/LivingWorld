# EIDEN → LivingWorld — Mapeamento livro → sistemas (U1)

> Como o livro mestre **EIDEN — Bíblia do Mundo** alimenta cada sistema do
> LivingWorld. Base: `docs/livingworld-universo-biblia.md` (extração do livro).
> Valores derivados do texto do livro são citados com a referência; valores que
> o livro não dá e o jogo precisa são marcados **[inferido]** — são propostas
> de design para Breno aprovar, não canon. Lacunas do livro: **[lacuna no livro]**.

## 1. Raças — `scripts/life/races.gd`

Os três placeholders da Fase 13 (Humano, Elfo da Mata, Anão da Pedra) são
substituídos pelas **Cinco Raças** do livro [Parte III — As Cinco Raças]. O
sistema já é orientado a dados (proporções, traço, modificadores, biblioteca
inicial, afinidades, pesos por região), então a troca é de tabela, não de motor.

| Placeholder atual | Raça do livro | Por quê |
|---|---|---|
| Humano | **Humanos** | Mesmo povo; o livro confirma o perfil (adaptáveis, sem habilidade especial, maior potencial de Marcados) |
| Elfo da Mata | **Sibilantes** | Povo das matas profundas, audição extrema, Floresta dos Sussurros — ocupa o mesmo nicho (floresta, rápido, frágil) |
| Anão da Pedra | **Túneis** | Povo subterrâneo de baixa estatura e membros fortes, mineração — ocupa o nicho (baixo, forte, resistente) |
| — (novo) | **Ressonantes** | Alterados pela Ressonância: emoções ecoam, sonhos compartilhados, marcas luminosas |
| — (novo) | **Cársticos** | Os mais raros e antigos; não sonham, quase não sentem dor, memória fragmentada |

### Tabela proposta (valores [inferido] onde o livro não dá números)

O livro não dá alturas nem tempos de vida **[lacuna no livro]** — proporções
abaixo são inferidas das descrições ("baixa estatura" dos Túneis; Sibilantes só
têm olhos claros descritos) e mantêm o equilíbrio 0.82–1.20 da Fase 13.

| Raça | Altura/Largura/Membros | Traço primitivo (factory) | Corpo | Biblioteca inicial | Afinidade XP | Zonas de afinidade |
|---|---|---|---|---|---|---|
| **Humanos** | 1.00 / 1.00 / 1.00 | — | tudo 1.0 | `comercio` | `comercio` 1.15, `ressonancia` 1.15 (potencial de Marcados [Parte III]) | central, praia |
| **Sibilantes** | 1.05 / 0.90 / 1.04 [inferido] | `eyes` (olhos claros verdes/cinza — troca o "ears" do elfo) | speed 1.08, stamina 1.10, damage_taken 1.05, carry 0.92 [inferido] | `agricultura` | `agricultura` 1.25, `ressonancia` 1.25 (audição da Ressonância) | floresta, lago |
| **Túneis** | 0.82 / 1.15 / 0.90 | `rough_skin` + visão parcial no escuro (raio útil maior sem tocha na gruta) | speed 0.92, stamina 1.15, carry 1.20, damage_dealt 1.08, damage_taken 0.92 [inferido] | `trabalho` (mineração) | `trabalho` 1.25, `armas_brancas` 1.15 | montanha, subterrâneo |
| **Ressonantes** | 1.00 / 1.00 / 1.00 | `marks` (marcas luminosas emissivas na pele) | stamina 1.05, health_regen 1.10 [inferido]; **eco emocional**: NPCs próximos ganham o humor do Ressonante (raio ~6m); sonhos compartilhados viram evento | `ressonancia` [inferido] | `ressonancia` 1.30, `cura` 1.10 | nenhuma fixa (espalhados); dreno maior em capitais [inferido: "evitam cidades grandes"] |
| **Cársticos** | 1.00 / 1.05 / 0.98 [inferido] | `stone_skin` (cinza, "escavados na rocha") | damage_taken 0.85 (quase não sentem dor), speed 0.95; **não sonham** (imunes a eventos de sonho); memória fragmentada = teto de conhecimento menor [inferido] | `sobrevivencia` [inferido] | `trabalho` 1.15 | ruínas/POIs; pesos de nascimento mínimos em todo lugar ("solitários, nunca em grupos") |

- **Migração de save**: `race_id` "elf" → "sibilante", "dwarf" → "tunel"
  (sanitize com mapa de legado); perfil sobe para v4 (ver §11).
- **Pesos por região** derivados dos territórios do livro: Sibilantes dominam a
  floresta; Túneis, montanha e subterrâneo; Humanos, planícies e costa;
  Ressonantes raros em todo lugar; Cársticos quase zero (encontros em ruínas).
- **Saudações** por raça no tom do livro: Sibilantes falam baixo ("palavras têm
  peso"); Túneis curtos e duros; Cársticos lentos, por apelido.

## 2. Regiões e capitais — `scripts/regions.gd` + `scripts/exploration_zones.gd`

O mapa de 1024×1024 m é uma abstração do continente de 3.000×2.000 km
[Parte V]. As 7 regiões genéricas recebem identidade do livro:

| Região do jogo | Identidade EIDEN | Capital / assentamento | Tier de capital | Evidência no livro |
|---|---|---|---|---|
| `praia` | Costa sul | **Porto das Muralhas** | **Rica** — muralhas de 30m, distritos (Porto Velho, Canais, Fundões, Muralha Norte), Catedral do Sol Final, Casa Aldric, Guarda Cinza, Guilda dos Cortadores, Academia Militar | ~200 mil hab.; capital do Reino; exporta manufaturados/armas/navios [Parte V; Parte IX] |
| `central` | Planícies Centrais | **Ponte Nova** | **Comercial** — ponte de 2 km com casas e lojas, Casa Varn, Sindicato dos Mergulhadores, Torneio | 80 mil hab.; centro comercial; "Celeiro do Reino" [Parte V; Parte IX]. A Vila Central inicial vira povoado das Planícies sob Ponte Nova |
| `norte` | Norte Gelado | **Cabo Frio** | **Pobre/militar** — muralha de gelo mágico, Casa Brynjar/Jarl Brynja, Quartel do Norte | 15 mil hab. (soldados e famílias); última cidade antes do gelo; Deslembrados avançam [Parte V] |
| `lago` | Pântanos da Névoa | **Vila do Sal** | **Religiosa isolada** — palafitas, paredes brancas de cal com sal, barreiras de sal, Anciã Morwen, Mão de Sal | 3 mil hab.; monopólio do sal negro; "a Ruína não entra lá" [Parte V; Parte IX] |
| `areia` | Leste seco / cratera | **Buraco Fundo** | **Ilegal subterrânea** — cidade escavada, Mercado Negro (salão de 200m), Conselho de Facções, Coletores da Noite, Remanescentes | 30 mil hab.; não reconhecida pelo Reino; centro do mercado negro [Parte V; Parte IX] |
| `floresta` | Floresta dos Sussurros | Sem capital (selvagem) | **Remota/selvagem** — plataformas Sibilantes a 5–10m, pontes de corda; POIs: Clareira dos Ecos, Ruína de Astranor | Árvores de 100–200m; "nenhuma estrada segura"; Sibilantes [Parte V] |
| `montanha` | Montanhas Dormentes | **Fortaleza Cinza** (endgame) + vilas de mineração dos Túneis | **Fortaleza dos Cinco** — sede dos Cinco e do Instituto da Aurora Cinza; Pico do Observador como mirante | Controlada pelos Cinco; Túneis e criaturas de gelo [Parte V] |

- **Ferro Caído + Biblioteca dos Antigos**: vila mineradora de 32 famílias com a
  biblioteca abaixo — entra como POI/masmorra na borda montanha↔norte
  [inferido: o livro diz "nordeste"].
- **Perigo por região** (danger 0–3 atual) passa a derivar do bestiário do livro
  (ver §5): norte = 3 (Deslembrados/Vazios ★★★★★), floresta = 2–3, pântanos =
  2, montanha = 2, planícies/costa = 0–1.
- **Achados por bioma** (finds) trocam para os fluxos do livro: costa =
  manufaturados/sal; planícies = grãos/lã; norte = salmão seco/pele de
  urso/marfim fóssil; pântanos = **Sal Negro** (substitui o "Sal" genérico da
  Fase 11); montanha/subterrâneo = minério. Itens raros: Sal Negro, Ferramentas
  → artefatos da Ressonância [inferido].

## 3. Conhecimento, classes e ensino — bibliotecas e gatilhos

O sistema atual (bibliotecas bloqueadas, gatilhos, teto de 3 habilidades,
ensinar com 3 habilidades) **já é o sistema do livro** — o livro o justifica e
o nomeia:

- **Nova biblioteca `ressonancia`** (magia): runas, feitiços, Escuta. As 8
  bibliotecas atuais permanecem; classes do livro viram **pacotes de
  bibliotecas**: Cortador = `armas_brancas` + `sobrevivencia`; Vigia =
  `armas_brancas` + `social`; Mergulhador = `sobrevivencia` + `trabalho`;
  Condutor = `social` + `comercio`; Ferreiro de Campo = `trabalho`;
  Escutador = `ressonancia`; classes mágicas = `ressonancia` + especialização
  (Jardineiro = `agricultura`, Moldador = `trabalho`, Bruxo do Sal = `cura` +
  rituais de sal, etc.) [inferido como desenho de dados].
- **Multiclasse do livro** [Parte III]: máximo 3 classes, 30 contratos, rank
  Prata+, mentor obrigatório, 50 pratas de registro, rank máximo reduzido. O
  teto de 3 habilidades do jogo ganha nome e regra: classe = conjunto de
  habilidades; registrar a 2ª/3ª classe na Câmara custa pratas e tempo.
- **Ensinar** (`teaching.gd`) ganha as rotas do livro: Instituto da Aurora Cinza
  (Fortaleza Cinza, endgame; só Marcados; 1.000 pratas/ano; serviço de 5 anos),
  Academias Militares (Porto e Cabo Frio; Vigia/Cortador básico), Guildas
  (Cortadores em Porto; Mergulhadores em Ponte Nova), Mestres Particulares
  (NPCs mestres, custo mensal), Aprendizado em Campo (aprendiz de um Prata+),
  Autodidata (grátis, risco alto — gatilho de acidente pode ensinar com custo).
  Títulos: Mago da Aurora (= Prata), Mestre da Ponte (torneio), mestres de
  guilda. O "3 habilidades → ensinar" atual vira o caminho do mestre particular.
- **Caminhos de aprendizagem de magia** → gatilhos: **Marcado** (nascimento:
  1/1.000 humanos [Parte IV]; taxas por raça [inferido]: Humanos maior,
  Ressonantes sempre "reação forte"); **Estudo** (instituições acima);
  **Acidente** (exposição intensa: áreas de Ruína, Coração de Astranor, cavernas
  profundas — gatilho já existente de "sobreviveu a perigo" ganha variante
  mágica). **Teste de Toque** vira o exame de admissão jogável (4 resultados do
  livro).

## 4. Magia e runas — novo sistema sobre o combate Souls

- **As 12 Runas Fundamentais** [Parte IV] viram itens desenháveis: papel
  (minutos), madeira (horas), metal/pedra (dias), tatuagem (permanente, perigoso).
  Efeitos: Fogo/Gelo/Pedra/Ar/Luz/Sombra (elementais e utilidade), Vida (cura),
  Proteção (barreira), Memória (preserva — anti-Ruína), Morte (decomposição,
  controversa), Ruptura (quebra), Esquecimento (**proibida** — crime capital).
  Gatilho de ativação (toque/palavra) = verbo de combate existente.
- **Lei da Troca** = custo: cada uso consome Fôlego e, em usos fortes, memória/
  sanidade (medidor novo). **Lei da Ressonância Crescente** = saturação por área:
  magia repetida no mesmo lugar fica mais forte e menos controlável.
  **Lei do Esquecimento** = resíduos: apagar memórias alimenta a Ruína local.
- **Névoa**: medidor de corrupção de quem usa magia da Ruína ou se expõe demais —
  progressão visual (pele translúcida, olhos de nuvem) usando a factory.
- **Armas com Para**: armas ganham Para por forja infundida, matar criaturas da
  Ruína, momentos de emoção, tempo em alta Ressonância — sistema de "arma que
  lembra": sussurros (dicas), alertas de perigo, vontade própria em usuários
  fracos. Armas lendárias do livro (Partedora, Ferrão, Canto Fundo, Mãe Morta,
  Última Porta, Mão de Sal, Costela, Choro Frio) viram recompensas de masmorras
  e contratos Pretos, cada uma no lugar que o livro indica.

## 5. Criaturas — `scripts/ecosystem/species.gd`

Estrelas do bestiário [Parte VI] → tiers de perigo/stats. Espécies atuais
ganham identidade do livro; as novas entram por região:

| Atual | Vira | Notas |
|---|---|---|
| Lobo | **Dentes-Brancos** ★★ (sozinho) / ★★★★★ (matilha 5–15) | Pelagem preta, só dentes visíveis; luz forte cega por 10s — o sistema de matilha escala o perigo, como o livro |
| Cervo | **Veado-Cego** ★★★★ | Sem olhos, chifres detectam vibração: imobilidade vira mecânica de furtividade; chifre = ingrediente de caldo anti-Ruína. Montaria/domesticação: **[lacuna no livro]** — manter domável [inferido] ou virar só caça |
| Coelho, Cabra, Galinha | Fauna mundana (sem nome no bestiário) | O livro cita **Varrisco** como montaria/carga e guerra [Parte VIII/IX] sem descrição física **[lacuna]** — candidato a substituir a cabra como montaria [inferido] |
| Tigre (apex, visita de 30 dias) | **Incursão de Deslembrados** | O livro não tem tigre; o papel de ameaça periódica que escala a defesa da vila vira incursão de Deslembrados ★★★★★ (grupos de 10–30, fogo eficaz) — a escalada de aprendizado da Fase 5 (mãos → espadas → escudos) vira: tochas/óleo → Sal Negro → barreiras |

**Novas criaturas do bestiário**: **Deslembrado** ★★★★★ (sem rosto, cerca em
silêncio; decapitação não para a cabeça), **Vazio** ★★★★★ (só atrasável: sal
queimado ou luz de Lanterna), **Pacífico** ★★★★ (fala, oferece "paz" — NPC
antagonista inteligente), **Choroso** ★★★ (choro de criança atrai; apito
metálico desorienta), **Olhento** ★★★ (olhar causa vertigem/alucinação —
mecânica de vendar os olhos), **Cascudo** ★★★ (blindado; virar e atacar a
barriga), **Seco** ★★★★ (sente calor, persegue quilômetros; fogo), **Gigante de
Turfa** ★★★★ (3–5m; só Sal Negro dissolvido), **Túnel Perdido** ★★★ (Túneis
loucos com ferramentas), **Escuridão Rastejante** ★★★★ (luz intensa dissolve).
Fauna de culinária sem bestiário: Urso do Norte, Salmão de Gelo, tubarão
**[lacuna]** — entram como fauna de caça/pesca [inferido].

## 6. Economia, contratos e ranks

- **Moeda**: Cobre/Prata/Ouro (1 Ouro = 20 Pratas = 400 Cobres) substitui o
  dinheiro genérico; preços-âncora do livro [Parte IX]: espada curta 15p,
  armadura de couro 30p, poção 25p, taverna 1p/noite, refeição 2–5p, cura grave
  50p, licença 20p/ano. Preços variam por capital (Porto caro/manufaturado;
  Buraco Fundo mercado negro; Vila do Sal monopólio do sal com preço da Anciã).
- **Contratos por cor** viram o gerador de missões da Câmara: Cinza 10–50p
  (escolta, entrega), Azul 50–200p (monstro pequeno, investigação), Vermelho
  200–1.000p (criatura da Ruína, ruína infestada), Preto (Ruína/Cinco, valor
  variável). Câmara cobra 10%. As 16 missões atuais são reclassificadas por cor.
- **Ranks**: Iniciante → Bronze (10) → Prata (50/10 Azuis/patrocínio) → Ouro
  (150/50/2) → Platina (500/200) → Lenda (1.000+). Rank libera cores de contrato
  e multiclasse. Reputação afeta prioridade e descontos [Glossário R].
- **Licença e exame** [Parte XI]: o tutorial atual ganha a moldura do exame de
  3 dias (prova escrita = objetivos; teste físico = movimento; combate simulado
  = boneco de treino; entrevista = diálogo) — o conteúdo da Fase 10 já cobre
  quase tudo; falta o atestado (2p) e o registro com número (AV-xxxx).

## 7. Facções, política e justiça

- **Os Cinco** (Fortaleza Cinza): antagonistas estruturais endgame; cada um com
  domínio jogável (percepção, cristalização, gelo de memória, mente, tempo).
- **Conselho dos Cinco Nobres** (Porto): governo nominal; casas Aldric, Mirella,
  Varn, Sora, Brynjar como facções regionais com lemas e brasões.
- **Guarda Cinza**: guardas de muralha, patrulhas de estrada (encontros nas
  rotas), cavalaria de Varriscos; General Vael como NPC.
- **Guildas** como hubs de ensino/contratos: Câmara (todas as capitais),
  Cortadores (Porto), Mergulhadores (Ponte Nova), Condutores (rotas),
  Mercadores (preços), Ordem dos Vigias (fronteiras/Ruína).
- **Secretas/ilegais**: Remanescentes (linha principal da verdade sobre Lina),
  Sem-Rosto (assassinos, máscara branca), Coletores da Noite (artefatos),
  Feras da Ponte (extorsão em Ponte Nova), Culto do Vazio Branco (células),
  Mão de Sal (defesa de Vila do Sal), Esquecidos (espiões dos Cinco — qualquer
  NPC pode ser um).
- **Igrejas/cultos**: Igreja do Último Sol (Catedral em Porto, Guarda Solar,
  Jejum do Sol), Escutadores Antigos (Pico do Observador, Noite das Fogueiras),
  Bruxos do Sal, Filhos da Profundeza, Caminho da Cinza, Irmandade do Último
  Suspiro, Filhos da Centelha — reputação por culto e conflitos (Igreja ×
  Escutadores).
- **Justiça**: crimes do jogador/NPCs julgados por foro (Juízes Itinerantes,
  tribunais locais, foro da Câmara para contratos, foro supremo dos Cinco para
  magia da Ruína); penas do livro: multa, prisão, trabalhos forçados, exílio,
  pelourinho, morte. Código de Conduta da Câmara como regras de falha de
  contrato.

## 8. Masmorras, POIs e a Ruína

- **Gruta Fria** (Fase 14) vira o molde das masmorras do livro — com a
  ressalva da §10.5: ela nasceu no mundo aberto (cutaway), antes da regra
  das cenas separadas; a migração para cena própria é proposta para a U5,
  a decidir pelo Breno:
  - **Biblioteca dos Antigos** (sob Ferro Caído): masmorra principal — Lina
    aprisionada, **dragão protetor = boss** (o Guardião da Gruta do relatório
    comparativo ganha nome e lugar), Flor da Memória, Pedras de Eldrin, runas
    que curam a Ruína.
  - **Ruína de Astranor** (Floresta dos Sussurros): loop de memórias corrompidas
    — masmorra de puzzle temporal/memória.
  - **Fenda de Ur-Tahn** (Norte): base de Joran, Deslembrados congelados —
    masmorra endgame.
  - **Buraco Fundo**: cidade-masmorra social (mercado negro, facções, Coletores).
  - **Pico do Observador**: mirante (viewpoint) que revela o mapa.
  - **Clareira dos Ecos**: POI de lore (vozes do passado; santuário de Sera).
- **Sistema da Ruína**: zonas contaminadas com efeitos do protocolo do livro —
  teste de memória (NPCs esquecem nomes), sair de costas, **Sal Negro queimado**
  cria barreira temporária, não dormir (sonhos permanentes), água local apaga
  memórias, magia alimenta a Ruína. Sal Negro vira o consumível central
  anti-Ruína (punhado 5p; monopólio de Vila do Sal).
- **Calendário**: ano de 365 dias/12 meses; festivais como eventos do mundo —
  Torneio de Ponte Nova (competição jogável, 500p + título Mestre da Ponte),
  Dia dos Mortos (não sair à noite), Peregrinação a Vila do Sal (sal com
  desconto), Jejum do Sol, Noite das Fogueiras (secreta), Dia da Memória
  (histórias dos mortos = lore), Virada do Ano. **[lacuna]** 3 meses sem nome e
  ordem dos meses — o jogo precisa da ordem para o relógio do mundo.

## 9. Nomes, ficha e identidade

- **`name_generator.gd`**: padrões por raça do livro — Humanos simples sem
  sobrenome (nobres com casa); Sibilantes (Liss, Vael, Soryn); Túneis curtos e
  duros (Dorn, Hark, Greta); Ressonantes de sons abertos (Eira, Cael, Mira);
  Cársticos sem nome, apelidos ("Pedra", "Vazio"). Sobrenomes de tribo atuais
  (Ribeiro, Silva...) são substituídos por casas/regiões (Aldric, Varn, Sora...)
  e dialetos entram nos diálogos (Buraco Fundo: "brilho", "cinzas", "apagar").
- **Ficha oficial** [Parte XI] → perfil do personagem: atributos 1–10 (Força,
  Destreza, Constituição, Inteligência, Sabedoria, Carisma), até 5 habilidades,
  runas tatuadas, número de registro AV-xxxx, rank/reputação, histórico/medos.
  O perfil v4 guarda atributos derivados da raça+classe [inferido: derivação].

## 10. Arquitetura de cenas — a regra dos interiores (decisão do Breno, 2026-12-12)

**Regra (palavras do Breno, em substância):** todo ambiente interno é uma
**cena separada** — casa, castelo, masmorra, qualquer interior. Assim o
interior não pesa no mundo aberto. O jogador está na região externa, entra
pelos portões do castelo e carrega a cena do ambiente novo: o vilarejo
dentro das muralhas, cheio de lojas, ferreiros e bares — e cada um desses
lugares tem a sua própria cena. Ao decidir entrar no castelo, carrega a cena
do castelo. **Interiores são navegáveis, sempre como cena própria.**

### 10.1 Grafo de cenas

```
Mundo externo (Main/world.gd — continente 1024×1024, como hoje)
└── Casca externa da capital (no mundo aberto: muralha, torres, portão,
    silhueta do keep — sem interior, sem NPCs de dentro)
    └── [portão: verbo interagir → loading]
        Cena da cidade murada (ruas, praça, mercado, NPCs físicos)
        ├── [porta da loja]  Cena interior: loja
        ├── [porta da forja] Cena interior: ferraria
        ├── [porta da taverna] Cena interior: taverna
        ├── [porta do templo/guilda] Cena interior: templo / salão de guilda
        ├── [porta de casa] Cena interior: casa (template por tipo/riqueza)
        └── [porta do keep] Cena do castelo (salão, governante, guardas)
Masmorras: cena própria por masmorra (Biblioteca dos Antigos, Astranor,
Fenda de Ur-Tahn, Buraco Fundo social subterrâneo), entrada pelo POI.
```

- **Casca externa**: no mundo aberto a capital é estrutura + silhueta
  (seção 3.3 do plano continua valendo para o exterior). Nada do interior
  existe no mundo aberto: nem geometria, nem NPCs, nem luzes.
- **Cena da cidade murada**: o "vilarejo dentro do castelo" do Breno —
  ruas, praça de mercado, bancas, poço, estábulo junto ao portão, fachadas
  dos prédios com portas interativas. É uma cena por capital, gerada por
  seed + tier + estilo arquitetônico do livro (§2).
- **Interiores**: um template por tipo de prédio (loja, ferraria, taverna,
  templo, salão de guilda, casa, keep), parametrizado por capital/tier/
  estilo. Entrar é sempre transição de cena; sair volta à cidade murada
  (ou ao exterior, no caso de masmorra/POI).
- **Masmorras** seguem a mesma regra: POI no mundo → cena da masmorra.
  Buraco Fundo é o caso social: a "cidade" dele já é a cena subterrânea,
  com interiores próprios dentro dela (salão do Mercado Negro, facções).

### 10.2 Transições, estado e save

- **Pontos de transição**: portões e portas são pontos de interação do
  verbo existente (E / toque Pegar / X), com prompt contextual ("Entrar:
  Ferraria"). Transição = troca de cena com tela de carregamento curta
  (cena pequena carrega rápido; meta < 2 s no moto g04s).
- **Estado do jogador atravessa**: inventário, missões, vida/Fôlego,
  relógio do mundo e reputação são do jogador, não da cena — viajam
  intactos. **Companheiros e montaria não entram em interiores**: ficam no
  ponto de espera/estábulo junto ao portão (montaria desmonta com aviso,
  como na boca da gruta hoje) e voltam a seguir ao sair. Na cidade murada,
  companheiros seguem; montaria fica no estábulo do portão.
- **Tempo contínuo**: o relógio do mundo não pausa dentro de cena. A
  simulação externa continua em modo dado/virtual (o padrão câmera-
  observador já faz isso): dentro de uma cena, **aquela cena é a zona
  física**; o resto do mundo roda virtual e faz catch-up ao sair, como já
  acontece com regiões distantes. Festivais e eventos com data (§8)
  disparam pelo relógio, dentro ou fora de cena.
- **Pontos de retorno**: cada transição guarda o ponto de saída (porta/
  portão de origem); sair recoloca o jogador ali, de frente para a rua.
  Masmorra: sair volta à boca/POI.
- **Save**: guarda `current_scene_id` + estado mutável por cena validado
  (estoque de loja, missões locais, NPCs mortos/permanentes, loot
  recolhido), no padrão validado do save atual. Save antigo (sem o campo)
  carrega no mundo externo. **Load seguro**: quem salva dentro de uma cena
  acorda na entrada dela (porta/portão/praça), nunca dentro da geometria —
  mesmo padrão do "acorda na boca" da Gruta Fria.
- **Morte dentro de cena**: segue a regra de morte vigente (hoje: fim da
  jornada fora do tutorial; a morte de sandbox com pontos de descanso do
  relatório comparativo, se aprovada, usa a entrada da cena como ponto de
  retorno). Loot de carcaça dentro de cena segue a regra atual (não
  persiste no load, documentado na Fase 9) até decisão contrária.

### 10.3 Orçamentos por cena (moto g04s)

Cada cena carrega só o que o jogador pode ver — é o ganho da regra. Tetos
declarados por tipo de cena (valores de partida, medidos no editor):

| Cena | Primitivas (teto) | NPCs físicos | Figurantes bulk | Luz |
|---|---|---|---|---|
| Casca externa (no mundo) | centenas (silhueta + muralha/portão com colisão) | 0 de interior | 0 | sol do mundo |
| Cidade murada | ~600–900 | 18–24 (papéis: guardas, mercadores, artesãos) | 30–60 leves (sem física, rotas simples) | sol + tochas de rua à noite |
| Interior (loja/forja/taverna/templo/casa) | ~80–200 | 1–4 (dono + ajudantes/clientes) | 0 | ambiente interno + 1–2 luzes locais |
| Keep (castelo) | ~200–350 | 4–8 (governante, guardas, conselheiro) | 0 | ambiente interno + luzes de salão |
| Masmorra | ~200–400 por câmara-setor | inimigos da câmara ativa | 0 | escuridão + tocha (padrão Fase 14) |

- Materiais/malhas compartilhados e cache por template (mesmo orçamento
  da fábrica de humanoide, Fase 15): o mesmo interior de ferraria serve a
  todas as capitais, mudando estilo/props por região.
- Interiores de masmorra e Buraco Fundo reusam a escuridão real da Fase
  14 (ambiente baixo, tocha como luz do jogador, raio útil sem tocha);
  interiores civis têm luz ambiente própria (janelas/lareira), sem custo
  de sol do mundo externo.

### 10.4 Geração (U3) e papéis (U4)

- O gerador modular (U3) passa a gerar **cenas**, não só estruturas no
  terreno: casca externa no mundo + cena da cidade + interiores por
  template, tudo determinístico por seed + região + tier, com os 6 estilos
  arquitetônicos do livro [Parte VII]: Costeiro (Porto das Muralhas),
  Planícies (Ponte Nova), Norte Gelado (Cabo Frio), Florestal/Sibilantes
  (plataformas), Pântanos (Vila do Sal, palafitas brancas), Subterrâneo
  (Buraco Fundo, escavado).
- **Interiores orientados a dados**: tipo de prédio → template + papéis de
  NPC das bibliotecas/gatilhos existentes — mercador (`comercio`),
  ferreiro (`trabalho`), taverneiro (`comercio`/`social`), sacerdote
  (culto da região), mestre de guilda (ensino, §3), governante (missões/
  lore), guardas (`armas_brancas`, patrulha do portão e do keep). Nenhum
  sistema novo de IA: são ações e locais novos nas bibliotecas.
- Preços por capital (§6) vivem no interior da loja: o estoque é estado
  da cena, guardado no save por cena.

### 10.5 A Gruta Fria (Fase 14) diante da regra

A gruta foi construída **antes** desta regra: o interior dela vive no
mundo aberto, atrás da boca, com paredes baixas do lado da câmera
(cutaway ortográfico). Funciona, mas é a exceção: a geometria da gruta
pesa no mundo externo e o truque de cutaway só existe nela.

**Proposta (decisão do Breno, não assumida):** migrar a Gruta Fria para
cena própria na U5, junto com as masmorras nomeadas — a boca no POI vira
ponto de transição, o interior atual (câmaras, covil, loot, escuridão/
tocha) é reaproveitado como cena, e o save mantém compatibilidade (campo
`cave` atual vira o estado da cena da gruta; save da Fase 14 carrega com
a gruta no mesmo estado, acordando na boca como hoje). Ganhos: regra
uniforme, mundo externo mais leve, câmera livre dentro da gruta sem
cutaway. Custo: uma fase de migração com teste de compatibilidade de
save. Alternativa: manter a gruta como exceção permanente documentada.

## 11. Desenho da U2 — dados do universo no jogo

**Ordem de implementação** (cada passo: dados + smoke test + CI verde):

1. **Raças e nomes** — `races.gd` com as 5 raças (tabela §1), migração
   elf→sibilante/dwarf→tunel, `name_generator.gd` por raça, criador de
   personagem com 5 raças, `races_smoke` atualizado. Aceite: save da Fase 15
   carrega; criador mostra 5 raças com traços da factory (olhos, marcas,
   pele áspera/pétrea).
2. **Regiões e capitais (dados)** — `regions.gd`/`exploration_zones.gd` com
   nomes, capitais, tiers, casas e perigos do livro (§2); POIs viram os locais
   especiais (Clareira dos Ecos, Pico do Observador, Fenda de Ur-Tahn, Ruína de
   Astranor, Ferro Caído/Biblioteca). Aceite: mapa mostra nomes EIDEN; missões
   de exploração apontam para os locais do livro.
3. **Criaturas** — `species.gd` com o bestiário (§5): Dentes-Brancos (matilha
   escala), Veado-Cego (vibração), Deslembrado/Vazio/Pacífico (Ruína), Choroso,
   Olhento, Cascudo, Seco, Gigante de Turfa, Túnel Perdido, Escuridão
   Rastejante; incursão de Deslembrados substitui o tigre. Aceite: cada
   criatura com fraqueza do livro jogável (luz, sal, fogo, imobilidade).
4. **Economia e contratos** — moeda Cobre/Prata/Ouro, preços do livro, contratos
   por cor + ranks + taxa de 10% da Câmara; missões atuais reclassificadas.
   Aceite: comprar espada curta por 15p em Porto; contrato Cinza paga 10–50p.
5. **Ressonância e runas** — biblioteca `ressonancia`, Teste de Toque, 12 runas
   desenháveis (papel/madeira/metal/tatuagem), Lei da Troca (custo), saturação
   por área, medidor de Névoa, armas com Para. Aceite: desenhar Proteção em
   madeira cria barreira temporária; usar Esquecimento é crime capital.
6. **Ruína e calendário** — zonas contaminadas com o protocolo do livro, Sal
   Negro consumível, festivais como eventos (Torneio jogável). Aceite: entrar
   em zona contaminada sem sal degrada memória (NPC esquece o nome do jogador).
7. **Facções e justiça** — casas/guildas/cultos com reputação; guardas e
   patrulhas; crimes e penas por foro. Aceite: roubar em Porto gera multa/
   prisão; contrato quebrado perde rank.

Depois da U2 (dados), as fases de construção seguem a **regra dos
interiores em cenas separadas** (§10, decisão do Breno de 2026-12-12):

- **U3 — Gerador de cenas**: casca externa de cada capital no mundo aberto
  (muralha, portão, silhueta) + cena da cidade murada + interiores por
  template (loja, ferraria, taverna, templo, guilda, casa, keep), gerados
  por seed com os estilos do livro (pedra cinzenta e muralhas em Porto,
  ponte-cidade em Ponte Nova, casas enterradas no Norte, palafitas brancas
  em Vila do Sal, plataformas na floresta, escavado em Buraco Fundo);
  sistema de transição por portões/portas com estado do jogador, espera de
  companheiros/montaria e load seguro. Aceite: entrar e sair de cada
  capital e de cada tipo de interior sem erro; save/load dentro de cena
  acorda na entrada; smoke test de transição de cenas verde no CI; FPS por
  cena dentro do orçamento da §10.3 no moto g04s.
- **U4 — Gameplay de capital**: papéis nos interiores (mercador, ferreiro,
  taverneiro, sacerdote, mestre de guilda, governante, guardas), mercado
  com preços por capital, contratos da Câmara, caravanas no portão.
  Aceite: comprar na loja de 2 capitais com preços diferentes; falar com o
  governante no keep; companheiro espera no portão e volta a seguir.
- **U5 — Masmorras nomeadas**: Biblioteca dos Antigos (boss dragão),
  Astranor, Fenda de Ur-Tahn e Buraco Fundo social, cada uma em cena
  própria com entrada no POI; migração da Gruta Fria para cena própria se
  o Breno aprovar (§10.5). Aceite: entrar, chegar ao fundo e voltar vivo
  em cada masmorra; save da Fase 14 carrega compatível.

## 12. Perguntas abertas para Breno

**Contradições do livro que bloqueiam decisões de design:**
1. Cosmogonia: versão A (Vazio Primevo/Três Primordiais) ou B (Abismo/Primeiro
   Estalo/Dez)? O jogo usa a B como base (Ressonância), mas Surtr/Nótt/Ymir
   aparecem só na A.
2. Cadáver de Ur-Tahn: sob a Fortaleza Cinza ou exposto na Fenda (Norte)? Joran
   quer "acordar Ur-Tahn" na Fenda; a Fortaleza fica "sobre o cadáver".
3. Fortaleza Cinza: Montanhas Dormentes ou Montanhas Vazias? (O mapa usa
   Dormentes.)
4. Cronologia: Linha do Tempo Completa ou História Detalhada? (A bíblia usa a
   detalhada.)
5. Capítulo do Último Suspiro repete o texto do Intervalo — qual é a descrição
   verdadeira do Deus do Fim?
6. Eldrin/Porto: a vila de Eldrin é Porto das Muralhas ou Ponte Nova? E Porto
   foi fundada por Raina Elara em -400?

**Lacunas que o jogo precisa preencher:**
7. Alturas e tempos de vida das 5 raças (as proporções da §1 são [inferido]).
8. Cársticos jogáveis no criador, ou só NPCs raros de ruínas?
9. Varrisco: descrição física (é a montaria de guerra do Reino — substitui a
   cabra?) e quais criaturas do bestiário podem ser domadas/montadas (o livro
   não diz).
10. Os 3 meses que faltam e a ordem dos 12 meses (o relógio do mundo precisa).
11. Membros do Conselho dos Cinco Nobres e sede da Câmara dos Aventureiros.
12. ~~Interiores de castelo navegáveis?~~ **Resolvido (2026-12-12):** sim,
    navegáveis — todo interior é uma cena separada (§10): portão → cidade
    murada → interior de cada prédio → keep.
13. ~~Nome do jogo?~~ **Resolvido (2026-12-12):** o jogo continua
    **LivingWorld**; EIDEN é o nome do universo/mundo dentro do jogo.
14. Escala: o continente do livro tem 3.000×2.000 km; o mapa do jogo tem
    1024×1024 m. Mantemos a abstração (cada região = um pedaço do continente)
    ou o mapa vira uma província nomeada?
