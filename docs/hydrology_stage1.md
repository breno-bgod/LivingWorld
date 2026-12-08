# Hidrologia dinâmica — etapa 1

- Maré semidiurna simplificada (dois ciclos por dia do jogo), amplitude modulada em 28 dias simulados. O efeito costeiro é ponderado pelo fator hidrológico existente, não por conectividade oceânica real.
- A chuva visual alimenta o nível interior e a temperatura controla evaporação. O nível aplicado ao terreno, recorte da água e profundidade de jogo é atualizado em passos de cerca de 0,16 m, com intervalo mínimo de dois segundos reais entre reconstruções. O HUD mostra os desvios em metros.
- A correnteza aproxima a tangente do rio; ondas oceânicas provocam deslocamento horizontal oscilatório. O jogador em água profunda recebe pequena flutuação vertical baseada nas ondas. Não é hidrodinâmica de corpos rígidos.
- Habitantes em água crescente tentam alcançar terreno localmente menos profundo, inclusive quando não renderizados. Não há planejamento global de evacuação; casas ainda não sofrem danos. Árvores já possuem penalidade diária por inundação e a grama terrestre é recalculada após mudanças no nível.
- Vegetação aquática procedural em áreas rasas, até 420 instâncias locais, com variações de altura/cor e balanço. Sem ecologia individual, floração ou reprodução.
- Controles no menu para maré, correnteza/flutuação e vegetação. A desativação de marés converge para nível zero na próxima reconstrução; desligar a correnteza afeta o jogador, não o nível.
- Ainda pendentes: cachoeiras com desnível de terreno, reflexos reais da cena, objetos flutuantes e forças hidrodinâmicas completas, evacuação global e danos por enchente.

Teste manual: Visitar costa, alternar Marés, avançar o relógio e observar a linha da água. Visitar lago, caminhar até a água, alternar Correnteza e flutuação e Vegetação aquática. Testar chuva longa e seca; observar NPCs nas áreas alagadas. Compilação e desempenho ainda não validados no Godot.
