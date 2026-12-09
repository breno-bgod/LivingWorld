# Vegetação ilustrada — teste local

Integração opcional com a câmera existente de 45 graus, sem alterar o project.godot nem os estados de simulação. Copas de árvores de folhas largas usam cards com recorte alfa e tronco/galhos originais. Arbustos de frutas e ervas/samambaias usam sprites com vento e reação por proximidade. Pinheiros, flores, juncos e capim-dourado mantêm geometria própria. As frutas continuam sendo nós separados, com colheita e sazonalidade existentes.

## Instalação
Extraia o pacote de PNGs fornecido separadamente para `assets/vegetation_local/` na pasta que contém `project.godot`. Os nomes esperados são bush_01 a bush_07, herb_01 a herb_07, crown_01 a crown_03, todos .png. Reabra o Godot e aguarde a importação. Se faltar uma textura, a geometria original continua sendo usada. Para desativar, remova/renomeie a pasta com o jogo fechado.

As imagens de referência fornecidas pelo usuário não têm licença confirmada, por isso ficam fora do Git. Não incluir em builds destinados a distribuição. Primeira prancha assinada EV GANIN 2026; segunda de autoria/licença não verificadas.

## Desempenho e limites
Cards compartilham malha, textura e material por variante; recorte alfa em vez de blending; sombras de ervas desativadas. A animação de copa usa o vento já existente. O shader de plantas usa os mesmos parâmetros de vento do mundo. Não foram alteradas colisões, save, crescimento, clima, NPCs ou terreno. A perspectiva e as sombras pré-pintadas podem exigir ajuste artístico; a luz 3D é adicional. Não houve execução do Godot nesta revisão.
