# Kit Estruturas — Base Modular Conectável (A6)

**Etapa:** A6 · **Direção do proprietário (2026-12-13):** construir as bases modulares que viram qualquer estrutura (a mesma parede serve para casa ou casa de cura), com menos assets que prédios avulsos — e **todas as bases precisam conectar umas às outras**, para construir qualquer tipo de estrutura com elas. O sistema de conexão é o núcleo desta etapa: sockets tipados, posições exatas na grade, matriz de conexão e montagem por matemática de sockets (provada por script, não por olho).
**Base:** Kit Casa A3 (`kit-casa.md`) + revisão de agrupamento A4 + direção de arte anime (`04-direcao-arte-anime.md`). **Padrões:** `../01-padroes-producao.md`.

## 1. Auditoria — o que existe e o que preservar

| Fonte | O que é | Reuso na A6 |
|---|---|---|
| Sculta v2 `pecas2/casa.sculta` | Casa monolítica detalhada (base de pedra com blocos, quinas, vigas diagonais, telha em fileiras, porta de tábuas com ferragens, janelas cruzeta, floreira, lanterna, chaminé) | Referência de detalhe/proporções; geometria refeita como módulos conectáveis |
| Sculta v2 `barraca.sculta` | Banca de mercado com mercadorias | Referência do dressing de comércio (toldo/balcão) |
| Sculta v2 `fonte/muralha.sculta` | Fonte e muralha+torre | Fora do piloto; referência urbano/fortificação (A7) |
| Módulo parede A2 | Parede frontal provada no pipeline (8.164 tris, 95% em ferragem/flor) | Evolui para `base_parede_porta` com tetos de segmentos |
| Kit Exterior A4/A4.1 | Placas de ladrilho, chão anime, `camp_corner`, maçã/poção | Reuso nas cenas de prova (chão, prop-mounts) |
| Materiais mestres A3 (17) + A6 (11) | pedra, reboco, madeiras, telha (+escura), ferro, tecido (+listrado), cerâmica, vidro (+aceso), couro, tijolo, palha, carvão, brasa | Famílias de variante sem geometria nova |

**Interfaces a preservar** (detalhe em `kit-casa.md` §3): apresentação atual via `Geo.house()` (`scripts/geometry.gd:95`), `Geo.foundation` (:254), `Geo.show_house_phase` (:294), `Geo.update_house_occlusion` (:315) — o piloto **não altera** essas funções nem sistemas de gameplay. Fases de construção da vila (−1→3) mapeiam nos módulos (fundação/piso → 0; paredes/aberturas → 1; escada → 2; telhado/dressing → 3). Save v1 rejeita `style>=3`: receitas cabem em `style 0..2` + `building_art`. Colisão: caixa simplificada por módulo (layer 1/mask 0), vãos livres, um colisor por conjunto. Interiores em cenas separadas (regra 2026-12-12) com marcador de porta (`target_scene`). Fachada: o jogo usa porta em +Z, a Biblioteca padroniza −Z; o piloto segue a Biblioteca e compõe por rotação (decisão final aberta, §9).

## 2. Sistema de conexão (contrato)

### 2.1 Grade, pivô e orientação

- **Grade de montagem:** pontos de grade a cada **2,0 m** (módulo de parede). Pegada = conjunto de células 2×2 m sobre a grade inteira. Paredes correm sobre as linhas de grade; pisos preenchem as células; telhado cobre a pegada.
- **Pivô:** base-centro da pegada da peça, sobre seu plano de apoio (Y=0 local). Frente voltada para **−Z** (Godot). X = direita, Y = cima, Z = sul (em direção ao observador).
- **Planos de apoio:** terreno Y=0; topo da fundação (`foundation-top`) Y=0,4 — paredes e pisos apoiam aí; topo da parede (`roof-seat`) Y=0,4+2,6=3,0 no mundo (2,6 local da parede).
- **Regra de embutimento (anti z-fighting):** extremidades de parede têm 0,01 m de sobra geométrica além do ponto de grade nominal; juntas parede↔parede e parede↔poste embutem 0,01–0,02 m sem faces coplanares. Tolerância de encaixe ≤ 0,01 m; fresta visível a 45° = defeito.

### 2.2 Tipos de socket

Socket = nome + posição local + direção + vão. Posições locais relativas ao pivô da peça.

| Socket | Significado | Posição típica (parede 2,0×2,6) | Direção |
|---|---|---|---|
| `wall-end` | extremidade de parede (junta reta, canto, T) | (±1,0, 0, 0) | ±X |
| `wall-corner` | ponto de grade de canto (recebe poste de canto) | ponto de grade | — |
| `wall-top` / `roof-seat` | topo da parede: recebe oitão, beiral, viga, linha de beiral do telhado | (0, 2,6, 0), vão −1..+1 | +Y |
| `beam-seat` | apoio de viga (topo de parede ou poste) | (0, 2,6, 0) | +Y |
| `roof-eave` | borda inferior da água do telhado (beiral) | origem local da água | −Z local |
| `roof-ridge` | borda superior da água / linha de cumeeira | (0, 1,4, 2,0) local da água | +Z local |
| `foundation-top` | plano de apoio sobre a fundação | (0, 0,4, 0) na fundação | +Y |
| `floor-edge` | borda de piso (encaixe piso↔piso, piso↔parede, piso↔escada) | (±1,0, 0, 0), (0, 0, ±1,0) no piso 2×2 | ±X/±Z |
| `stair-landing` | topo da escada (encontra `floor-edge`/soleira) | (0, 0,4, 0) na escada | −Z |
| `door-frame` | vão de porta (0,9×2,0 m livres) | centro da parede de porta | −Z |
| `window-frame` | vão de janela (0,6×0,8 m) | centro da parede de janela | −Z |
| `prop-mount` | montagem de prop (lanterna, floreira, placa, item utilizável) | declarado por peça | −Z/+Y |
| `ground-contact` | contato com o terreno (fundação, cerca, poste) | base da peça | −Y |

### 2.3 Regras de montagem

1. **Paredes:** módulos a passo 2,0 m sobre as linhas de grade; extremidades nos pontos de grade. Junta reta = `wall-end`↔`wall-end` (embutimento de 0,01 m). Canto = duas corridas perpendiculares + `base_pilar_canto` no ponto de grade (envolve a junta, quinas de pedra salientes 0,03 m). Junção T (parede interna encontra parede externa) = `wall-end` embutido na face interna da parede externa, `base_pilar` opcional no encontro.
2. **Fundação:** segmentos retos sob cada corrida de parede externa, cantos nos pontos de grade; qualquer borda de pegada aceita parede (a fundação segue a pegada, não o contrário).
3. **Pisos:** placas 2×2 preenchem cada célula; bordas embutem sob as paredes (sem fresta); qualquer pegada (retangular, L, T) é ladrilhável célula a célula.
4. **Telhado:** inclinação fixa 35° (subida 0,7 m por metro). Água padrão cobre corrida de 2,0 m (subida 1,4); vãos maiores empilham `água_meia` (corrida 1,0, subida 0,7) sobre a água padrão — fileiras de telha alinhadas na emenda. Beiral saliente 0,3 m em **todos** os lados: lados de beiral pelo deslocamento da água; empenas pelas águas de ponta (`água_ponta`, 2,3 m). `base_beiral` fecha a parte inferior. Cumeeira cobre a linha de cumeeira; tampas fecham as pontas.
5. **Empenas (oitões):** meio-oitão (2,0 m, triângulo 0→1,4) ×2 espelhado fecha vão de 4 m; vão de 6 m adiciona `oitão_centro` (trapézio 1,4→2,1→1,4). O oitão apoia em qualquer `wall-top`.
6. **Junções de telhado (L e cruzamento):** a cumeeira do anexo morre na água principal; a junção usa 2× `base_telhado_vale` (peça de célula 2×2 com os dois planos e a calha diagonal) + 1× `base_cumeeira_juncao` (terminação da cumeeira do anexo). Vale para qualquer vão principal ≥ 4 m com a mesma inclinação.
7. **Escada:** `stair-landing` no nível do piso (0,4 m), encosta em qualquer `floor-edge` ou soleira de porta.
8. **Vigas:** `base_viga` apoia em `beam-seat` (topo de parede/poste) — varandas, tetos internos, apoio de toldo.

### 2.4 Matriz de conexão

| Peça | Sockets que oferece | Conecta com (via socket) |
|---|---|---|
| `base_fundacao_reta` | foundation-top, floor-edge, ground-contact | parede (foundation-top), fundação canto/reta (floor-edge), piso (floor-edge) |
| `base_fundacao_canto` | foundation-top, floor-edge ×2 | fundação reta ×2, parede (foundation-top) |
| `base_piso_placa` / `base_piso_tabuas` | floor-edge ×4 | piso (floor-edge), parede (embute), escada (stair-landing) |
| `base_parede_*` (todas) | wall-end ×2, wall-top/roof-seat, beam-seat, foundation-top (apoio) | parede (wall-end), pilar_canto (wall-corner), pilar (wall-end), oitão/beiral/viga (wall-top), fundação (apoio) |
| `base_parede_porta` | + door-frame | porta_tabuas + batente (door-frame), escada (stair-landing) |
| `base_parede_janela` | + window-frame, prop-mount | janela_cruzeta/veneziana (window-frame), floreira (prop-mount) |
| `base_parede_baixa` | wall-end ×2, wall-top | parede, pilar, viga (wall-top) |
| `base_pilar` | 4 lados, beam-seat (topo) | parede (wall-end), viga/toldo (beam-seat) |
| `base_pilar_canto` | wall-corner (4 faces) | parede ×2 corridas (wall-end) |
| `base_viga` | beam-seat ×2 (extremidades) | parede/pilar (wall-top/beam-seat) |
| `base_oitão` (+centro) | wall-top (base), roof-ridge (topo), roof-eave (inclinação) | parede (wall-top), água (roof-eave), cumeeira (roof-ridge) |
| `base_telhado_agua` (+meia/ponta) | roof-eave, roof-ridge | parede (roof-seat via beiral), água_meia (roof-ridge→roof-eave), cumeeira (roof-ridge), vale (roof-eave) |
| `base_telhado_vale` | roof-eave ×2, roof-ridge | água principal, água do anexo, cumeeira_juncao |
| `base_cumeeira` (+tampa/junção) | roof-ridge ×2 | água ×2, cumeeira, vale |
| `base_beiral` | roof-eave | parede (wall-top), água (roof-eave) |
| `base_escada` | stair-landing, ground-contact | piso/porta (floor-edge), fundação |
| `base_cerca` / `base_cerca_portao` | ground-contact, wall-end | cerca, pilar |
| `int_parede` / `int_parede_porta` | wall-end ×2, wall-top | parede externa (T), int_parede, viga (teto) |
| dressing (forja, lareira, toldo, balcão, placas) | prop-mount / ground-contact / foundation-top | parede (prop-mount), piso (apoio), pilar/viga (toldo) |

Nenhuma peça da base entra no catálogo sem sockets declarados na ficha.

## 3. Catálogo da base

IDs `EST-BAS-*` (base), `EST-DRE-*` (dressing), `EST-TEN-*` (tenda), `EST-INT-*` (interior). Arquivos em `assets/biblioteca_3d/kits/kit_estruturas/<familia>/<peca>/`. Orçamentos LOD0 por classe (estrutural ≤ 1.500; parede com porta ≤ 1.200; mobiliário ≤ 2.000; decorativo ≤ 600; ferragem ≤ 300; props ≤ 500; conjuntos = soma declarada). Segmentos: cilindro ≤ 18/14, torus ≤ 12×8 / 10×6, esfera ≤ 12×8 / 8×6.

### 3.1 Fundação, piso, postes, viga, escada

| ID | Peça | Dimensões | Materiais | Tris |
|---|---|---|---|---|
| EST-BAS-FUN-001 | `base_fundacao_reta` | 2,0×0,5×0,4 | pedra | ≤ 300 |
| EST-BAS-FUN-002 | `base_fundacao_canto` | 0,5×0,5×0,4 | pedra | ≤ 200 |
| EST-BAS-PIS-001 | `base_piso_placa` | 2,0×2,0×0,12 | pedra | ≤ 150 |
| EST-BAS-PIS-002 | `base_piso_tabuas` | 2,0×2,0×0,10 | tábua, viga | ≤ 200 |
| EST-BAS-PIL-001 | `base_pilar` | 0,2×2,6×0,2 | viga | ≤ 250 |
| EST-BAS-PIL-002 | `base_pilar_canto` | 0,3×2,6×0,3 (quina em L) | pedra | ≤ 350 |
| EST-BAS-VIG-001 | `base_viga` | 2,0×0,2×0,2 | viga | ≤ 150 |
| EST-BAS-ESC-001 | `base_escada` | 1,2×0,9×0,6 | pedra | ≤ 300 |

### 3.2 Paredes e empenas

A linguagem da base é medieval: entramado de madeira com cavilhas visíveis, pedra grande irregular com argamassa escura, troncos empilhados e tábuas rústicas. O reboco liso foi retirado da família de paredes externas porque lia como acabamento moderno; ele não participa das receitas do piloto. Janelas externas usam vão pequeno de **0,5×0,65 m**, peitoril a **1,2 m**, verga pesada de madeira e venezianas/cruzeta no mesmo socket `window-frame`.

| ID | Peça | Dimensões | Materiais | Tris |
|---|---|---|---|---|
| EST-BAS-PAR-002 | `base_parede_lisa_pedra` | 2,0×2,6×0,18 | pedra lavrada, viga | ≤ 650 |
| EST-BAS-PAR-003 | `base_parede_lisa_tabuas` | idem | tábua, viga | ≤ 650 |
| EST-BAS-PAR-005 | `base_parede_janela_pedra` | vão 0,5×0,65 | pedra lavrada, viga | ≤ 850 |
| EST-BAS-PAR-007 | `base_parede_porta_pedra` | vão 0,9×2,0 | pedra lavrada, viga | ≤ 950 |
| EST-BAS-PAR-008 | `base_parede_meia` | 1,0×2,6×0,18 | taipa, viga | ≤ 350 |
| EST-BAS-PAR-009 | `base_parede_baixa` | 2,0×1,1×0,18 | pedra | ≤ 350 |
| EST-BAS-PAR-011 | `base_oitao_pedra` (meio-oitão) | 2,0×1,4 (triângulo) | pedra lavrada, viga | ≤ 500 |
| EST-BAS-PAR-012 | `base_oitao_centro` | 2,0×(1,4→2,1) trapézio | taipa, viga | ≤ 400 |
| EST-BAS-PAR-013 | `base_parede_lisa_taipa` | 2,0×2,6×0,18 | taipa, viga, pedra | ≤ 500 |
| EST-BAS-PAR-014 | `base_parede_janela_taipa` | vão 0,5×0,65 | taipa, viga, pedra | ≤ 600 |
| EST-BAS-PAR-015 | `base_parede_porta_taipa` | vão 0,9×2,0 | taipa, viga, pedra | ≤ 650 |
| EST-BAS-PAR-016 | `base_parede_lisa_pedra_grande` | 2,0×2,6×0,18 | pedra grande, argamassa, viga | ≤ 700 |
| EST-BAS-PAR-017 | `base_parede_janela_pedra_grande` | vão 0,5×0,65 | pedra grande, argamassa, viga | ≤ 800 |
| EST-BAS-PAR-018 | `base_parede_porta_pedra_grande` | vão 0,9×2,0 | pedra grande, argamassa, viga | ≤ 850 |
| EST-BAS-PAR-019 | `base_parede_lisa_troncos` | 2,0×2,6×0,18 | troncos, corte fresco, viga | ≤ 900 |
| EST-BAS-PAR-020 | `base_parede_janela_troncos` | vão 0,5×0,65 | troncos, corte fresco, viga | ≤ 950 |
| EST-BAS-PAR-021 | `base_parede_porta_troncos` | vão 0,9×2,0 | troncos, corte fresco, viga | ≤ 950 |
| EST-BAS-PAR-022 | `base_oitao_taipa` | 2,0×1,4 (triângulo) | taipa, viga | ≤ 450 |
| EST-BAS-PAR-023 | `base_oitao_pedra_grande` | idem | pedra grande, argamassa, viga | ≤ 600 |
| EST-BAS-PAR-024 | `base_oitao_troncos` | idem | troncos, corte fresco, viga | ≤ 500 |
| EST-BAS-PAR-025 | `base_oitao_celeiro` | idem + porta de feno | tábua, viga, ferro | ≤ 600 |
| EST-BAS-PAR-026 | `base_parede_celeiro_portao` | vão 1,7×2,15 | tábua, viga | ≤ 500 |
| EST-BAS-PAR-027 | `base_portao_celeiro` | 1,7×2,1, duas folhas | tábua, viga, ferro | ≤ 600 |

### 3.3 Telhado, aberturas, cerca

| ID | Peça | Dimensões | Materiais | Tris |
|---|---|---|---|---|
| EST-BAS-TEL-001 | `base_telhado_agua` | 2,0×corrida 2,0 (35°) | telha | ≤ 500 |
| EST-BAS-TEL-002 | `base_telhado_agua_escura` | idem | telha_escura | ≤ 500 |
| EST-BAS-TEL-003 | `base_telhado_agua_palha` | idem | palha | ≤ 500 |
| EST-BAS-TEL-004 | `base_telhado_agua_meia` (+escura/palha) | 2,0×corrida 1,0 | telha/escura/palha | ≤ 300 |
| EST-BAS-TEL-006 | `base_telhado_agua_ponta` (+escura/palha) | 2,3×corrida 2,0 | telha/escura/palha | ≤ 550 |
| EST-BAS-TEL-006 | `base_telhado_agua_ponta_esq` (+escura/palha) | 2,3×corrida 2,0, barge em −X | telha/escura/palha | ≤ 550 |
| EST-BAS-TEL-009 | `base_cumeeira` (+escura/palha) | 2,0×0,3 | telha ×3 | ≤ 200 |
| EST-BAS-TEL-010 | `base_cumeeira_tampa` (+escura/palha) | 0,35×0,3 | telha/escura/palha | ≤ 120 |
| EST-BAS-TEL-011 | `base_telhado_vale` (+escura/palha) | célula 2×2 | telha/escura/palha, ferro | ≤ 700 |
| EST-BAS-TEL-012 | `base_cumeeira_juncao` (+escura/palha) | 2,0×0,4 | telha/escura/palha, ferro | ≤ 300 |
| EST-BAS-TEL-013 | `base_beiral` | 2,0×0,4 | tábua | ≤ 150 |
| EST-BAS-ABE-001 | `base_porta_tabuas` | 0,9×2,0×0,05 | tábua, ferro | ≤ 300 |
| EST-BAS-ABE-002 | `base_batente` | 1,1×2,15 | pedra, viga | ≤ 200 |
| EST-BAS-ABE-003 | `base_janela_cruzeta` | 0,56×0,72 | viga, vidro_luz | ≤ 250 |
| EST-BAS-ABE-004 | `base_janela_veneziana` | 0,27×0,72 ×2 | tábua | ≤ 200 |
| EST-BAS-CER-001 | `base_cerca` | 2,0×1,1 | viga | ≤ 300 |
| EST-BAS-CER-002 | `base_cerca_portao` | 1,2×1,1 | tábua, ferro | ≤ 250 |
| EST-BAS-CER-003 | `base_cerca_curral` | 2,0×1,35 | troncos, viga | ≤ 350 |
| EST-BAS-CER-004 | `base_portao_curral` | 2,16×1,45 | troncos, viga, ferro | ≤ 400 |
| EST-BAS-CER-005 | `base_cerca_curral_curva` | arco 45°, raio 3,0 (origem no centro) | troncos, viga | ≤ 350 |

## 4. Dressing, tenda e interior

| ID | Peça | Vira | Materiais | Tris |
|---|---|---|---|---|
| EST-DRE-CHA-001 | `dress_chamine_comum` | casa/cura/taverna | tijolo, pedra | ≤ 350 |
| EST-DRE-LAR-001 | `dress_lareira` | casa/taverna | pedra, ferro, brasa | ≤ 900 |
| EST-DRE-FOR-001 | `dress_forja` | ferreiro | tijolo, couro, ferro, brasa | ≤ 1.200 |
| EST-DRE-FOR-002 | `dress_chamine_forja` | ferreiro | tijolo | ≤ 400 |
| EST-DRE-FOR-003 | `dress_bigorna` | ferreiro | ferro, viga | ≤ 400 |
| EST-DRE-COM-001 | `dress_toldo` | comércio | tecido_listrado, viga | ≤ 400 |
| EST-DRE-COM-002 | `dress_balcao` | comércio/taverna | tábua, viga | ≤ 500 |
| EST-DRE-SIN-001 | `dress_placa_suporte` | todas | ferro | ≤ 150 |
| EST-DRE-SIN-002 | `dress_placa` | todas | tábua | ≤ 150 |
| EST-DRE-CUR-001 | `dress_simbolo_cura` | casa de cura | tábua, folha | ≤ 200 |
| EST-DRE-ILU-001 | `dress_lamparina` | todas | ferro, vidro_luz | ≤ 250 |
| EST-DRE-DEC-001 | `dress_floreira` | casa/cura | tábua, folha | ≤ 300 |
| EST-DRE-UTN-001 | `dress_barril` | todas | tábua, ferro | ≤ 350 |
| EST-DRE-UTN-002 | `dress_caixote` | todas | tábua | ≤ 150 |
| EST-DRE-UTN-003 | `dress_pilha_madeira` | ferreiro/lenhador | casca, tábua | ≤ 400 |
| EST-DRE-UTN-004 | `dress_cocho` | celeiro/curral/ferreiro | tábua, viga, feno | ≤ 250 |
| EST-DRE-UTN-005 | `dress_feno_pilha` | celeiro/taverna | feno, viga, ferro | ≤ 400 |
| EST-DRE-UTN-006 | `dress_carroca` | taverna/celeiro/carroceiro | viga, tábua, feno | ≤ 950 |
| EST-DRE-UTN-007 | `dress_expositor_rodas` | carroceiro/ferreiro | viga, tábua | ≤ 900 |
| EST-DRE-UTN-008 | `dress_pilha_carvao` | ferreiro | carvão, viga, ferro | ≤ 300 |
| EST-DRE-UTN-009 | `dress_suporte_ferramentas` | ferreiro | viga, ferro | ≤ 500 |
| EST-DRE-UTN-010 | `dress_poco` | praça/fazenda/todas | pedra grande, viga, palha | ≤ 500 |
| EST-DRE-COM-003 | `dress_banca_mercado` | comércio/praça | tecido_listrado, tábua | ≤ 650 |
| EST-TEN-EST-001 | `tenda_lona` | tenda | tecido, viga, couro | ≤ 800 |
| EST-TEN-MOB-001 | `tenda_cama_campanha` | tenda | tecido, viga | ≤ 400 |
| EST-TEN-UTN-001 | `tenda_mochila` | tenda | couro, tecido | ≤ 250 |
| EST-TEN-EXT-001 | `tenda_fogueira` | tenda | pedra, casca, ferro, brasa | ≤ 600 |
| EST-INT-PAR-001 | `int_parede` | interior | taipa, tábua | ≤ 400 |
| EST-INT-PAR-002 | `int_parede_porta` | interior | taipa, tábua | ≤ 400 |
| EST-INT-SET-001 | `int_set_mesa_cadeiras` | interior | tábua, viga | ≤ 1.800 |
| EST-INT-SET-002 | `int_set_prateleira` | interior | tábua, cerâmica | ≤ 1.200 |
| EST-INT-SET-003 | `int_set_bancada` | interior | tábua, ferro | ≤ 1.400 |
| EST-INT-SET-004 | `int_set_loja` | interior de comércio | tábua, viga, cerâmica, tecido | ≤ 800 |
| EST-INT-MOB-001 | `int_cama` | interior | viga, tecido | ≤ 600 |
| EST-INT-MOB-002 | `int_bau` | interior | tábua, ferro | ≤ 300 |
| EST-INT-UTN-001..004 | `prop_pao/jarra/panela/balde` | utilizáveis | cerâmica/ferro/tábua | ≤ 150 |

`dress_simbolo_cura` usa placeholder neutro (folha entalhada) — símbolo definitivo é decisão do proprietário (§9).

## 5. Receitas de composição

As receitas usam a mesma base e trocam família material + dressing. A leitura de riqueza vem da matéria, não de geometria nova: **madeira/troncos + palha** para construções pobres e rurais; **taipa + telha de barro** para casas comuns; **pedra grande ou pedra lavrada + telha** para construções ricas/institucionais. O telhado escuro é variação de telha de barro, não acabamento moderno.

**Quadro de referências (2026-12-13):** os conjuntos de pátio e os interiores seguem os princípios destilados dos mapas de RPG do Patreon (`principios-layout-assentamentos.md`): estábulo de frente para curral circular com carroças e feno no pátio (Pastoral Village Stables), taverna como conjunto que cresce em camadas — frente + pátio cercado + celeiro (Ages of the Vale), pátios de trabalho com pilhas e ferramentas expostas (Village Blacksmith, Wainwright Shop), interiores de loja com balcão e prateleiras como sets agrupados (Heart of the Village) e água perto do centro social (poço). Referência é inspiração de composição; toda a modelagem é nossa. Na câmera 45°, telhado + fachada sul carregam a leitura — placas, toldos e bancas ficam na fachada sul.

| Estrutura | Pegada | Base | Dressing |
|---|---|---|---|
| Casa pobre / cabana | 2×2 ou 3×2 | troncos ou tábuas, palha vão 4 | porta, venezianas, pilha de madeira, cerca de curral |
| Casa comum | 3×2 | taipa, telha de barro vão 4 | chaminé, porta, cruzetas, floreira, lamparina, cerca+portão, escada |
| Casa rica | 3×2 ou 4×2 | pedra grande/lavrada, telha de barro | chaminé, batente, cruzetas, floreiras, lamparina |
| Comércio (loja) | 4×2 | taipa ou pedra, telha; janelas pequenas agrupadas como vitrine medieval | toldo ×2, balcão, placa, barris/caixotes |
| Banca | — | pilares ×4 + vigas | `dress_banca_mercado` (toldo listrado + balcão + caixas com prop-mounts) |
| Carroceiro | 3×2 + pátio | tábuas/troncos, palha ou telha | expositor de rodas, carroça, pilha de madeira, suporte de ferramentas |
| Ferreiro | 4×3 + pátio cruzado | pedra grande, telha vão 6, vale+junção | forja, chaminé de forja, bigorna, placa, pilha, pilha de carvão, suporte de ferramentas, barril de têmpera, cocho/curral de espera |
| Taverna/bar | 4×2 ou 4×3 | taipa, telha; varanda com pilares+parede baixa quando houver | placa, lamparinas, lareira, balcão, barris; compõe com celeiro e curral |
| Celeiro/estábulo | 2×2 ou 3×2 | troncos/tábuas, palha ou telha; parede de portão na empena | portão duplo, oitão de celeiro com porta de feno, cocho, pilha de feno, curral **circular** (7× `base_cerca_curral_curva` + portão), carroça no pátio |
| Casa de cura | L: 4×2 + 2×2 | pedra grande, telha + vale/junção, varanda | símbolo cura, floreiras, lamparina |
| Armazém | 4×3 | tábuas/pedra, telha, portão de celeiro | caixotes, barris, pilha |
| Tenda | — | — | lona, fogueira, cama campanha, mochila |
| Lenhador / Pescador | 2×2 + pátio/píer | cabana de troncos/tábuas + palha | pilha+bancada / barris+caixotes |

## 6. Contagem de assets — modular × avulsos

| Abordagem | Contagem |
|---|---|
| Prédios avulsos (casa 46 + ferreiro ~14 + comércio ~16 + taverna ~22 + cura ~16 + armazém ~12 + celeiro/curral ~10 + tenda ~6 + carroceiro ~8, com duplicação de paredes/telhados/móveis) | **≈ 150** |
| Base modular A6 medieval (base 65 + dressing 23 + tenda 4 + interior 12; variantes de família/espelho compartilham o contrato e grande parte da geometria) | **104 peças** compõem as receitas — estrutura nova custa só o dressing específico |

Runtime: módulos repetidos instanciam e compartilham materiais mestres (batching); prédios avulsos multiplicam draw calls por prédio.

## 7. Prova do piloto (montagem por sockets)

Montador scriptado (`test/montador.gd`): recebe a pegada (células), o mapa de paredes e a especificação de telhado; posiciona cada instância por matemática de sockets (grade 2,0 m, planos de apoio, embutimentos) e reporta contagens por módulo. Pegadas diferentes usam as **mesmas** peças base, em cenas separadas:

- **(a) `casa_shell`** — retângulo 3×2, vão 4, taipa + telha de barro.
- **(b) `cura_shell`** — L (4×2 + 2×2), pedra grande + telha escura com vale+junção, varanda e símbolo.
- **(c) `ferreiro_shell`** — retângulo 4×3, vão 6 (águas empilhadas + oitão centro), pedra grande + telha, pátio com telhado cruzado (segunda seção via junção), forja e curral de espera.
- **(d) `taverna_celeiro`** — taverna 4×2 em taipa + celeiro 2×2 em troncos/palha, portão duplo, oitão com porta de feno, curral circular, carroça, banca e poço no pátio.
- **(e) `tenda_shell`** — lona + fogueira.
- Interiores: `casa_interior`, `cura_interior`, `ferreiro_interior`, `loja_interior` (cenas separadas; porta de teste com transição E).

Capturas 45° por composição + close-ups de junção: canto de parede, entramado de taipa, junção T, assento parede→telhado, junção de cumeeira/vale, fundação→parede, portão/sótão do celeiro e curral. Fresta, sobreposição ou z-fighting em junção = defeito registrado e corrigido. Medição: tris/draw calls do kit e de cada composição (instâncias reais).

## 8. Ordem após o piloto

1. Dressing restante por estrutura (comércio completo, taverna, cura, armazém, trabalho) sobre a mesma base.
2. Produção em massa do Kit Casa (matriz das 10 moradias + estados ART-04) e integração com `Geo.house()` atrás de flag.
3. Urbano/fortificação (poço, fonte, muralha/torre/portão) e fazenda (A7).

## 9. Decisões artísticas para o proprietário

1. **Símbolo da casa de cura** (folha/cruz/cristal) — placeholder neutro no piloto.
2. **Mapeamento regional de materiais:** quais regiões usam troncos+palha, taipa+telha ou pedra+telha, e onde a telha escura entra.
3. **Estilo da tenda:** cumeeira (piloto) × cônica × pavilhão.
4. **Fachada +Z × −Z** e tinta regional sobre o kit.
5. **Contorno em arquitetura dura:** testar no piloto (desligado por padrão desde o A4.1 por causa das copas; arquitetura é o caso favorável).
6. **Pedra lavrada × pedra grande:** a lavrada fica como variante rica/urbana; a grande é a pedra medieval padrão do piloto.

### Resolução provisória na A7 (2026-12-13) — aguardando julgamento

1. **Símbolo da cura:** folha (A6) + pilão-e-soquete (`dress_simbolo_cura_pilao`, A7) produzidos; proprietário escolhe.
2. **Materiais regionais:** tabela provisória em `kit-casa.md` §9.4 (reversível).
3. **Tenda:** cumeeira (A6) + cônica (`tenda_conica`, A7); proprietário escolhe.
4. **Fachada:** frente = lado da porta (+Z local, socket `door-frame`); tinta regional substituída por receita/material por região.
5. **Contorno:** testado em captura na A7 (sobrado com/sem contorno); padrão desligado salvo leitura limpa — evidência no relatório A7.
6. **Pedra:** grande rústica = padrão; lavrada = variante rica.
