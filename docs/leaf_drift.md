# Folhas ao vento

Adaptação dos conceitos do shader de partículas enviado: emissão na copa, orientação inicial aleatória, rotação em três eixos, rajadas de vento, gravidade, amortecimento, força tangencial e atração local suave. A velocidade é integrada ao longo do tempo, em vez de zerada a cada passo.

A implementação usa um MultiMesh de malhas de folha dobradas, com cores nos vértices e instâncias; não precisa de GPU particle shader, texturas, transparência de tela inteira nem colisores individuais. A simulação é local e limitada a 30 atualizações por segundo real, subdividindo passos acelerados. O efeito começa desligado e o lote é criado somente quando o jogador habilita a opção. Modos leve (até 48 folhas) e detalhado (até 144), reduzidos pelo orçamento de visibilidade da neblina. No mapa geral, a simulação visual é desativada.

Fontes são árvores adultas vivas já visíveis no mundo. Queda varia com a estação, chuva e tempestade, com folhas outonais das árvores caducas e exclusão dessas árvores durante o inverno. Vento acompanha a direção predominante do shader de grama, com variações temporais; a gravidade é efetiva para folhas, não aceleração em queda livre. Ao alcançar o solo ou a superfície da água, a folha se estabiliza ou deriva por até três segundos e encolhe para desaparecer. Não há acúmulo permanente, alteração de fertilidade, perda individual de folhas da copa, simulação de colisões com galhos ou redemoinho atmosférico global.

Teste: atualizar o repositório, F5, abrir o menu e ativar Folhas ao vento: leve perto de uma árvore. Comparar clima natural e tempestade, desligar o efeito e observar a contagem de folhas/FPS. A cena principal e project.godot permanecem inalterados; a compilação e o desempenho não foram executados no Godot neste ambiente.
