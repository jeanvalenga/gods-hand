# Como abastecer bairros distantes?

Para discutir com a 2.2. O armazém junto da praça está cheio e o do outro bairro ainda tem vaga. Um aldeão deve procurar o mais próximo acessível com espaço. Quando todos lotarem, usar o pátio próximo. Sem transferências automáticas.

A proposta recebida mantém estoques locais e mostra a soma no HUD. O estoque compartilhado seria mais simples, mas permitiria retirar material do outro lado da ilha sem viagem. Conferir o [plano da 2.2](../planejamento.md#armazéns-na-22).

Pergunta para a revisão da 2.2. Como avisar que uma obra espera material distante mesmo quando o HUD mostra saldo suficiente?

## Discussão de 20/12 · proposta para a Alpha

- Testar 100 madeiras e 50 pedras por armazém, com limites independentes. Comida no celeiro. Um modelo na 2.2, uma ampliação de capacidade na etapa de reformas.
- Exibir toras e pedras em espaços próprios dentro do lote, proporcionais ao saldo local. São a imagem do estoque, sem duplicar as pilhas soltas. Ao apontar, mostrar quanto está reservado.
- Entrega automática pelo caminho acessível mais curto. HUD soma os armazéns. Se a obra parar, distinguir material a caminho, reservado e sem acesso. Sem prioridades manuais por enquanto.
- Ordem para discutir com Jean. Depois da 2.2, antecipar campo, celeiro, profissões básicas, consumo e fome. Avaliar uma partida até 40 antes de pavimentação, melhorias e demolição.

## Referências consultadas em 20/12

O [código de economia de Widelands](https://github.com/widelands/widelands/blob/master/src/economy/economy.cc) busca o armazém mais próximo na rede de caminhos. Um [relato sobre materiais próximos ignorados](https://github.com/widelands/widelands/issues/3080) ilustra a dificuldade de entender a escolha da fonte. É um caso individual. Não foi possível consultar os fóruns da Steam nem o guia de Farthest Frontier nesta rodada.

Teste sugerido em Ávora. Com um armazém próximo inacessível e outro distante ligado à obra, verificar se o jogador entende de onde vem a entrega sem abrir menu.
