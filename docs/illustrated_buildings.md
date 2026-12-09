# Construções ilustradas — biblioteca local

58 modelos: 6 defesa, 25 residências, 5 especiais, 21 comércio, 1 decoração. Extraia LivingWorld_construcoes_local.zip na pasta que contém project.godot. As imagens ficam em assets/vegetation_local/, já ignorada pelo Git. Licença não verificada; não redistribuir sem autorização. Preserve as texturas de vegetação e madeira anteriores.

## Vila
Casas concluídas ganham uma variante residencial por índice, persistida opcionalmente em saves; as antigas continuam compatíveis. Fases de obra e ruínas mantêm a geometria 3D. A casa completa usa card ilustrado, fundação e escadas originais; colisões, portas lógicas, moradores, lotes, propriedade, economia e reparos continuam independentes da imagem. O card não representa interiores navegáveis nem todas as rotações com fidelidade. Se faltar textura, a casa procedural aparece.

## Catálogo e distrito
Menu > Catálogo de construções: filtro por categoria, prévia dos 58 modelos e botão Visitar no mapa. O distrito de demonstração reserva pontos secos no campo fora da vila, sem remover árvores ou alterar terreno. Apenas pontos próximos são instanciados, com colisão simplificada. Se não houver terreno adequado ou textura, a opção de visita fica indisponível; a prévia permanece no catálogo quando houver textura. O distrito é derivado do terreno ao iniciar/carregar jogo; não é um novo assentamento econômico. Castelos, comércios, igrejas, moinho, observatório, forja e carroça são modelos estáticos demonstrativos, sem sistemas funcionais novos.

## Validação
Os 58 nomes do catálogo correspondem aos PNGs locais. Não houve execução do Godot neste ambiente; verificar compilação, alinhamento, sombras, posicionamento, FPS e visita em partida.
