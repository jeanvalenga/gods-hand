# Ávora · Milagre da Cura

A mão protege um broto de luz, com duas folhas e uma estrela. O medalhão continua no dorso. Ao soltar, a estrela desce ao chão e as folhas se abrem. A roda fica onde pousou, mesmo que a mão se afaste.

## Prancha

Estudo visual sobre a ilha de Ávora. As imagens são referências estáticas. Os cinco enquadramentos usam a mesma câmera e a textura desta pasta. A mão em Mao.jpg é uma referência de pose para a direção florestal.

- **Brotando, 0 a 1 s.** O limite de 8 m acende por inteiro. Fios de névoa nascem do centro e se espalham rente ao gramado. A expansão é só visual.
- **Cheia, 1 a 9 s.** O centro continua fixo. As faixas deslizam em curvas baixas, com espaços transparentes. Na prancha ficam entre 0,095 e 0,415 m do chão. Em ladeira, acompanhar o relevo. Evitar volume acima da cintura, coluna de fumaça ou gotas.
- **Sumindo, 9 a 10 s.** As folhas perdem o brilho e o aro desaparece no lugar. A área não encolhe.
- **Sinal.** Uma estrela entre duas folhas sobre cada aliado que está recuperando vida. Ao lado da barra quando ela estiver visível. Desaparece ao sair, completar a vida ou terminar o efeito. Reservar o brilho marfim também no Eclipse.

60 de Fé. Até metade da vida máxima em 10 s dentro da área, para aldeões, soldados e Tutu aliados. As cores não mudam o efeito.

| Alinhamento | Névoa | Fios de luz |
|---|---|---|
| Equilíbrio | #26CA98 | #EEFFBB |
| Aurora | #76DA79 | #FFF3A0 |
| Eclipse | #9360DA | #81FFE0 |

## Arquivos

- **Cura.svg** · branco, fundo transparente, 28 × 28. Na base 214ec58, Chuva e Fogo têm botões BotaoFrio de 104 × 66 com texto e custo, sem ícone próprio em milagres.gd. Usei o padrão de 28 px das abas como referência. O SVG é escalável.
- **Sinal.svg** · branco, fundo transparente, 16 × 16. Na prancha recebe #FFFED0, borda #16483A e halo suave. Não precisa de texto.
- **Nevoa.png** · cinza com alfa, 256 × 256. Repetição nos dois eixos. Multiplicar o cinza pela cor da névoa e usar o alfa para a densidade. Para partículas individuais, suavizar as bordas do quadrilátero no material. A textura inteira é contínua e não tem margem transparente.
- **Prancha.jpg** · 1920 × 1210, fases, alinhamentos e pose.
- **Mao.jpg** · referência da mão antes de soltar.
