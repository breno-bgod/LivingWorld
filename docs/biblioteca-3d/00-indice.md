# Biblioteca Central 3D — Índice

**Projeto:** Olime Road · **Etapa:** A3 (documentação e padrões) · **Base:** main `caae2e9`
**Fontes normativas:** `AGENTS.md` (constituição v1.3 — VIS-01/02, ART-01..09, §11 A1–A9), relatório A1 (auditoria) e relatório A2 (pipeline provado). Em conflito, a constituição prevalece; este índice organiza, não substitui.

## 1. Para que serve esta biblioteca

A Biblioteca Central 3D é a referência única de organização e produção dos assets de ambiente do Olime Road. Ela existe para que:

- nenhum asset seja criado sem consultar o catálogo (reutilizar antes de criar — ART-06);
- toda peça nasça com identidade, dimensões, encaixes e materiais compatíveis com as demais (ART-03);
- kits completos de ambientes (ART-09) sejam montados a partir de peças compartilhadas, sem duplicação de fontes, malhas ou materiais;
- qualquer agente ou desenvolvedor consiga produzir, revisar e integrar uma peça seguindo os mesmos padrões, sem depender de memória de conversa.

## 2. Estrutura

```text
docs/biblioteca-3d/
├── 00-indice.md                  ← este arquivo
├── 01-padroes-producao.md        ← grade, pivôs, sockets, UV, orçamentos, QA, pipeline
├── 02-materiais-mestres.md       ← catálogo de materiais (ART-02) e valores PBR
├── 03-catalogo-assets.md         ← inventário classificado (A1) + aposentadoria dos PNGs
├── kits/
│   └── kit-casa.md               ← inventário completo do Kit Casa + matriz de 10 residências
├── piloto-a4.md                  ← especificação e aceite do piloto A4 (4 elementos)
└── previews/
    └── materiais_board.png       ← prévia dos materiais mestres na câmera do jogo

assets/biblioteca_3d/
└── materiais/<material>/         ← conjuntos PBR mestres (.png) + recurso Godot (.tres)
```

A constituição (ART-09) propõe a árvore `BIBLIOTECA_3D/` com subpastas por kit e padrões. Esta etapa adota `docs/biblioteca-3d/` + `assets/biblioteca_3d/` por ser o layout já usado pelo repositório (`docs/`, `assets/`); o conteúdo corresponde 1:1 à estrutura proposta (índice = `BIBLIOTECA_CENTRAL.md`; `01-padroes-producao.md` reúne `PADROES_DE_PRODUCAO/`; `kits/` = `KITS/`). Migrar de pasta depois é mecânico e não exige reescrever conteúdo.

## 3. Como as peças se relacionam

```text
Materiais mestres (02) ──► Peças do catálogo (03) ──► Kits por ambiente (kits/)
        ▲                          ▲                            │
        │                          │                            ▼
Padrões de produção (01) ──────────┘                  Receitas de composição
                                                      (casas, praças, vilas)
                                                               │
                                                               ▼
                                              Sistemas do jogo (obra, save, simulação)
```

- **Material mestre** é definido uma vez e referenciado por todas as peças que o usam. Nenhuma peça carrega textura própria de pedra/madeira/etc. fora da biblioteca (exceções: mapas assados por peça — normal/AO de geometria — que acompanham o GLB, ver `01-padroes-producao.md` §8).
- **Peça** é a unidade reutilizável (parede, porta, mesa, barril). Tem ID estável, ficha técnica e estado de aprovação.
- **Kit** é o inventário completo de um ambiente (casa, castelo, mercado…). Um kit referencia peças por ID; peças compartilhadas têm uma única identidade na biblioteca compartilhada.
- **Receita de composição** monta peças em uma construção (ex.: as 10 residências do Kit Casa) com seed e parâmetros persistíveis.

## 4. Sistema de IDs

Padrão: `KIT-ZONA-TIPO-NNN` (ART-09), maiúsculas, sem acentos.

| Segmento | Significado | Exemplos |
|---|---|---|
| `KIT` | Kit principal ou biblioteca compartilhada | `CASA`, `CASTELO`, `MERCADO`, `COMPART` (compartilhado), `MAT` (material) |
| `ZONA` | Zona funcional/construtiva | `EST` estrutura, `ABE` aberturas, `TEL` telhado, `COZ` cozinha, `QTO` quarto, `SAL` sala, `DEP` depósito, `EXT` área externa |
| `TIPO` | Tipo do elemento | `PAR` parede, `POR` porta, `JAN` janela, `MOB` mobiliário, `UTN` utensílio, `DEC` decoração, `FER` ferragem, `ILU` iluminação |
| `NNN` | Sequencial dentro do prefixo, nunca reutilizado | `001`, `002`… |

Exemplos: `CASA-EST-PAR-001` (parede reta), `CASA-ABE-POR-001` (porta de tábuas), `COMPART-MOB-MES-001` (mesa compartilhada), `MAT-PEDRA-001` (material mestre pedra).

Regras: ID removido não é reutilizado; variante com diferença real de geometria/função ganha ID próprio e referencia o mestre (`deriva_de`); simples troca de cor não é variante nova — é parâmetro de material.

## 5. Estados de catálogo

`Não catalogado | Inventário em elaboração | Inventário revisado | Referências em pesquisa | Referências aprovadas | Pronto para produção | Em produção | Em revisão | Aprovado | Integrado | Bloqueado | Arquivado`

Estado de documentação não prova que o modelo existe; estado de asset não prova integração. Toda mudança de estado exige evidência (captura, teste, commit) registrada na ficha.

## 6. Pipeline (resumo — detalhe em 01)

Sculta (geometria paramétrica + detalhe modelado) → Blender 5.2.5 headless (normais ponderadas, UV com densidade normalizada, bake normal/AO de high-poly, materiais da biblioteca) → GLB + injeção do canal `occlusionTexture` → Godot 4.7 (importação, colisor, captura na câmera ~45°). Sculta-only + mapas procedurais é a rota de blockout. Provado na A2 com o módulo parede frontal (131 s, 8.164 tris).

## 7. Referências aprovadas

- As 3 imagens de referência do proprietário (2026-12-12): cidade murada top-down densa, vila com telhados terracota, praça isométrica com fonte — leitura: densidade, completude, praça+fonte, mercado, ruas ligando tudo.
- Capturas da cidade texturizada (`01..04`, prova de layout aprovada como cena de teste).
- Direção VIS-01: realismo estilizado de fantasia, sensibilidade ilustrada/anime, proporções coerentes, materiais naturais ricos; câmera ortográfica ~45°.

Referências novas entram pelo processo do ART-09 (fonte, licença, o que será aproveitado e o que não será copiado) antes de orientar produção.

## 8. Decisões pendentes do proprietário (registradas, não presumidas)

1. Estilos regionais de telhado (telha terracota × palha × ardósia) por cultura/região de EIDEN — afeta variantes do Kit Casa (ver `kits/kit-casa.md` §7).
2. Paleta formal (valores finais de reboco/telha/pedra sob luz Forward+ do editor) — os valores atuais foram calibrados em OpenGL/AgX.
3. Destino das skills próprias locais pré-AI-01 (exceção documentada ou aposentadoria).
4. Envio dos chunks 3–4 da fase visual (Forward+/KayKit) — aguardando julgamento de luz no editor.
