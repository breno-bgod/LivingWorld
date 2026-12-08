# Contornos em espaço de tela

Adaptação do conceito do shader fornecido pelo usuário para Godot 4.3+ com GL Compatibility. O buffer de normais/rugosidade só está disponível no Forward+, portanto a implementação usa exclusivamente o buffer de profundidade. O quad de tela inteira é criado por código como filho da câmera principal, sem escrever profundidade ou renderizar na câmera de reflexos. Reconstrução de Z em NDC OpenGL [-1,1] e posicionamento de quad em reverse-Z.

Modo leve: uma leitura central e quatro vizinhos (5 amostras). Detalhado: acrescenta quatro diagonais (9 amostras). Sem cópia da textura de cor; traços escuros com transparência. O filtro de segunda diferença reduz contornos falsos em planos inclinados. A espessura de 1–4 pixels e a intensidade são configuráveis. A neblina reduz os traços distantes. O efeito é desativado no mapa geral.

Desligado por padrão para manter o desempenho inicial do projeto. Ativar no menu e comparar o FPS no mesmo lugar. O contorno detecta descontinuidades de profundidade e curvatura; não detecta todas as mudanças de material ou normais. Água transparente e outros materiais sem escrita de profundidade podem não receber contorno ou apresentar artefatos. Não é antialiasing nem uma otimização de FPS. Não foi executado no Godot durante esta atualização.

Referência técnica: https://docs.godotengine.org/en/4.3/tutorials/shaders/advanced_postprocessing.html
