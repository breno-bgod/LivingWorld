# Oceano, águas interiores e atmosfera

Adaptação do conceito de ondas com ray marching e atmosfera fornecido pelo usuário, para o terreno e câmera ortográfica do Living World. O shader anterior de água foi substituído; a hidrologia, a malha recortada pela profundidade e a física do jogador foram preservadas. A classificação oceano/rio/lago deriva dos fatores de hidrologia existentes, não de uma simulação de conectividade marítima.

- Ondas direcionais em múltiplas frequências, normais analíticas, deslocamento de vértices contido, espuma costeira, cristas em tempestades, transparência por profundidade, Fresnel, brilho solar e reflexo aproximado do céu.
- Lagos têm ondulações menores; rios possuem componente de onda em direção predominante +Z, aproximando o traçado existente. Não é transporte físico de água.
- Atmosfera analítica: cores do céu, iluminação ambiente e luz solar acompanham hora e tempestade. A reflexão da água usa a mesma paleta. Não é integração física Rayleigh/Mie, SSR, reflexo de objetos ou céu volumétrico.
- Qualidades: leve (3 ondas), equilibrada (mais 2 ondas de detalhe, cáusticas e chuva próxima), detalhada (3 passos locais de interseção aproximada da altura, somente para sombreamento oceânico próximo). Nenhuma delas executa ray marching atmosférico em tela inteira. A superfície recortada permanece a mesma.
- Menu: Visitar costa localiza uma margem seca vizinha a água classificada como mar. Visitar lago continua disponível.
- A geometria hídrica existente é grosseira. A maior parte da aparência das ondas vem do sombreamento; a deformação não atualiza colisões, natação ou nível de água. Não há ondas quebrando fisicamente, marés ou expansão do oceano além do mapa.

Teste: F5, Menu > Visitar costa, testar as três qualidades, Chuva/Tempestade, e comparar com Visitar lago. Observe a transição de manhã/noite e verifique a margem. O código foi publicado sem execução do motor; medir FPS e validar shader no Compatibility.
