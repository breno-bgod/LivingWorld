# Madeira ilustrada — protótipo local

Instalação: extraia LivingWorld_madeira_local.zip na pasta que contém project.godot. O pacote adiciona 33 PNGs em assets/vegetation_local/, mesma pasta opcional da vegetação anterior. Não substitua a pasta completa. Os sprites são de referências enviadas pelo usuário, com licença não verificada; ficam fora do Git e não devem ser redistribuídos sem autorização.

- 12 toras caídas, 7 galhos, 7 tocos, 3 troncos mortos e 4 pilhas de madeira. O tronco morto alto 02 é utilizado no jogo; outros dois ficam disponíveis como alternativas.
- Árvores em pé e em queda conservam geometria anterior. Após a queda, a representação ilustrada é alinhada à projeção da direção da queda. Colisores, estados, coleta de duas madeiras e envelhecimento continuam intactos.
- Tocos ilustrados no corte; restos decorativos de galhos após coleta ou morte, também associados ao contador de galhos quebrados quando existe. Não criam itens ou novos eventos de quebra.
- Toras flutuantes mantêm correnteza, flutuação e coleta. Depósito usa pilhas ilustradas quando há estoque suficiente. Transporte pelos NPCs mantém a geometria 3D original.
- Texturas ausentes mantêm a geometria original. Cards usam materiais e malhas compartilhados, recorte alfa e a direção fixa da câmera; a geometria física não é rotacionada para ajustar a pintura.
- Limites: artes de perspectiva fixa, sombras já pintadas e resolução das imagens de origem podem exigir ajuste. Não foi executado Godot nesta alteração.
