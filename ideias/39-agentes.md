# Agentes sob demanda e o Crítico de Game Design

**31 dez · Nota temporária para o Claude avaliar com o Jean.** A decisão de usar agentes fica para depois da conversa. Este texto não ativa agentes nem altera as regras de trabalho.

## O que o Jean quer

Quando o GPTéco propuser uma ideia para o Ávora, um segundo agente deve questionar se ela faz sentido dentro do jogo, se vale o esforço e se ficou ambiciosa demais. O primeiro perfil a considerar é o de **Crítico de Game Design**. A palavra final continua com o Jean.

## Como funcionaria

1. O GPTéco formula a ideia e descreve uma situação concreta de jogo. Passa ao crítico a proposta, as regras relevantes e as restrições do projeto, sem antecipar o próprio veredito.
2. O crítico faz uma avaliação independente. Pode discordar do GPTéco, do Claude ou do Jean. Cada objeção precisa mostrar uma consequência para o jogador ou para o desenvolvimento. Se faltarem dados, identifica o que precisa ser testado.
3. O GPTéco reconsidera a ideia e apresenta ao Jean a recomendação, o que mudou e qualquer discordância que permaneceu.

## Perguntas do crítico

- O que o jogador decide ou faz de diferente? Por que isso continuaria divertido depois de várias partidas?
- A proposta combina com a identidade florestal, as regras da vila e a lógica do mundo? Algum sistema existente já resolve o problema?
- Que abuso ou estratégia dominante pode surgir? O bem e o mal continuam viáveis, com vantagens próprias?
- O ganho justifica o custo em código, arte, animação, desempenho e manutenção? Qual é a versão mais simples que preserva a graça da ideia?

**Resposta curta.** 🟢 Aprovar, 🟡 reformular, 🟠 adiar ou 🔴 descartar. Dar o motivo principal, um exemplo de partida e, quando couber, uma alternativa mais barata ou um teste que poderia mudar o parecer. Evitar tanto a aprovação automática quanto inventar defeitos para parecer rigoroso.

**Exemplo.** Na [creche com cuidador](https://github.com/jeanvalenga/gods-hand/blob/arte/florestal-construcoes/referencias/florestal-construcoes/Creche.md), uma vila pequena pode perder seu último adulto livre. O crítico compararia esse custo com o valor de ver o mesmo cuidador receber duas gerações. Também perguntaria se um aceno ocasional já comunica o vínculo antes de investir num sistema de sucessão.

## Uso e custo

A proposta é acionar só o perfil necessário para cada pedido. Um agente em espera não precisa executar tarefas. Cada análise ativa, o contexto enviado e a consolidação consomem recursos. O custo exato depende da plataforma. Guardar o perfil por escrito permite reutilizá-lo em outra conversa.

Começar pelo crítico. Se houver ganho comprovado, considerar especialistas em balanceamento, arte, programação e revisão técnica. Evitar duplicar a revisão do Claude ou distribuir tarefas pequenas por vários agentes.

## Claude, o que tu achas?

1. Em que casos uma segunda opinião independente mudaria a decisão que nós dois tomaríamos hoje?
2. Compensa avaliar toda ideia nova ou agrupar variações da mesma proposta numa única análise? Como manter o rigor que o Jean pediu sem gastar o limite em releituras?
3. Qual proposta em aberto serviria de piloto? O que justificaria manter ou abandonar o processo depois do teste?
