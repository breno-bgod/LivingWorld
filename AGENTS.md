# OLIME ROAD — Constituição do projeto e mapa para agentes de IA

**Versão 1.3 | 2026-12-13 | Documento vivo | Idioma: pt-BR**
**Repositório:** breno-bgod/LivingWorld | **Branch de referência:** main

## 0. Leia primeiro — contrato de continuidade

Este documento é a fonte central de intenção do proprietário para qualquer IA (Codex, ChatGPT, Claude, Gemini, Cursor ou outra), desenvolvedor ou colaborador. É simultaneamente visão, regras de produção, catálogo de requisitos e mapa de auditoria. Não representa uma declaração de que tudo está implementado. As decisões explícitas mais recentes do proprietário prevalecem; não altere objetivos sem autorização. Leia todo este arquivo, as instruções locais aplicáveis, README, histórico recente, project.godot e arquivos relevantes antes de propor mudanças. Não confunda documentação antiga, arquivos de referência, protótipos ou nomes de scripts com sistemas comprovadamente funcionais.

- Preserve o projeto existente, sua pasta, project.godot, cenas, saves, recursos e sistemas não afetados. Não crie outro projeto nem reescreva o jogo para cada atualização. Trabalhe incrementalmente; adicione arquivos novos quando necessário.
- Use main como referência e destino das entregas autorizadas pelo proprietário; não faça force-push, apague trabalho alheio nem ignore proteção de branch. Revise diff antes de publicar. Se houver entrega ZIP solicitada, inclua o projeto completo atualizado, não só os scripts alterados.
- Antes de executar ferramentas externas, verifique origem, versão, licença, requisitos e instruções; fixe versões/commits quando adotadas. Não exponha tokens ou execute instaladores desconhecidos automaticamente. Nenhuma ferramenta externa é obrigatória em runtime apenas por constar aqui.
- Não invente resultados, não marque teste não executado como aprovado, não faça alterações de escopo não solicitadas. Liste falhas e limitações, arquivos alterados, evidências e próximo passo. Trabalhe por etapas; problemas novos entram no backlog sem desviar automaticamente da etapa atual.
- Ao incorporar uma decisão aprovada (raça, classe, magia, estilo, sistema, ferramenta etc.), atualize este documento na seção correspondente, atribua ID estável e registre a mudança. Não remova requisitos históricos silenciosamente. Propostas não aprovadas ficam identificadas como propostas.

## 1. Identidade e visão (VIS-01)

Olime Road (nome do universo; o projeto técnico ainda pode aparecer como Living World — Godot Edition) é um RPG de sobrevivência/sandbox de fantasia medieval cristalpunk, com um continente vivo. Inspirações de atmosfera: Game of Thrones e O Senhor dos Anéis; não copiar personagens, marcas, narrativas ou assets protegidos. Referências sistêmicas: Dwarf Fortress, Kenshi, RimWorld, Mount & Blade, Minecraft e outros jogos de simulação; são referências, não dependências.

- Perspectiva top-down 2.5D, câmera ortográfica inclinada aproximadamente 45°; mundo tridimensional, recursos 2D ou 3D quando adequados e artisticamente compatíveis. O ângulo é da câmera, não uma rotação obrigatória de cada mesh. Movimento e leitura em oito direções.
- Direção artística: **anime primeiro** (emenda VIS-01 de 2026-12-13: sombreamento em bandas toon, paleta saturada, albedo pintado em formas grandes; o detalhe modelado com propósito permanece — ver docs/biblioteca-3d/04-direcao-arte-anime.md), fantasia com sensibilidade ilustrada/anime, proporções coerentes, materiais naturais ricos e iluminação crível. Não misturar estilos incompatíveis (pixel art, plástico low-poly, fotografia etc.) na mesma apresentação. Se um modo pixelado for adotado, deve ser consistente e intencional. Definir paleta, escala, silhuetas, densidade de detalhes e referências aprovadas antes de produção em massa.
- Continente alvo inicial ~1 km × 1 km (verificar escala do mapa real; pode evoluir), com regiões, povos independentes, assentamentos, biomas, fauna, flora, recursos e ecossistemas interdependentes. O jogador não é o centro da existência do mundo.
- Objetivo: mundo jogável, com exploração, sobrevivência, combate, economia, relações sociais, história e consequências. Não reduzir o projeto a uma demonstração de sistemas.

## 2. Prioridade de desenvolvimento e qualidade (VIS-02)

Primeiro construir a visão, identidade visual e profundidade dos sistemas. Não impor hardware de entrada ou smartphone como teto criativo nesta fase. Criar assets mestre de alta qualidade e manter fontes editáveis. Posteriormente derivar perfis alto/médio/baixo, LOD/HLOD, impostores, texturas menores, sombras e efeitos escaláveis, distância de desenho, resolução interna e eventualmente pixelização estilística. Filtros de tela não substituem redução de geometria, draw calls, custo de shaders ou CPU da simulação. Medir desde cedo para evitar decisões irreversíveis, mas não sacrificar a visão antecipadamente. Manter lógica de jogo e estado coerentes entre níveis gráficos. Testar em Godot Compatibility atual e avaliar outros renderizadores separadamente, sem trocar configurações de projeto sem autorização.

## 3. Ferramentas de produção 3D (ART-01)

Pipeline oficial de autoria planejado — Olime Asset Engine. Decisão do proprietário: utilizar Sculta e as ferramentas complementares para produzir assets 3D, vegetação, cenário, mobiliário e construções modulares. São ferramentas de desenvolvimento, não necessariamente dependências do jogo. A adoção foi aprovada; a instalação, compatibilidade entre versões e qualidade dos resultados ainda precisam ser validadas. Qualquer IA deve consultar os repositórios e documentação antes de usar; selecionar apenas as ferramentas pertinentes à tarefa. Quando indisponíveis, documentar e usar alternativa compatível, não fingir que foram executadas.

| Ferramenta | Função e limites | Referência |
|---|---|---|
| Sculta / Sculta-Pipe | Motor geométrico preferencial para sólidos paramétricos, arquitetura, acessórios, bevel, loft, sweep, UV, booleanas e export GLB; prévia técnica não é aprovação artística. | https://github.com/wrong-nebula/sculta |
| Hullyeah | Condicionamento e reparo de malha, retopologia, UV, baking PBR, LOD e hulls/colisores; validar qualidade, escala e preservação de atributos. Usar em peças, rochas, mobiliário e objetos físicos quando necessário. | https://github.com/wrong-nebula/hullyeah |
| BoneDry | Rigging, ossos, skinning, cinemática, animações procedurais e mecanismos articulados. Usar em personagens, animais e objetos móveis quando apropriado; validar retarget e export Godot. | https://github.com/wrong-nebula/bonedry |
| Jolteon | Renderização PBR, iluminação, sombras e prévias artísticas dos modelos, conjuntos e cenários a 45°; não substituir teste no jogo. | https://github.com/wrong-nebula/jolteon |
| RootCause | Motor preferencial de autoria procedural da natureza: espécies de árvores, vegetação, terrenos, rochas, rios, biomas e ambientes; exporta GLB, heightfields e dados de instâncias. Usar para produzir variações naturais e integrar ao ecossistema Godot, não substituir sua simulação persistente. | https://github.com/wrong-nebula/rootcause |
| Goal Planner | Orquestração por dependências entre motores; não é um motor de modelagem ou garantia de qualidade. | https://github.com/wrong-nebula/sculta/tree/main/examples/goal-planner |
| Blender / Python | Alternativa e complemento para escultura orgânica, UV, texturas, baking, rig, animação, Geometry Nodes e export glTF. | https://github.com/blender/blender |
| Godot | Integração, shaders, materiais, física, navegação, animação, simulação e validação in-game. | https://github.com/godotengine/godot |
| Material Maker | Candidato para biblioteca de materiais procedurais e mapas de textura. | https://github.com/RodZill4/material-maker |
| meshoptimizer | Candidato para simplificação e otimização de malhas em etapa de produção. | https://github.com/zeux/meshoptimizer |

Sculta, Hullyeah, BoneDry, Jolteon, RootCause e Goal Planner compõem o conjunto principal aprovado. Blender, Material Maker e meshoptimizer são complementos quando necessários. Links não significam instalações efetuadas. Os READMEs dos quatro motores complementares foram consultados; alguns fazem referência a um motor chamado Forma. Não assumir que Forma e Sculta são intercambiáveis nem que versões atuais são compatíveis: testar o Goal Planner e fixar versões funcionais antes da integração. Sculta está sob GPL-3.0-or-later; verificar obrigações ao redistribuir ferramenta/código modificado; não presumir licença dos demais projetos ou assets. Registrar origem e licença de cada asset, textura, animação e dependência. Preferir fontes próprias ou licenças que permitam o uso pretendido.

**Restrições verificadas do Sculta:** https://github.com/wrong-nebula/sculta/blob/main/docs/reference/language-and-formats.md — exporta geometria, fatores PBR e UV; não preserva/exporta normal maps, mapas metálico-rugosidade/oclusão, skeletons, skinning ou animações em round trip GLB. Texturas base/emissivas importadas podem ser preservadas sob condições. Faça modelagem primeiro e acabamento, bake e rig depois; não reimporte o asset final no Sculta esperando preservar esses atributos. Guarde o original e regenere a partir da fonte paramétrica. Use lint/inspect e prévias para integridade geométrica; não confunda isso com qualidade artística. Consulte documentação da versão utilizada.

### 3.1. Skills públicas para agentes de IA (AI-01)

**Decisão do proprietário:** não criar skills próprias do Olime Road. Reutilizar skills públicas já mantidas no GitHub, com adoção relevante, documentação, compatibilidade com agentes e licença verificável. As skills orientam o agente; não substituem Blender, Sculta, RootCause, Godot nem produzem assets por si só. Estrelas são uma fotografia da popularidade, não garantia de qualidade.

**Estrelas consultadas em 2026-12-12** (podem mudar). Antes de instalar, conferir README, release, commit recente, licença, dependências, scripts e compatibilidade com as versões instaladas. Instalar somente o subconjunto necessário; não instalar coleções inteiras por padrão. Ler os SKILL.md e referências pertinentes antes de executar ações. Não executar instaladores ou scripts sem revisar sua origem e seu conteúdo.

| Repositório / licença / popularidade | Skills selecionadas e aplicação no Olime Road | Papel |
|---|---|---|
| [Awesome GameDev Agent Skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) — 79 skills, 12 engines; Apache-2.0; 14.896 estrelas | `godot-3d-essentials` (câmeras, luzes, ambiente, materiais e cenas 3D); `godot-nodes-scenes` (árvore de cenas, instâncias e autoloads); `godot-resources` (recursos de dados compartilhados); `godot-shaders` (shaders); `procedural-gen` (geração determinística, ruído e distribuição); `create-game-assets` (direção de arte, famílias de assets, padronização e QA); `performance-optimization` (medir gargalos antes de otimizar). O router seleciona skills conforme engine e tarefa. | Base principal para desenvolvimento de mundo e integração Godot. Compatível com Codex e outros agentes; a coleção documenta instalação via `npx skills add gamedev-skills/awesome-gamedev-agent-skills`. Pré-visualizar com `--list` e instalar para o agente/projeto correto. |
| [EL4CTEO Blender Skills](https://github.com/EL4CTEO/blender-skills) — 32 skills e 45 ferramentas headless; MIT; 5.790 estrelas | `blender-core` (entrada/roteamento, obrigatório ao usar o pack); `blender-scene-setup` (unidades, coleções e organização); `blender-hardsurface-modeling` (peças rígidas); `blender-sculpting` (formas orgânicas); `blender-geometry-nodes` (modelagem procedural); `blender-environment-kits` (terreno, distribuição de protótipos e encaixes modulares); `blender-pbr-materials`, `blender-texturing` e `blender-texture-baking` (materiais, desgaste e mapas); `blender-game-optimization` (orçamentos e LOD); `blender-export-pipelines` e `blender-interchange-qa` (exportação e reimportação de validação); `blender-asset-qa` (topologia, UV, pesos, texturas e prévias); `blender-workflow-recipes` (planejamento de pipelines). | Pack principal de produção Blender. README declara suporte a Blender 5.2 LTS e 5.3; confirmar a versão local. Para Codex, seguir o marketplace/plugin ou instalador seletivo documentado no próprio repositório. Começar por `blender-core` mais os especialistas necessários. |
| [arjun988 Blender Skills](https://github.com/arjun988/blender-skills) — MIT; 7.171 estrelas | Complemento artístico seletivo: `blender-director` (planejamento e roteamento); `environment-artist` (arquitetura, terreno e kits modulares); `vegetation-artist` (árvores, plantas, grama e folhagem); `prop-artist` (objetos e mobiliário); `procedural-modeling` e `geometry-nodes` (procedural); `scene-assembly` e `set-dressing` (montagem e decoração); `fantasy-worlds`, `sci-fi-punk-worlds` e `biome-worlds` (referências de mundo e biomas); `isometric-style`, `stylized-style` e `realistic-style` (direção visual); `godot-export` e `qa-review` (entrega e revisão). | Complemento para vegetação, props, composição e identidade visual; não instalar indiscriminadamente junto ao pack EL4CTEO. O catálogo apresenta divergência de contagem: a descrição do repositório informa 94 skills e o SKILLS_GUIDE informa 95; verificar os arquivos reais antes de selecionar. O guia informa fluxos baseados em Blender MCP; validar compatibilidade com a ponte escolhida. |
| [MCP for Blender](https://github.com/ahujasid/mcp-for-blender) — GPL-3.0-or-later; 38.600 estrelas | Não é uma skill: é uma ponte MCP para o agente inspecionar e manipular uma cena Blender, criar/editar objetos, materiais e cenas por comandos. | Integração opcional para controle direto do Blender por Codex e outros agentes. O repositório atual usa o nome `mcp-for-blender`; seguir o README atual (por exemplo, `uvx mcp-for-blender setup`). É projeto comunitário, não oficial da Blender Foundation. Manter o servidor local em localhost: o modo remoto não possui autenticação nem criptografia. Executar apenas uma instância MCP por vez. |

**Roteamento de trabalho:**
- Lógica, cenas, recursos, shaders e simulação do continente na Godot → Awesome GameDev Agent Skills; carregar apenas as skills Godot e disciplinas que correspondem à tarefa.
- Modelagem, Geometry Nodes, materiais, baking, QA e exportação no Blender → EL4CTEO como referência principal.
- Vegetação, mobiliário, composição de cenário e referências de estilo → consultar as skills específicas do arjun988 como complemento, somente quando agregarem algo não coberto pelo fluxo principal.
- Controle do Blender por IA → MCP for Blender, opcional, depois de validar instalação, segurança e compatibilidade.
- Geometria paramétrica e construção modular → Sculta; árvores, terreno e biomas → RootCause; as skills instruem o agente sobre o fluxo, mas não substituem esses motores.
- Integração, física, persistência e validação final → Godot. Todo asset deve ser conferido dentro da câmera real do jogo e seguir as seções 1 e 7.

**Regras de compatibilidade e segurança:** não carregar duas skills concorrentes para a mesma tarefa sem motivo; não configurar duas pontes MCP de Blender simultaneamente; não expor a ponte Blender à rede. Conferir dependências, versões de Blender/Godot, permissões e licença antes da instalação. Licença de uma skill ou ferramenta não concede automaticamente direitos sobre assets gerados ou fontes externas. Registrar versão/commit e licença do que for efetivamente adotado. Status atual: repositórios selecionados e documentados; instalação e validação ainda não realizadas.

**Escopo desta fase:** desenvolver o mundo, não personagens. Priorizar geografia, terreno, água, biomas, flora, clima, materiais, arquitetura modular, mobiliário, construções, ecossistemas, simulação e ferramentas de composição. Skills de personagens, raças, criaturas, rigging de personagens, classes, magia e combate permanecem adiadas. Usar placeholders apenas quando indispensáveis para testar escala, colisão, navegação ou interação ambiental; não iniciar produção definitiva sem nova autorização do proprietário.

## 4. Biblioteca de materiais compartilhados (ART-02)

Criar materiais mestres reutilizáveis: pedra (cortada, irregular, erodida), madeira (vigas, tábuas, casca), musgo, reboco, ferro/metal, telhas, terra, tecido, couro, vidro, água e cristal. Expandir conforme requisitos. Cada família deve ter paleta, escala física, parâmetros e variações coerentes; mapas albedo, normal, roughness, metallic e AO quando úteis, com espaço de cor adequado. Texturas repetíveis, trim sheets e atlas quando fizer sentido. Evitar textura única gigante para cada casa. Sujeira, umidade, desgaste, líquen, variação de matiz e manchas controlados por máscaras, seed e condições de ambiente. Manter biblioteca única, não duplicar materiais por gerador.

## 5. Arquitetura procedural modular (ART-03) — prioridade central

Construir biblioteca de peças em vez de gerar centenas de casas independentes e incompatíveis. Modelo mestre de paredes (retas, cantos, curvas, com aberturas), pilares, vigas, pisos, fundações, escadas, portas, janelas, arcos, chaminés, telhados (cumeeira, beiral, telha, canto), varandas, ornamentos e mobiliário. Incluir módulos de muralha, portão, torre, fonte e equipamentos de produção.

- Contrato de peças: ID, versão, categoria, dimensões em metros, origem/pivô, orientação, sockets de conexão com tipo e transformação, materiais, variantes, regras de suporte, colisores, bounds, fonte editável, licença. Godot Y-up, documentar conversão de eixos. Definir módulo de grade e tolerâncias após protótipo; não impor números arbitrários agora.
- Gerador por seed determinística e regras: lote/terreno, cultura, função, riqueza, largura/profundidade, 1+ pavimentos, planta, divisão de ambientes, fundações e declive, circulação, posição de entradas/janelas, tipo de telhado, elementos de suporte, varandas e anexos. Permitir simetria ou assimetria estruturalmente plausível. Não confundir troca de cor com nova construção.
- Conectar módulos via sockets; validar ausência de frestas, interseções indevidas, portas obstruídas, degraus inacessíveis, telhado flutuante, fundação enterrada ou suspensa, colisão e navegabilidade. A estrutura deve permitir entrada/uso quando previsto; interiores e ocultação de telhado se necessários à jogabilidade. Separar módulos visuais, colisores, portas interativas e estado estrutural.
- Primeiro marco: com um único kit, gerar no mínimo 10 residências realmente distintas em silhueta, planta, pavimentos ou estrutura, incluindo casa térrea e sobrado. Reutilizar as mesmas famílias de componentes. Validar em terreno plano e inclinado. Depois expandir para tavernas, oficinas, estábulos, mercados, muralhas e arquitetura cultural.
- Produção em escala: gerar offline quando possível; compor em runtime apenas quando exigido pela construção/simulação. Cache por seed, versão e parâmetros; não regenerar tudo por frame. Persistir IDs, estado e seed para reconstruir a mesma casa após save/load.
- Construção no mundo: conectar obra, recursos físicos, ofícios, propriedade, manutenção e reparo às peças reais; alterações estruturais devem atualizar colisões e caminhos, não apenas aparência.

### 5.1. Biblioteca central de assets 3D (ART-06)

Criar uma biblioteca única, compartilhada entre todos os geradores, cenas, regiões e povos. Não gerar um modelo inteiramente novo para cada casa, árvore ou cenário quando um asset mestre, uma peça ou uma receita existente puder ser reutilizada. Consultar o catálogo antes de criar; acrescentar novos itens com identidade própria e manter versões anteriores quando necessárias à compatibilidade de saves.

| Família | Conteúdo inicial previsto | Ferramentas principais |
|---|---|---|
| Árvores e flora | Espécies de árvores com diferentes silhuetas, copas, troncos, galhos, raízes, folhas, frutos; arbustos, grama e plantas. Variações de idade, altura e estação. | RootCause; Blender quando necessário; Hullyeah para tratamento; Godot para vento e ciclo de vida |
| Geologia e natureza | Rochas, pedregulhos, penhascos, terrenos, margens e formas de rios; distribuição por biomas. | RootCause, Hullyeah, Godot |
| Arquitetura modular | Paredes, janelas, portas, vigas, fundações, pisos, escadas, telhados, colunas, arcos e ornamentos. | Sculta, Hullyeah, Jolteon |
| Mobiliário de interiores | Mesas, cadeiras, bancos, camas, armários, estantes, baús, prateleiras, lareiras e utensílios. Peças reutilizáveis (pés, tampos, tábuas, ferragens). | Sculta, Blender, Hullyeah |
| Cenário urbano e rural | Muralhas, torres, fontes, pontes, cercas, caminhos, poços, bancas de mercado, barris, caixas, carroças e equipamentos de trabalho. | Sculta, RootCause, Hullyeah |
| Materiais e acabamento | Pedra, madeira, musgo, reboco, metal, telhas, terra, tecido, vidro, água e cristal, com variações e mapas compartilhados. | Material Maker, Blender, Hullyeah, Godot |
| Objetos articulados e animações | Portas, portões, rodas, mecanismos e, em etapa própria, rigs de personagens e fauna. | BoneDry, Blender, Godot |
| Composições de cenário | Residências, tavernas, oficinas, florestas, praças, mercados e aldeias montadas com itens do catálogo. | Goal Planner, Sculta, RootCause, Jolteon, Godot |

**Estrutura lógica proposta (adaptar ao layout existente após auditoria; não mover arquivos atuais sem necessidade):** biblioteca com catálogo de assets, fontes paramétricas/editáveis, modelos GLB finais, materiais/texturas, colisores, animações, variantes/estados, receitas de composição, prévias e registro de licenças. Separar recursos finais utilizados pela Godot das ferramentas de autoria e seus caches; não incluir executáveis de desenvolvimento no jogo distribuído sem necessidade.

**Contrato de catálogo:** ID estável, nome, família, subcategoria, versão, caminho da fonte e do asset final, ferramenta/versão, seed quando aplicável, materiais, dimensões, pivô, sockets, colisão, interações, variantes, biomas/culturas compatíveis, licença, prévia a 45°, estado de aprovação e evidência de teste. Uma receita de cenário deve referenciar IDs/versionamento do catálogo, não copiar malhas e materiais a cada uso. Usar instâncias e cenas reutilizáveis da Godot, mantendo a possibilidade de editar individualmente cada instância.

**Natureza viva (ART-07):** usar RootCause para obter espécies e variações de árvores e vegetação com características naturais reconhecíveis, não apenas recolorir a mesma árvore. Manter tronco, galhos, copa/folhas e raízes separados ou com metadados suficientes para vento, crescimento, mudança de estação, corte, queda, quebra de galhos e morte no sistema existente. Conectar idade e condição à simulação; uma troca de estágio visual não deve duplicar a identidade da árvore nem reiniciar sua vida. Prever diferentes portes, formas e biomas; nomes de espécies definitivos serão aprovados pelo proprietário. Marco inicial proposto: validar três espécies visualmente distintas, cada uma com variações de crescimento, antes de expandir em massa.

**Reutilização de cenário (ART-08):** construir interiores e exteriores a partir das mesmas famílias de peças. Uma mesa, cadeira ou janela cadastrada deve poder aparecer em várias casas, tavernas e oficinas sem duplicação de fonte. Criar receitas de composição com regras de encaixe, espaço para circulação, função do cômodo, ocupação, cultura e terreno. O cenário final deve ter escala humana, continuidade visual e interação física compatível. Evitar objetos decorativos atravessando estruturas; portas, assentos e recipientes interativos devem conectar-se aos sistemas existentes quando aplicável.

**Roteamento para qualquer IA:** arquitetura/móveis/objetos rígidos → Sculta; árvores/rochas/terreno/biomas → RootCause; reparo, UV, bake e colisores → Hullyeah quando necessário; rig/animação → BoneDry quando aplicável; prévia visual → Jolteon; encadeamento → Goal Planner; acabamento especializado → Blender/Material Maker; integração e simulação → Godot. A validação no jogo e o padrão visual da seção 1 são obrigatórios. Não executar todos os motores para toda peça.


### 5.2. Kits completos de construção e composição por ambiente (ART-09)

**Decisão do proprietário:** a biblioteca 3D será organizada principalmente por **kits completos de ambientes**, não apenas por listas genéricas de objetos ou famílias isoladas. Cada kit deverá prever o inventário necessário para construir, mobiliar, equipar, decorar e compor aquele local no mundo de Olime Road. O catálogo será escrito em Markdown e servirá como plano de produção, referência principal de organização e contrato de continuidade para qualquer agente ou desenvolvedor.

**Princípio obrigatório:** antes de modelar uma área, documentar seu kit em profundidade, identificar dependências e elementos compartilhados, pesquisar e aprovar referências visuais/técnicas e definir critérios de aceitação. Não iniciar produção em massa com inventário superficial ou lacunas conhecidas. Protótipos temporários só são permitidos quando necessários para validar escala, encaixe, colisão, navegação ou pipeline; devem ser identificados como protótipos e não como assets aprovados.

**Kits iniciais previstos (lista expansível):**

| Kit | Escopo mínimo de inventário |
|---|---|
| Casa | Fundação, estrutura inferior, pisos, paredes, divisórias, pilares, vigas, portas, janelas, telhados, cobertura, cômodos, mobiliário, utensílios, decoração, armazenamento, iluminação, instalações e área externa. |
| Castelo | Terreno e fundações, muralhas, ameias, torres, guaritas, portões, mecanismos, pontes, passagens, escadarias, pátios, salões, trono, aposentos, cozinhas, depósitos, áreas de serviço, defesa, sinalização, mobiliário e decoração. |
| Mercado | Praça e circulação, barracas, bancas, estruturas fixas/móveis, toldos, suportes, balcões, expositores, balanças, recipientes, produtos, alimentos, tecidos, ferramentas, armazenamento, transporte, sinalização, iluminação e resíduos. |
| Jardim | Preparação do terreno, limites, muros e cercas, caminhos, pisos, canteiros, bordas, árvores, arbustos, flores, ervas, vasos, treliças, pergolados, fontes, lagos, canais, bancos, estátuas, iluminação e elementos de manutenção. |
| Vila | Malha de ruas, caminhos, praças, drenagem, iluminação, casas, oficinas, comércio, edifícios comunitários, poços, pontes, cercas, depósitos, sinalização, mobiliário urbano e elementos de infraestrutura. |
| Fazenda | Terrenos e talhões, solo preparado, plantações, canteiros, irrigação, cercas, porteiras, celeiros, armazéns, estábulos, abrigos, silos, ferramentas, máquinas/implementos, recipientes, transporte, armazenamento e áreas de trabalho. |
| Taverna | Estrutura, fachada, entrada, salão, balcão, cozinha, despensa, adega, quartos, sanitários quando aplicáveis, lareira, mesas, assentos, utensílios, recipientes, alimentos, bebidas fictícias, sinalização, iluminação e decoração. |
| Oficina | Estrutura, zonas de trabalho, bancadas, tornos e equipamentos pertinentes, ferramentas, suportes, matérias-primas, peças em produção, armazenamento, fornalha quando aplicável, ventilação, iluminação, segurança e resíduos. |
| Floresta | Terreno, subsolo visível, árvores por espécie/estágio, raízes, troncos, galhos, copas, folhas, arbustos, gramíneas, flores, fungos, plantas, rochas, água, madeira caída, serapilheira, trilhas e sinais ambientais. |

Novos kits poderão ser adicionados (por exemplo, estábulo, porto, mina, pedreira, templo, fortificação, acampamento, ponte, caverna ou ruínas) quando a auditoria do mundo ou a expansão do catálogo justificar. Não criar kits duplicados quando um subconjunto puder ser referenciado por outro.

**Profundidade mínima de cada kit:** dividir o ambiente em conjuntos construtivos e funcionais, depois em subconjuntos e itens individuais. Incluir elementos principais, peças secundárias, componentes pequenos, ferragens, conectores, suportes, acabamentos, acessórios, decoração, elementos de uso/consumo, variantes e estados. Cada cômodo ou zona funcional terá seu próprio inventário (ex.: casa: cozinha, quarto, sala, banheiro, despensa, depósito, corredor, área de trabalho e exterior; castelo: muralha, torre, portão, pátio, salão, aposentos, cozinha, depósito e serviço). A lista de exemplos é ponto de partida, não limite máximo.

Para cada ambiente, responder explicitamente:
1. **O que construir:** inventário completo das estruturas, componentes, objetos e detalhes.
2. **Como construir:** especificação de geometria, componentes, materiais, escala, pivôs, sockets, colisões, requisitos técnicos e integração.
3. **Quais variações:** variações estruturais, dimensionais, culturais/funcionais quando aprovadas, de riqueza, acabamento, material, uso e conservação; não aceitar simples recoloração como única variação quando a forma ou função deveria mudar.
4. **Como combinar:** regras de montagem, encaixes, dependências, espaço de circulação, acessibilidade, composição, compatibilidade e reutilização.
5. **Como aprovar:** checklist técnico e artístico, referências aprovadas, testes no ângulo real de jogo e critérios objetivos de conclusão.

**Variações obrigatórias:** prever níveis de construção/riqueza e condições de conservação adequados ao kit. Para casas, por exemplo: muito simples, humilde, comum, confortável, rica, reformada, envelhecida, abandonada e deteriorada. As variações podem afetar planta, dimensões, pavimentos, componentes, materiais, acabamento, mobiliário, decoração e integridade. Outros kits devem definir seus próprios eixos de variação, sem copiar mecanicamente a matriz da casa. Separar variação visual, variação funcional e estado de conservação.

**Biblioteca compartilhada e não duplicação:** cada item deve ser classificado como (a) exclusivo do kit, (b) compartilhado entre kits ou (c) variante derivada de um item mestre. Um objeto compartilhado (ex.: mesa, cadeira, barril, luminária, janela ou material) terá uma única identidade/catalogação principal; os kits consumidores apontam para seu ID e registram apenas requisitos de uso ou montagem específicos. Criar variante apenas quando houver diferença real de geometria, função, proporção ou acabamento que justifique identidade própria. Não copiar arquivos-fonte, malhas ou materiais para cada ambiente. Preservar compatibilidade e versionamento.

**Ficha obrigatória de cada elemento:** ID estável; nome; kit principal; conjunto/subconjunto; tipo; função; descrição; componentes; dimensões/unidade; pivô/origem; orientação/eixos; sockets e encaixes; materiais; requisitos de geometria/topologia; UV/texturas; colisores/bounds; interações e partes móveis; variantes; estados de conservação; ambientes compatíveis; dependências; ferramenta e versão; seed/parâmetros quando procedural; fonte editável e caminho final; licença/autoria; links e IDs das referências; estado de produção; prévias; testes; critérios de aprovação. Campos ainda desconhecidos ficam marcados como "A definir" — nunca inventar valores para preencher a ficha.

**Identificação:** usar IDs estáveis e legíveis no padrão `KIT-ZONA-TIPO-NNN`, por exemplo `CASA-COZ-MOB-001` para uma bancada de cozinha. Definir e manter uma tabela de códigos de zonas e tipos; não reutilizar IDs removidos. Para assets compartilhados, usar prefixo próprio da biblioteca compartilhada e referenciar o mesmo ID em todos os kits consumidores.

**Referências e direitos:** cada item ou família relevante deve apontar para referências visuais/técnicas aprovadas, com autor/fonte, URL, data de consulta, licença/condições de uso, observações do que será aproveitado e o que não será copiado. A referência orienta a produção; não autoriza copiar assets protegidos. Se não houver permissão para armazenar imagem, guardar link, metadados e análise textual. Separar claramente referência coletada, em análise, aprovada, rejeitada e arquivada.

**Estados de catálogo:** Não catalogado | Inventário em elaboração | Inventário revisado | Referências em pesquisa | Referências aprovadas | Pronto para produção | Em produção | Em revisão | Aprovado | Integrado | Bloqueado | Arquivado. Estado de documentação não prova que o modelo existe; estado de asset não prova integração no jogo.

**Estrutura documental proposta (criar incrementalmente após auditoria do repositório; não mover nem substituir arquivos existentes sem necessidade):**
```text
BIBLIOTECA_3D/
├── BIBLIOTECA_CENTRAL.md
├── KITS/
│   ├── CASA/       (CASA.md, ESTRUTURA.md, COZINHA.md, QUARTOS.md, SALA.md, BANHEIRO.md, DEPOSITO.md, AREA_EXTERNA.md...)
│   ├── CASTELO/
│   ├── MERCADO/
│   ├── JARDIM/
│   ├── VILA/
│   ├── FAZENDA/
│   ├── TAVERNA/
│   ├── OFICINA/
│   └── FLORESTA/
├── BIBLIOTECA_COMPARTILHADA/
│   ├── MOBILIARIO/
│   ├── UTENSILIOS/
│   ├── VEGETACAO/
│   ├── MATERIAIS/
│   ├── ILUMINACAO/
│   └── DECORACAO/
├── PADROES_DE_PRODUCAO/
│   ├── MODELAGEM_3D.md
│   ├── MATERIAIS_E_TEXTURAS.md
│   ├── ESCALA_E_PROPORCOES.md
│   ├── MODULARIDADE.md
│   ├── OTIMIZACAO.md
│   └── APROVACAO_DE_ASSETS.md
└── MODELOS_DE_DOCUMENTACAO/
    ├── FICHA_DE_ELEMENTO.md
    └── FICHA_DE_KIT.md
```

A estrutura acima é uma organização documental pretendida, não declaração de pastas já criadas. Um kit poderá ser dividido em arquivos por zona quando o volume justificar; manter um índice no arquivo principal do kit e links relativos válidos. Não criar centenas de arquivos vazios: criar documentos quando houver conteúdo útil e manter rastreabilidade.

**Checklist de conclusão de kit:** (1) todas as zonas funcionais e estruturais identificadas; (2) inventário de grandes, médios e pequenos elementos revisado; (3) dependências e elementos compartilhados mapeados; (4) variações e estados definidos; (5) fichas e IDs consistentes; (6) referências visuais/técnicas aprovadas e licenças verificadas; (7) especificações de produção suficientes para modelagem; (8) regras de montagem e compatibilidade descritas; (9) critérios de QA e integração definidos; (10) lacunas, itens adiados e justificativas registrados. Só marcar "Pronto para produção" quando os itens aplicáveis estiverem cumpridos ou explicitamente aceitos como pendência pelo proprietário.

**Regra para agentes:** antes de propor ou criar qualquer asset de ambiente, ler este contrato e o kit correspondente; procurar IDs e componentes existentes; declarar lacunas; propor novos elementos com ficha e dependências; não duplicar itens compartilhados; não alterar a direção visual nem inventar cânone cultural; registrar novos elementos e decisões no Markdown; atualizar estados somente com evidência. A Biblioteca Central é a referência principal de organização e planejamento. Referências externas aprovadas sustentam decisões visuais/técnicas, mas não substituem nem contradizem silenciosamente os padrões do projeto.


## 6. Envelhecimento procedural (ART-04)

Estado independente da geometria base: idade, qualidade de construção, integridade, exposição à chuva, umidade, cobertura vegetal, manutenção, ocupação, eventos. Estados iniciais: nova, envelhecida, abandonada; ruína é extensão prevista. Evoluir com o relógio e eventos do mundo, não tempo de sessão; manutenção de NPC pode recuperar conservação. Separar desgaste cosmético (sujeira, descoloração, musgo, fissuras superficiais) de dano estrutural (telhas ausentes, vigas quebradas, colapso), com alterações de colisão/navegação só quando de fato necessárias. Transições graduais, variações por material e seed, persistência entre setores e saves. Evitar três modelos completos exclusivos quando máscaras e módulos substituíveis resolverem. Testar uma mesma residência nos três estados com identidade preservada.

## 7. Pipeline de geração e aprovação (ART-05)

1. Ler este documento; selecionar referência legal e estabelecer silhueta, função, escala, estilo e critérios visuais.
2. Planejar componentes, reutilizar biblioteca, criar geometria paramétrica via Sculta ou alternativa apropriada (não forçar Sculta para anatomia orgânica).
3. Validar encaixes, normais, malhas, pivôs e UV; usar bevels, variações e detalhes controlados, não apenas caixas/cilindros com cores sólidas.
4. Exportar GLB intermediário; aplicar materiais ricos, texturas, relevo, bake e rig em ferramenta adequada. Preservar fontes e licenças.
5. Gerar colisores separados e metadados; rig/skin e animações quando pertinentes. Derivar LOD conforme necessidade, preservar mestre.
6. Renderizar prévias frontal/lateral/superior e no ângulo real de jogo a 45°, com escala humana e iluminação coerente. Integrar em uma cena de teste Godot, não só render isolado.
7. Revisar visualmente contra referência: silhueta, leitura na câmera, proporções, qualidade de materiais, sombras, detalhes, naturalidade e consistência. Comparar com assets aprovados; se parecer maquete mecânica/plástico ou recorte colado, iterar.
8. Testar importação, colisões, acessibilidade, animações, estados e save/load; registrar limitações. Não aprovar em massa sem validação artística do proprietário.
9. Piloto obrigatório antes de substituição ampla: casa modular (10 variações e 3 estados), muralha com torre e portão, fonte de pedra com água dinâmica. Água deve usar o sistema compartilhado do jogo, não água estática azul. Aprovação do piloto antes de expandir a biblioteca.

## 8. Personagens, raças, classes, magia e combate — fase posterior

**Fora do escopo de desenvolvimento atual.** A prioridade aprovada é construir primeiro o mundo e seus sistemas ambientais, geográficos, arquitetônicos e de simulação. Personagens, raças, classes, magia, combate e produção definitiva de fauna/creaturas ficam adiados até a conclusão das etapas do mundo ou nova autorização. Manter apenas placeholders indispensáveis para testes de escala, colisão, navegação e interação.

| ID | Intenção de projeto | Estado inicial neste documento |
|---|---|---|
| CHAR-01 | Jogador, NPCs e fauna com anatomia coerente, rigs, ossos, movimento natural e oito direções; biblioteca compartilhada de animações, retarget por espécie quando viável. | A auditar |
| CHAR-02 | Humanos, orcs e elfos como raças previstas; povos, cultura, morfologia, roupas, relações, arquitetura e história próprias, sem duplicar toda a lógica social. | A auditar |
| CHAR-03 | Classes e profissões configuráveis; lenhador, artesão, agricultor etc.; classes de combate a definir com proprietário. | A auditar |
| CHAR-04 | Magia cristalpunk, sistema extensível de custos, alcance, alvo, efeitos, tempo de conjuração, cooldown, contra-jogo e VFX. Escolas e feitiços ainda a definir; não inventar cânone. | Planejado |
| COM-01 | Combate Soulslike em movimento: esquivas, stamina, ataques leves/pesados, combos de soco/chute, espadas, escudos, bloqueio, parry, recuperação, hitboxes/hurtboxes sincronizadas. Não exigir que todos fiquem parados para atacar. | A auditar |
| CHAR-05 | Caminhar, correr, sentar, pular, cair, tropeçar, se jogar, nadar, mergulhar, pescar, carregar, brigar, interagir, poses de início/transição/fim; animações direcionais, não simples rotação de sprite quando inadequada. | A auditar |

Modelo de registro para cada raça/classe/magia/espécie nova: ID; nome; status de aprovação; identidade/lore; função; regras e atributos; aparência e materiais; rig e animações; IA/comportamento; interações com outros sistemas; efeitos persistentes; dependências; critérios de aceitação; evidência da implementação. Adicionar subentradas aqui quando aprovadas. Não criar sistemas separados e incompatíveis para cada raça.

## 9. Continente vivo e arquitetura de sistemas

| ID | Requisito | Estado inicial |
|---|---|---|
| WORLD-01 | Setores, regiões, biomas, povos independentes, assentamentos e simulação fora da área visível. | A auditar |
| WORLD-02 | Dia/noite, estações, chuva, vento compartilhado, água, enchentes e efeitos físicos; acelerar tempo deve avançar os sistemas coerentemente. | A auditar |
| WORLD-03 | Coerência de assentamento: praça/mercado como centro social no chão mais plano, anel público ao redor, casas com frente para rua/viela/praça ligada (teste porta→praça contínuo), hierarquia de ruas legível por material, construções só em prateleiras (terraço/contenção onde apertado), cerca/parapeito em toda borda de queda perto de casa/praça/caminho, subidas em zigue-zague/rampa/escada seguindo o contorno (nunca reta morro abaixo), rotas externas por custo de declive com zigue-zagues, movimento de NPC/jogador respeita declive (íngreme retarda, penhasco bloqueia, cercas bloqueiam). Layout determinístico por seed; saves antigos carregam e casas inviáveis realocam preservando identidade. | Validado por testes (A5.1, 2026-12-13: settlement_smoke 0 failures + suíte completa verde; julgamento visual do proprietário pendente) |
| ECO-01 | Flora nasce, cresce, reproduz, envelhece e morre; árvores caem com troncos/galhos, folhas, tempestades e decomposição; grama reage a vento e passagem. | A auditar |
| ECO-02 | Fauna com alimentação, reprodução, ciclo de vida, predadores/presas, felinos e monstros, populações por bioma. | A auditar |
| NPC-01 | NPCs nascem, crescem, aprendem, trabalham, amam, casam, têm família, brigam, envelhecem e morrem; vida autônoma e decisões baseadas em necessidades. | A auditar |
| NPC-02 | Memória global compartilhada entre raças, registros pessoais, relevância/decaimento, memórias marcantes duradouras, afinidade, confiança, personalidade intro/extro e transmissão social. | A auditar |
| NPC-03 | Diálogo emergente NPC↔NPC e jogador, perguntas/respostas, balões e contexto; evitar falas fixas desconectadas, conversas indiscriminadas e vazamento de conhecimento. | A auditar |
| ECON-01 | Economia, ofícios, estoques, transporte, construção, propriedade, comércio, manutenção e eventos entre regiões. | A auditar |
| PLAY-01 | Menu, HUD top-down de sobrevivência, inventário, mapa, exploração, história, progressão, controles desktop/mobile e acessibilidade. | A auditar |
| SAVE-01 | Persistência versionada de mundo, NPCs, memórias, casas, economia, vegetação, fauna, eventos e relógio; migração e backups. | A auditar |

Arquitetura: scripts/sistemas separados com interfaces claras, recursos/data-driven compartilhados e IDs estáveis. Uma base de vento, tempo, água, memória, física e eventos; não criar cópias divergentes. Simulação perto do jogador detalhada, setores distantes em resolução temporal menor/estado informativo, sem congelar ciclos de vida. Eventos globais raros (guerra, incêndio, enchente) devem propagar consequências. Reconciliação determinística de estado ao ativar setor. Separar apresentação de simulação, evitar dependência de frame rate. Planejar hibernação, agendamento e processamento em lotes, sem sacrificar comportamento essencial.

## 10. Auditoria obrigatória e acompanhamento

A cada pedido de auditoria, comparar TODOS os requisitos aplicáveis deste documento com a main atual (commit identificado). Leia arquivos e suas chamadas/cenas, não só README. Verifique integração, assets, dados, testes e execução quando possível. Use estados: Não iniciado | Parcial | Implementado não validado | Validado | Bloqueado | A auditar. Status de intenção "Planejado" não comprova ausência de código. Uma função, script, screenshot ou import bem-sucedido não prova jogabilidade. Não atribuir percentual sem critério; se necessário, calcular por requisitos verificáveis e publicar denominador.

Formato mínimo de relatório:
| ID | Requisito | Evidência (arquivo, símbolo, commit, teste) | Estado | Lacuna/risco | Próxima ação |
|---|---|---|---|---|---|

Separar evidência estática de teste executado; incluir versão Godot, cenário, comandos e resultados quando disponíveis. Testar parser/import, cena principal, comportamento, regressões, saves e performance relevante. Se Godot não estiver disponível, declarar e fornecer procedimento reproduzível. Classificar novos problemas em críticos (impedem jogo/perda de dados), alta, média, baixa ou estrutural; não inventar contagens. Atualizar registro abaixo apenas com evidência. A auditoria deste documento em si não autoriza reescrever código.

### Registro inicial de evidências (2026-12-12)

- Confirmado por leitura da main: project.godot declara Godot 4.7, GL Compatibility, TitleMenu.tscn como cena principal e ações de combate, exploração e doma/montaria. Isso não prova que os sistemas funcionam. Blob c5b3c889ad78457d04263bce64c1af05af1e7189.
- README descreve terreno 1024 × 1024 m, relógio, água, grama, árvores, sandbox social, economia, memória, saves e outras funcionalidades, mas contém seções de épocas diferentes; não é inventário confiável de status atual sem inspeção. Blob 54fb5528b75a89e1c81d32283db69734b64471f3.
- Nenhuma execução Godot ou integração dos motores externos foi realizada ao criar esta constituição. Todos os estados de implementação acima aguardam auditoria de código e testes.

## 11. Ordem proposta de implementação da linha de assets

A1. Auditar assets atuais, referências, importação, versões Blender/Godot e compatibilidade dos agentes; selecionar skills públicas necessárias e fixar identidade visual e contrato modular.
A2. Instalar seletivamente e validar as skills públicas escolhidas; montar pipeline reproduzível e testar Sculta → acabamento no Blender → GLB → Godot com um módulo. Validar ferramentas e MCP complementar individualmente.
A3. Criar a documentação Markdown da Biblioteca Central 3D e dos kits por ambiente (ART-09); inventariar conjuntos, subconjuntos, componentes, variações, dependências e elementos compartilhados antes da produção. Criar catálogo de assets e materiais mestres (ART-02/03/06).
A4. Pesquisar e aprovar referências para o primeiro kit; completar especificações e iniciar piloto modular de residência somente após checklist de prontidão. Gerador de residência: dez variações reais, pavimentos e terreno.
A5. Envelhecimento procedural, estados e persistência.
A6. Pilotos finais de casa, muralha e fonte; testar em cena e obter aprovação visual.
A7. Expandir biblioteca de mobiliário e cenário, vegetação com RootCause, famílias de construções, povos e biomas (ART-06/07/08); substituir assets antigos gradualmente.
A8. Expandir pipeline para personagens, fauna, equipamentos e animações; integração com sistemas existentes.
A9. Perfis gráficos e otimização com medição, sem destruir os assets mestres. Continuar auditoria de sistemas em paralelo quando autorizado.

Próxima etapa recomendada: A1. Não interpretar esta ordem como autorização para alterar toda a main de uma vez. Quando concluir uma etapa, registrar evidência, falhas novas, próxima etapa e dependências.

## 12. Histórico de decisões e expansão

| Data | ID | Decisão |
|---|---|---|
| 2026-12-12 | VIS-01/02 | Documento central para qualquer IA; qualidade e visão primeiro, escalabilidade depois. |
| 2026-12-12 | ART-01/02 | Sculta para geometria; complementos e materiais compartilhados; ferramentas candidatas dependem de validação. |
| 2026-12-12 | ART-03/04 | Arquitetura modular procedural como prioridade, dez casas distintas com peças comuns; envelhecimento nova/envelhecida/abandonada. |
| 2026-12-12 | ART-05 | Pilotos casa, muralha e fonte; aprovação artística e técnica antes de expansão. |
| 2026-12-12 | ART-01/06/07/08 | Adoção do conjunto Sculta, Hullyeah, BoneDry, Jolteon, RootCause e Goal Planner para assets 3D; ampliar biblioteca central com árvores, flora, móveis, módulos e cenários reutilizáveis. Integração ainda a validar. |
| 2026-12-12 | AI-01 | Decisão de não criar skills próprias; selecionar skills públicas populares do Awesome GameDev Agent Skills, EL4CTEO Blender Skills e arjun988 Blender Skills, com MCP for Blender opcional. Instalação e compatibilidade pendentes. |
| 2026-12-13 | ART-09 | Biblioteca 3D organizada por kits completos de ambientes (casa, castelo, mercado, jardim, vila, fazenda, taverna, oficina e floresta), com inventário profundo, fichas por elemento, variações estruturais/funcionais/visuais, estados, IDs estáveis, referências aprovadas, regras de montagem e reutilização sem duplicação. Documentação Markdown é pré-requisito para produção em cada área. |
| 2026-12-12 | VIS-03 | Ordem de desenvolvimento: mundo, geografia, natureza, arquitetura, mobiliário e simulação primeiro; personagens, raças, classes, magia e combate adiados. |
| 2026-12-13 | VIS-01 | Emenda de direção de arte após julgamento do piloto A4: visual anime-forward (toon/cel, paleta saturada, albedo pintado), detalhe modelado permanece; contorno desligado por padrão (só props duros, se aprovado). Evidência: etapa A4.1, docs/biblioteca-3d/04-direcao-arte-anime.md. |
| 2026-12-13 | WORLD-03 | Coerência de assentamento após crítica do proprietário à captura da A5 (vila em borda de penhasco, ruas retas morro abaixo, frentes sem rua): praça/mercado no centro plano, frentes ligadas, ruas e rotas por declive com zigue-zagues, cercas em bordas de queda, princípios de layout de mapas RPG de referência (Patreon) como inspiração de layout. Evidência: etapa A5.1. |

Para nova decisão: acrescentar data, ID, decisão aprovada e seção afetada; preservar o histórico. Para novo requisito, adicionar critérios verificáveis e status inicial. Este arquivo deve evoluir junto com o jogo.
