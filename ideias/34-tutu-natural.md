# Como fazer o Tutu parecer um bicho de verdade?

**Aprovado pelo Jean em 29 dez. As cinco rodadas estão no jogo ([guia](../guia-sistemas.md#tutu), histórico da [1](../historico.md#tutu-solto-rodada-1-29-dez), da [2](../historico.md#tutu-solto-rodada-2-29-dez), da [3](../historico.md#tutu-solto-rodada-3-29-dez), da [4](../historico.md#tutu-solto-rodada-4-29-dez) e da [5](../historico.md#tutu-solto-rodada-5-29-dez)).** O que vale é a lista logo abaixo: **onde o resto deste texto disser outra coisa, vale a lista.** Pedido do Jean: "não aguento mais ele andando igual um pateta tacando aldeão de um lado pro outro ou carregando arvore". Ele quer as ações boas **e** as más no Tutu desde o começo, e o ensino mudando quanto cada uma acontece. Quer também ajuda básica, dois modos (livre arbítrio e só ajudando), comer e brincar com aldeão, cocô, milagres e brinquedos desbloqueáveis, construir casa bem mais rápido, e a aparência mudando com o Higgsfield.

Números marcados com (conta) saíram de conta minha, sem simulação.

## O que ficou fechado (29 dez)

Já com a análise do GPTÉCO, filtrada pelo Jean.

**Aceito**
- "Continuar à toa" está sempre no sorteio: sem isso, a ação que sobrasse saía sempre, mesmo com vontade baixa.
- Uma lição por ação.
- Pedra: ele só carrega a já solta ou empilhada; não minera.
- Medo do Tutu só com testemunha, separado do medo do deus. Não mexe no alinhamento do jogador nem rende trabalho.
- Aldeão assustado se afasta dele e não brinca.
- Hábito baixo: às vezes ele demonstra vontade, olha pra mão e desiste.
- Ao sair do "só ajudar", espreguiça e sai correndo.
- A birra tira 5% dos hábitos de ajudar (eram 10%).
- Construtor avançado (era Tutu construtor): força de 6 construtores.
- Tapa nunca deixa o jogador cruel.
- O fogo dele confere a distância de novo antes de lançar.

**Mudado pelo Jean**
- **Comer aldeão:** ele pode, sem incentivo, e pega gosto se ninguém corrigir. Travas: nunca criança nem grávida, uma por dia, nunca em vila pequena.
- **A vontade sobe um pouquinho a cada ato, sem teto** (sai o limite de 20%).
- **O tapa leva a zero, e zero é definitivo.** Nada traz de volta.
- **Cansaço em três fases:** normal, cansado, irritado.
- "Só ajudar" sem serviço: a alegria também cai, devagar.
- Quando fogem dele: só a cena triste, sem perder alegria.

**Negado**
- Cuspir a pessoa em vez de engolir.
- Adiar comer cocô: fica na rodada 4.
- Aprender olhando a mão: cortado de vez.
- Baixar preço no Livro: 245 de Essência pra tudo está bom.

**Novo**
- **Livrinho do Tutu:** o jogador vê o que ele já aprendeu, em palavras e sem número.

**Rodadas:** 1 hábitos, vida à toa, brincar e livrinho · 2 ajuda e construir casa · 3 modos, alegria e brinquedos · 4 cocô e comer gente (o GPTÉCO faz o modelo do cocô e do montinho) · 5 milagres.

## Por que ele parecia pateta

`tutu.gd`, `atualizar`: a cada 16 a 26 s ele sorteia entre buscar árvore e pegar alguém pra jogar, com uma chance só (`bondade_tutu`). Depois de entregar madeira ele descansa 220 s da busca, e nesse tempo **só sobra arremessar**: umas 16 pessoas jogadas por dia de jogo (conta). Entre uma coisa e outra, anda até um ponto sorteado em volta da praça e fica parado em pé. Carinho e tapa mexem naquele número único, então bater porque ele jogou alguém não ensina a parar de jogar.

## 1. Hábitos

Um número por ação, de 0 a 1, no lugar da bondade única. Ele escolhe pelo **peso = hábito × precisão**: a precisão é 0 quando não dá pra fazer (armazém cheio, ninguém por perto).

| Ação | Lado | Começa em | Por dia, sem ensinar (conta) |
|---|---|---:|---:|
| Ajudar (madeira, pedra, comida, obra: um hábito cada, na mesma família) | bom | 0,50 | 2 |
| Brincar com aldeão | bom | 0,50 | 2 |
| Jogar aldeão | mau | 0,35 | 1 a 2 |
| Comer aldeão | mau | 0,12 (era 0,04 até o ajuste de 29 dez) | 1 a cada 2 dias, e a primeira até o começo do dia 3 |

- **Carinho:** `h += (1 − h) × 0,30`. **Tapa:** `h × 0,60`. As ações da mesma família andam um quarto disso (`× 1,1` ou `× 0,9`). Comer gente sobe só 0,10 por carinho, pra um carinho dado sem querer não criar um devorador.
- **Quanto demora** (conta): jogar aldeão cai de 1,5 por dia pra 1 com um tapa, 0,4 com três e quase nada com cinco. Três carinhos sobem pra uns 2,5.
- **O tapa vai até zerar** (Jean): abaixo de 0,02 vira zero, e aí ele **nunca mais** faz. São 6 tapas pra jogar aldeão, 7 pra ajudar, 2 pra comer gente. Só tapa direto zera; o efeito na família e a birra param em 0,02. Quem zerou só volta imitando a mão do jogador (rodada 5), então comer gente não volta.
- **Repetir sozinho sobe bem pouquinho** (Jean), em qualquer ação: `h += 0,02 × h × (1 − h)`. Um carinho vale uns 30 atos. **Teto do que sobe sem ensino** (sugestão do Claude): 20% acima do valor da última lição. Sem ensinar, jogar aldeão vai no máximo de 1,5 pra 1,7 por dia. No modo só ajudando nada sobe.
- **Não desbota sozinho.** Ter de reensinar o que ele já sabia seria obrigação, não brincadeira.
- **Ensina a ação certa.** Vale durante o ato e por 14 s depois, como hoje. Nesse tempo ele não começa outra coisa: fica olhando pra mão. No Black & White o tapa chegava quando a criatura já fazia outra coisa e ensinava errado.
- **Tapa durante o ato interrompe:** ele solta a pessoa no chão, viva.
- **Fora de hora** o carinho só alegra e o tapa só entristece. Não ensina nada.
- **Resposta na tela, sem número:** "Tutu entendeu: jogar gente, não".
- **Nada avisa antes do ato** (Jean, 29 dez: sem balão pra salvar aldeão). Fica a mensagem de hoje, depois do ato, com o visual pra melhorar outro dia. Vale também pra comer gente e pro fogo. É ela que abre os 14 s de ensino.

**Bem e mal dele (`indole`, −1 a 1).** Vem do que ele aprendeu e, de leve, do que ele faz. O que ele apronta aumenta a maldade **dele**, nunca a do jogador (Jean):

```
desvio(a) = (h − inicial) / (1 − inicial)  se subiu,  (h − inicial) / inicial  se desceu
vivido   += 0,02 por ato bom, −0,04 por mau, −0,10 por comer gente      # entre −0,3 e 0,3
alvo      = limita(soma(lado × desvio) / 3 + vivido, −1, 1)      # a família ajudar conta como uma
indole anda até alvo, no máximo 0,05 por minuto         # de neutro ao extremo, um dia de jogo
```

`indole` vai no save e fica pronta pra aparência, sem nada visível. O Higgsfield só liga o modelo nela.

O `vivido` é a regra de 25 dez (`pesar_ato`) com peso maior no mal, pra um Tutu sem ensino ficar perto do neutro. Brincar conta como bom e não depende de armazém, então ele não vira mau com o estoque cheio, como acontecia. `bondade_tutu` passa a ser só a leitura de `indole`.

**Tapa nunca deixa o jogador mais cruel, seja qual for o ato** (Jean): `tapa` sai de `deus.ATOS`. O carinho segue como hoje, menos logo depois de ato mau, que não pesa nada (sugestão do Claude: senão premiar maldade deixaria o jogador bondoso).

## 2. O dia dele no livre arbítrio

Ele passa a maior parte do tempo vivendo, não trabalhando.

- **Vida à toa, a cada 8 a 20 s:** passear pela vila inteira (hoje só em volta da praça), sentar, se lamber, espreguiçar, deitar no sol, cheirar coisa, parar e olhar alguém trabalhando.
- **Um feito a cada 80 a 140 s**, bom ou mau, pela tabela acima. São uns 6 por dia (conta).
- **Ajuda só depois de pelo menos 90 s de passeio**, e nunca duas ajudas seguidas.

**Brincar com aldeão** entra junto: ele chama, senta na frente, e a pessoa bate palma, pula ou dança. Os gestos já existem (creche). Vale adulto à toa e criança. O medo **do Tutu** cai 3 pontos; o do deus não muda.

### Medo do Tutu, separado do medo do deus

A vila fica com medo do que ele faz, mas a barra do jogador não anda por isso (Jean). Hoje o medo é um número só e entra em `deus.viver`, então precisa ter dono:

```
medo_deus, medo_tutu              # cada um some 4 por minuto; repetição (vezes) contada à parte
medo na tela   = min(100, medo_deus + medo_tutu)
feliz na tela  = bem − 30 × medo na tela / 100
feliz pra barra = bem − 30 × medo_deus / 100
deus.viver(vida, feliz pra barra, medo_deus)      # e a dica da barra (como_vive) igual
```

- **Os três vazamentos ficam fechados:** o puxão pro mal, o freio no bem (`1 − medo / 50`) e a felicidade que o medo tira. A barra fica igual à de uma vila em que o Tutu nunca assustou ninguém.
- **Separar os contadores importa:** com um só, o Tutu enchendo o medo ou a repetição faria o susto do próprio jogador contar menos.
- **Também olham só `medo_deus`:** tremer e correr da mão, e o fim da proteção do começo.
- **O medo do Tutu não acelera trabalho nem reza** (sugestão do Claude). Senão o melhor jogo seria deus bom com Tutu monstro: o bônus do medo, sem pagar na barra.
- **O que continua contando:** a vida real da vila, como comida e casa, venha de quem vier.
- Save: `medo_tutu` opcional. Teste: a mesma vila com e sem Tutu assustando tem de terminar com a mesma barra.

## 3. Ajuda básica

Ele olha o que falta e escolhe entre quatro serviços: **madeira, pedra e comida pro armazém ou celeiro, e material até a obra**.

- **Carga por viagem:** 12 madeiras, 12 comidas ou 6 pedras. A árvore continua indo inteira.
- **Comida é carregar:** pilha no chão e feixe já cortado no campo. Ceifar entrou logo depois, em 29 dez: [histórico](../historico.md#tutu-na-colheita-29-dez).
- **Obra:** segue `construcao.em_ordem()` e a bandeira (`suprimentos.pode_usar`).
- **Sem trabalho em dobro:** ele reserva como todo mundo (`Saldo.reservar` e `reservar_entrada` já aceitam qualquer dono). Falta `suprimentos.falta`, `guardar_pra_prioridade` e `devido` somarem a carga dele, porque hoje só contam moradores, e `suprimentos.fonte` e `celeiros.rota` aceitarem a grade larga do Tutu, como `armazens.rota` já faz.
- **Pega só o que sobrou:** serviço que ninguém reservou há 20 s. Ele desafoga, não disputa.

**Atenção à lenha.** Hoje ele traz 34 a 58 madeiras por dia ([ideia 31](31-lenha-e-pedra.md)). Com dois serviços por dia cai pra 24 no máximo (conta). O lenhador fica mais importante, que é o que o Jean queria, mas a rodada 1 precisa simular a casa fria com 2 lenhadores. Se piorar, sobe a frequência da ajuda, não o tamanho da carga.

## 4. Construir casa bem mais rápido (Livro)

Conhecimento **Construtor avançado** (nome do Jean, 29 dez; no código, `tutu_construtor`), 15 de Essência. Quando **todo** o material já chegou numa obra, nova ou reforma, ele vai lá e ergue com força de **6 construtores**: uma casa inteira leva 45 s com um construtor e uns 7 s com ele.

- **Encaixe na regra de hoje:** a obra continua subindo com o que chega, e o construtor pode ter começado. O Tutu só entra com `obra.entregue == obra.custo` e chama `construcao.trabalhar(obra, dt × 6)`, somando com quem está lá, sem mexer em `ritmo_da_equipe`.
- **O construtor segue preciso:** é ele quem busca o material e quem começa qualquer obra. Em 10 casas o Tutu poupa uns 6 minutos de martelo na partida toda (conta). O ganho é mais de espetáculo que de ritmo.
- **Qualquer prédio ou reforma** desde 29 dez, com o ok do Jean: ele jogou e viu o Tutu largar um armazém completo pra buscar madeira ([histórico](../historico.md#construtor-avançado-em-qualquer-prédio-29-dez)). Antes era só casa. Estrada e campo ficam de fora.
- É um hábito da família ajudar: dá pra ensinar a fazer mais ou menos.

## 5. Livre arbítrio ou só ajudando

**Onde troca:** botão novo **Só ajudar** no menu que abre clicando nele, junto de Carinho, Tapa e Seguir. O cartão mostra o modo e uma carinha com a alegria, sem número.

**O que muda em "só ajudando":** ele não apronta, não brinca e **não aprende nem muda de lado**. Trabalha com uns 60 s entre as viagens. É o "mais comportado, mas menos feliz" do Jean.

| Custo a longo prazo | A favor | Contra |
|---|---|---|
| **Alegria que cai** | Dá pra ver, dá pra cuidar e dá função a brinquedo, carinho e Recanto | Mais uma coisa pra olhar |
| Só para de aprender | Simples | Ninguém sente; deixar ligado pra sempre vira o certo |
| Fica fraco ou menor | Aparece no corpo | Pede modelo e castiga depois que já passou |
| Fé por minuto | Fácil de equilibrar | Vira imposto, sem relação com ele |

**Aprovado pelo Jean: alegria, com um castigo que dura.**

| | Alegria (0 a 100, começa em 70) |
|---|---|
| Só ajudando, acordado | −5 por minuto, mesmo sem serviço |
| Livre | +2,5 por minuto, até 80 |
| Brinquedo +6 · brincar com aldeão +5 · noite no Recanto +10 · carinho +4 (repetir vale menos) · tapa −4 | |

- **Abaixo de 60:** anda 20% mais devagar. **Abaixo de 30:** larga um serviço a cada três.
- **Em zero, birra:** foge pro mato até o outro dia, o botão trava até a alegria voltar a 50, e os hábitos de ajudar **perdem 10% de vez**. Quem abusa cria um Tutu que detesta trabalhar, e aí só ensinando de novo.
- **Precisa dar pra ver que ele está cansando** (Jean; o jeito está em discussão com o GPTÉCO). Sugestão, sem número e sem aviso no meio da tela:
  - abaixo de 60: boceja entre uma viagem e outra e arrasta as patas; carinha cansada no cartão;
  - abaixo de 45: senta no caminho com a carga, orelha baixa, e só depois segue; o cartão diz "cansado de ajudar";
  - abaixo de 30: deita, vira a cara e larga serviço; carinha brava.
  - São poses em código, sem modelo novo. Do primeiro bocejo até a birra são 12 min (conta).
- **Contra esperteza** (conta): ele aguenta uns 10 min seguidos e pede uns 20 de folga. Ligar e desligar dá no máximo um terço do tempo trabalhando. Carinho em sequência não segura, pela mesma trava de repetição do alinhamento.
- **Lenhador e mineiro continuam valendo:** no dia inteiro de trabalho ele traz umas 75 madeiras (conta), quase três lenhadores, e depois passa mais de um dia sem repetir. Na média, menos que um lenhador e meio.

## 6. Comer gente, cocô e o resto

| Ação | Lado | O que faz | Precisa de arte? |
|---|---|---|---|
| Comer aldeão | mau | A pessoa morre, a vila ganha 30 de medo do Tutu, como quando alguém é jogado no mar, ele fica cheio e faz mais cocô | Não: pose de segurar e a de comer |
| Cocô | neutro | Uma vez por dia, duas se comeu alguém. Some em meio dia ou com chuva | **Sim: cocô, desenho do GPTÉCO** |
| Enterrar | bom | A até 10 m de um campo, o trigo adianta 45 s, uma vez por safra | Montinho de terra, mesmo pedido |
| Comer o cocô | neutro | Faz careta e passa mal. Só graça | Não |
| Jogar cocô em aldeão | mau | A pessoa cai e corre, medo do Tutu +4 | Não |

**Travas de comer gente:** nunca criança nem grávida; só com 20 moradores ou mais e sobrando 4 homens e 4 mulheres adultos; uma por dia; nunca durante a proteção do começo (`animo.protecao`). Antes de engolir ele segura a pessoa uns 4 s, sem aviso: quem estiver olhando salva com um tapa, e quem não estiver fica sabendo pela mensagem e ensina depois. Sem sangue.

**Sem aviso, as travas ainda seguram** (conta): sem ensino ele come uma pessoa a cada 6 dias, numa vila de 20 ou mais. Um carinho leva pra uma a cada 2 dias, e três pro teto de uma por dia. Por isso o começo caiu de 0,06 pra 0,04 e o carinho ensina isso mais devagar.

**Base pra crescer.** `tutu_acoes.gd` com uma linha por ação e uma lista de passos prontos (ir, pegar, segurar, soltar, posar, esperar, efeito). `tutu_habitos.gd` guarda hábitos, índole, alegria e modo, no deus. `tutu.gd` fica com corpo, caminho e menu.

```
"jogar_coco": {familia = "sujeira", lado = -1, comeca = 0.25, recado = "TUTU_COCADA",
    da = func(t): return t.tem_coco and t.adulto_perto(20),
    passos = [["ir", "alvo"], ["posar", "arremesso", 0.8], ["efeito", "cocada"]]}
```

## 7. Milagres do Tutu

No jogo desde 29 dez. **O que mudou ao fazer:** correr até o incêndio e avisar ficou de fora, porque a árvore some em 3 a 4,5 s e ele sempre chegaria nas cinzas; no lugar, se estiver à toa a até 40 m, chama a chuva de onde está. O fogo perigoso, além de 0,60, pede que a última lição tenha sido carinho, e nunca pega em criança nem em grávida.

- **Desbloqueio:** o cartão aparece no Livro depois que o jogador lança aquele milagre pela primeira vez. Chuva 10 de Essência, Fogo 10. Milagre novo no futuro ganha o par dele do mesmo jeito.
- **Quem paga:** fôlego dele, um milagre por dia, sem tocar na Fé do jogador. Não dá alinhamento, marco nem ajuda. É pouco perto de um milagre a cada 3 min depois do templo.
- **Chuva (bom):** primeiro apaga incêndio, depois rega campo que ainda não está dourado, depois muda de árvore.
- **Fogo (mau), sem acaso:** começa em 0,15. Abaixo de 0,6 ele só brinca com uma chama a mais de 20 m de gente, árvore e prédio. Passar disso pede **três carinhos** de quem quer um Tutu incendiário (eram dois, quando havia aviso). Mesmo aí é um por dia, nunca na proteção do começo nem com outro fogo aceso, e um tapa enquanto ele prepara cancela. Sem aviso continua seguro: no jogo de hoje o fogo queima árvore e faz gente correr em pânico, mas não mata ninguém nem queima prédio. **Se um dia fogo matar ou queimar casa, rever esta trava.**

## 8. Brinquedos

Os três modelos já existem (`brinquedo.gd`). **O Livro substitui a loja:** 5 de Essência cada, ramo novo "Tutu", e o cartão pede o Recanto pronto. Todos dão alegria; nenhum puxa pro bem ou pro mal, pra ninguém ter o "certo".

**A Essência dá?** Uma ilha paga 120. O Livro de hoje custa 195 inteiro. O ramo do Tutu soma 50 (construtor 15, chuva 10, fogo 10, brinquedos 15) e vai a 245: umas duas ilhas pra ter tudo, e cada um escolhe por onde começa. Os marcos não mudam. Com o Coletor avançado (15), que veio depois, são 260: sem os milagres, 240.

No código: `CONHECIMENTOS` ganha o tipo habilidade, sem prédio, e `recanto.tem` passa a sair dos conhecimentos. Antes de pôr o arranhador, conferir se não tem ninguém no lugar (🟡 antigo do GPTÉCO).

## 9. Rodadas

| | O que entra | Arte | Processador |
|---|---|---|---|
| **1. Para de ser pateta** | Hábitos, ensinar durante o ato, vida à toa, brincar com aldeão, índole guardada | Nada novo; poses em código | Quase igual: um bicho só, e uma escolha a cada uns 2 min no lugar de uma a cada 20 s |
| **2. Ajuda de verdade** | Pedra, comida, obra e Construtor avançado no Livro | Nada | Uma busca de rota por viagem, como hoje |
| **3. Livre ou só ajudando** | Modo, alegria, birra, brinquedos e [Coletor avançado](#coletor-avançado-rodada-3-aprovado-em-29-dez) no Livro, e buscar o que a mão joga | Nada | Desprezível |
| **4. As porcarias** | Cocô e tudo que ele faz com ele, comer gente | **GPTÉCO: cocô e montinho** | Até 6 cocôs no chão |
| **5. Milagres** | Chuva e fogo dele, regar muda, apagar incêndio (sem correr e avisar; aprender vendo a mão foi cortado) | Nada | O mesmo de um milagre do jogador |
| **Depois** | Aparência boa e macabra, crescer e engordar, lutar | Higgsfield | Medir com o modelo novo |

O custo é estimativa: cada rodada mede com o `desempenho_cpu.gd`. A rodada 1 simula a lenha; a 3 simula o modo só ajudando.

### Coletor avançado, rodada 3 (aprovado em 29 dez)

Ideia do Jean, aprovada por ele. No jogo desde 29 dez.

- Conhecimento no Livro, ramo do Tutu, **15 de Essência**.
- Em vez de carregar, ele **joga** madeira, pedra e comida no armazém ou no celeiro, de até uns 60 m. Mais longe que isso, primeiro anda até perto.
- **Nunca erra e não acerta ninguém.** Só joga com a vaga já guardada no destino.
- Material pra obra continua indo a pé.

### Ideias pra depois

- **Buscar o que a mão joga** (era da rodada 3): ficou de fora por mexer no mesmo estado da carga, da vítima e do brinquedo. Vale uma rodada pequena só dela.
- **Vida e luta** (Jean, 29 dez): "Logo temos que adicionar uma barra de vida a ele, pois quando tiver inimigos vamos ter que ensinar a ele a lutar". Proposta do Claude, **não aprovada**: a barra só aparece com ele ferido ou lutando; lutar é mais uma ação do livrinho, ensinada com carinho e tapa; no zero ele não morre, corre pro Recanto e se recupera lá.
- **Ficar musculoso** (Jean, 29 dez, como no Black & White): com o tempo ele vai ficando forte, e às vezes pega uma árvore e faz bíceps com ela. Só quando houver a arte final. Proposta do Claude, **não aprovada**: a força cresce carregando, construindo e fazendo bíceps, e a vida à toa amolece; pode valer mais carga e golpe mais forte. Pede à arte um corpo normal e um musculoso, com o mesmo esqueleto e a mesma malha, pro jogo misturar os dois.

## 10. O que o Jean decidiu (29 dez)

1. **Medo:** a vila pode ficar com medo do Tutu, mas isso não sobe a maldade do jogador, "pq foi a criatura e não o deus"; sobe a da criatura.
2. **Hábito:** toda ação que ele faz sobe "beeeeeem poquinho" a vontade de repetir. Carinho sobe bem. Tapa diminui até zerar.
3. **Só ajudar:** aprovado com alegria e birra. Falta algo que mostre que ele está cansando, pra discutir também com o GPTÉCO.
4. **Tapa** não deixa o jogador mais cruel.
5. **Sem aviso antes do ato.** Fica a mensagem de depois.

As partes marcadas "sugestão do Claude" ainda não são decisão dele.

## 11. Tudo que a criatura fazia no Black & White

Juntei o que consegui ler em guias, análises e wikis. A página principal da criatura na wiki não abriu, e nenhuma fonte explica direito o papel de animador do 2, então pode faltar coisa pequena. O manual do 2 só achei em cópia pirata e não usei.

| Habilidade | Jogo | Ávora tem? | Escolha |
|---|---|---|---|
| Aprender com carinho e tapa | 1 e 2 | Um número só | **Trazer** por ação (rodada 1) |
| Balão mostrando o que pensa em fazer | 2 | Mensagem depois do ato | Fora, decisão do Jean em 29 dez |
| Aprender vendo o jogador, os aldeões ou outra criatura | 1 | Não | **Adaptar** (5): ver a mão fazer dá um empurrãozinho no hábito igual |
| Coleiras de aprender, de bondade e de agressão | 1 | Não | Fora: o menu e o modo resolvem com menos peça |
| Livre arbítrio e papéis fixos (construtor, coletor, soldado, animador) | 2 | Não | **Adaptar** (3): só dois modos. Os papéis são criticados por virar lacaio |
| Abastecer o armazém | 1 e 2 | Só madeira | **Trazer** (2) |
| Buscar recurso longe da vila | 2 | Não | Depois, quando houver outra ilha ou território |
| Ajudar a construir | 2 | Não | **Trazer** (2), bem mais rápido que lá, onde era lento |
| Regar plantação | 1 e 2 | Não | **Trazer** (5) |
| Replantar e regar floresta | 1 | Não | **Adaptar** (5): regar muda; plantar de vez em quando |
| Pescar | 1 | Não | Fora: não há pesca |
| Imitar dança e pirueta dos aldeões, animar a vila | 1 e 2 | Não | **Trazer** (1): dança com quem está à toa |
| Pegar no ar o que a mão joga e devolver | 1 | Come galho e árvore | **Trazer** (3): jogar um tronco e ele buscar, alegria pra ele |
| Brincar com bola, urso e dado | 1 | Três brinquedos prontos | **Trazer** (3) |
| Brinquedo que puxa pro bem ou pro mal | 2 | Não | Fora: um viraria o certo |
| Comer aldeão, gado, grão, árvore, pedra | 1 e 2 | Galho e árvore | **Adaptar** (4): só aldeão, com travas |
| Fome, sede, frio, cansaço que derrubam | 1 | Dorme à noite | Fora: vira obrigação. A alegria basta |
| Dormir em casa cura e faz crescer | 1 e 2 | Dorme no Recanto | **Adaptar** (3): recupera alegria |
| Cocô, adubo, comer e jogar cocô | 1 e 2 | Não | **Trazer** (4) |
| Cocô na comida do inimigo pra envenenar | 1 | Não | Guardar pra base inimiga |
| Ficar doente, vomitar | 1 | Não | Só a careta (4) |
| Curar aldeão | 1 e 2 | Não há doença | Depois, se houver doença ou guerra |
| Milagres de água, fogo, raio, cura, escudo, comida, madeira, floresta, teleporte | 1 | Chuva e fogo do jogador | **Adaptar** (5): os que o jogador tiver |
| Milagres comprados (água, cura, raio, fogo) | 2 | Não | **Trazer** (5), no Livro |
| Feitiços na criatura (crescer, encolher, sumir, congelar, coçar) | 1 | Não | Fora, talvez como poder do inimigo |
| Jogar pedra, chutar, derrubar prédio | 1 e 2 | Joga aldeão | Pedra fica pro inimigo. Prédio, fora: perder casa por acaso irrita |
| Rebater bola de fogo | 1 | Não | Guardar pra base inimiga |
| Lutar com outra criatura e com tropa, golpes, defesa | 1 e 2 | Não | Depois, com a base inimiga |
| Impressionar ou assustar outra vila | 1 | Não | Guardar pra vila neutra |
| Vigiar a vila | 1 e 2 | Não | **Adaptar** (5): correr até o fogo e avisar |
| Fazer aldeão virar reprodutor com carinho | 1 | Não | Fora: mexe em ofício sem o jogador pedir |
| Sacrificar gente ou corpo no altar | 1 | Não | Fora por enquanto; combina com o totem um dia |
| Alinhamento próprio e aparência que muda | 1 e 2 | Alinhamento escondido | **Trazer**: valor (1), visual com o Higgsfield |
| Crescer, engordar, ficar forte ou preguiçoso | 1 e 2 | Não | Depois, com o Higgsfield |
| Tatuagem, caverna com fichas e medalhas | 1 | Não | Depois: decorar o Recanto |
| Escolher outra espécie | 1 e 2 | Não | Fora: o personagem é o Tutu |

## 12. O que a pesquisa mostrou

**Observado**

- **Ensinar uma ação por vez é o que as pessoas lembram com carinho.** O castigo corrige a decisão, não o animal inteiro, e mexe um pouco nas ações parecidas ([guia de treino](https://wischik.com/lu/senses/bwcreature.html), [wiki](https://blackandwhite.fandom.com/wiki/Creature_training)).
- **A maior reclamação é ensinar errado:** a criatura troca de ação e o tapa cai na próxima. Um jogador premiou sem querer quem tinha comido um aldeão ([fórum](https://boards.straightdope.com/t/black-white-the-god-game-creature-management/234690)).
- **Bater demais estraga:** criatura com medo, que não dorme. Outra só agia quando mandada e passou fome parada ([fórum da série](https://bwgame.net/threads/self-sufficient-and-occupied-creature.5839)).
- **O 2 mostra o que ela pensa** e isso é elogiado por ensinar mais rápido e criticado por tirar a descoberta ([GameSpot](https://www.gamespot.com/black-and-white-2/reviews/black-and-white-2-review-6135160/), [Slashdot](https://games.slashdot.org/story/05/10/25/1558250/review-black-and-white-2)).
- **Papel fixo tira a graça:** "lacaio", some o motivo de passar tempo com ela ([VideoGamer](https://www.videogamer.com/reviews/black-and-white-2-review/), [jogador](https://www.gamespot.com/black-and-white-2/user-reviews/2200-143421/)). Outros gostam de ela ajudar mais do que atrapalha.
- **Bicho que trabalha até cansar já funciona em Palworld:** a sanidade cai com o trabalho, volta com cama e banho, e em baixa ele para, adoece ou some. Quem cuida quase não tem problema; quem ignora reclama ([wiki](https://palworld.wiki.gg/wiki/Sanity), [Steam](https://steamcommunity.com/app/1623730/discussions/0/4139438760463752667)).
- **Desobedecer dá vida** em The Last Guardian, e também irrita quem precisa dele pra avançar ([GamesRadar](https://gamesradar.com/the-last-guardians-trico-is-the-gamings-perfect-pet-and-a-truly-smart-piece-of-design)).
- **Last Disciple**, um jogo atual do gênero, tem livre arbítrio, papéis que se apagam em uns 90 s, passeio próprio e milagre aprendido vendo ([guia](https://playlastdisciple.com/guide/creature)).

**Conclusão pra Ávora:** um hábito por ação, mensagem dizendo o que ele fez, tempo garantido pra ensinar, e o modo trabalhador como empurrão curto, nunca como padrão.

Listas de habilidades: [guia das criaturas](https://gamefaqs.gamespot.com/pc/914356-black-and-white/faqs/11256), [detonado](https://gamefaqs.gamespot.com/pc/914356-black-and-white/faqs/11124), [dicas](https://www.wischik.com/lu/senses/bwhints.html), [coleiras](https://blackandwhite.fandom.com/wiki/Leash), [milagres da criatura](https://blackandwhite.fandom.com/wiki/Creature_Miracle), [papéis no 2](https://gamepressure.com/blackandwhite2/the-creature/z7f1), [milagres no 2](https://www.gamepressure.com/blackandwhite2/creatures-miracles/z6105), [Wikipédia do 1](https://en.wikipedia.org/wiki/Black_%26_White_(video_game)) e [do 2](https://en.wikipedia.org/wiki/Black_%26_White_2). Brinquedos: [ideia 27](27-wiki-black-white.md).
