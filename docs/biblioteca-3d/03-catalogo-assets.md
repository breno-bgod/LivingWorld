# Catálogo de Assets

**Etapa:** A3 · Semeado a partir da auditoria A1 (classificações) e das decisões do proprietário (2026-12-13: PNGs aposentados). Este catálogo é o registro vivo: consultar antes de criar; atualizar estado somente com evidência.

## 1. Classificações

`Aprovado | Melhorável | Substituição necessária | Ausente | Quebrado | Duplicado | APOSENTADO` (APOSENTADO = decisão do proprietário de não usar; permanece apenas até o substituto validar).

## 2. Inventário

### 2.1 Produção própria (Olime Asset Engine)

| ID | Elemento | Fonte / localização | Classificação | Destino |
|---|---|---|---|---|
| — | Parede frontal 2,0×2,6 m (módulo A2) | `olime-road/a2-pipeline/` (fora do repo) | Melhorável | Evolui para `CASA-EST-PAR-002` no piloto A4 (sockets + canto) |
| — | Casa v2 (monolítica) | `sculta-test/pecas2/casa.*` | Melhorável | Fonte geométrica do Kit Casa; decompor em módulos A4 |
| — | Fonte v2 | `sculta-test/pecas2/fonte.*` | Melhorável | Piloto A6 (água do sistema compartilhado) |
| — | Muralha+torre v2 | `sculta-test/pecas2/muralha.*` | Melhorável | Kit Castelo/Muralha (A6/A7); modularizar segmentos |
| — | Barraca v2 | `sculta-test/pecas2/barraca.*` | Melhorável | Kit Mercado (A7) |
| — | Peças v1 (4) | `sculta-test/pecas/` | Duplicado (histórico) | Arquivar como blockout; não usar |
| — | Lote 1: espada, escudo, casa-vila2, árvore+LOD, barril, caixote, poste-lamparina, cerca | `livingworld-sculta-test/` | Melhorável | Passe de detalhe+PBR (A4/A7); árvore vira referência RootCause |
| MAT-* | 6 materiais mestres | `assets/biblioteca_3d/materiais/` | **Aprovado (A3)** | Base de todas as peças de kit |

### 2.2 No repositório (sistemas e apresentação atual)

| ID | Elemento | Localização / uso | Classificação | Destino |
|---|---|---|---|---|
| — | Casas da vila (primitivas) | `scripts/society.gd` (build_house) | Substituição necessária (visual) | Kit Casa substitui a apresentação (A5), sistemas preservados |
| — | Peças modulares de código (82 peças/10 kits) | `scripts/modular_parts.gd`, `modular_recipes.gd` | Melhorável | Estrutura de dados reaproveitada; geometria nova A4 |
| — | Edifícios ilustrados 2D (58 modelos) | `scripts/illustrated_buildings.gd` | **APOSENTADO** | Substituídos por kits 3D (mapa §3) |
| — | Vegetação ilustrada | `scripts/illustrated_vegetation.gd`, `illustrated_wood.gd` | **APOSENTADO** | Kit Floresta/vegetação própria (A7) |
| — | 190 PNGs `assets/vegetation_local/` | usados pelos ilustrados | **APOSENTADO** (licença não verificada) | Remoção só após substitutos validados (sequência §3) |
| — | Fábrica de humanoides primitivos | `scripts/animation/primitive_humanoid.gd` | Aprovado como placeholder | Personagens adiados (§8); produção na A8 |
| — | Caminhos pixel/VAT/sprites | `pixel_bones.gd` etc. | Melhorável | Decisão A3/A4: modo consistente ou aposentadoria; não misturar (VIS-01) |
| — | Terreno/vegetação por código | `scripts/world.gd`, `trees.gd` | Melhorável | Espécies RootCause + instanciamento (A7) |
| — | Gruta Fria (primitivas) | `scripts/cave.gd` | Melhorável | Kit Caverna/Ruína (A7); migração de cena pendente |
| — | Vila .scn legada | `assets/village/` | Melhorável | Biblioteca de vegetação/props (A7) |

### 2.3 Terceiros licenciados (reserva/referência)

| Elemento | Origem/licença | Classificação | Uso |
|---|---|---|---|
| Quaternius (nature/village/props/fantasy) | CC0 | Aprovado (reserva) | Referência/fallback; produção própria tem prioridade |
| Kenney (castle/fantasy town/nature) | CC0 | Aprovado (reserva) | Silhueta de castelo local; cuidar da coesão visual |
| KayKit Adventurers + animações | CC0 | Melhorável (não integrado à main) | Placeholder de personagem; envio aguarda chunks 3–4 |
| Soresa (lobo, galinha, cavalo…) | Comercial (sampler) | Aprovado (reserva) | Fauna placeholder; produção definitiva A8 |
| EMA anime | CC0 | Reserva | Teto visual opcional; 76k tris — medir antes |
| Staging completo (~302 MB) | licenças em `ASSETS.md` | Aprovado (reserva) | Fora do repo; nada entra sem ficha+licença |

### 2.4 Ausências (por kit — detalhe no Kit Casa)

Interiores mobiliados, sobrado, fundação em declive, keep de castelo, mecanismos de portão, mercado completo (balanças, produtos, sinalização), kits Jardim/Fazenda/Floresta, espécies de árvores, água dinâmica na fonte, variações de riqueza/conservação. Cada ausência vira item de inventário do kit correspondente com estado `Inventário em elaboração`.

## 3. Aposentadoria dos 190 PNGs — mapa de substituição

Decisão do proprietário (2026-12-13): **não usar mais**; substituir por objetos feitos por nós. Nada é apagado antes do substituto validar (diretriz §8).

| Grupo aposentado | Consumido por | Substituto | Etapa |
|---|---|---|---|
| `building_*` casas/edifícios da vila (58 modelos) | `illustrated_buildings.gd` ← `society.gd` | Kit Casa (apresentação das casas) | A5 (após piloto A4/A6) |
| `building_castle_keep/royal` e demais castelos | idem + distrito | Kit Castelo (muralha/torre v2 modularizadas + keep novo) | A6/A7 |
| `mod_*` peças ilustradas (82) | `modular_parts.gd`, catálogo/distrito | Peças do Kit Casa/Mercado no distrito-vitrine | A5/A7 |
| Vegetação ilustrada (bush/herb/crown/branch/dead/log/stump/wood_pile — 50 PNGs) | `illustrated_vegetation.gd`, `illustrated_wood.gd` | Vegetação própria Kit Exterior (A5) | **REMOVIDO na A5** (substitutos validados; loaders de card apagados) |
| Texturas da pasta | idem | Materiais mestres MAT-* | A3 (prontos) / A5 |

Sequência de remoção (registrada na A2): substituir apresentação (A4–A6) → vegetação/kits (A7) → remover loaders (`illustrated_*.gd`, IDs `mod_*` sem uso) e a pasta `assets/vegetation_local/` em branch com suíte verde e diff revisado. Até lá: placeholder local apenas, fora de qualquer build comercial.

**Execução A5 (2026-12-13):** os 50 PNGs de vegetação/madeira e os loaders mortos (`illustrated_wood.gd`, cards de `illustrated_vegetation.gd`, shader) foram removidos após a integração do Kit Exterior (árvores/clusters/grama/flora/pilhas no mundo real, suíte verde). Restam 140 PNGs `building_*`/`mod_*` + `illustrated_vegetation.art()` apenas para previews de catálogo/distrito, até os substitutos do Kit Casa (A6/A7). Teste de integração atualizado: 140 PNGs.

## 4. Regras de manutenção do catálogo

- Item novo entra com ID, ficha (modelo ART-09), licença/origem e estado — nunca "sem registro".
- Mudança de estado exige evidência linkada (captura, teste, commit).
- Item compartilhado tem uma identidade; kits referenciam o ID.
- Duplicado descoberto vira `Duplicado` com ponteiro para o mestre; remoção só com substituto validado.
