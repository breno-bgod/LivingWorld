# Kit Casa — Revisão de agrupamento (A4, 2026-12-13)

**Motivo:** regra de agrupamento do proprietário (padrões §12): cenário não-interativo vira conjunto único; itens utilizáveis e mobiliário interativo permanecem individuais. Esta nota reagrupa os 58 componentes do inventário A3 (`kit-casa.md`) sem apagar o inventário original — a produção do Kit Casa (segundo kit) segue esta revisão.

## Reagrupamento

### Estrutura/aberturas/telhado — permanecem módulos de construção (25)
EST (15) + ABE (7) + TEL (7) = 29 módulos... contagem exata do inventário: EST 15, ABE 7, TEL 7 → **29 módulos**. São peças de construção com sockets (a "receita" da casa é o agrupamento); placas de parede corrida podem virar variantes agrupadas na produção se a medição pedir, mas a modularidade é funcional aqui.

### Cenário agrupado — 33 peças → 9 conjuntos
| Conjunto | Peças fundidas | Colisor | Sockets prop-mount |
|---|---|---|---|
| CASA-COZ-SET-001 Canto de cozinha medieval | MOB-001 mesa + MOB-002 ×2 bancos + MOB-003 fogão a lenha/lareira + MOB-004 prateleira + UTN-002 potes | 2 caixas (mesa, fogão) | tampo da mesa ×3, prateleira ×4 |
| CASA-COZ-SET-002 Canto de barris | UTN-003 barril ×2 + caixote | 1 caixa | topo do barril ×1 |
| CASA-QTO-SET-001 Canto de quarto | MOB-004 guarda-roupa + MOB-005 mesinha+vela + DEC-001 tapete | 1 caixa | mesinha ×1 |
| CASA-SAL-SET-001 Jantar | MOB-001 mesa + MOB-002 ×6 cadeiras | 1 caixa | tampo ×4 |
| CASA-SAL-SET-002 Canto da lareira | MOB-003 lareira + lenha + ILU-001 lamparina | 1 caixa | mantel ×2 |
| CASA-SAL-SET-003 Leitura | MOB-004 estante+livros + DEC-001 quadro + cadeira | 1 caixa | prateleiras ×3 |
| CASA-DEP-SET-001 Parede de depósito | MOB-001 prateleira + UTN-001 caixotes + UTN-002 sacos + FER-001 ferramentas + UTN-003 lenha | 1 caixa | prateleiras ×4 |
| CASA-EXT-SET-001 Poço | POC-001 poço + balde + UTN-001 pedras de caminho | 1 cilindro | borda ×1 |
| CASA-EXT-SET-002 Cerca e varanda | CER-001 trechos + CER-002 portão + DEC-001 floreiras + DEC-002 varanda + ILU-001 poste | 2 caixas | varanda ×2 |

### Individuais funcionais (interação/uso) — 8
| ID | Item | Por quê individual |
|---|---|---|
| CASA-QTO-MOB-001/002 | Camas | Dormir (interação) |
| CASA-QTO-MOB-003 | Baú | Abrir/guardar (interação) |
| CASA-COZ-UTN-001 | Panela de ferro | Utilizável (cozinhar) |
| CASA-COZ-UTN-004 | Balde | Utilizável (carregar água) |
| CASA-EXT-UTN-002 | Carroça de mão | Utilizável (transporte) |
| CASA-ABE-POR-001/002 | Portas (folhas) | Abrir/fechar (já individuais por contrato) |
| Itens utilizáveis novos | Frutas, comida, poções, ferramentas de mão | Coletáveis; moram nos prop-mounts dos conjuntos |

## Redução contada
- Inventário A3: **58 componentes**.
- Revisado: 29 módulos de construção + 9 conjuntos agrupados + 8 individuais funcionais (+ itens utilizáveis por tipo) = **46 assets de produção**.
- Peças de cenário por cômodo: cozinha 8 peças → 2 conjuntos + 2 utilizáveis; sala 6 peças (com 6 cadeiras = 11 instâncias) → 3 conjuntos. Draw calls de cenário por interior típico: de ~20–30 para ~6–9 (antes de instanciamento).
- Variação continua existindo **dentro** dos conjuntos (cores de cobertor, potes, livros por seed/material), não como peças separadas.

## Notas
- Estilo da cozinha: medieval/antiga (lareira + fogão a lenha) — direção do proprietário.
- Masmorras seguem a mesma regra: conjuntos de decoração (altar, cela, escombros) + itens coletáveis individuais sobre prop-mounts; portas/baús de masmorra interativos individuais.
- A matriz das 10 moradias não muda; os conjuntos entram nas receitas por cômodo.
