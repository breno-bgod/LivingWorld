# World Chronicles — primeira fase
Quatro módulos em scripts/chronicles: archive (arquivo histórico), demography (censos), genealogy (índice de pessoas), browser (interface). Mantém o projeto original.
- Arquivo durável de acontecimentos políticos e expansão, população, nascimentos, mortes, migrações e abandono/retorno, com censos a cada 360 dias. Comércio contabilizado por entregas anuais por território, não cada transação individual. Não remove comunidades vazias nem cria repovoamento artificial.
- Vila inicial registra censos e biografias existentes; o arquivo político detalhado regional não substitui o conselho local.
- Genealogia consulta pais, filhos e até quatro gerações ascendentes/descendentes (até 100 resultados por direção); utiliza UID global para migrantes, mantém falecidos. Biografias já existentes são consultadas integralmente, não duplicadas no arquivo. Governantes são identificáveis por registros pessoais e censos; não há genealogia dinástica independente.
- Menu Crônicas do mundo: eventos por território/categoria, censos, busca por nome/UID, paginação de 60 resultados. Índice reconstruído apenas ao abrir. Sem processamento por frame.
- Save preserva o arquivo. Saves antigos importam apenas logs recentes ainda disponíveis, sem reconstruir fatos perdidos. O início do arquivo é explicitado. Dados históricos crescem com o tempo; não foi validado ainda um século de simulação, nem limite de tamanho do save para longos períodos.
- Testes de cinco anos, persistência, migração/genealogia, abandono/retorno controlados e abertura da interface.
