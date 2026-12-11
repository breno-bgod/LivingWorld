# LivingWorld — Sistema de Múltiplas Bibliotecas para NPCs

Design aprovado por Breno em 2026-12-11. Implementação em fases; este arquivo
é o guia vivo do sistema. A Fase 1 (esta entrega) cria só os dados — nenhuma
mudança de comportamento no jogo ainda.

## 1. A ideia

O NPC não tem roteiro escrito no código. Ele tem ficha, bibliotecas bloqueadas
e gatilhos. Quando algo acontece com ele, um gatilho desbloqueia uma biblioteca,
ele aprende uma habilidade nova, e essa habilidade entra no cardápio de decisões.

## 2. Regra de ouro — tudo por gatilho

Nenhum NPC nasce com nenhuma biblioteca além do básico de sobrevivência.
Todo o resto só entra por gatilho, dentro do jogo. Um NPC nunca vai saber tudo,
nunca vai ter conexão com tudo — ele tem um teto de conhecimento (3 habilidades
principais), e precisa buscar o resto na biblioteca, na prática, com professor
ou por evento. É isso que mantém o jogo leve e cada NPC com história única.

## 3. Bibliotecas

8 bibliotecas, níveis 0–5 cada. Ver `scripts/life/action_library.gd` para a
tabela de ações (23 ações iniciais) e `scripts/life/triggers.gd` para os
gatilhos (15 iniciais).

| Biblioteca | Começa | Exemplos |
|---|---|---|
| Sobrevivência | Aberta | beber, comer, fogueira, machado, pescar, cortar árvore |
| Trabalho / Construção | Aberta | carregar tábua, nivelar, construir e reparar casa |
| Social | Aberta | cumprimentar, conversar, visitar família |
| Agricultura | Trancada | plantar, colher |
| Cozinha | Trancada | assar peixe, reconhecer veneno |
| Comércio | Trancada | vender, negociar, roubar, abrir negócio |
| Armas Brancas / Combate | Trancada | fugir, defender, escudo, espada |
| Cura / Herbalismo | Trancada | colher erva, curar |

Só as bibliotecas desbloqueadas entram no sorteio de decisão. É isso que
permite ter 80 NPCs por tribo sem pesar.

## 4. Decisão — sorteio ponderado

```
peso = necessidade × traço × memória × contexto + dado
```

A ação mais pesada ganha na maioria das vezes, mas não sempre — é isso que
parece vontade própria. Ação impossível (sem pré-requisito) nem entra na lista.

## 5. Mestre / Ensinar / Títulos

3 habilidades numa mesma biblioteca desbloqueiam **Ensinar** (4ª habilidade,
fora do teto). Ensinar 10 NPCs dá o título de **Ancião** e uma escolinha.
Ex.: 3 habilidades de artes marciais = **Mestre em Artes Marciais**.

## 6. Animais

Mesmo sistema, menor: presa foge (gatilho `predador_perto`), predador caça
(gatilho `presa_perto`). Um tigre que volta várias vezes empurra a vila a
aprender: 1ª vez mãos e paus, 2ª espada, 3ª escudo, 4ª arma de fogo / magia.

## 7. Simulação por câmera — 3 zonas

- **Física (60–80 m da câmera):** movimento, colisão, animação, decisão.
- **Perto-virtual (150–200 m):** decisão simplificada, sem colisão fina.
- **Longe-virtual (resto):** resumo por dia — comida, nascimentos, mortes, economia.

NPC longe é só ficha (dicionário). Só ganha corpo quando entra na zona física.
O jogador pode ser controlado ou deixado no automático, usando o mesmo sistema.

## 8. Nomes

Nome + sobrenome gerados, sobrenome herdado (família). Ver
`scripts/life/name_generator.gd`. Nada de "Ana 2" — se o nome repetir,
usa-se o apelido da profissão ("Ana Ribeiro, a pescadora").

## 9. Sequência (7 fases)

1. **Destrinchar o `match`** — ações como dados (esta entrega).
2. **Câmera como observador + 2 tribos** — 25 NPCs cada.
3. **Trava, gatilho e aprendizado** — ninguém nasce sabendo lutar/cozinhar/negociar.
4. **Mestre, ensinar e títulos.**
5. **Animais + tigre.**
6. **Floresta densa** — manchas, 3.000–4.000 árvores, grama 6.000–8.000.
7. **Escala para 7 tribos** — 40 NPCs cada, depois 80 se o FPS aguentar.
