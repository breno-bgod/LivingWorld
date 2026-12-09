# Arquitetura modular — etapa 1

82 peças iniciais em dez kits (mercado, padaria, doca, igreja, mosteiro, casa azul, enfermaria, conselho, termas, herbalista). Não é uma extração integral de todos os componentes das pranchas. Instale LivingWorld_modular_local.zip na pasta do project.godot, preservando as texturas anteriores; PNGs em assets/vegetation_local/ já ignorada pelo Git. Licenças não verificadas, uso de avaliação local; não redistribua sem autorização.

## Ângulo
O mundo conserva a câmera ortográfica com azimute e elevação de 45°. Pisos, pilares, paredes e telhados das receitas são geometria real 3D, portanto projetados pela câmera existente. Props são cards alinhados ao enquadramento com escala vertical conservadora por kit (.94–.96 na primeira etapa), não uma conversão exata da perspectiva pintada. As imagens não contêm as faces escondidas; não foram reconstruídas. As sombras pintadas podem exigir revisão artística.

## Teste
Menu > Catálogo de construções > Modulares. Selecione Mercado modular, Padaria modular ou Casa de pesca e doca modular; Visitar no mapa leva à demonstração se existir lote seco adequado. Peças modulares mostra os 82 recortes individualmente. O catálogo de 58 construções anteriores permanece. A prévia de receita é de uma peça representativa, não render da montagem. As três receitas usam geometria e fallback mesmo sem imagens; o distrito carrega por distância.

A doca desta etapa é demonstrativa em terreno seco; ainda não existe conexão funcional com a água. A padaria e o mercado são demonstrativos; ainda não integram produção, vendas ou NPCs. A montagem aceita fases 0–4 (base, paredes, vigas, telhado, props) e mantém colisões das peças estruturais; ainda não substitui o sistema econômico de construção de casas. Outros sete kits têm biblioteca, sem receitas próprias. Nenhuma alteração em project.godot, cenas, save, moradores ou inventário.

Validação: conferir no Godot a compilação, posições, escala, sombras, FPS e acesso ao distrito. Godot não foi executado neste ambiente.
