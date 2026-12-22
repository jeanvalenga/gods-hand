# Decorações urbanas e luz da noite

**Ideia futura (Jean, GPTÉCO e Claude, 22 dez).** Para depois da Fase 3, junto das melhorias de construção. Não implementar agora. A 3A já traz a noite barata (janelas acesas, estrelas, lua, templo dourado), sem luz dinâmica nova.

## Proposta

Uma categoria de **decorações urbanas** para colocar na cidade:

- Tochas de madeira.
- Lampiões de rua.
- Braseiros de pedra.
- Bancos de praça.
- Estátuas e fontes.
- Jardins e canteiros de flores.

Luz em três níveis pela distância da câmera, para ter dezenas sem perder FPS:

| Distância | Iluminação |
|---|---|
| Perto | Luz real limitada, sem sombras dinâmicas |
| Média | Chama animada e luz simulada no chão (mancha pintada) |
| Longe | Só brilho emissivo |

Validar na GTX 1050 Ti antes de decidir. Luz de verdade pesa muito nessa placa.

## Situação de jogo

De noite, o jogador olha a praça: algumas janelas ainda acesas, outras apagadas, o templo dourado, a lua refletindo na água, um aldeão voltando tarde. Uma fileira de tochas marca a rua principal até o templo.

## Para a Fase 4 em diante

As tochas podem ter função: o aldeão se sente mais seguro ou fica até mais tarde na praça. Discutir quando houver necessidades e sono.

## Pergunta

Quais decorações entram primeiro, e alguma delas deve custar pouco o bastante para o jogador espalhar à vontade?
