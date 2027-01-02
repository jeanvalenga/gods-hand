# Ávora · Plantação

Prancha de direção de arte na perspectiva da câmera de jogo. As cenas são ilustrações, sem implementação na ilha. As duas primeiras colunas mostram a mão ainda pressionada. A terceira mostra o resultado cultivado, com um campo vizinho em outro estágio. As medidas abaixo orientam a montagem, sem escala exata na pintura.

## Do chão à espiga

1. **Ilha.** Manter relevo e altura do chão, sem placa de terra ou estacas. O contorno cresce a partir do toque, acompanha a curva da rua e respeita a margem seca. Para diante de pedra e tronco. Junto à casa, reservar cerca de 2 m para passagem como referência visual. Evitar línguas estreitas que abracem o prédio.
2. **Terra.png.** RGB, sRGB, 512 × 512 px. Repetição nos dois eixos. Começar com 3 × 3 m por cópia, alinhada ao mundo. Terra média #955A31, sulco #693D22, torrão claro #B97642. Manter a mesma origem em plantações diferentes.
3. **Borda.png.** Máscara linear de 512 × 512 px. Preto mantém grama, branco revela terra. Repetir na horizontal ao longo do perímetro a cada 2 m. Na vertical, ler uma única vez de fora para dentro, numa faixa de 0,60 m centrada na beira. Não repetir nesse eixo. Usar só no contorno externo da união das plantações. Onde dois campos se tocam, manter terra contínua e trocar apenas o estágio do trigo. Cada um conserva sua safra e suas vagas.
4. **Trigo.** Rarear aos poucos nos últimos 0,25 m de borda externa. Desencontrar os tufos em fileiras levemente curvas. O vento inclina as pontas. Evitar silhueta de bloco. À noite, deixar o luar tingir a plantação. Só a prévia mantém luz própria.

| Estágio | Altura de referência | Sombra | Ponta |
|---|---:|---|---|
| Broto, terra à vista | 0,20 m | #54702A | #C6DF61 |
| Verde, folhas estreitas | 0,55 m | #315722 | #9CCF42 |
| Dourado, espiga cheia | 0,95 m | #AC601C | #FFE08A |
| Ceifado, palha curta | 0,08 m | #89502A | #D6A658 |

## Prévia durante o gesto

Mostrar a terra translúcida e brotos esquemáticos. Usar um fio de 2 px sobre sombra escura e uma única linha de custo junto ao limite inferior da prévia, sem cobrir a mão. Válida em #98F3A9 com visto. Inválida em #FF8267 com X sobre o ponto e motivo na linha de custo. Fundo #061D27. A amostra inválida começa sobre a água. Um campo válido que chega à margem só para de crescer ali.

| Área de exemplo | Madeira | Vagas | Comida por safra |
|---|---:|---:|---:|
| 49 m² | 2 | 4 | 35 |
| 147 m² | 6 | 12 | 105 |
| 196 m², limite | 8 | 16 | 140 |

Ao soltar, retirar o contorno e a linha. Para ocupar mais chão, iniciar outro campo encostado no primeiro.
