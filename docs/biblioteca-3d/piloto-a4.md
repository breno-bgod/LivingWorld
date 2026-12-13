# Piloto A4 — Exterior (vegetação + chão)

**Objetivo:** provar, em peças reais julgadas na câmera ~45° do jogo, que o Kit Exterior (`kits/kit-exterior.md`) atinge o padrão VIS-01/ART-05 antes da produção em massa. Aprovado o piloto, a produção do kit segue; reprovado, ajusta-se o padrão — não se produz em massa sobre base fraca.
**Ordem:** Exterior primeiro (decisão do proprietário, 2026-12-13). O piloto estrutural do Kit Casa (evolução do módulo A2) vem depois, na produção do segundo kit.

## Elementos do piloto

### (a) Cluster de árvores — EXT-ARB-CLU-001 (8×8 m)
- Composição: 5–7 troncos com flare/raízes, copa fundida em volumes agrupados (3 alturas de copa), sub-mato na base.
- Entregáveis: LOD0 (≤12.000 tris), LOD1 (≤4.000), impostor (cards cruzados com copa assada), colisor perimetral único, ficha técnica.
- Pipeline: Sculta/RootCause (estrutura) → Blender (bake normal/AO, decimation LOD) → GLB + injeção de oclusão → Godot.

### (b) Árvore hero — EXT-ARB-ARV-001 (largas)
- Tronco Ø0,6, altura 8 m, raízes expostas, 3–4 galhos primários, copa em 5–7 volumes com variação; sub-malhas tronco/galhos/copa separáveis (vento/corte).
- Variantes do piloto: adulta + jovem (escala/copa) para provar variação.
- LOD0 ≤6.000 tris, LOD1 ≤2.000, impostor; colisor cilíndrico no tronco; compatível com `trees.gd` (species/health/state, corte → toco EXT-ARB-ARV-006).

### (c) Patch de chão de teste (blend + ladrilhos)
- Cena de teste 40×40 m no jogo: grama → estrada de terra (bordas "mato comido") → areia → margem de água; trecho de rua 2 m de largura × 12 m com os **5 estados** de ladrilho + peças de borda (EXT-CHA-LAD-004/005/006/007).
- Shader de blend da A3 (`assets/biblioteca_3d/chao/chao_blend.gdshader`) evoluído: splat por setor gerado dos campos do terreno (não mais textura manual), height-blend, faixa úmida na margem.
- Capturas a 45° (mesma câmera das prévias A3) + close das transições.

### (d) Conjunto de rochas + mato/grama
- Rochas: EXT-GEO-ROC-001/002/003 (3 silhuetas, desgaste esculpido, variante musgo).
- Vegetação baixa: EXT-VEG-ARB-001, EXT-VEG-MAT-001, EXT-VEG-GRA-001/003 (tufos de geometria), EXT-VEG-PLA-001/003.
- Cena de medição: 200 instâncias mistas (clusters/heroes/rochas/tufos) via MultiMesh.

## Critérios de aceite

| Critério | Como verificar | Meta |
|---|---|---|
| Volume de floresta legível a 45° | Captura da cena de medição na câmera do jogo; julgamento do proprietário | Floresta lê como floresta (não como objetos soltos); sem buracos de "nada" entre copas |
| Blend sem costura dura | Captura do patch + close das bordas | Transições terra↔grama, areia↔água, ladrilho↔terra sem linha reta/costura visível |
| Estados de ladrilho distinguíveis | Captura da rua | Novo/velho/sujo/quebrado/mato identificáveis a 45° sem legenda |
| Orçamentos | Ficha + contagem na cena de medição | Tris por peça ≤ orçamento; cena de 200 instâncias: total de tris e draw calls registrados (MultiMesh = 1 draw call por malha/LOD) |
| Instanciamento medido | Log da cena de medição (headless) | Nº de instâncias, tris totais, draw calls por LOD — números, não estimativas |
| PBR completo | QA `01-padroes-producao.md` §11 | Conjuntos completos + `occlusionTexture` presente no GLB |
| Colisão | Teste na cena (personagem placeholder) | Tronco/rocha/cluster colidem; tufos/mato não bloqueiam |
| Coesão | Captura conjunta | Mesma família visual (paleta/materiais mestres), sem peça "de outro projeto" |

FPS não é critério do piloto (VM sem GPU; mede-se no editor/moto g04s pelo proprietário com o roteiro). O piloto entrega os números que permitem estimar custo.

## Checklist de prontidão (A3 → A4)

- [x] Referências aprovadas: imagens do proprietário (densidade/completude) + constituição VIS-01.
- [x] Materiais mestres do exterior prontos e validados em captura (grama, terra, areia, ladrilho ×5, casca, folha, rocha).
- [x] Pipeline travado (A2): Sculta → Blender headless bake → GLB + injeção de oclusão → Godot.
- [x] PoC de blend capturada (patch 40×40, 45°).
- [x] Inventário do kit com orçamentos/colisão/instanciamento (`kits/kit-exterior.md`).
- [ ] Decisões artísticas do proprietário: espécies por bioma, tom da grama, fronteira acessível/inacessível, ladrilho × terra por assentamento (kit-exterior §8).
- [ ] Validar RootCause (espécies/variações) ou produzir heroes em Sculta+Blender — decidir no início da A4 com teste de 1 espécie.
- [ ] Skill `blender-environment-kits`: instalação pendente de confirmação do proprietário (leitura feita; instalação bloqueada por verificação de segurança — ver relatório A3).

## Ordem de produção do piloto

1. Patch de chão (c) — destrava o julgamento de blend/estados cedo (maior risco visual).
2. Árvore hero (b) — define a família de vegetação (casca/copa/vento).
3. Cluster (a) — deriva da hero (mesma família, volume fundido).
4. Rochas + mato/grama (d) — completa a cena de medição.
5. Cena de medição + capturas + números → julgamento do proprietário → produção do kit (A7) ou ajuste de padrão.

## Nota — piloto do Kit Casa (posterior)

Quando o Kit Casa entrar em produção: (a) parede estrutural = evolução do módulo A2 ao contrato (sockets + canto PAR-004, teste de encaixe 2 módulos + canto), (b) mesa de cozinha, (c) lamparina + caixa de flores, (d) pedra gasta com musgo. Especificações-base já estão em `kits/kit-casa.md`.
