# Living World — Godot | migração inicial da versão HTML 0.17

Projeto nativo Godot 4.3 ou posterior, GDScript, renderizador Compatibility. Não utiliza imagens, modelos, sprites, plugins nem bibliotecas externas. A versão HTML original permanece em `reference/` para comparação e continuidade; não é utilizada na execução do projeto.

## Abrir
1. Extraia o ZIP inteiro.
2. No Godot 4, clique em Importar, selecione `project.godot` na pasta `LivingWorld_Godot` e abra o projeto.
3. Use F6 na Main.tscn ou F5 para executar a cena principal.
4. WASD ou setas, Shift para correr, C para cortar, E para coletar, F para pescar, I/Esc para abrir/fechar menu. No celular: analógico, Correr, Cortar, Coletar, Pescar e engrenagem. Menu: pausa, escala temporal, zoom, clima e visita ao lago. A exportação Android e Web requer os templates e configurações da sua instalação do Godot; não foi gerado APK.

## Organização
- `world.gd`: integração, relógio (24 min/dia; 360 dias/ano), câmera ortográfica, controles, inventário básico, HUD e MultiMesh da grama.
- `terrain.gd`: ruído determinístico e terreno 1024 x 1024 m, malha 96 x 96, classificação de biomas, lago e canal aproximado, variação do nível, malha de água recortada pela profundidade. A geometria da água é reconstruída por limiar, não em cada frame.
- `geometry.gd`: primitivas, cilindros orientados, materiais compartilhados, casas simples.
- `actor.gd`: personagem articulado, oito orientações, caminhada/corrida, ações e máscara de colisão do jogador.
- `trees.gd`: registros de árvores, renderização próxima, saúde/idade/estações, queda orientada, colisores de cápsula no tronco e galhos, vegetação diversa local, decomposição simplificada.
- `society.gd`: 13 moradores iniciais, dados pessoais, famílias, afinidade, gestação, envelhecimento, falecimento, rotinas de lenhadores e moradores, estoques e necessidades diárias simplificadas.
- `grass.gdshader`, `water.gdshader`: efeitos procedurais sem imagens. Grama com vento e reação ao jogador, água com transparência por profundidade, ondas, aproximação de Fresnel, espuma e cáusticas.

## Escopo da conversão (não é paridade integral)
| Sistema na versão 0.17 | Estado no port |
|---|---|
| Terreno, clima, relógio, estações | Código nativo presente; algoritmo de ruído portado, regime climático simplificado |
| Rio/lago e inundação | Canal e lago aproximados, variação de nível; sem algoritmo original de rota de drenagem, cachoeiras, correnteza física, vegetação aquática completa |
| Água | Shader nativo simplificado; não inclui refração de cena nem reflexos planares da versão HTML |
| Grama | MultiMesh local; reação instantânea ao jogador; rastros persistentes e reação aos NPCs não portados |
| Árvores | Geometria, saúde, crescimento, morte, queda orientada e colisores nativos; sem balanço da copa, quebra/remoção individual de galhos, física de contato completa ou partículas de folhas |
| Lenhadores | Procura, corte, processamento agregado; sem toras físicas, transporte, depósitos ou construção progressiva original |
| Sociedade | Estrutura inicial e ciclos simplificados; economia, propriedades, migração, memória, educação, medicina e cultura não reproduzem integralmente a simulação HTML |
| Jogador | Oito direções relativas à câmera, compensação de inclinação, corrida e três ações; pesca/coleta simplificadas; sem ferramentas detalhadas de pesca, fruta de árvore ou inventário avançado |
| Interface | Menu, analógico e aviso retrato; sem minimapa e painel social completo |
| Persistência | Sem importação de saves HTML ou save automático |
| Fauna | Ainda não implementada (também ausente do HTML de referência) |

## Validação
O projeto foi criado e conferido estruturalmente (arquivos e referências). Não foi possível executar o Godot: o ambiente não disponibiliza o editor/binário nem um compilador GDScript. Portanto, compilação, shaders, colisões, controles, desempenho e exportações precisam de teste real antes de considerar o port jogável. As metas de desempenho não são garantias. Evite substituir a versão HTML de referência até validar.

### Checklist para primeira execução
- F5: verificar Output e Debugger (erros de parser ou shader).
- Câmera: direita/esquerda horizontais, diagonais, caminhada e corrida.
- Cortar uma árvore: testar a direção, queda e bloqueio do tronco.
- Visitar lago: verificar partes rasas, natação aproximada e ondas; testar seca e chuva.
- Testar escala temporal, pausa, mudança de estação e rotinas de lenhadores.
- Testar menu, joystick, mudança retrato/paisagem em Android; verificar GPU e FPS.

## Licença da adaptação da grama
Grass Wind Shader — MIT License, Copyright (c) 2026 gennai (https://gennai.itch.io). Texto da licença preservado em `LICENSE_grass.txt`. O HTML original conserva seus créditos e os trechos que serviram de referência.
