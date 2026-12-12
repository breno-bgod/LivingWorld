# LivingWorld — Fase 13: Raças (elfos, anões, humanos)

Raças como **variação de dados** sobre o rig existente de primitivas +
esqueleto. Nenhuma raça é um modelo novo: o que muda é a tabela em
`scripts/life/races.gd` — proporções, um traço primitivo simples,
modificadores pequenos de corpo, uma biblioteca inicial, afinidades e
sabor de nomes. Quando o Breno trocar os personagens pelos modelos 3D
dele, a tabela continua valendo; só a camada visual muda.

Nada foi copiado de outro jogo: nomes, textos, tabelas e primitivas
são próprios do LivingWorld.

## As três raças

| | Humano | Elfo da Mata | Anão da Pedra |
|---|---|---|---|
| Proporções (altura/largura/membros) | 1.00 / 1.00 / 1.00 | 1.08 / 0.88 / 1.06 | 0.82 / 1.18 / 0.88 |
| Traço primitivo | — | orelhas pontudas | barba |
| Velocidade a pé | normal | +12% | −10% |
| Fôlego (stamina) | 100 | 110 | 115 |
| Carga (cansaço de viagem) | normal | +11% de esforço | −17% de esforço |
| Dano causado | normal | normal | +10% |
| Dano sofrido | normal | +10% | −10% |
| Recuperação de vida descansando | normal | +10% | normal |
| Biblioteca inicial (nível 0) | comercio | agricultura | armas_brancas |
| Afinidade de XP | comercio/social ×1.15 | agricultura/armas_brancas ×1.25 | trabalho/armas_brancas ×1.25 |
| Zonas de afinidade (dreno ×0.85–0.9) | central, praia, areia | floresta, norte, lago | montanha, norte |
| Onde nasce mais | centro, praia, areia | floresta | montanha |

Equilíbrio: nenhuma raça domina. O elfo é rápido e frágil; o anão é
lento, forte e aguenta dano; o humano é o meio-termo sem fraqueza.
Todos os modificadores ficam entre 0.82 e 1.20.

**O combate Souls não muda de ritmo**: custos de stamina, i-frames da
esquiva, timings de leve/pesado e parry são os mesmos para as três
raças. Só o tamanho do fôlego varia (100/110/115) e o dano causado/
sofrido tem o modificador da tabela.

## Conhecimento continua por gatilho

A raça dá **uma** biblioteca inicial no nível 0 — e só. Todo o resto
continua trancado até o gatilho, o teto de 3 habilidades não muda e
ninguém nasce sabendo habilidade nenhuma. A afinidade só acelera o XP
em 1–2 bibliotecas (×1.15 ou ×1.25 por ganho).

## Criador de personagem

- Nova opção **Raça** na aba Identidade (Humano / Elfo da Mata / Anão
  da Pedra), navegável por mouse, toque e controle como as outras
  opções do criador.
- A descrição embaixo mostra os números honestos (velocidade, fôlego,
  carga, dano, recuperação, biblioteca inicial) — nenhum modificador
  escondido.
- A prévia 3D atualiza as proporções e o traço (orelhas/barba) ao
  trocar de raça.
- O padrão é Humano: o fluxo de jogo novo de antes não muda.

## NPCs

- Cada morador guarda `race_id` na ficha (campo que o registro de
  entidades já previa desde antes, com padrão "human").
- Morador novo sorteia a raça pela tribo/região: floresta puxa elfo
  (60%), montanha puxa anão (65%), centro é misto com maioria humana
  (60%). Nas regiões do continente, a vocação manda (madeira/caça →
  floresta; pedra/mina/ferro → montanha; pesca → praia; comércio →
  areia).
- Filho herda a raça de um dos pais: pais da mesma raça → essa raça;
  pais diferentes → 50/50 entre os dois (sem meio-sangue nesta fase).
- O primeiro nome vem da lista da raça (elfos e anões têm listas
  próprias); o sobrenome continua o da tribo/família. Nome completo
  nunca tem número — nas regiões do continente o sufixo numérico
  antigo ("Nome 3") foi substituído pelo gerador de nomes.
- Visual: rig primitivo com largura/altura/membros da raça + orelhas
  ou barba de primitivas; rig com esqueleto com escala de nó,
  escala de pose nos ossos dos membros e o traço num
  `BoneAttachment3D` da cabeça; sprite pixel só muda de altura
  (a arte é fixa). O plano de spawn das 7 tribos
  (`tribe_manager.gd`) também sorteia raça e nome por região.
- Diálogo: a abertura da conversa muda por povo ("A mata te trouxe
  até aqui…" / "Hm. Chegou inteiro, pelo menos. Fala."). Confiança e
  tópicos não mudam.

## Jogador

- Velocidade a pé, fôlego máximo, dano causado/sofrido, recuperação
  descansando, cansaço de viagem (carga) e dreno de zona seguem a
  tabela. Montado, quem corre é o animal — a raça não muda a
  montaria, e todas as raças domam e montam igual.
- A barra de Fôlego do HUD mostra o máximo da raça (ex.: 115/115).
- Tutorial inalterado: a raça é escolhida antes, os 9 passos são os
  mesmos e a primeira sessão continua segura.
- Morte/respawn inalterados.

## Save e migração

- Ficha do NPC sobe para a **versão 3** (`profile_migration.gd`):
  raça saneada (ausente ou desconhecida → humano) e biblioteca
  inicial da raça aberta no nível 0. Save da Fase 12 carrega limpo,
  com todo mundo humano — as raças aparecem nos nascimentos e nos
  moradores novos a partir daí.
- Perfil do jogador ganha o campo `race` (índice). Save antigo sem o
  campo continua válido e joga como humano.
- `EntityRegistry.valid_race` agora aceita só as 3 raças conhecidas;
  valor estranho no save é rejeitado na validação, como antes.

## Missões novas (total: 14)

- **Conhecer outro povo** — conversar com um morador de outra raça.
- **Ouvir um mestre de outro povo** — conversar com um morador de
  outra raça com título de Mestre/Ancião.

Eventos `meet_race`/`learn_race` registados em `try_conversation()`.

## Teste

```
godot --headless -s res://tests/races_smoke.gd
```

Esperado: `RACES_SMOKE: 0 failures`. Cobre a tabela (equilíbrio,
proporções), fôlego, afinidade de zona/XP, distribuição por região,
herança, nomes por raça, migração v2→v3, perfil do jogador e as
missões novas. Também rodar `adventure_smoke.gd` (total de missões
agora é 14) e os smokes das Fases 9–12.

## Checklist no editor (Breno)

1. Criar um personagem de cada raça: a prévia muda de proporção e
   mostra orelhas/barba? A descrição bate com a tabela?
2. Jogar 5 min com cada raça: velocidade e fôlego perceptíveis sem
   quebrar o combate? Esquiva/parry iguais?
3. Vila inicial: moradores com raças variadas e nomes sem número?
   2ª vila (floresta, se ligada): maioria de elfos?
4. Conversar com um elfo e um anão: a abertura muda? As missões
   "Conhecer outro povo" e "Ouvir um mestre" fecham?
5. Carregar um save da Fase 12: todo mundo humano, sem erro no
   Output? Salvar e recarregar mantém as raças novas?
6. Nascimento: filho de pais de raças diferentes herda uma delas?
7. Tutorial completo com uma raça não-humana, sem travar.
8. FPS com moradores próximos (rig com esqueleto + traço da raça).

## Riscos conhecidos

- O traço no rig com esqueleto usa coordenadas locais do osso da
  cabeça (`B_Head`) estimadas sem o editor: orelhas/barba podem
  nascer deslocadas — conferir no item 1 do checklist e ajustar os
  números em `rpg_actor_visual.gd set_race()` se preciso.
- A escala de pose dos membros (`set_bone_pose_scale`) pode brigar
  com animações que tenham trilha de escala; conferir andar/correr
  de elfo e anão no editor.
- Sprite pixel só muda de altura — largura e traço não aparecem no
  modo pixel (documentado, não é bug).

## Adiados

- Missões/histórias específicas por raça, meio-sangue, equipamento
  travado por raça, arco (a afinidade do elfo com armas_brancas já
  prepara o terreno), modelos 3D reais do Breno substituindo as
  proporções primitivas.
