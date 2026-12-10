# Olime Road — Mass Simulation Architecture, etapa 01
- Projeto e save existentes preservados. Nenhum asset removido.
- Telemetria CPU limitada a 120 passos físicos por canal, incluindo média, p95 e máximo. Menu Simulação adaptativa mostra tempos e contadores nativos de renderização. "residents" inclui quedas de árvores e simulação local; "streaming" inclui tick continental; categorias aproximadas, não profiler GPU.
- Decisões locais mantêm limite de oito e cursor circular. Limite temporal suave de 1500 microssegundos por chamada no jogo (exportado, 0 desativa); não interrompe uma decisão em execução, não é limite global de CPU. Pode alterar o momento de decisões entre máquinas. Demais tarefas não foram limitadas.
- Oscilação visual das copas limitada a 30 atualizações/s de tempo simulado, usando dt acumulado, preservando a fonte de vento. Não altera colisão, quedas, grama ou clima. Em taxas de tempo aceleradas o limite real pode ser maior.
- Testes de integração incluem janela de métricas e acumulador de vento. Verificar CI e comparar o mesmo seed, câmera e carga no hardware alvo; nenhuma alegação de ganho de FPS.
- Próximas etapas: unificação de identidade e registros, simulação remota contínua, agendamento de contatos/tarefas, atlas e MultiMesh para sprites pixel, pooling, física/material universal e testes de carga. Não implementadas nesta etapa.
