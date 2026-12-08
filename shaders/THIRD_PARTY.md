# Efeitos de ambiente do LivingWorld

O menu do jogo tem a opção **Clima e fauna visuais**. Ela controla precipitação, neve no solo, sombras de nuvens, vaga-lumes e bruma baixa. A fogueira e a tocha seguem a configuração das luzes locais. Os efeitos usam geometria e materiais procedurais, sem imagens ou texturas baixadas.

| Efeito | Aplicação | Fonte e licença |
| --- | --- | --- |
| Vaga-lumes | Vila e margem do lago em noites quentes com pouca chuva | [Fireflies Shader](https://godotshaders.com/shader/fireflies-shader-blinking-lights-no-particles/), gennai, MIT |
| Chamas | Fogueira e tocha do jogador | [Torch Flame Shader](https://godotshaders.com/shader/torch-flame-shader-fire-on-one-quad/), gennai, MIT |
| Fumaça e brasas | Acima da fogueira quando está acesa | [Smoke Shader](https://godotshaders.com/shader/smoke-shader-rising-column-on-one-quad/), gennai, MIT |
| Bruma baixa | Área limitada na margem do lago de manhã cedo ou com chuva. Adaptada para câmera ortográfica e oito passos de amostragem | [Ground Fog Shader](https://godotshaders.com/shader/ground-fog-shader-drifting-low-mist-no-fog-volumes/), gennai, MIT |
| Chuva e neve | Duas camadas de precipitação visual com velocidade e inclinação ligadas ao clima. A adaptação amostra uma coluna por camada | [Simple Rain/Snow Shader](https://godotshaders.com/shader/simple-rain-snow-shader/), mo32167, CC0 1.0 |
| Sombras de nuvens | Manchas móveis de luz no terreno, ancoradas em coordenadas do mundo | [Animated Grassy Wind or Cloud Shadow](https://godotshaders.com/shader/animated-grassy-wind-or-cloud-shadow-pixel-patches-overlay/), thatisuday, CC0 1.0 |
| Neve no chão | Cobertura visual gradual em terreno exposto, usando a inclinação da malha | [Snow Covered Surface](https://godotshaders.com/shader/snow-covered-surface/), rrh, CC0 1.0 |

O texto MIT dos shaders de gennai está em [LICENSE_grass.txt](../LICENSE_grass.txt). O código CC0 está disponível sob a [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/).
