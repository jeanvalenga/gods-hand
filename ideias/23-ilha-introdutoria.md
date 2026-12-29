# 23 · Como apresentar o jogo sem assustar?

**Decisão do Jean, 23/12/2026: quer uma ilha introdutória antes da campanha, prólogo da história e tutorial dentro do mundo.** Nome provisório: Ilha 0, O Despertar. **Aprovado em 23 dez:** a ilha, a hora de fazer e o tamanho, de 8 a 10 moradores, porque o objetivo é ensinar e não crescer. O roteiro passo a passo segue em aberto até a vez dela. Nada pra implementar agora.

## O que o texto propõe

Nove passos (despertar, construir, ofícios, agricultura, famílias, poder divino, Tutu, primeira noite, encerramento), 6 a 8 moradores sem reprodutor, meta de 10 a 12, 20 a 30 min, recursos fartos, sem adversário, possível de pular, interface liberada aos poucos. Talvez vire demo na Steam.

## Opinião

**Concordo com a ilha**, e é onde mais dá pra fazer melhor que a referência: uma resenha de Black & White 2 chama o tutorial de um dos mais tediosos que já viu, com falas que não dá pra pular e poderes travados até o fim da lição. Daí quatro regras:

1. Todo passo se aprende fazendo. Se o jogador já fez, o passo passa sozinho.
2. Nada trava o que ele já sabe fazer, e qualquer passo pode ser pulado, não só o prólogo inteiro.
3. Uma novidade por vez, sem relógio e sem castigo: brincar dez minutos com o Tutu não pode dar errado ([ideia 01](01-primeiros-minutos.md)).
4. Lume e Brasa conduzem. As missões deles (madeira, casa, carinho, chuva...) saíram do jogo em 29 dez e ficam guardadas pra cá; o código está no git antes disso (`avora.missao`).

## O que não cabe em 20 a 30 minutos

Simulei a população com o reprodutor criado aos 12 min, que é quando o passo 5 deve chegar, e casa sobrando:

| Começo | Reprodutores | Aos 30 min, gravidez normal (6 min) | Aos 30 min, gravidez de 3 min |
|---|---:|---:|---:|
| 6 moradores | 1 | 7 | 9 |
| 8 moradores | 1 | 9 | 11 |
| 8 moradores | 2 | 10 | 14 |
| 8 moradores | 3 | 11 | 15 |

Na coluna de 3 min, a recuperação cai pra 1 e a infância pra 6. Com um reprodutor, que é o que o passo ensina, a meta de 10 a 12 não sai no ritmo normal. E o primeiro bebê só nasce 7 min depois do gesto.

- **Trigo:** um campo novo leva uns 8 min até a primeira entrega.
- **Noite:** a partida começa de manhã e a noite cai aos 13 min, no meio dos ofícios ou da agricultura, e não no passo 8.

**Ajustes que eu faria**

- (Aprovado) Começar com 8, meta de **10 moradores**. Gravidez de 3 min só nessa ilha. O jogador vê o primeiro bebê uns 4 min depois do gesto.
- Um campo fixo já maduro, pra colher na hora (os campos fixos já estavam previstos pra essa ilha no [planejamento](../planejamento.md)), e o segundo construído pelo jogador.
- Famílias antes de agricultura, ou ao mesmo tempo, pra gravidez e trigo correrem juntos enquanto ele aprende o resto.
- **O céu espera:** a hora fica no fim da tarde até o passo da noite. O relógio do céu já é separado do tempo da simulação.
- Tutu desde o começo, sem passo próprio: carinho no despertar, ajuda na madeira.
- Fogo e chuva cedo, porque é a parte mais divertida; hoje só aparecem no passo 6.

## Demo

A mesma ilha serve de base, mas não precisa ser igual: quem baixa a demo quer ver o melhor cedo. Um desenvolvedor que escreveu sobre isso mira de 30 a 90 min de jogo e acha 15 pouco. Decidir depois da campanha existir ([ideia 11](11-modo-livre-e-lancamento.md)).

## Quando fazer

Concordo com a ordem do texto: Fase 4, construções pendentes da Alpha (2.3 a 2.7), balanceamento, ilha introdutória, narrativa. Ensinar regras que ainda mudam é fazer o tutorial duas vezes. Ela fica **fora da Alpha 0.1**, que segue com uma ilha e vitória aos 40.

**O que preparar já na Fase 4, barato:** cada mecânica nova consulta `deus.conhecimentos` antes de aparecer. A lista existe, vai no save e hoje já esconde construções e abas do menu. Na campanha tudo começa ligado; a Ilha 0 liga aos poucos.

**Pergunta pro teste:** quem nunca viu o jogo chega ao primeiro bebê sem ler nenhum texto grande?

## Referências (23 dez)

- [VideoGamer, resenha de Black & White 2](https://www.videogamer.com/?p=163720): tutorial tedioso, falas sem pular, poderes bloqueados na segunda ilha até terminar a lição, elogios exagerados por gestos simples.
- [Game Maker's Toolkit, como fazer uma demo](https://gmtk.substack.com/p/how-to-make-a-great-steam-next-fest): 30 a 90 min, começo forte, mais fácil que o jogo completo.
- São uma resenha e um relato, lidos em resumo. Não provam consenso.
