# Materiais Mestres (ART-02)

**Etapa:** A3 · Conjuntos gerados e validados no Godot nesta etapa: `assets/biblioteca_3d/materiais/` · Prévia: [previews/materiais_board.png](previews/materiais_board.png) (esferas + planos 2×2 m, câmera ~45°, sol quente, AgX).

## 1. Regras da biblioteca de materiais

- Um material mestre por família/superfície; peças referenciam `MAT-*`, nunca carregam textura própria fora da biblioteca (mapas assados por peça são exceção documentada).
- Conjunto completo por material: **BaseColor (sRGB), Normal (linear, OpenGL/+Y), Roughness (linear), AO (linear), Height (linear)** e **Metallic (linear)** quando metálico.
- Texturas tileáveis 1024²; escala física: **1 repetição = 2×2 m** (uv1_scale triplanar 0,5; ~512 px/m).
- Geração nesta etapa: albedo pintado procedural determinístico (seeds fixas, gerador versionado fora do repo de jogo) + height autorado; normal/AO derivados analiticamente do height (tileável, sem costura). Bake de geometria (normal/AO de high-poly) continua sendo por peça, no pipeline A2 — o mestre fornece a superfície; a peça fornece o relevo estrutural.
- Desgaste (sujeira, umidade, musgo, descoloração) entra por máscaras/seed sobre o mestre (ART-04), não como material novo.

## 2. Catálogo

| ID | Material | Estado | Uso principal |
|---|---|---|---|
| MAT-PEDRA-001 | Pedra aparelhada (ashlar) | **Pronto (A3)** | Fundações, bases, muralhas, poços |
| MAT-REBOCO-001 | Reboco quente | **Pronto (A3)** | Paredes de casa (enxaimel) |
| MAT-MADEIRA-VIGA-001 | Madeira de viga (escura) | **Pronto (A3)** | Vigas, postes, enxaimel |
| MAT-MADEIRA-TABUA-001 | Madeira de tábua | **Pronto (A3)** | Portas, pisos, móveis, cercas |
| MAT-TELHA-001 | Telha terracota (meia-cana) | **Pronto (A3)** | Telhados |
| MAT-FERRO-001 | Ferro forjado c/ ferrugem | **Pronto (A3)** | Ferragens, bandas, argolas, ferramentas |
| MAT-PEDRA-002 | Pedra irregular (rubble) | A definir (A4/A7) | Muros rurais, ruínas |
| MAT-PEDRA-003 | Pedra erodida/musgo | A definir (A5) | Estados envelhecido/abandonado |
| MAT-MADEIRA-CASCA-001 | Casca de árvore | A definir (A7) | Vegetação RootCause |
| MAT-TECIDO-001 | Tecido (lona/roupa) | A definir (A4) | Barracas, cortinas, sacos |
| MAT-COURO-001 | Couro | A definir (A7) | Selas, bolsas, foles |
| MAT-VIDRO-001 | Vidro aceso (emissivo) | A definir (A4) | Janelas à noite, lamparinas |
| MAT-AGUA-001 | Água | Sistema do jogo | Fontes/rios usam o sistema compartilhado (ART-05), não textura estática |
| MAT-CRISTAL-001 | Cristal (cristalpunk) | A definir | Magia/ambiente — cânone a aprovar |

## 3. Conjuntos prontos — valores

### MAT-PEDRA-001 · Pedra aparelhada
- Albedo: blocos 4×8 por repetição (bloco ≈ 0,5×0,25 m), base sRGB ≈ (158,150,136) com variação por bloco ±18%; argamassa (96,90,80).
- Height: blocos em relevo com chanfro, argamassa rebaixada. Normal strength 2,6.
- Roughness: 0,80–0,98 (média ~0,9). Metallic 0.
- Uso: fundação/base de parede (fiadas), muralha, poço, degraus. Variações futuras: rubble (MAT-PEDRA-002), erodida (003).

### MAT-REBOCO-001 · Reboco quente
- Albedo: base sRGB ≈ (199,187,160) após calibração A2 (×0,93 sobre 214,201,172 — não estoura sob sol+AgX); manchas suaves, grão fino, fissuras raras.
- Height: ondulação leve. Normal strength 0,7 (recurso Godot) / 1,1 (geração).
- Roughness: 0,82–0,94. Metallic 0.
- Uso: painéis de enxaimel, paredes internas. Tintas regionais (branco, ocre, azul) serão variantes por parâmetro `albedo_color` sobre o mesmo conjunto — decisão de paleta regional pendente do proprietário.

### MAT-MADEIRA-VIGA-001 · Madeira de viga
- Albedo: veio vertical escuro (122,86,54)→(74,50,30), nós raros.
- Roughness: 0,78–0,92. Metallic 0. Normal strength 0,8.
- Uso: vigas, postes, diagonais de enxaimel, estruturas.

### MAT-MADEIRA-TABUA-001 · Madeira de tábua
- Albedo: 5 tábuas por repetição (tábua ≈ 0,4 m), veio vertical, juntas escuras, nós.
- Roughness: 0,78–0,92. Metallic 0. Normal strength 0,9.
- Uso: portas, pisos, móveis, cercas, barracas. Orientação: veio ao longo de V; rotacionar UV/triplanar conforme a peça.

### MAT-TELHA-001 · Telha terracota
- Albedo: meia-cana 8 colunas × 6 fileiras por repetição (telha ≈ 0,25×0,33 m), base (184,92,66) com variação por telha, sombra de sobreposição, musgo leve ocasional.
- Height: curva da meia-cana + degrau de fileira. Normal strength 1,0.
- Roughness: 0,80–0,95 (musgo mais áspero). Metallic 0.
- Uso: telhados. **Decisão pendente:** estilos regionais (palha, ardósia, telha plana) por cultura de EIDEN — ver kit-casa §7.

### MAT-FERRO-001 · Ferro forjado
- Albedo: base (52,54,58) escovado; ferrugem (128,74,44) em manchas.
- Metallic: 1,0 no metal limpo → 0,15 na ferrugem (mapa). Roughness: 0,42–0,67 limpo, até ~1,0 na ferrugem.
- Normal strength 0,6. Uso: bandas, argolas, dobradiças, pregos, ferramentas, suportes de lamparina.

## 4. Recursos Godot

Cada material tem `<material>.tres` (StandardMaterial3D) ao lado dos mapas: triplanar mundial ligado, `uv1_scale` 0,5 (repetição a cada 2 m; ferro 1,0 por ser usado em peças pequenas), `ao_light_affect` 0,6, repeat ligado. Peças de kit podem desligar o triplanar e usar UV própria com a mesma densidade (§5 dos padrões) — o mestre não muda.

## 5. Validação (A3)

- Importação headless limpa; captura de prévia a 45° gerada (`captures/a3_materiais/`), 0 SCRIPT ERROR.
- Leitura: pedra mostra relevo de bloco sob luz rasante; telha lê as fileiras; ferro lê escuro/metálico com ferrugem; madeiras distinguíveis (viga × tábua); reboco sem estourar após calibração.
- Limite conhecido: prévia em OpenGL/Compatibility; o julgamento final de paleta é no editor do proprietário com a luz de produção.
