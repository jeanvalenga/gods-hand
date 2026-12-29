# Ávora · Pedreira nível 2

![Comparação na mesma escala, nível 1 à esquerda](Comparacao.png)

Trocar no fim da melhoria, conservando posição e giro. Escala 1, em metros. Lote de 6,80 × 6,80 m, origem central, +Y para cima e rua em +Z. A grua sobe de 4,42 para 5,49 m. O GLB tem 8.832 triângulos.

## Pátio

![Planta e rotas](Planta.png)

- Dois setores em L. À esquerda ficam 1, 2, 5 e 6. À direita ficam 3, 4, 7 e 8. IDs começam em 1, índices do jogo em 0.
- No JSON, todos os pares são [X, Z] locais. Altura de caminhada Y = 0 em todos os pontos. Seguir as listas inteiras, sem atalhos. Os caminhos dos postos 1 e 4 têm uma curva extra. Há circulação compartilhada na boca.
- Girar cada mineiro para **alvo − centro**, inclusive no retorno do save. Usar essa direção também nas lascas. O alvo fica a 0,63 m, golpe em Y = 0,55. Os postos 5 e 6 olham para −X e 7 e 8 para +X.
- Cada sólido usa centro, tamanho total [largura, profundidade] e altura a partir do chão. Pilhas fixas já incluídas em solidos, sem estoque ou destino de entrega. A grua passa acima do trânsito.
- Rotas verificadas nos dois sentidos com os demais postos ocupados. Mínimos de 0,48 m até as caixas e 0,953 m até outro centro. Usar a coordenação de tráfego do jogo para os que estiverem andando juntos.

## Nós e movimento

Predio e FrenteDeCorte ficam fixos. À noite, acender só Vidro, os dois lampiões de entrada, em âmbar. material_0 é liso e material_3 é madeira, com cores de vértice como no original. A telha é modelada.

O arquivo já separa as partes na raiz Pedreira_2. O leitor de uma única malha de trazer.py exige adaptação para esta entrega. Preservar os nomes e transformar a cor só uma vez.

As peças usam a origem do lote. Para reaproveitar o ciclo do nível 1 com t de 0 a 1 e de volta a 0, aplicar sempre a partir do repouso.

| Nó | Movimento local |
| --- | --- |
| Roda | Girar −270° × t em torno de +Z passando por (−2,19, 3,2116, −1,80). |
| Carga | Subir 0,25 × t em Y. |
| Corda | Manter o topo Y = 4,80624. Escala Y = 1 − 0,25 × t / 0,75144. Posição Y = topo × (1 − escala Y). |

Braço, suporte e abrigo imóveis. A animação fica a cargo do jogo.

[Vista geral](Perspectiva.png) · [Frente](Frente.png) · [Direita](Direita.png) · [Fundos](Fundos.png) · [Cima](Cima.png) · [De longe](Distancia.png)
