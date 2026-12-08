# Poças procedurais no terreno

Adaptação de Wet Floor Overlay with Puddles for Godot 4, de gennai (MIT).
O aviso de copyright e a licença MIT são mantidos no shader do terreno.

- A umidade superficial existente continua sendo calculada com chuva e temperatura.
- Um reservatório global de água superficial acumula após saturação e perde água por evaporação e drenagem; o HUD mostra um índice de 0 a 100%, não uma medição de volume nem a porcentagem de área coberta.
- A distribuição visual é estável no espaço e combina ruído procedural, inclinação da superfície, vegetação e um indicador aproximado de depressão da malha. Não são geradas novas malhas.
- A superfície evita o leito de rios e lagos. O material conserva a cor do solo sob uma película de água, diminui a rugosidade e simula reflexo do céu por Fresnel. Ondulações da chuva também afetam as poças.
- A configuração "Poças no terreno" desliga somente o efeito visual, sem alterar a simulação climática ou a umidade. As opções de qualidade das ondulações continuam independentes. A máscara de poças perde detalhe na visão distante.
- Não há volume físico, fluxo lateral, reflexo real de objetos, nem interação com os pés ou alteração de colisão. O indicador de depressão é derivado da malha de terreno grosseira, não de microtopografia.

Teste manual: selecione Chuva ou Tempestade no menu, aguarde a saturação do solo e observe áreas abertas e planas. Use Seca para verificar o desaparecimento gradual; experimente alternar a opção de poças e a qualidade de ondulações. Verifique margens e o modo geral do mapa. Esta alteração ainda não foi executada no motor Godot.
