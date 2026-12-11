# LivingWorld — Fase 7: Escala para 7 tribos

Data: 2026-12-11. Módulo novo, nenhum arquivo antigo modificado — o jogo
continua funcionando igual até os hooks abaixo serem aplicados no editor.
Godot não estava disponível aqui; nada foi compilado nem rodado.

## Arquivos novos

- `scripts/life/tribe_manager.gd` — `tribe_identity()`, `all_tribes()`,
  `spawn_plan()`, `all_tribes_plan()`, `total_npcs()`, `region_at()`.
- `tests/tribe_smoke.gd` — rodar: `godot --headless -s res://tests/tribe_smoke.gd`
  (esperado: `TRIBE_SMOKE: 0 failures`).

## Escala

| Passo | Tribos | NPCs por tribo | Total | Status |
|---|---|---|---|---|
| Fase 2 | 2 | 25 | 50 | dados prontos |
| Fase 7 (esta) | 7 | 40 | 280 | plano de spawn pronto |
| Depois | 7 | 80 | 560 | **PENDENTE de teste de FPS** |

O passo para 80 NÃO foi feito. A regra do plano (seção 13) é: medir o FPS
com 280 moradores primeiro; só subir para 80 se o FPS não cair mais que
20% em relação a hoje. Se cair, a primeira coisa a cortar é a zona física
(de 80 m para 60 m), nunca a simulação virtual.

## Identidade por tribo

Cada tribo tem nome, sobrenome, bioma, profissão, festa e comida típica
(ver `TribeManager.TRIBE_CULTURE`):

- Central / Ribeiros — agricultor — Festa das Sementes — pão
- Floresta / Silvas — lenhador — Festa da Madeira — ensopado de caça
- Praia / Costas — pescador — Festa do Mar — peixe assado
- Montanha / Pedrosas — artesão — Festa da Pedra — pão de pedra
- Lago / Lagos — pescador — Festa do Lago — peixe defumado
- Areia / Areias — comerciante — Feira do Sol — tâmara
- Norte / Frias — caçador — Festa do Inverno — caldo de ervas

Os nomes vêm de `NameGenerator.full_name(rng, region_id)`: nome + sobrenome
da tribo, nunca com número. O sobrenome passa de pai para filho, então cada
tribo vira famílias de verdade.

## Hook 1 — uma Society por região

Hoje há uma única `Society` (a vila inicial). Para 7 tribos, criar uma
instância por região, cada uma com seu `region_id`:

```gdscript
# Em world.gd, onde hoje é criada a society principal:
for region_id in TribeManager.all_tribes():
    var society = Society.new()  # a classe atual de society.gd
    var plan: Array = TribeManager.spawn_plan(region_id, 40, seed)
    # ... setup da society com o centro de Regions.region_data(region_id)["center"]
    # ... e os moradores do plano (nome, idade, sexo, profissão, region_id)
    add_child(society)
```

Atenção: `society.setup()` hoje usa o ramo `frontier.seed_residents()`
quando há campanha ativa (ver documento da Fase 2). O spawn por plano só
vale para o modo sandbox sem campanha — ou a campanha precisa ganhar um
`seed_residents()` por região.

## Hook 2 — save por região

O save atual guarda uma vila. Com 7 sociedades, o save precisa guardar
uma lista de sociedades, cada uma com `region_id`, moradores, estoques e
estado do tigre (`tiger.gd`). A migração de save antigo (1 vila) para o
novo formato (7 vilas) é: a vila antiga vira a região "central", e as
outras 6 nascem novas no dia atual.

## Hook 3 — simulação por câmera (relembrando a Fase 2)

Com 280 moradores, a regra é inegociável: só a zona física da câmera
(72 m) ganha corpo e animação. Todo o resto é ficha virtual
(`VirtualResident`), com decisão simplificada. O `continent.scheduler`
já faz hibernação de vila inativa — as 6 vilas fora da câmera precisam
entrar nesse mesmo regime, senão o jogo pesa.

## O que testar no editor (ordem)

1. `godot --headless -s res://tests/tribe_smoke.gd` -> 0 failures.
2. Com o Hook 1 aplicado para 2 tribos (40 cada), medir o FPS e o tempo
   de carregamento. Comparar com a vila única de hoje.
3. Subir para 7 tribos (40 cada) e medir de novo. Se o FPS cair mais que
   20%, voltar para 2 tribos e investigar antes de continuar.
4. Só depois do passo 3 verde, considerar o passo para 80 por tribo.
