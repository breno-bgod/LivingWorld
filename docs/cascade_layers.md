# Cascata — água em camadas

Adaptação espacial independente da técnica apresentada no shader CanvasItem enviado pelo usuário. O material 3D usa ruído de valor procedural com três camadas móveis em sentidos laterais diferentes, gradiente de cor, dois níveis de clareamento, espuma por limiar e transparência irregular com suavização de bordas. Não usa texturas, sprites, captura da tela nem máscaras pintadas.

O comprimento real aproximado da faixa de água e sua largura controlam a escala do ruído. UV2 carrega profundidade e inclinação locais: água rasa junto ao leito e desníveis acentuados acrescentam espuma; o início e a base da faixa também recebem espuma. Triângulos são recortados contra a profundidade, em vez de descartar células inteiras. A faixa continua sobre o trecho de rio já existente, não simula queda livre vertical. A água abaixo aparece nos espaços transparentes.

O modo Água: leve usa uma camada de ruído; equilibrado usa três; detalhado acrescenta ruído fino. A intensidade acompanha o nível interior e a tempestade; a iluminação acompanha o sol. A quantidade de respingos varia com qualidade e fluxo, até o limite existente de 28, com culling por distância. Não há simulação volumétrica, colisão individual das gotas nem refratação real da cena. A espuma de contato é estimada pela profundidade e declive, não por uma máscara de pedras pintada.

Teste: Menu > Visitar cachoeira, alternar as três qualidades de água, Chuva/Tempestade e Seca, observar bordas e base. Verificar dia/noite e queda de FPS. Código publicado sem execução no Godot; compilação e aparência ainda precisam ser verificadas.
