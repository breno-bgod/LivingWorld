# LivingWorld — Relatório Comparativo: Ark, Dark Souls, Zelda BOTW, Assassin's Creed

**Data:** 2026-12-12 · **Base auditada:** main `81898686` · **Método:** equipe de skills (gamestack = cérebro de design, fcsouza = missões/personagens, awesome = mãos Godot, livingworld_godot = regra do projeto), inventário do código inteiro + comparação mecânica a mecânica com fontes públicas. Comparação de **mecânicas genéricas** descritas em palavras próprias — nenhuma arte, nome, texto, mapa ou asset dos jogos comparados foi copiado. Nada foi compilado ou jogado no Godot nesta auditoria (indisponível no ambiente); esforço e viabilidade são estimativas de design.

**Direção vigente:** universo primeiro — o livro-jogo de ~400 páginas do Breno ainda não foi enviado; raças genéricas são provisórias; capitais/castelos por região estão no plano U1–U5 (`docs/livingworld-universo-plano.md`). Itens marcados **[livro]** esperam o documento para nome/tema.

---

## Resumo executivo

O LivingWorld é uma **simulação profunda vestindo uma aventura fina**: bibliotecas de conhecimento com gatilhos, ecossistema, economia, política continental, combate Souls, doma, exploração e uma gruta completa são sistemas reais; mas o *jogo* em volta deles tem 2 tipos de inimigo, 1 masmorra, 16 missões lineares, morte que encerra a campanha e nenhum áudio. Os quatro jogos comparados não pedem que copiemos conteúdo — pedem **profundidade nos sistemas que já temos** e **cinco funcionalidades novas** bem escolhidas.

### Top 5 — ALTERAR (aprofundar/corrigir o que existe)

1. **Padrões de inimigo por espécie + tokens de ataque** (Souls): hoje lobo e tigre lutam igual (um wind-up de 600ms, cooldown global de 2s, linha reta). Tabelas de ataque por distância/ângulo e no máximo 1–2 predadores atacando por vez transformam 2 inimigos em 2 problemas diferentes, sem arte nova.
2. **Morte compatível com sandbox + pontos de descanso** (Souls): morte = fim da jornada destrói o investimento que o próprio jogo pede. Acordar no último descanso, tempo avançando na simulação, loot da expedição recuperável uma vez; fogueiras de expedição nos POIs/capitais/boca da gruta criam o "longe demais de casa" que o autosave de 75s anula.
3. **Utilidade das criaturas domadas** (Ark): montaria hoje é só velocidade. Inventário de carga, bônus de coleta por espécie e sela craftável fazem cada doma virar decisão de progressão — a maior lição do Ark: *criaturas são ferramentas*.
4. **Ligar clima × fogo × cozinha** (BOTW): chuva, vento e umidade do solo já existem e não interagem. Fogo que acende capim seco e é empurrado pelo vento, chuva que apaga, assar comida com buff temporário — emergência a partir de sistemas prontos. Inclui corrigir a tocha gratuita (sem combustível) que sabota o desenho da gruta.
5. **Costura Frontier × Vila Central + tutorial do loop real**: o modo padrão é Frontier (obras/campos), mas a cadeia de missões foi escrita para a Vila Central e o tutorial só ensina combate. Ensinar obras/crafting/sobrevivência e fechar as missões de retorno nos dois modos.

### Top 5 — CRIAR (funcionalidades novas)

1. **Primeiro boss: Guardião da Gruta** (Souls+Ark): a Gruta Fria já é arena pronta. Lobo-alfa ~1,8×, barra de vida, 3 ataques no plano do chão, fase 2 que escala o aprendido, poise quebrável → riposte. Depois, guardiões por região [livro] com tributo (trophies das rotas de expedição).
2. **Poise mínima + 3 armas como dados + Cantil** (Souls): poise_health/poise_damage dão função ao golpe pesado; Espada/Machado/Lança como tabelas sobre os clipes da Fase 15; Cantil de 3 cargas refilado no descanso vira a economia de cura da expedição.
3. **Micro-recompensas densas** (BOTW): ~120–180 fragmentos colecionáveis gerados por seed em padrões legíveis (pedra solitária, círculo incompleto, trilha de flores), trocáveis por expansão real (mochila, receita, página de conhecimento). Resolve o "mundo vazio" e amarra o livro ao gameplay [livro: nomes/lore].
4. **Travessia vertical compatível com ortográfico** (BOTW+AC): paredes escaláveis marcadas com stamina e escorregão na chuva, pontos de corda, mirantes que revelam o mapa, descida de vento guiada. Escalada livre e voo livre **não cabem** na câmera ortográfica — as versões autorais cabem.
5. **Cidade jogável: multidão bulk + stealth mínimo + viewpoint** (AC, fases U3/U4): 18–24 NPCs físicos + 30–60 figurantes por estações numa praça de capital; guardas com estados (Desatento→Suspeito→Alertado→Combate), cone de visão, ruído, agachar; torre da capital que sincroniza e revela o mapa. Sem isso, castelo é cenário, não gameplay.

### Skills: precisamos de mais?

**Sim — mas primeiro completar as que temos.** As 8 skills gamestack copiadas são resumos que apontam para `GUIDE.md`/`CHECKLIST.md` não copiados; awesome e fcsouza também perderam referências. Nenhuma área auditada está totalmente coberta hoje. Recomendação em pacotes (cópia de texto, com aprovação do Breno): **(A)** completar as cópias atuais; **(B)** Tier 1 — level-design/open-world, traversal/climbing, stealth, áudio, economia, save, performance mobile, Steam; **(C)** Tier 2 seletivo; **(D)** 4 módulos próprios onde nenhuma skill existe (boss, química, orçamento de multidão, travessia ortográfica). Detalhe na seção 7.

---

## 1. Inventário do sistema inteiro

Tamanho: ~195 arquivos GDScript, ~31.600 linhas. `scripts/world.gd` sozinho: 3.602 linhas / 153 KB — o maior risco estrutural (toda fase o edita; exige snapshot push).

| Sistema | Estado | Evidência | Fraqueza conhecida |
|---|---|---|---|
| world.gd (monólito) | REAL, risco | `scripts/world.gd` — setup, input `combat_verb()`, missões/tutorial/POI/gruta/doma, HUD, save | God-object; maior risco de regressão |
| Bibliotecas de ações | REAL (dados), executor PARCIAL | `life/action_library.gd` — 8 bibliotecas, 23 ações; execução via `resident_mind.decide()`+`society.act()` | Sem executor genérico para todas as 23 ações; efeitos declarativos |
| Gatilhos/conhecimento/ensino | REAL | `triggers.gd` 15 eventos; `knowledge.gd` teto 3 habilidades, XP 25/nível; `teaching.gd` | Alguns gatilhos (roubado, doente) com fonte de evento fina; ensino sem comportamento visível de "escola" |
| Nomes | REAL | `name_generator.gd` — nome + sobrenome de tribo, sem números | Pools pequenos p/ escala 40–80 |
| 7 regiões/tribos | DEMO (dados) | `regions.gd` 7 regiões; `tribe_manager.gd` 40→80 pendente | Só a Vila Central existe (13 moradores); centros não verificados; dois sistemas de região paralelos (regions × continent/territories) |
| Simulação centrada na câmera | REAL | `camera_observer.gd` físico 72m/virtual 180m; budgets de decisão 8/frame | Budgets desenhados, nunca medidos; residentes virtuais mantêm proxies |
| Ecossistema/espécies | REAL | `species.gd` tetos coelho 32/cervo 18/lobo 6/tigre 1/cabra 16/galinha 20 | Populações por habitat, migração rasa |
| Combate Souls | REAL | `combat.gd` — stamina, i-frames 0,04–0,34, parry/riposte ×1,8, wind-up 600ms | Só 2 tipos hostis usam; sem poise, sem movesets, sem ranged |
| Tigre | REAL, travado | `tiger.gd` visita ~30 dias, escalação de armas da vila | 1ª visita imediata, depois esperas longas; escalação sem comportamento visível |
| IA animal | REAL, rasa | tick 0,5s; fuga ≤15m, caça ≤10m | Linha reta sem pathfinding; fuga "do observador"; cooldown de ataque **global** 2s; adaptação de caça nunca usada |
| Doma/montarias | REAL | `taming.gd` — cabra 3/cervo 4/galinha-coelho 2 ofertas; montaria com fôlego; máx 3 | Sem carga, coleta, selas, reprodução; companheiro não foge de predador |
| Exploração/POIs/mapa | REAL | `exploration_zones.gd` perigo 0–3, 6 POIs, descoberta 18m | POIs sem colisão, loot único, podem não nascer na seed; zonas radiais aproximadas |
| Pressão ambiental | REAL | dreno por frio/noite/água funda ×1,15–1,50 | Só multiplicador + aviso; sem estados (congelamento etc.) |
| Gruta Fria | REAL | `cave.gd` 36×28m, 3 câmaras, escuridão/tocha 6m, Cristal | Vegetação da superfície não limpa na pegada; lobos raspam paredes; 1 gruta no mundo |
| Missões (16) | REAL, lineares | `quests.gd` painel mostra próximas 2 | Recompensa é texto; sem repetíveis; `learn_other_race` pode travar; `tiger_hide` espera o ciclo de 30 dias |
| Tutorial (9 passos) | REAL | `tutorial.gd` — combate seguro, pular/repetir, save | Ensina só combate; não ensina obras Frontier, crafting, doma, mapa |
| Raças (3) | REAL, provisórias | `races.gd` modificadores 0,82–1,20 | Placeholders genéricos até o livro definir os povos |
| Fábrica humanoide | REAL, visual não provado | `primitive_humanoid.gd` 17 ossos, 21 clipes, teto 24 atores | Altura na montaria, deslize de pé, orelhas/barba não verificados no editor |
| Construções modulares | DEMO | 82 peças/10 kits, 3 receitas, distrito-vitrine | Fora da simulação; sem produção/vendas/NPCs; castelos são imagem |
| Civilização/política | REAL (dados), rasa | `civilization/` rotas/comércio/migração; `politics/` governos | Livro-razão, não sistema jogável pelo jogador |
| Sobrevivência | REAL | `player_survival.gd` fome/sede/sono/exposição | **Tocha é toggle grátis** (sem combustível); carne crua comestível; 1 receita de cozinha |
| Save | REAL com buracos | `world_save.gd` validação extensa + `.bak` | **Loot de carcaça não salva**; **2ª vila não salva**; schema_version parado em 1 |
| UI/mapa | REAL | painel de objetivos, Fôlego, atlas com diamantes | Layout touch nunca verificado no moto g04s |
| Input | REAL | camada única `combat_verb()` desktop/toque/controle | Sem arrastar câmera no toque; muitas teclas legadas (carga cognitiva) |
| Performance | REAL (desenho), NÃO MEDIDA | streaming 72/92m, budgets, teto 24 fábrica | **Nenhum FPS medido**; floresta densa e 2ª vila nunca ligadas |
| Testes/CI | REAL, pipeline BLOQUEADO | 27 arquivos em `tests/`, 13 smokes | CI sem os smokes novos (permissão `workflows`); **nenhum smoke das Fases 9–15 executado** |
| Licenças | BLOQUEADO (parcial) | 190 PNGs ilustrados sem origem verificada | **Não podem ir à Steam** até documentar origem; base CC0/MIT ok |
| Áudio | AUSENTE | 0 `AudioStreamPlayer` | Jogo silencioso — maior lacuna visível ao jogador |
| Export | AUSENTE | sem `export_presets.cfg` | Sem build Windows/Linux testada |

**Loop 0–30 min hoje:** criador (raça com números reais) → modo **Frontier por padrão** → tutorial de combate (seguro) → cadeia de missões (cortar→colher→pescar→caçar→domar→POIs→montanha→gruta→retorno vivo→povos→tigre) em paralelo às obras Frontier (fogueira, abrigo, oficina construídos por NPCs). **Onde quebra:** (1) a cadeia de missões fecha retorno na "Vila Central", mas o modo padrão é Frontier — costura entre dois loops; (2) gates que travam (`learn_other_race` exige mestre de outro povo existir; tigre a cada 30 dias; espada exige Ferramentas raras); (3) depois da missão 16, a progressão do jogador acaba — resta a simulação como sandbox, sem tiers, chefes ou objetivos novos; (4) morte fora do tutorial encerra a campanha sem checkpoint (e o autosave pode gravar o estado morto — verificar no editor).

---

## 2. Comparação — Ark (Survival Evolved/Ascended)

Fontes: wiki e guias públicos de doma, criação, construção, engramas e bosses (URLs no apêndice). Em palavras próprias: o Ark doma derrubando a criatura (torpor) e alimentando com qualidade de comida que preserva "efetividade", convertida em níveis bônus; criaturas são ferramentas (carga, coleta multiplicada por espécie, combate, voo); criação herda stats com mutações; construção tem 5+ tiers de material; engramas são a escada de receitas visível; cavernas de artefato repetíveis alimentam bosses com tributo; tribos multiplayer e servidores persistentes são o chassi social.

| Mecânica | Ark | LivingWorld hoje | Veredito | Esforço |
|---|---|---|---|---|
| Profundidade de doma | KO + torpor, tiers de comida (kibble), efetividade → níveis bônus, níveis selvagens | Alimentação passiva 2–4 ofertas, binário domado/não | PARCIAL | Pequeno (tiers de comida + níveis de vínculo) |
| Utilidade da criatura | Carga, coleta por espécie, papéis de combate, voadores | Montaria = transporte; sem carga/coleta/papéis | PARCIAL (núcleo FALTA) | Pequeno–Médio |
| Reprodução/imprint | Herança de stats, mutações, cuidado → bônus permanente | Adiado; domados não reproduzem | FALTA | Médio (lite) |
| Construção de base | 5+ tiers, peças snap, durabilidade por classe | Sem construção do jogador; kits demonstrativos | FALTA | Médio (abrigo lite em 3 tiers) |
| Progressão (engramas) | Nível → pontos → receitas visíveis, selas por espécie | Bibliotecas por gatilho (existem, invisíveis como escada) | PARCIAL | Pequeno (tela de conhecimento + selas) |
| Rotas de recurso/cavernas | Rotas repetíveis, 8–10 cavernas de artefato | Gradiente + 6 POIs + 1 gruta, loot único | PARCIAL | Médio |
| Bosses/endgame | Bosses em arena 3 tiers, tributo, perda total | Ciclo do tigre; sem boss | FALTA (tier tek: NÃO CABE [livro]) | Médio |
| Tribos/persistência/morte | Multiplayer, raid, decay; morte perde o carregado | Single-player; morte de domado permanente (iguala o risco) | NÃO CABE / TEMOS | — |

**Já igualamos:** o loop seguro→perigo→recurso→voltar vivo; recursos por bioma; uma caverna real com escuridão/tocha/frio; perda permanente de companheiro; doma passiva com paciência (o ramo do Ark que cabe no mobile). **E temos o que o Ark não tem:** combate Souls com telegraphs/i-frames e sociedade NPC simulada — são os diferenciais da página Steam; proteger.

**Não cabe:** tribos multiplayer/raid/decay; tier tek e escada de armas de fogo [livro decide o teto tecnológico]; babysitting de torpor (30–60 min reais contra sessões mobile); voadores (colapsam o gradiente de perigo e estressam o streaming); corrida de 100+ espécies.

**Recomendações Ark:** (1) pacote de utilidade — carga por espécie, bônus de coleta, sela craftável (+armadura/fôlego); (2) profundidade de doma estilo LivingWorld — comida preferida vale dobrado e gera "qualidade de vínculo" com 1–3 pontos alocáveis, sem torpor; (3) rotas de expedição repetíveis + troféus por região [livro] que destravam guardiões; (4) guardiões regionais como bosses com tributo; (5) abrigo do jogador lite em 3 tiers reusando os kits modulares (cama = ponto de descanso, baú, cercado de companheiros); (6) tela "Conhecimento" mostrando a árvore de bibliotecas; (7) reprodução lite por último (filhote herda vínculo, ritual curto de imprint, sem mutações).

## 3. Comparação — Dark Souls

Fontes: análises de frame data, guias de combate, entrevistas e estudos de design de bosses/checkpoints (apêndice). Em palavras próprias: o Souls paga tudo de uma barra só (ataque, roll, block, sprint) com compromisso sem cancelamento; inimigos escolhem ataques por distância/ângulo com wind-ups honestos; poise/hyperarmor decide quem interrompe quem; boss é exame do que o nível ensinou, em fases que escalam; morte dropa a moeda não-bancada e o mundo persiste; bonfire cura/refila mas respawna inimigos — segurança e progresso são a mesma alavanca; a arma é a build (moveset, scaling, estabilidade de escudo).

| Mecânica | Souls | LivingWorld hoje | Veredito | Esforço |
|---|---|---|---|---|
| Compromisso+stamina+i-frames | Barra única, sem cancelamento, roll ~13 frames | Números já Souls (0,48/0,18; 0,85/0,45; i-frames 0,30s) | TEMOS (núcleo) | Pequeno (regen menor bloqueando) |
| Telegraphs + IA por padrão | Seleção por distância, combos, tracking limitado | 1 wind-up, cooldown global, linha reta | PARCIAL | Médio |
| Poise/hyperarmor | Quebrar poise abre riposte | Não existe | FALTA | Pequeno–Médio |
| Bosses | Moveset 5+, fases, arena, barra própria | Nenhum | FALTA | Médio |
| Penalidade de morte | Bloodstain recuperável, mundo persiste | Fim da jornada | FALTA (modelo atual não cabe como padrão) | Médio |
| Bonfire/atalhos | Descanso respawna inimigos; atalhos colapsam trechos | Vila + autosave 75s; POIs sem descanso | PARCIAL | Médio |
| Builds/movesets | Arma = build | Punho/espada só diferem em dano | FALTA | Médio |
| Lock-on/câmera | Duelo legível, quebra em gigantes | Predador mais próximo; ortográfica mostra a arena | PARCIAL (vantagem estrutural nossa) | Pequeno |
| Cura (Estus) | Cargas finitas, beber vulnerável | Comida sem teto de expedição | FALTA | Pequeno–Médio |

**Recomendações Souls:** (1) padrões por espécie + tokens de ataque (lobo circula→lunge; tigre espreita→pounce com setor no chão→combo); (2) primeiro boss na gruta (Guardião da Gruta, lobo-alfa 1,8×, fase 2 a 50% HP, uivo chama 1 lobo uma vez) — o tigre vira field boss depois; (3) poise mínima (lobo 20/tigre 60/boss 120; quebra → stagger 1,2s + riposte; hyperarmor no contato do pesado); (4) morte de sandbox: acorda no descanso, tempo avança (NPCs envelhecem, companheiros voltam), cache de loot recuperável 1×, conhecimento nunca se perde, permadeath vira modo opt-in; (5) descansos em POIs/capitais/boca da gruta (curam, refilam, repovoam predadores — **não** ressuscitam NPCs nem repõem loot: divergir do Souls de propósito); atalhos (2ª saída da gruta por dentro, portões bilaterais); (6) 3 armas-dados: Espada, Machado (arco 140°, poise-damage alto), Lança (alcance 2,4m, counter em wind-up), scaling pela biblioteca `armas_brancas`; escudo com estabilidade/janela de parry próprias; (7) Cantil 3 cargas, beber 1,2s vulnerável; (8) lock-on com troca de alvo e câmera no ponto médio — telegraphs desenhados **no chão** (setores/anéis), que em ortográfica leem melhor que animação corporal.

**Não cabe:** boss colossal e ataques verticais (ilegíveis em ortográfica; teto ~2,2× o jogador); câmera de ombro; reset de mundo ao descansar (mataria a simulação social); delayed attacks que "mentem" no wind-up (a arte primitiva não sustenta); equip-load importado (pendurar peso no `carry effort` racial existente, se for o caso).

## 4. Comparação — Zelda: Breath of the Wild

Fontes: GDC 2017 (motores de física/química), análises de escalada/stamina, contagens de Koroks/santuários (apêndice). Em palavras próprias: dois motores de regras — física (movimento) e química (estado dos materiais: fogo acende e cria corrente ascendente, metal conduz raio, água apaga e conduz, vento empurra); escalar quase tudo com o mesmo anel de stamina, chuva escorrega; altura vira distância (paraglider) e informação (torres); 900 Koroks com só 441 úteis = excesso proposital para qualquer desvio recompensar; durabilidade força improvisação; cozinha combina ingredientes em buffs.

| Mecânica | BOTW | LivingWorld hoje | Veredito | Esforço |
|---|---|---|---|---|
| Escalar tudo + chuva escorrega | Superfície livre, stamina única | Sem escalada; stamina e chuva já existem | FALTA (livre: NÃO CABE em ortho) | Médio (marcadas) |
| Paraglider | Altura → distância | Montaria cobre o horizontal | FALTA (livre: NÃO CABE) | Médio (descida guiada) |
| Química fogo/vento/água | Sistemas interagem | Tocha/fogueira só luz; vento/chuva não interagem | FALTA | Médio (MVP) |
| Santuários/puzzles | 120 módulos | 1 gruta (combate+frio) | PARCIAL | Médio |
| Durabilidade | Armas quebram | Inexistente | FALTA | Baixo |
| Cozinha/buffs | Combinações com buffs | Comer cru + 1 sopa | PARCIAL | Baixo–Médio |
| Clima gameplay | Raio, chuva, temperatura | Temperatura/umidade/desgaste reais; sem raio | PARCIAL (o mais perto) | Baixo |
| Micro-recompensas + torres | 900 Koroks, torres revelam mapa | 6 POIs; mapa de descoberta bom | PARCIAL (densidade FALTA) | Baixo–Médio |

**O limite honesto da câmera ortográfica:** altura vira deslocamento na tela sem perspectiva; parede vertical do lado da câmera esconde o personagem; "avistar longe" já acontece o tempo todo (o atlas faz esse papel). Escalar qualquer malha exige detecção de superfície + IK — caro e frágil no G04s. **Alternativas que cabem:** paredes escaláveis marcadas (agarras visíveis, platôs de descanso, escorrega 1–2m na chuva — a regra do BOTW sem escalar o mundo); pontos de corda/escada; descida de vento guiada em mirantes; POIs de altura que revelam marcos no atlas ("subir e olhar" = torre ortográfica).

**Química mínima viável (4 regras sobre sistemas existentes):** fogo acende capim seco (umidade baixa), espalha devagar empurrado pelo `WindField`, deixa cinza (insumo de agricultura); chuva apaga focos e tocha exposta, solo molhado não pega fogo; fogueira assa peixe/carne gerando buff "aquecido" que reduz dreno de frio e espanta lobo num raio; eletricidade adiada (1 regra futura: tempestade + metal na mão = risco de raio com aviso). Grade esparsa perto do jogador, tick 0,5s. NPCs herdam depois pelas bibliotecas `cozinha`/`sobrevivencia` — a simulação social aproveita química melhor que o próprio BOTW.

**Densidade:** fragmentos colecionáveis ~120–180 por seed em padrões legíveis de cima (círculo de pedras, trilha de flores, tronco oco), cada um com lore do livro [livro] + recompensa pequena; troca a cada N por expansão real (mochila/receita/conhecimento), com ~40% de excesso proposital. Regra: nenhum trecho de ~150m sem "algo fora do lugar". Mini-provas por região reusando o padrão da gruta (braseiros contra o vento, tronco-ponte, parede marcada com chuva chegando).

**Recomendações BOTW:** (1) química MVP; (2) micro-recompensas densas; (3) durabilidade leve só de ferramentas (machado/picareta/vara com reparo — não da espada no início); (4) paredes marcadas + cordas; (5) mirantes + descida de vento; (6) mini-provas por região. **Não fazer:** escalar tudo, planar livre, RigidBody geral, eletricidade completa.

## 5. Comparação — Assassin's Creed

Fontes: GDC 2015 (multidão do Unity), artigo de Meta AI do Origins, guias de stealth/notoriedade/viewpoints/conquista (apêndice). Em palavras próprias: densidade é truque de LOD — o Unity põe 10.000 NPCs em tela com só 40 AIs reais e pooling low/high-res; o Origins roda NPCs em 3 tiers por distância (Virtual/Bulk/Real <80m) — o mesmo desenho dos nossos 72/180m. Parkour lê o ambiente (rota alta exposta × rua lenta); stealth é medidor em fases com última posição conhecida; notoriedade sobe com crime testemunhado; viewpoint revela mapa e vira fast-travel; conquista enfraquece um medidor regional até o líder cair.

| Mecânica | AC | LivingWorld hoje | Veredito | Esforço |
|---|---|---|---|---|
| Multidão + schedules | Tiers Virtual/Bulk/Real, 40 reais bastam | Rotinas reais, 13 físicos, sem camada bulk | PARCIAL | Médio |
| Parkour/telhados | Livre, contextual | Sem climb/mantle | FALTA (livre NÃO CABE) | Médio (autoral) |
| Stealth | LOS, ruído, estados do guarda | Zero detecção | FALTA | Médio |
| Social stealth/notoriedade | Blend, esconderijos, wanted | Sem multidão/wanted | FALTA | Médio |
| Viewpoint → mapa | Sincroniza e revela | Névoa 18m + diamantes | PARCIAL | Baixo |
| Libertação de distrito | Medidor de poder regional | `politics` em dados, sem medidor jogável | PARCIAL | Médio |
| Mercados por cidade | Lojas/serviços por tier | Economia existe; bancas demonstrativas | PARCIAL | Baixo–Médio (U4) |
| Landmarks/densidade | Distritos com identidade | Silhueta prevista no U3 | PARCIAL | Baixo (U3) |

**Orçamento honesto de multidão:** o teto é a fábrica de humanoides (24 atores completos). Praça de capital no moto g04s: **18–24 NPCs físicos** (guardas, mercadores, governante, artesãos, com needs/rotina) + **30–60 figurantes bulk** (puppets seguindo caminhos entre estações — banca, poço, portão — reciclados por distância). Em ortográfica a câmera vê a praça inteira: 24 reais + bulk já lê como cidade. Acima disso, FPS e legibilidade caem juntos.

**Parkour ortográfico:** escalada livre não cabe (handholds ilegíveis, telhados inclinados sem leitura de borda). Cabe a rota **autoral** que o Mirage valida: o gerador U3 emite pontos de subida marcados (escada, andaime, caixas), planos de telhado caminháveis com saltos ≤2m e mantle ≤1,2m, descidas seguras (palha/água). Telhado vira rota de infiltração/escape com risco (guarda em torre enxerga), reusando jump/fall/land da Fase 15 + 1 clipe de climb.

**Stealth mínimo que casa com Souls:** cone de visão + preenchimento por distância/postura; ruído por estado (agachado silencioso, andar 4m, correr 9m, combate 15m); agachar = verbo novo (−40% velocidade, −30% cone efetivo); guarda Desatento→Suspeito (investiga última posição)→Alertado→Combate, zona restrita começa em Suspeito; corpo descoberto alerta local; assobio atrai 1 guarda; grama/barraca quebra LOS; golpe furtivo = crítico pelas costas (sem insta-kill em elite); ser detectado não cancela dodge/i-frames — stealth é abertura, Souls é o plano B. Notoriedade por capital 0–3 amarrada ao `politics`.

**Recomendações AC:** (1) U3 nasce jogável (ruas, praça, estações, subidas, telhados, torre-viewpoint — aceitação: atravessar a capital rica por telhado e sincronizar); (2) camada bulk com teto declarado, FPS medido antes de escalar; (3) U4 stealth + guardas com estados; (4) notoriedade + blend simples (≥3 civis a 2,5m pausa detecção) + esconderijos; (5) medidor de controle da capital sobre `politics` (quests movem preços/guardas/acesso ao keep); (6) mercado funcional por tier com caravana visível no portão; (7) depois: fast-travel entre torres sincronizadas. **Não fazer:** escalada livre, multidão com needs completos, disfarces/fações complexas antes do livro definir facções.

---

## 6. ALTERAR × CRIAR — listas consolidadas

### ALTERAR (sistemas existentes a aprofundar/corrigir)

| # | Mudança | Por quê (experiência) | Evidência | Esforço |
|---|---|---|---|---|
| A1 | Padrões de inimigo por espécie + tokens de ataque; remover cooldown global | Combate hoje é um problema só repetido | Souls §3 | M |
| A2 | Morte de sandbox + descansos (cache recuperável, tempo avança, permadeath opt-in) | Morte-campanha destrói o investimento do sandbox | Souls §3 | M |
| A3 | Utilidade de criaturas: carga, coleta por espécie, sela | Doma sem função vira decoração | Ark §2 | P–M |
| A4 | Profundidade de doma: comida preferida + níveis de vínculo | Caça ao "domado perfeito" em sessões curtas | Ark §2 | P |
| A5 | Química MVP: fogo×vento×chuva + assar com buff; tocha com combustível | Sistemas de clima inertes; gruta pede luz-recurso | BOTW §4 | M |
| A6 | Costura Frontier×Vila: tutorial de obras/crafting, retornos fechando nos 2 modos | Loop padrão não é o loop ensinado | Inventário §1 | M |
| A7 | Rotas de expedição repetíveis: loot de POI/gruta renasce em dias, troféus por região | Exploração de uso único esgota o mundo | Ark §2 | M |
| A8 | Tela "Conhecimento": árvore de bibliotecas visível com gatilhos | Progressão existe mas é invisível | Ark §2 | P |
| A9 | Durabilidade leve de ferramentas com reparo | Economia de recursos sem punir o combate | BOTW §4 | P |
| A10 | Save: persistir loot de carcaça e 2ª vila; verificar autosave pós-morte | Perder loot/vila ao carregar quebra confiança | Inventário §1 | P–M |
| A11 | IA animal: pathfinding leve/steering, fuga da ameaça real, usar `adapted_hunt` | Lobos raspam paredes; fuga do observador é errada | Inventário §1 | M |
| A12 | U3 nasce jogável: estações de multidão, subidas, telhados, torre | Sem isso U4 vira retrabalho | AC §5 | M (dentro do U3) |

### CRIAR (funcionalidades novas, ranqueadas por valor/esforço)

| # | Funcionalidade | Valor p/ sandbox Steam | Esforço | Fase |
|---|---|---|---|---|
| C1 | Boss Guardião da Gruta (+ poise + Cantil) | Primeiro exame/trailer; fecha o loop da gruta | M | Nova (antes do U3) |
| C2 | Micro-recompensas densas (fragmentos [livro]) | Mata o "mundo vazio"; amarra livro ao gameplay | P–M | Nova / U2 |
| C3 | 3 armas-dados + escudo com estabilidade | Build sem asset novo | M | Com C1 |
| C4 | Travessia vertical orto: paredes marcadas, cordas, mirantes, descida de vento | Verticalidade legível + atalhos | M | Nova / U3 |
| C5 | Multidão bulk + estações (teto 24+60) | Capital vira cidade | M | U3 |
| C6 | Stealth mínimo + guardas com estados + notoriedade | Guarda vira sistema, não NPC com espada | M | U4 |
| C7 | Viewpoints (torres) + medidor de controle da capital | Mapa e política viram gameplay | P–M | U3/U4 |
| C8 | Abrigo do jogador lite (3 tiers, cama/baú/cercado) | Casa própria sem competir com as capitais | M | U3/U4 |
| C9 | Mini-provas por região (puzzles de sistemas) | "Santuários" do nosso tamanho | M | Pós-C4/A5 |
| C10 | Guardiões regionais com tributo [livro] | Endgame e finish line | M | U5 |
| C11 | Reprodução lite de domados | Emocional, nicho | M | Pós-U5 |
| C12 | Áudio completo (sistema + assets licenciados) | Maior lacuna visível; jogo silencioso não vende | M | Fase própria |
| C13 | Export + página Steam | Sem build não há Early Access | P–M | Fila final |

**Não criar (NÃO CABE):** multiplayer/tribos/raid; voadores; escalada livre; planar livre; boss colossal; câmera de ombro; reset de mundo ao descansar; tier tek/armas de fogo [livro]; RigidBody geral; multidão com needs completos; corrida de espécies.

## 7. Skills — precisamos de mais?

**Achado crítico:** as cópias atuais estão ocas. As 8 gamestack instaladas têm 34–48 linhas e terminam pedindo `GUIDE.md`/`CHECKLIST.md` que nunca foram copiados; awesome perdeu `references/`; fcsouza perdeu `references/`+`templates/` e a skill de missões exige `quest-narrative-coherence`, que não veio. **Prioridade 0 é completar as cópias existentes** — sem isso, as skills de combate/balanceamento/procgen não podem ser seguidas.

### Cobertura atual × áreas da auditoria

| Área | Veredito | Evidência |
|---|---|---|
| Travessia/escalada + level design | PARCIAL → escalada AUSENTE | procgen cobre geração; legibilidade delegada a `level-design` ausente |
| Stealth | AUSENTE | zero menções |
| Boss design | PARCIAL | telegraphs sim; fases/arena/identidade não |
| Física/química | PARCIAL | ragdoll/erosão; sem interações elementais |
| Cidade/multidão/schedules | PARCIAL | zonas de câmera sim; sem budgets de tick/LOD de multidão |
| Áudio | AUSENTE | jogo e skills sem áudio |
| Economia/preços | AUSENTE | delegada a `rpg-systems`/`game-economy-design` ausentes |
| Save/persistência | PARCIAL | formato sim; slots/atomicidade delegados a `save-systems` ausente |
| Performance mobile Godot | PARCIAL | budgets genéricos; sem playbook GL Compatibility/moto g04s |
| Steam/marketing | PARCIAL | checklist de DoD; sem SteamPipe/página/trailer |

### Recomendação de cópias (texto apenas; aprovação do Breno necessária)

Fontes verificadas em 2026-12-12 (repo, licença, atividade): rondorkerin/gamestack (MIT), gamedev-skills/awesome-gamedev-agent-skills (Apache-2.0, ~14,8k★, Godot 4.7), fcsouza/agent-skills (MIT), jame581/GodotPrompter (MIT, 59 skills), Firzus/agent-skills (MIT), thedivergentai/Game-Dev-Agentic-Skills (LGPL-3.0 — texto interno ok; redistribuição modificada exige share-alike dos arquivos; alternativa: usar como referência e escrever módulos próprios), manalens/game-marketing-skills (MIT), jammyfu/open-game-skills (MIT).

- **Pacote A (Prioridade 0):** `GUIDE.md`+`CHECKLIST.md` das 8 gamestack; `references/` das 3 awesome e das 4 fcsouza; + fcsouza `quest-narrative-coherence`.
- **Pacote B (Tier 1, lacunas críticas):** gamestack `level-design`, `open-world-design`, `systemic-emergent-design`, `rpg-systems`, `worldbuilding-and-lore`, `game-feel-and-juice`, `procgen-review`; awesome `level-design`, `game-ai`, `physics-tuning`, `godot-physics`, `audio-design`, `godot-audio`, `save-systems`, `performance-optimization`, `steam-publish`, `godot-export`; fcsouza `game-economy-design`, `worldbuilding`; Firzus `traversal-system` (+ `world-time-weather`); jammyfu `climb-vault`, `swim-water`; thedivergentai `godot-genre-stealth` (texto; LGPL — ver nota); GodotPrompter `ai-navigation`, `state-machine`, `save-load`, `godot-optimization`, `mobile-development`, `rendering-pipeline`; manalens `steam-page-review`, `trailer-plan`, `steam-capsules`, `steam-tags`, `steam-pricing`, `launch-timeline`.
- **Pacote C (Tier 2, seletivo):** gamestack `3d-graphics-and-rendering`, `art-direction-and-readability`, `shaders-and-vfx`, `permadeath-and-lethality`, `onboarding-and-teaching`, `pacing-and-the-player-journey`; awesome `godot-nodes-scenes`, `godot-gdscript`, `godot-3d-essentials`, `camera-systems`, `survival-crafting`; GodotPrompter `physics-system`, `player-controller`, `export-pipeline`, `multithreading`; everything-game-dev-code `economy-balancing` (cross-check).
- **Pacote D (módulos próprios — nenhuma skill cobre):** (1) módulo de boss (nenhuma skill de boss com licença limpa existe; a melhor estrutural, samkelly880 `boss`, tem licença não verificada — não copiar, construir original sobre o combate da Fase 9); (2) módulo de química fogo/vento/água/frio; (3) módulo de orçamento de multidão/cidade sobre as zonas de câmera; (4) notas de travessia ortográfica sobre as skills de traversal copiadas. Áudio: skills desenham o sistema; sons exigem assets CC0 licenciados ou gravações originais — tarefa separada, nunca som inventado.

**Não copiar:** fcsouza `elevenlabs-sound-music` (API paga), `mmo-design`/`game-save-load` (servidor online), skills C# do GodotPrompter e as que exigem addons não instalados.

## 8. Roadmap priorizado (universo U1–U5 + comparativo + Steam)

| Ordem | Fase | Conteúdo | Depende de |
|---|---|---|---|
| 0 | **Testes do Breno (Fases 9–15)** | Smokes + checklists no editor; FPS medido; corrigir o que aparecer | Breno |
| 1 | **Skills A+B** | Completar cópias + Tier 1 (aprovação do Breno) | Breno aprovar |
| 2 | **Combate vivo** | A1 padrões+tokens, poise, Cantil, 3 armas (C3) | — |
| 3 | **Morte e descanso** | A2 descansos+cache+permadeath opt-in; A10 save | 2 (parcial) |
| 4 | **Boss da Gruta** | C1 Guardião + arena + recompensa | 2, 3 |
| 5 | **U1 — Livro** | Ingestão das ~400 páginas → bíblia do universo | **Breno enviar o documento** |
| 6 | **Química + cozinha** | A5 fogo/vento/chuva, assar com buff, tocha com combustível; A9 durabilidade de ferramentas | — |
| 7 | **Densidade** | C2 fragmentos [livro], A7 rotas repetíveis, A8 tela de conhecimento, A3/A4 criaturas | 5 (nomes/lore) |
| 8 | **U2 — Dados de capitais/povos** | Povos do livro substituem placeholders; tiers de capital | 5 |
| 9 | **Travessia vertical** | C4 paredes marcadas, cordas, mirantes, descida de vento | — |
| 10 | **U3 — Gerador de estruturas jogável** | Capitais por primitivas + bulk + subidas/telhados/torre (A12, C5, C7) | 8 |
| 11 | **U4 — Gameplay de capital** | Stealth/notoriedade (C6), mercado por tier, medidor de controle, abrigo lite (C8) | 10 |
| 12 | **U5 — Masmorras por região + guardiões** | C9 mini-provas, C10 guardiões com tributo [livro] | 4, 6, 11 |
| 13 | **Áudio** | C12 sistema + assets CC0 | Skills B |
| 14 | **Polish/performance** | FPS medido (floresta densa, 40/tribe), costura Frontier (A6), IA animal (A11) | 0 |
| 15 | **Export + Steam** | C13 presets, build Windows/Linux, página, trailer | 13, 14 |

**Barra Steam Early Access (atualizada):** loop de 30 min compreensível — parcial (tutorial ensina combate, não o loop Frontier; morte-campanha quebra a sessão); momentos de trailer — gruta+tocha, boss (após fase 4), capital rica (após U3), doma/montaria já existem; performance — não medida (fase 0/14); build exportável — ausente (fase 15); licenças — 190 PNGs bloqueados (rota de primitivas já contorna). A ordem acima põe **jogabilidade provada antes de conteúdo novo de universo**, e o livro (U1) destrava nomes/povos sem bloquear as fases 2–4 e 6, que são neutras de universo.

## 9. Decisões abertas para o Breno

1. **Enviar o documento do livro-jogo** (~400 páginas) — destrava U1/U2 e os nomes de fragmentos/guardiões/povos.
2. **Aprovar cópia de skills** — pacotes A (completar) e B (Tier 1) recomendados primeiro; C seletivo; D é construção nossa. Nota LGPL do `godot-genre-stealth`: copiar o texto internamente ou usar só como referência e escrever módulo próprio?
3. **Morte:** padrão novo (acorda no descanso + cache) com permadeath opt-in — confirma?
4. **Origem das 190 imagens ilustradas** — documentar para liberar uso comercial, ou confirmar descarte (primitivas assumem).
5. **Interior de castelo navegável** (pergunta já aberta no plano de universo) — afeta U3/U4.
6. **Workflow CI** — aplicar o arquivo pronto ou conceder permissão `workflows` ao app do GitHub para os smokes rodarem em CI.

## Apêndice — fontes das comparações

- **Ark:** https://ark.fandom.com/wiki/Tame · https://fraghive.com/ark-taming-explained/ · https://www.dododex.com/tips/argentavis/utility · https://gamever.io/knowledge-base/ark-breeding-imprinting-explained-stat-inheritance-mutation-odds-and-imprint-bonuses · https://ark.fandom.com/wiki/Building · https://ark.fandom.com/wiki/Engrams · https://guildorder.com/games/ark/wiki/boss-progression
- **Dark Souls:** https://tom-baas.nl/wp-content/uploads/2024/01/Game_Research_DS1.pdf · https://hayao.dev/docs/codex/anchor-dark-souls · https://soulsdle.eu/guides/fromsoftware-boss-design-patterns/ · https://screenrant.com/elden-ring-poise-combat-gameplay-dark-souls/ · https://darksouls.fandom.com/wiki/Death · https://buzzgoing.com/blog/place-checkpoints-around-real-decisions
- **BOTW:** https://gdad.wiki/wiki/sources/source-botw-breaking-conventions-gdc-2017 · https://saschb2b.github.io/game-mechanics/games/zelda-botw/climbing-stamina · https://zeldacentral.com/games/breath-of-the-wild/korok-seeds/ · https://botwmap.com/ · https://www.efeanidi.com/articles/3d-world-exploration/ · https://gamers.wiki/en/games/the-legend-of-zelda-breath-of-the-wild/wiki
- **Assassin's Creed:** https://www.gdcvault.com/play/1022411/Massive-Crowd-on-Assassin-s · https://news.ubisoft.com/en-us/article/1fBJdvSr4f7pMNH3EQ8Z2Y/assassins-creed-origins-building-living-worlds-through-artificial-intelligence · https://primagames.com/eguides/assassins-creed-syndicate-eguide/the-essentials/stealth · https://www.nme.com/features/gaming-features/assassins-creed-mirage-will-turn-back-time-for-ubisofts-killer-series-3494836 · https://screenrant.com/assassins-creed-odyssey-complete-conquest-battle/ · https://gamingbolt.com/assassins-creed-mirage-behind-the-scenes-video-focuses-on-the-city-of-baghdad
- **Skills:** https://github.com/rondorkerin/gamestack · https://github.com/gamedev-skills/awesome-gamedev-agent-skills · https://github.com/fcsouza/agent-skills · https://github.com/jame581/GodotPrompter · https://github.com/Firzus/agent-skills · https://github.com/thedivergentai/Game-Dev-Agentic-Skills · https://github.com/manalens/game-marketing-skills · https://github.com/jammyfu/open-game-skills

*Limitações: inventário lido via GitHub + reconstrução local das árvores de fase após rate-limit (429) do provedor no meio da auditoria; números de código conferem com os docs de fase lidos de volta. Nenhum teste foi executado no Godot. Esforços são estimativas de design.*
