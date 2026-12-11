# LivingWorld — Fase 2: Câmera como observador + 2ª vila

**Commit da Fase 2:** ver histórico da main. **Status: módulos prontos, hook pendente.**
**Base verificada:** main em `1aee006` (world.gd, society.gd, terrain.gd,
life/engine.gd, resident_mind.gd, life/profile.gd, continent/engine.gd,
frontier/campaign.gd, adaptive/hibernation.gd lidos do GitHub).

## O que esta fase entregou (só arquivos novos, nada mudou de comportamento)

| Arquivo | O que é |
|---|---|
| `scripts/camera_observer.gd` | Foco da câmera, 3 zonas (física 72 m / perto-virtual 180 m / longe-virtual), câmera livre e acerto rápido de posição |
| `scripts/regions.gd` | Dados das 7 regiões; 2ª vila definida (Floresta / Silvas, 25 NPCs, lenhadores) |
| `scripts/life/virtual_resident.gd` | Ficha mínima do morador longe da câmera (só dados, sem Actor) |

Nenhum arquivo existente foi alterado nesta fase. O jogo roda exatamente
como antes. O que falta é o hook abaixo — e ele é propositalmente pequeno,
para ser feito e testado no editor do Godot.

## Por que o hook não foi aplicado direto aqui

Três fatos do código atual impedem uma 2ª vila "só por editar o society.gd":

1. **O jogo novo não usa os 13 moradores fixos.** Em `world.gd` `_ready()`,
   quando `frontier_start` é verdadeiro (jogo novo normal), `society.frontier`
   é preenchido e `society.setup()` (society.gd, linha 72) toma o ramo
   `frontier.seed_residents(self)` — e não o ramo dos 13 nomes fixos.
   Editar só o ramo dos 13 não criaria a 2ª vila num jogo novo.
2. **A simulação da vila é ligada/desligada pelo continente.**
   `society.simulate()` só roda quando `continent.scheduler.home_active()`
   (world.gd, linha 584). Uma 2ª vila precisa de uma regra no scheduler
   (ou de reaproveitar o `home_active` para a região da câmera), senão os
   NPCs dela nunca simulam.
3. **Salvar/carregar.** `WorldSave.restore()` e `continent.restore()` não
   conhecem uma 2ª vila. Sem registrar a região no save, os 25 NPCs
   somem ao carregar.

Por isso a Fase 2 entrega os módulos + este roteiro de hook, em vez de um
reescrito arriscado de `world.gd` (2.273 linhas) sem poder compilar no Godot.

## Hook 1 — observador = câmera (world.gd)

Adicionar em `world.gd`, perto de `var camera_overview = false` (linha 174):

```gdscript
var free_camera_enabled := false
var free_camera_target := Vector3.ZERO
```

Em `update_camera()` (linhas 455–467), trocar o alvo:

```gdscript
# antes:
var target = player.position + Vector3(0, .9, 0)
# depois:
var target = CameraObserver.focus_position(
    player.position, free_camera_enabled, free_camera_target, camera_overview
) + Vector3(0, .9, 0)
```

E trocar o observador nas 3 chamadas que hoje passam `player.position`:

- `society.simulate(..., player.position, ...)` — linha 584
- `society.sync_visuals(player.position, ...)` — linhas 328 e 632
- `continent.tick(player.position, ...)` — linha 610 (só se o scheduler
  aceitar foco de câmera; senão, manter o jogador aqui)

Tecla para soltar a câmera: usar uma tecla livre no `_unhandled_input`
(por exemplo `KEY_O`, que hoje não é usada — C, E, F, V, P, J e Esc já são).
Ao soltar, `free_camera_target = player.position`; ao voltar,
`free_camera_enabled = false`. Enquanto solta, o jogador fica parado
(modo automático do jogador é Fase 4 do plano, não desta fase).

## Hook 2 — 2ª vila (society.gd + frontier/campaign.gd)

1. No editor do Godot, confirmar que o centro proposto
   `Regions.second_village_center()` = (682, 423) é seco
   (`terrain.depth < 0.05`) e plano. Se não for, mover o centro em
   `regions.gd` para o ponto seco mais próximo e anotar aqui.
2. Criar a 2ª vila como **segunda instância de Society** (não mexer na
   primeira): `society2 = Society.new()`, `society2.setup(terrain, forest,
   Vector3(682, terrain.height(682, 423), 423), seed_value + 1000, ...)`.
   Atenção: `setup()` cria 13 moradores fixos e 6 casas; para 25 NPCs da
   Floresta, chamar `add_person()` 12 vezes com profissão "lenhador" e
   nomes de `NameGenerator` (Fase 1), e `build_house()` até 8 casas.
   O limite de 14 casas em `society.daily()` (linha 343) é por instância,
   então cada vila tem o seu.
3. Registrar a 2ª vila no save (`WorldSave`) e no
   `continent.scheduler`, ou os moradores dela somem ao carregar e nunca
   simulam quando o jogador está longe.
4. NPC longe vira ficha: em `society.sync_visuals()`, só criar/mostrar o
   `Actor` quando `CameraObserver.zone_of(posição, foco) == 0`. Abaixo
   disso, o morador continua existindo em `people[]`, sem nó — é o que
   `virtual_resident.gd` modela.

## Testes da Fase 2 (no editor, antes de considerar pronta)

1. Soltar a câmera (tecla do Hook 1), andar até (682, 423) e ver os NPCs
   da 2ª vila trabalhando; voltar ao jogador sem erro no Output.
2. Deixar a câmera 1 dia de jogo na 2ª vila: nenhum NPC congelado no
   lugar errado ao chegar (acerto rápido funcionando).
3. Salvar, fechar e carregar: as 2 vilas e os 25 + 13 moradores estão lá.
4. FPS com as 2 vilas não cai mais que 20% em relação a antes.
