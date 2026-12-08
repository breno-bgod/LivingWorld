# Ecossistema aquático e hidrologia — etapa 3

## Ecologia
Quatro espécies representativas (lambari, traíra, sardinha, robalo), agrupadas em estoques regionais de 16 m. Habitat por profundidade e salinidade aproximada; capacidade de suporte, reprodução dependente de densidade, mortalidade por temperatura/oxigênio/turbidez, predação e migração para regiões adjacentes. A ecologia usa quantidades fracionárias esperadas, não agentes individuais. Os índices de qualidade/oxigênio não são concentrações químicas. O MultiMesh de até 64 peixes é representação local, não identidade individual. Peixes em água profunda podem ficar pouco visíveis devido à opacidade da água.

Pesca do jogador consulta a população real da célula; pode falhar e remove uma unidade do estoque ao fisgar. O pescador comunitário procura uma margem próxima por busca local, trabalha durante o dia, evita capturar abaixo de um limite de estoque e acrescenta comida. Sem navegação global, pode não chegar à margem. Doação de peixes da mochila alimenta a comunidade.

A atualização dos habitats após mudanças hídricas é dividida em duas linhas da grade por passo físico, evitando recalcular toda a área em um único frame. A revisão pode ficar ligeiramente atrasada enquanto o nível muda.

## Erosão e sedimentos
Transporte conservativo aproximado de material entre vértices vizinhos do leito fluvial submerso. Declive, chuva e tempestade determinam a capacidade de erosão. Deformações limitadas a ±0,65 m, aplicadas em lotes de pelo menos 0,055 m e intervalo mínimo de 18 segundos reais. Se um leito modificado secar, o lote é adiado. A turbidez altera a absorção e a cor da água. Não é transporte de partículas individuais, erosão de falésias ou formação geomorfológica completa; a quantidade acumulada usa volume equivalente na grade regular.

## Hidrodinâmica
Correnteza aumenta com a inclinação da superfície do rio; troncos possuem inércia horizontal, contato aproximado com o jogador e flutuação vertical amortecida. O jogador em movimento produz ondulações locais na água. A água continua usando níveis prescritos por hidrologia, sem solução Navier–Stokes, pressão 3D, conservação de volume de fluido em toda a malha ou colisões de corpos rígidos. Reflexos e cascatas continuam experimentais/simplificados da etapa anterior.

Menu: Cardumes visíveis desativa apenas a renderização, Erosão do leito desativa novos transportes/aplicação, Doar peixes à comunidade transfere capturas. HUD apresenta população aproximada, capturas, turbidez e oxigênio. Testar pesca repetida, tempestade, seca e passagem dos dias, movimento de troncos e opções gráficas. Não houve execução no Godot; validar importação, shaders e FPS antes de considerar concluída a versão jogável.
