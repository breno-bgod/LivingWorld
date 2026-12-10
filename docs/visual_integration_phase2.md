# Integração visual — segunda etapa

- Nivelamento local em células subdivididas (8 por lado) apenas nas áreas de lotes secos. A altura lógica, malha e recorte da água compartilham as mesmas amostras. Lotes são persistidos nos saves; saves antigos tentam preparar o lote na mesma coordenada X/Z, com limites para não modificar margens e canais. Lotes demasiado inclinados ou próximos de outros continuam usando a fundação anterior. Não há garantia de nivelamento de todo lote.
- Limpeza de bordas em CPU, com cache por conteúdo em user:// e texturas com mipmaps. Os 190 arquivos fonte permanecem no Git; o tratamento aplica-se a cada textura solicitada, não exige instalador. A primeira leitura de cada sprite tem custo de processamento; as próximas usam cache. Shader deixa de fazer quatro leituras extras por fragmento.
- Escala comum em metros (adulto, portas, edifícios, tocos e props); imagens mantêm proporção, não há reconstrução exata da perspectiva.
- Textura procedural de casca aplicada aos troncos e galhos, sombra da copa reduzida por distância.
- Mercado, padaria e doca revistos com âncora global, volumes simplificados, colisões e escalas. Doca ainda demonstrativa em terra, não é porto funcional. Outros kits permanecem disponíveis no catálogo.
- Streaming do distrito limitado por distância com histerese, texturas carregadas sob demanda. Medição de FPS na máquina do usuário ainda necessária.
- Mesma pasta do projeto; nenhum ajuste em project.godot. Rodar testes de integração e abrir o mundo antes de aceitar a versão.
