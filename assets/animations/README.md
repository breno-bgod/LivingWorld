# Living World — Biblioteca de animações

Arquivos GLB reais, licença CC0-1.0. Consulte manifest.json para os clipes exatos, autoria, origem, espelho, tamanho e SHA Git de cada arquivo.

## Integração

- humanoids/kaykit: Rig_Medium; locomoção, esquivas, combate, magia, interações, poses sociais e ferramentas.
- animals/quaternius: esqueletos específicos para cada espécie.
- .gdignore impede a importação automática pelo Godot: estes arquivos são fontes de conversão offline, não modelos a instanciar no mundo atual.
- O jogo usa Sprite3D e articulações pixeladas procedurais (scripts/animation/pixel_bones.gd). Não é compatível diretamente com trilhas Skeleton3D. Próxima fase: amostrar articulações, projetar na câmera atual, retarget para proporções fixas, gerar poses compactas, validar transições, direção, apoio dos pés, alcance e eventos de combate e conectar ao controlador de ações. Animais exigem mapas de ossos separados.
- Compartilhar dados de poses, aplicar LOD e simular eventos fora da área ativa. Preservar project.godot e assets atuais.

## Licença e origem

Kay Lousberg / KayKit: https://kaylousberg.com/game-assets/character-animations (CC0). Espelho: https://github.com/NoLimitNexus/game-models (somente clipes KayKit, sem arquivos autorais do espelho).
Quaternius: https://quaternius.com/packs/ultimateanimatedanimals.html (CC0). Espelho: https://github.com/trebeljahr/quaternius-showcase/blob/main/LICENSES.md.
Licença: https://creativecommons.org/publicdomain/zero/1.0/legalcode

## Segunda ampliação

Adicionados cinco mamíferos e um pato; dois GLBs derivados e otimizados das bibliotecas Quaternius UAL1/UAL2, com 37 clipes selecionados (não são os packs completos). Licenças e nomes exatos no manifesto. As animações do pato são apenas Idle e Walk. UAL1/2 integrais, KinemIQ, demais animais de fazenda, peixes, aves, répteis e insetos continuam pendentes. KinemIQ reutiliza movimentos UAL: deduplicar antes da incorporação.

## Estado

Biblioteca de fontes incorporada; retargeting, integração visual e testes Godot pendentes. Não altera o comportamento nem os modelos existentes.
