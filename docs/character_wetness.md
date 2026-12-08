# Personagens molhados
Adaptação do shader Wet Character Overlay fornecido pelo usuário. A técnica foi incorporada aos materiais opacos existentes, sem Next Pass nem malhas extras. O jogador e NPCs com rig original usam materiais locais; a fonte temporária usada no bake VAT mantém os materiais originais. A versão VAT reutiliza os quatro canais de animação sem alterações e codifica umidade (6 bits), exposição à chuva e cabelo grisalho no alfa da cor da instância.

Cada personagem mantém sua própria umidade, incluindo habitantes fora da área renderizada. Chuva molha, a temperatura e a cobertura aceleram a secagem; contato com água aumenta a umidade. Tecido escurece mais do que pele; cabelo e botas ganham brilho. Gotas escorrem em eixos verticais, anéis aparecem em superfícies voltadas para cima durante chuva exposta e há brilho de borda aproximado. Detalhes diminuem com a distância e podem ser desligados no menu, mantendo a umidade e o brilho básico.

O teste de abrigo usa a área sob os telhados existentes e a altura do personagem. As casas atuais são geometria simplificada, sem interiores funcionais. Não há simulação de gotas físicas, roupas encharcadas por regiões independentes, reflexos reais ou alterações de saúde. A água rasa e a natação alimentam um único índice por personagem.

Teste no Godot: selecionar Chuva ou Tempestade, observar pele/roupas e o HUD; selecionar Seca e verificar a redução de umidade. Testar perto do lago, verificar NPCs e desativar Gotas nos personagens. Comparar com use_npc_vat=false. Compilação e FPS ainda não verificados no motor.
