# Kit Casa — Moradia Modular

**Ordem de produção:** segundo kit (Exterior primeiro, decisão do proprietário 2026-12-13).
**Estado:** Inventário revisado (A3) · **Meta ART-03:** 10 moradias distintas de um kit (incl. dois andares, terreno plano e inclinado).
**Padrões aplicáveis:** `../01-padroes-producao.md` (grade 0,5 m; parede 2,0×2,6 m; pivô base-centro; sockets tipados; orçamentos).

## 1. O que construir — inventário completo por zonas

Convenções: dimensões em metros; tris = orçamento LOD0; sockets conforme `01-padroes-producao.md` §4; "Substitui" = elemento atual (primitiva/ilustrado) que a peça aposenta na A5.

### 1.1 Fundação e estrutura (EST)

| ID | Elemento | Dimensões | Sockets | Materiais | Tris | Variações | Dependências | Substitui | Estado |
|---|---|---|---|---|---|---|---|---|---|
| CASA-EST-FUN-001 | Fundação corrida (trecho reto) | 2,0×0,5×0,4 | floor-edge | MAT-PEDRA-001 | ≤ 300 | altura 0,4/0,8 (declive) | — | base primitiva | Inventário revisado |
| CASA-EST-FUN-002 | Fundação de canto | 1,0×1,0×0,4 | floor-edge | MAT-PEDRA-001 | ≤ 250 | — | FUN-001 | — | Inventário revisado |
| CASA-EST-FUN-003 | Laje de piso (módulo) | 2,0×2,0×0,12 | floor-edge | MAT-PEDRA-001 ou tábua | ≤ 150 | pedra/madeira | FUN-001 | chão primitivo | Inventário revisado |
| CASA-EST-PAR-001 | Parede plana | 2,0×2,6×0,18 | wall-join-l/r, wall-top | MAT-REBOCO, MAT-MADEIRA-VIGA | ≤ 600 | reboco/pedra/madeira | FUN-003 | parede primitiva | Inventário revisado |
| CASA-EST-PAR-002 | Parede frontal (evolução do módulo A2) | 2,0×2,6×0,18 | wall-join-l/r, wall-top, door-frame, prop-mount | MAT-REBOCO, MAT-MADEIRA-VIGA, MAT-PEDRA-001, MAT-FERRO | ≤ 1.200 | com/sem lamparina | PAR-001 | — | A2 provado; evoluir na produção do kit |
| CASA-EST-PAR-003 | Parede com janela | 2,0×2,6×0,18 | wall-join-l/r, wall-top, window-frame | idem | ≤ 800 | janela única/dupla | PAR-001 | — | Inventário revisado |
| CASA-EST-PAR-004 | Parede de canto (quina) | 0,5×2,6×0,5 | wall-join-l/r, wall-top | MAT-PEDRA-001, MAT-MADEIRA-VIGA | ≤ 400 | pedra/madeira | PAR-001 | — | Inventário revisado |
| CASA-EST-PAR-005 | Parede de empena (oitão) | 2,0×2,6+triângulo 1,4 | wall-join-l/r, roof-eave | MAT-REBOCO, MAT-MADEIRA-VIGA | ≤ 700 | — | PAR-001 | — | Inventário revisado |
| CASA-EST-PAR-006 | Parede meia (fecho) | 1,0×2,6×0,18 | wall-join-l/r, wall-top | MAT-REBOCO | ≤ 350 | — | PAR-001 | — | Inventário revisado |
| CASA-EST-PAR-007 | Parede interna (divisória) | 2,0×2,6×0,12 | wall-join-l/r, door-frame | MAT-REBOCO, MAT-MADEIRA-TABUA | ≤ 400 | com/sem porta | PAR-001 | — | Inventário revisado |
| CASA-EST-VIG-001 | Viga de cobertura (tesoura simples) | vão 4,0–6,0 | roof-eave, roof-ridge | MAT-MADEIRA-VIGA | ≤ 500 | 3 vãos | PAR-005 | — | Inventário revisado |
| CASA-EST-VIG-002 | Poste/pilar de madeira | 0,2×2,6×0,2 | prop-mount | MAT-MADEIRA-VIGA | ≤ 250 | com capitel | FUN-003 | — | Inventário revisado |
| CASA-EST-ESC-001 | Escada externa (entrada) | 1,2×0,9×0,6 | floor-edge | MAT-PEDRA-001 | ≤ 300 | 2/3 degraus | FUN-001 | degraus primitivos | Inventário revisado |
| CASA-EST-ESC-002 | Escada interna (2º andar) | 1,0×2,6 | floor-edge | MAT-MADEIRA-TABUA | ≤ 500 | — | FUN-003 | — | Inventário revisado |
| CASA-EST-LAJ-001 | Laje de 2º piso (módulo) | 2,0×2,0×0,15 | floor-edge, wall-top | MAT-MADEIRA-TABUA, MAT-MADEIRA-VIGA | ≤ 250 | — | PAR-001 | — | Inventário revisado |

### 1.2 Aberturas (ABE)

| ID | Elemento | Dimensões | Sockets | Materiais | Tris | Variações | Substitui | Estado |
|---|---|---|---|---|---|---|---|---|
| CASA-ABE-POR-001 | Porta de tábuas (folha) | 0,9×2,0×0,05 | door-frame | MAT-MADEIRA-TABUA, MAT-FERRO | ≤ 300 | com janela pequena | porta primitiva | Inventário revisado |
| CASA-ABE-POR-002 | Porta reforçada (ferro) | 0,9×2,0×0,06 | door-frame | MAT-MADEIRA-TABUA, MAT-FERRO | ≤ 400 | — | — | Inventário revisado |
| CASA-ABE-POR-003 | Batente + soleira | 1,1×2,15 | door-frame | MAT-PEDRA-001 ou viga | ≤ 200 | pedra/madeira | — | Inventário revisado |
| CASA-ABE-JAN-001 | Janela cruzeta + vidro aceso | 0,7×0,9 | window-frame | MAT-MADEIRA-VIGA, MAT-VIDRO-001 | ≤ 250 | acesa/apagada | janela primitiva | Inventário revisado |
| CASA-ABE-JAN-002 | Veneziana (par) | 0,35×0,9 cada | window-frame | MAT-MADEIRA-TABUA | ≤ 200 | aberta/fechada | — | Inventário revisado |
| CASA-ABE-JAN-003 | Janela de empena (pequena) | 0,5×0,6 | window-frame | MAT-MADEIRA-VIGA | ≤ 150 | — | — | Inventário revisado |
| CASA-ABE-ARC-001 | Arco de passagem (interno) | 1,2×2,2 | door-frame | MAT-PEDRA-001 | ≤ 350 | — | — | Inventário revisado |

### 1.3 Telhado (TEL)

| ID | Elemento | Dimensões | Sockets | Materiais | Tris | Variações | Substitui | Estado |
|---|---|---|---|---|---|---|---|---|
| CASA-TEL-COB-001 | Módulo de telhado (água) | 2,0×2,4 inclinado | roof-eave, roof-ridge | MAT-TELHA-001 | ≤ 500 | terracota | telhado primitivo | Inventário revisado |
| CASA-TEL-COB-002 | Cumeeira | 2,0×0,3 | roof-ridge | MAT-TELHA-001 | ≤ 200 | — | — | Inventário revisado |
| CASA-TEL-COB-003 | Beiral (fecho) | 2,0×0,4 | roof-eave | MAT-MADEIRA-TABUA | ≤ 150 | — | — | Inventário revisado |
| CASA-TEL-COB-004 | Telhado de palha (módulo) | 2,0×2,4 | roof-eave, roof-ridge | palha (a criar) | ≤ 500 | — | — | **A definir** (estilo regional, §8) |
| CASA-TEL-CHA-001 | Chaminé de tijolo | 0,6×0,6×1,2 | roof-ridge | MAT-PEDRA-001 (variante tijolo) | ≤ 300 | com fumaça (sistema) | chaminé primitiva | Inventário revisado |
| CASA-TEL-CHA-002 | Chaminé de pedra | 0,7×0,7×1,4 | roof-ridge | MAT-PEDRA-001 | ≤ 350 | — | — | Inventário revisado |
| CASA-TEL-DOR-001 | Água-furtada (dormer) | 1,0×1,2 | roof-eave | MAT-TELHA-001, MAT-REBOCO | ≤ 400 | — | — | Inventário revisado |

### 1.4 Cozinha (COZ)

| ID | Elemento | Dimensões | Materiais | Tris | Variações | Estado |
|---|---|---|---|---|---|---|
| CASA-COZ-MOB-001 | Mesa de cozinha | 1,6×0,9×0,75 | MAT-MADEIRA-TABUA, MAT-MADEIRA-VIGA | ≤ 600 | com props (pão, tigela) | Inventário revisado |
| CASA-COZ-MOB-002 | Banco corrido | 1,6×0,35×0,45 | MAT-MADEIRA-TABUA | ≤ 250 | — | Inventário revisado |
| CASA-COZ-MOB-003 | Fogão a lenha / lareira de cozinha | 1,2×0,8×1,0 | MAT-PEDRA-001, MAT-FERRO | ≤ 800 | aceso (emissivo+partícula) | Inventário revisado |
| CASA-COZ-MOB-004 | Prateleira de parede | 1,6×0,3 | MAT-MADEIRA-TABUA | ≤ 200 | com potes | Inventário revisado |
| CASA-COZ-UTN-001 | Panela de ferro | Ø0,3 | MAT-FERRO | ≤ 150 | — | Inventário revisado |
| CASA-COZ-UTN-002 | Potes de barro (conjunto) | Ø0,2–0,35 | cerâmica (a criar) | ≤ 200 | 3 tamanhos | Inventário revisado |
| CASA-COZ-UTN-003 | Barril | Ø0,55×0,85 | MAT-MADEIRA-TABUA, MAT-FERRO | ≤ 350 | — | Lote 1 existe (passe de detalhe) |
| CASA-COZ-UTN-004 | Balde | Ø0,3×0,3 | MAT-MADEIRA-TABUA, MAT-FERRO | ≤ 120 | — | Inventário revisado |

### 1.5 Quarto (QTO)

| ID | Elemento | Dimensões | Materiais | Tris | Variações | Estado |
|---|---|---|---|---|---|---|
| CASA-QTO-MOB-001 | Cama simples | 1,0×2,0×0,55 | MAT-MADEIRA-VIGA, MAT-TECIDO-001 | ≤ 600 | cobertor 2 cores | Inventário revisado |
| CASA-QTO-MOB-002 | Cama de casal | 1,6×2,0×0,55 | idem | ≤ 700 | — | Inventário revisado |
| CASA-QTO-MOB-003 | Baú | 1,0×0,5×0,5 | MAT-MADEIRA-TABUA, MAT-FERRO | ≤ 300 | — | Inventário revisado |
| CASA-QTO-MOB-004 | Guarda-roupa | 1,2×0,6×2,0 | MAT-MADEIRA-TABUA | ≤ 450 | portas abertas | Inventário revisado |
| CASA-QTO-DEC-001 | Tapete | 1,6×2,4×0,02 | MAT-TECIDO-001 | ≤ 60 | 3 padrões | Inventário revisado |
| CASA-QTO-MOB-005 | Mesinha + vela | 0,45×0,45×0,6 | MAT-MADEIRA-TABUA | ≤ 200 | — | Inventário revisado |

### 1.6 Sala (SAL)

| ID | Elemento | Dimensões | Materiais | Tris | Variações | Estado |
|---|---|---|---|---|---|---|
| CASA-SAL-MOB-001 | Mesa de jantar | 1,8×1,0×0,75 | MAT-MADEIRA-TABUA | ≤ 650 | com props | Inventário revisado |
| CASA-SAL-MOB-002 | Cadeira | 0,45×0,45×0,95 | MAT-MADEIRA-VIGA | ≤ 300 | — | Inventário revisado |
| CASA-SAL-MOB-003 | Lareira de sala | 1,6×0,7×1,6 | MAT-PEDRA-001 | ≤ 900 | acesa | Inventário revisado |
| CASA-SAL-MOB-004 | Estante/livreiro | 1,4×0,35×1,9 | MAT-MADEIRA-TABUA | ≤ 500 | com livros | Inventário revisado |
| CASA-SAL-ILU-001 | Lamparina de parede | 0,2×0,35 | MAT-FERRO, MAT-VIDRO-001 | ≤ 250 | acesa/apagada | Inventário revisado |
| CASA-SAL-DEC-001 | Quadro/tapeçaria | 0,8×1,0 | MAT-TECIDO-001 | ≤ 80 | 2 motivos | Inventário revisado |

### 1.7 Depósito (DEP)

| ID | Elemento | Dimensões | Materiais | Tris | Variações | Estado |
|---|---|---|---|---|---|---|
| CASA-DEP-UTN-001 | Caixote | 0,55³ | MAT-MADEIRA-TABUA | ≤ 150 | empilhável | Lote 1 existe (passe de detalhe) |
| CASA-DEP-UTN-002 | Saco de grãos | 0,5×0,7 | MAT-TECIDO-001 | ≤ 200 | 2 | Inventário revisado |
| CASA-DEP-MOB-001 | Prateleira de depósito | 2,0×0,5×1,9 | MAT-MADEIRA-TABUA | ≤ 400 | com caixotes | Inventário revisado |
| CASA-DEP-FER-001 | Ferramentas (conjunto parede) | — | MAT-FERRO, MAT-MADEIRA-VIGA | ≤ 300 | machado/foice/enxada | Inventário revisado |
| CASA-DEP-UTN-003 | Lenha empilhada | 1,2×0,6×0,8 | MAT-CASCA, MAT-MADEIRA-TABUA | ≤ 400 | — | Inventário revisado |

### 1.8 Área externa (EXT casa)

| ID | Elemento | Dimensões | Materiais | Tris | Variações | Estado |
|---|---|---|---|---|---|---|
| CASA-EXT-CER-001 | Cerca (trecho) | 2,0×1,1 | MAT-MADEIRA-VIGA | ≤ 300 | — | Lote 1 existe (passe de detalhe) |
| CASA-EXT-CER-002 | Portão de cerca | 1,2×1,1 | MAT-MADEIRA-TABUA, MAT-FERRO | ≤ 250 | — | Inventário revisado |
| CASA-EXT-POC-001 | Poço | Ø1,2×1,0 + telhadinho | MAT-PEDRA-001, MAT-MADEIRA-VIGA, MAT-TELHA-001 | ≤ 900 | — | Inventário revisado |
| CASA-EXT-DEC-001 | Caixa de flores (janela) | 0,8×0,25 | MAT-MADEIRA-TABUA, MAT-FOLHA | ≤ 300 | flores 2 cores | Inventário revisado |
| CASA-EXT-ILU-001 | Poste de lamparina | 0,15×2,6 | MAT-FERRO, MAT-VIDRO-001 | ≤ 300 | — | Lote 1 existe (passe de detalhe) |
| CASA-EXT-UTN-001 | Pedras de caminho (stepping) | 0,6×0,5×0,08 | MAT-ROCHA | ≤ 80 | 3 | Inventário revisado |
| CASA-EXT-DEC-002 | Varal/varanda simples | 2,0×1,2 | MAT-MADEIRA-VIGA, MAT-TELHA-001 | ≤ 600 | — | Inventário revisado |
| CASA-EXT-UTN-002 | Carroça de mão | 1,4×0,7 | MAT-MADEIRA-TABUA | ≤ 400 | com carga | Inventário revisado |

**Total do kit:** 58 componentes inventariados (15 EST, 7 ABE, 7 TEL, 8 COZ, 6 QTO, 6 SAL, 5 DEP, 8 EXT).

## 2. Matriz das 10 moradias (ART-03)

Receitas de montagem (pegada em módulos de 2 m; F = fundação, P = paredes, T = telhado):

| # | Moradia | Pegada | Andares | Paredes | Telhado | Extras | Perfil |
|---|---|---|---|---|---|---|---|
| 1 | Cabana simples | 2×2 módulos (4×4 m) | 1 | PAR-001/002/003/004 | 2 águas, telha | — | pobre/rural |
| 2 | Casa de vila padrão | 3×2 (6×4 m) | 1 | + PAR-006 | 2 águas, telha | chaminé pedra | vila |
| 3 | Casa com varanda | 3×2 | 1 | padrão | 2 águas | DEC-002 varanda | vila |
| 4 | Casa de dois andares | 3×2 | 2 | + LAJ-001, ESC-002 | 2 águas, dormer | — | cidade |
| 5 | Casa em L | 3×3 (L) | 1 | padrão + PAR-007 | 2 águas cruzadas | — | vila/cidade |
| 6 | Casa de pedra | 3×2 | 1 | PAR-001 variante pedra | 2 águas, telha | chaminé pedra | montanha |
| 7 | Casa de madeira | 2×2 | 1 | PAR-001 variante tábua | palha (se aprovado) | lenha, cerca | floresta |
| 8 | Casa comercial térrea | 4×2 | 1 | + vitrine (JAN dupla) | 2 águas | placa, barris | cidade/mercado |
| 9 | Casa em declive | 3×2 | 1+subsolo | FUN altura 0,8 | 2 águas | escada externa dupla | encosta |
| 10 | Casa grande (2 andares + anexo) | 4×3 | 2 | completo | 4 águas + dormers | poço, cerca, varanda | capital rica |

Variação adicional por instância: tinta do reboco (3 tons), cor de porta/veneziana (4), presença de caixa de flores/lamparina, estado ART-04 (novo/envelhecido/abandonado).

## 3. Mapa de integração — como as casas são consumidas hoje

Levantamento completo em `olime-road/a3-integracao-sistemas.md` (evidência arquivo:linha). Resumo:

- **Não há camada de provedor visual.** A apresentação da casa é direta: `Geo.house()` (`scripts/geometry.gd:95`), `Geo.foundation` (:254), `Geo.show_house_phase` (:294), `Geo.update_house_occlusion` (:315), mais metas. A troca deve preservar essas assinaturas/metas ou introduzir o provedor atrás das mesmas chamadas.
- **Três ciclos de vida distintos:** (1) **casas da vila** — objetos persistentes de simulação, nunca descarregados; criadas só por `society.add_house_at` (`society.gd:296`), teto 14, fases −1 (nivelamento) → 0 base → 1 paredes → 2 escada → 3 telhado, equipe de 4 papéis e 4 tábuas (`finish_site`, `society.gd:1073`); (2) **casas do continente** — visuais descartáveis reconstruídos de `region.lots/built_lots/damaged_lots` (`continent/streaming.gd:238`), spawn <72 m, despawn >92 m, danificada = fase 1 sem yaw, telhado tingido por `region.color`; (3) **exposições do distrito** — `StaticBody3D` descartáveis de IDs de catálogo (`building_district.gd:98`).
- **Os 190 PNGs NÃO são o visual das casas da vila hoje.** `attach_house` (`illustrated_buildings.gd:96`) só grava a meta `building_art` e recolore telhados. Os PNGs só: liberam lotes do distrito (`building_district.gd:20`), alimentam previews do catálogo (`building_catalog.gd:62,65`) e são auditados por `tests/integration.gd` (count==190). Removê-los quebra só essas três coisas.
- **Sistema modular é demonstrativo:** 82 IDs `mod_*` (10 kits), só 21 nomes têm geometria em `add_prop`; 61 geram raízes vazias. 3 receitas (mercado/padaria/docas) com fases 0–4 via `set_phase` recursivo — usadas só por distrito/catálogo/teste, nunca pela construção da vila. Conflito de fases: vila −1..3 × modular 0..4.
- **Save é o gargalo de compatibilidade:** `schema_version=1`; validador rejeita `style>=3` e `schema_version>1` (`world_save.gd:134,228`). Registro da casa = posição/yaw/style + 12 `HOUSE_FIELDS` (building_art, grade, phase, integrity, ruined, ownership/rent, build_quality…). Variantes do kit devem caber em `style 0..2` + `building_art` (string livre, com fallback) ou exigir migração v1→v2; montagem por seed precisa de campo persistido novo.
- **Ruína/cutaway assumem filhos planos:** `apply_house_condition` (`society.gd:863`) e `show_house_phase` iteram só filhos `MeshInstance3D` diretos, paralelos a `intact_transforms`. Montagem aninhada do kit quebra ruína/fases/cutaway se não for achatada ou se as três funções não forem reescritas juntas. `Geo.solid()` só aceita `BoxMesh` — peças GLB precisam de `box_collider`/`solid_shape` explícitos (layer 1, mask 0).
- **Superfície de contrato pequena e orientada a metas:** sem grupos, um sinal (`visit_requested`), um nome de nó crítico (`DeliveredBoards`). Convenções geométricas implícitas: origem no centro da pegada/nível do piso, porta em +Z centrada (0,94×1,95 m), escada de entrada em +Z, `doorstep = depth/2 + entry_length + .65`, layer 2 ligada p/ reflexos.

### Contrato de substituição (A5)

1. Preservar assinaturas `Geo.house/foundation/show_house_phase/update_house_occlusion` e metas; o provedor do kit entra atrás dessas chamadas (flag de apresentação com fallback primitivo, no padrão das flags de personagem existentes).
2. Mapeamento de fases: vila −1→terreno nivelado (pad), 0→FUN+LAJ, 1→paredes (EST/ABE), 2→escada/entrada, 3→telhado+extras; continente: danificada→fase 1 do kit (sem telhado) + tinta regional; distrito: receitas do kit por ID de catálogo.
3. Montagem achatada sob o nó da casa (filhos `MeshInstance3D` diretos) **ou** reescrita conjunta de `apply_house_condition`/`show_house_phase`/`update_house_occlusion` — decisão na A5 com teste de ruína/cutaway.
4. Colisão: cada peça estrutural declara `box_collider`; porta/janela sem colisor no vão; layer 1/mask 0 como hoje.
5. Save: mapear `style 0..2` → famílias de receita (cabana/vila/cidade) e `building_art` → ID de receita do kit; se a montagem por seed exigir campo novo, migração v1→v2 com teste de save antigo (nunca quebrar save do proprietário).
6. Interiores: conforme a regra de cenas separadas (2026-12-12), o kit fornece o exterior + a cena interna da casa (mobiliário COZ/QTO/SAL/DEP) carregada pela porta; a simulação externa continua virtual.

## 4. Como combinar (regras de montagem)

- Grade de 2 m por módulo de parede; pegadas múltiplas de 2×2 m; cantos sempre PAR-004; empenas PAR-005 sob as águas.
- Porta sempre em módulo PAR-002 na fachada +Z (convenção atual de entrada/doorstep preservada).
- Telhado: águas sobre VIG-001; cumeeira COB-002 contínua; chaminé sobre parede com lareira (COZ-MOB-003/SAL-MOB-003 alinhados).
- Mobiliário por zona com folga de circulação ≥0,8 m; interiores montados na cena interna (não no exterior).
- Exterior: cerca recuada ≥1 m da parede; caminho de pedras da porta à rua; poço fora da pegada.

## 5. Variações e estados

- Materiais: reboco 3 tons, pedra, tábua; telha terracota (palha pendente §8); porta/veneziana 4 cores.
- Estados ART-04: novo / envelhecido (desgaste, musgo leve) / abandonado (telha faltante, veneziana caída — peças de dano substituíveis); ruína estrutural é sistema (integrity), não variante de peça.

## 6. Dependências

- Materiais: MAT-PEDRA-001, MAT-REBOCO-001, MAT-MADEIRA-VIGA-001, MAT-MADEIRA-TABUA-001, MAT-TELHA-001, MAT-FERRO-001 (prontos A3); MAT-VIDRO-001, MAT-TECIDO-001, cerâmica (a criar na produção do kit).
- Sistemas: society (construção/fases/ruína), save, distrito/catálogo, interiores em cenas separadas, luz acesa (janelas/lamparinas).
- Ferramentas: Sculta (estrutura), Blender (bake/desgaste), pipeline A2.

## 7. Como aprovar

Checklist ART-09: zonas ✓ (fundação→externa); dependências/compartilhados ✓; variações/estados ✓; IDs ✓; referências ✓ (imagens do proprietário + casa v2 + módulo A2); especificações ✓; regras de montagem ✓; QA ✓ (padrões §11); lacunas §8. Estado: **Pronto para produção** após o Kit Exterior (piloto estrutural = evolução do módulo A2, ver `../piloto-a4.md` nota).

## 8. Decisões artísticas para o proprietário

1. **Estilos regionais de telhado** (EIDEN): terracota em todo o continente × palha na floresta/vilas pobres × telha escura no norte frio — afeta COB-004 e a matriz §2.
2. **Paleta final sob Forward+**: os mestres A3 foram validados em OpenGL/AgX; tons podem pedir ajuste fino no editor (roteiro pendente).
3. **Casas do continente tingidas por região** (`region.color`): manter tinta regional sobre o kit ou trocar por variantes de material por capital?
4. **Fachada +Z fixa**: manter a convenção atual (porta sempre +Z) ou permitir fachada por yaw livre nas receitas?
