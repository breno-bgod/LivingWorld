# Living World — Godot | migração inicial da versão HTML 0.17

Projeto nativo Godot 4.3 ou posterior, GDScript, renderizador Compatibility. Não utiliza imagens, modelos, sprites, plugins nem bibliotecas externas. A versão HTML original permanece em `reference/` para comparação e continuidade; não é utilizada na execução do projeto.

## Abrir
1. Extraia o ZIP inteiro.
2. No Godot 4, clique em Importar, selecione `project.godot` na pasta `LivingWorld_Godot` e abra o projeto.
3. Use F6 na Main.tscn ou F5 para executar a cena principal.
4. WASD ou setas, Shift para correr, C para cortar, E para coletar, F para pescar, I/Esc para abrir/fechar menu. No celular: analógico, Correr, Cortar, Coletar, Pescar e engrenagem. Menu: pausa, escala temporal, zoom, clima e visita ao lago. A exportação Android e Web requer os templates e configurações da sua instalação do Godot; não foi gerado APK.

## Organização
- `world.gd`: integração, relógio (24 min/dia; 360 dias/ano), câmera ortográfica, controles, inventário básico, HUD e MultiMesh da grama.
- `terrain.gd`: ruído determinístico e terreno 1024 x 1024 m, malha 96 x 96, classificação de biomas, lago e canal aproximado, variação do nível, malha de água recortada pela profundidade. A geometria da água é reconstruída por limiar, não em cada frame.
- `geometry.gd`: primitivas, cilindros orientados, materiais compartilhados, casas simples.
- `actor.gd`: personagem articulado, oito orientações, caminhada/corrida, ações e máscara de colisão do jogador.
- `trees.gd`: registros de árvores, renderização próxima, saúde/idade/estações, queda orientada, colisores de cápsula no tronco e galhos, vegetação diversa local, decomposição simplificada.
- `society.gd`: 13 moradores iniciais, dados pessoais, famílias, afinidade, gestação, envelhecimento, falecimento, rotinas de lenhadores e moradores, estoques e necessidades diárias simplificadas.
- `grass.gdshader`, `water.gdshader`: efeitos procedurais sem imagens. Grama com vento e reação ao jogador, água com transparência por profundidade, ondas, aproximação de Fresnel, espuma e cáusticas.

## Escopo da conversão (não é paridade integral)
| Sistema na versão 0.17 | Estado no port |
|---|---|
| Terreno, clima, relógio, estações | Código nativo presente; algoritmo de ruído portado, regime climático simplificado |
| Rio/lago e inundação | Canal e lago aproximados, variação de nível; sem algoritmo original de rota de drenagem, cachoeiras, correnteza física, vegetação aquática completa |
| Água | Shader nativo simplificado; não inclui refração de cena nem reflexos planares da versão HTML |
| Grama | MultiMesh local; reação instantânea ao jogador; rastros persistentes e reação aos NPCs não portados |
| Árvores | Geometria, saúde, crescimento, morte, queda orientada e colisores nativos; sem balanço da copa, quebra/remoção individual de galhos, física de contato completa ou partículas de folhas |
| Lenhadores | Procura, corte, processamento agregado; sem toras físicas, transporte, depósitos ou construção progressiva original |
| Sociedade | Estrutura inicial e ciclos simplificados; economia, propriedades, migração, memória, educação, medicina e cultura não reproduzem integralmente a simulação HTML |
| Jogador | Oito direções relativas à câmera, compensação de inclinação, corrida e três ações; pesca/coleta simplificadas; sem ferramentas detalhadas de pesca, fruta de árvore ou inventário avançado |
| Interface | Menu, analógico e aviso retrato; sem minimapa e painel social completo |
| Persistência | Sem importação de saves HTML ou save automático |
| Fauna | Ainda não implementada (também ausente do HTML de referência) |

## Validação
O projeto foi criado e conferido estruturalmente (arquivos e referências). Não foi possível executar o Godot: o ambiente não disponibiliza o editor/binário nem um compilador GDScript. Portanto, compilação, shaders, colisões, controles, desempenho e exportações precisam de teste real antes de considerar o port jogável. As metas de desempenho não são garantias. Evite substituir a versão HTML de referência até validar.

### Checklist para primeira execução
- F5: verificar Output e Debugger (erros de parser ou shader).
- Câmera: direita/esquerda horizontais, diagonais, caminhada e corrida.
- Cortar uma árvore: testar a direção, queda e bloqueio do tronco.
- Visitar lago: verificar partes rasas, natação aproximada e ondas; testar seca e chuva.
- Testar escala temporal, pausa, mudança de estação e rotinas de lenhadores.
- Testar menu, joystick, mudança retrato/paisagem em Android; verificar GPU e FPS.

## Licença da adaptação da grama
Grass Wind Shader — MIT License, Copyright (c) 2026 gennai (https://gennai.itch.io). Texto da licença preservado em `LICENSE_grass.txt`. O HTML original conserva seus créditos e os trechos que serviram de referência.

## Sandbox social

Pressione **V** ou use o botão **Vila**. Perto de um morador, você pode conversar e ver o que ele lembra. Perto de uma casa, pode comprar por **24 moedas**, escolher onde morar ou alugar a uma família disponível. Você começa com 30 moedas. Encomende uma casa em terreno seco e livre. A equipe precisa receber **4 tábuas** da serraria para concluir a obra. Em um lote inclinado, a equipe coloca uma fundação plana acima do solo e monta a escada até a entrada. Acompanhe o canteiro e os quatro responsáveis pelo painel do jogo. A casa fica disponível para morar ou alugar depois da conclusão.

Corte uma árvore com **C**, espere a queda e use **E** perto do tronco para recolher a madeira. Os lenhadores também recolhem troncos e carregam as peças até o depósito. O material entra no estoque da vila quando chega ao depósito. Entregue toras pelo painel **Vila** junto ao depósito. A vila paga até 4 moedas por tora, conforme o saldo do tesouro. Ajuda e ameaças presenciadas podem virar assunto entre os moradores. A confiança, a satisfação e a educação influenciam a liderança. Desempregados podem receber uma oferta para trabalhar na produção de alimentos.

Converse em dias diferentes para criar confiança. Encontros podem formar um casal, e uma casa familiar permite adoção. A opção **Descansar até amanhã** na sua casa avança o calendário da vila. O painel também registra os pontos do mapa que você descobriu. O estado do sandbox dura a sessão de jogo.

## Ecossistema procedural

Use **E** perto de uma planta com fruta visível. O morango silvestre amadurece na primavera, a amora no verão e o araçá no outono. Os frutos colhidos voltam depois de alguns dias se ainda estiverem na estação. Há plantas frutíferas ao redor da vila e em áreas silvestres. No painel **Vila**, você pode entregar as frutas para aumentar o estoque de comida.

- `weather_cycle.gd` cuida das estações, da chuva e da umidade. `sky_cycle.gd` calcula luz, céu e fase lunar a partir do relógio.
- `wind_field.gd` fornece o mesmo vento à grama e às copas. `ground_cover.gd` controla os tufos e o rastro do jogador. `flora.gd` cuida das plantas por bioma e da colheita, enquanto `trees.gd` cuida da floresta.
- `water_motion.gd` define os perfis de mar, rio e lago e envia os parâmetros das ondas ao shader compartilhado `water_surface.gdshaderinc`. Personagens e objetos flutuantes consultam o mesmo modelo de movimento da água.

## Salvar e continuar

Abra **Menu → Salvar partida** antes de fechar o jogo. Ao voltar, use **Menu → Carregar partida**. Há um slot local. Cada gravação válida mantém o save anterior como cópia de segurança. Se o arquivo principal falhar na leitura, o jogo tenta a cópia e avisa quando a recuperação ocorre.

O save inclui relógio, posição, mochila, clima, moradores, memórias, propriedades, obras, árvores, colheitas e populações de peixes. Os arquivos ficam em `user://` no Godot e não são publicados junto do projeto no GitHub.


## Economia física

- **Depósito → serraria → obra.** O lenhador descarrega as toras no depósito. Um serrador leva uma tora de cada vez à bancada e corta duas tábuas. O transportador pega uma tábua por viagem. A obra espera pelo material e mostra quanto já recebeu.
- **Horta → celeiro.** A produção varia com a chuva e com o número de agricultores. As caixas da horta e os peixes capturados por moradores só viram comida da vila quando chegam ao celeiro. Você também pode doar frutas e peixes pelo painel **Vila**, junto ao celeiro.
- **Estoques e save.** As pilhas representam o que está armazenado e as placas mostram as quantidades. O save guarda estoques, cargas e serragem em andamento. Obras pagas em saves anteriores recebem crédito pelas tábuas ainda pendentes.

## Memória e decisões dos moradores

Abra **V** perto de um morador para ver a decisão atual, o motivo, a fome, a energia e as lembranças recentes. Testemunhas lembram do que viram. A notícia pode passar a outro morador quando os dois se encontram, e quem ouviu o relato reage com menos intensidade. Depois de uma ameaça, um morador pode se afastar ou recusar uma proposta. Depois de testemunhar ajuda, pode procurar o jogador para agradecer.

Os moradores reavaliam o que fazer periodicamente. Trabalho, entregas, refeições, descanso, visitas à família e abrigo disputam a prioridade conforme as necessidades e o que está acontecendo. Um morador que escapa de uma enchente se lembra dela e procura abrigo antes de retomar a rotina. Memórias e relações acompanham a partida salva.

## Agricultura, famílias, conselho e regiões

- **Horta e conservas.** Abra **V** junto à horta para escolher o próximo plantio entre as espécies da estação. Agricultores e chuva influenciam o crescimento. A comida fresca guardada acima da reserva mínima pode estragar. No celeiro, use 1 sal da mochila para preservar 4 porções. A vila come as conservas quando a comida fresca acaba.
- **Obras e ofícios.** Moradores ganham prática no serviço que executam. A equipe influencia a qualidade da casa e sua resistência à água. Jovens podem aprender com os pais e, ao atingir a idade de trabalhar, seguir o ofício.
- **Famílias e imóveis.** Casas registram proprietário, inquilino e aluguel. O jogador pode cobrar 0, 2 ou 4 moedas por dia. Quando um proprietário morre, o imóvel e as economias passam ao par sobrevivente ou a um filho.
- **Conselho.** Proponha uma prioridade em **V**, perto da vila. Os adultos votam no dia seguinte conforme as necessidades da vila e a confiança no jogador. Conservação usa sal do celeiro. A prioridade de moradias reserva tábuas e torna o reparo mais eficiente.
- **Posto da Salina.** Siga a trilha indicada em **V** e as estacas do mapa. No posto, compre sal ou venda uma tora. O saldo e as mercadorias são limitados e a descoberta fica registrada no save.
