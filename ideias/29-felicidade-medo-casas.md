# Felicidade, medo e dois caminhos de casa

**Aprovada pelo Jean em 28 dez e na main.** Desenho do Jean com o GPTÉCO, regras e números do Claude, modelos das casas do GPTÉCO. Os números saíram do jogador automático (`godot/tests/animo_sim.gd` e `cidade_sim.gd`).

## Regras simuladas (`godot/animo.gd`)

- **Felicidade** (0 a 100, média da vila, anda 5 pontos por minuto): cama 20, comida 25 (cheia com 6 min guardados), descanso 15, mais o conforto da casa de cada um. A vila bem cuidada em casa inicial dá 60, e **60 é o neutro**: assim o jogo de hoje não muda de ritmo.
- **Medo** (0 a 100, da vila, separado do alinhamento): some 4 pontos por minuto (era 5 na primeira rodada). Em 100 tira 30 de felicidade, mas os nascimentos olham a felicidade sem esse desconto.
- **Efeito no máximo:** felicidade +5% de trabalho e de obra, -20% de um parto ao outro, +15% de fé por reza (em 0, o contrário). Medo +10% de trabalho, +20% de obra (quem constrói recebe só os 20%), +15% de fé. Na fé vale o maior dos dois.
- **Atos:** pedra perto 10, pedrada 14 (criança 20), arremesso 16 (24), fogo 25, totem 30, mar 30 (40), demolir até 20 pelo custo do prédio. Só conta o que um morador acordado vê a até 15 m. Cada repetição vale 0,85 da anterior e é esquecida em 4 min.
- **Casas** (reforma da inicial, com os moradores dentro, um caminho por casa): popular 8 vagas, -10, por 4 madeiras e 30 s; confortável 5 vagas, +15, por 4 madeiras e 6 pedras e 40 s.

- **Marco de Essência** (`essencia.gd`): 40 camas no lugar de 8 casas, senão quem faz popular não chega nele.

## Segunda rodada (28 dez, com as respostas do GPTÉCO)

Ficam as duas casas, os +5% de trabalho e obra da felicidade e os bônus do medo. Os 25 pontos de felicidade que hoje ninguém alcança esperam lazer, decoração e vizinhança: nada disso entra agora.

**Vitória, 9 sementes, um ato de medo a cada 3 min:** bom 47,3, neutro 47,8, misto 48,6, mau 50,0. Bom e mau seguem a 6%.

**Medo caindo 4 por minuto, sem matar ninguém** (medo médio dos 10 min até a vitória):

| Um ato a cada | 2 min | 3 min | 4 min | 6 min (4 sementes) |
|---|---:|---:|---:|---:|
| Medo | 94 | 88 | 76 | 31 |

**Marco de 40 camas** (minutos de jogo; antes, com 8 casas, o mau só chegava depois dos 80 ou nunca):

| | Bom | Neutro | Misto | Mau | Correndo, casa comum | Correndo, popular |
|---|---:|---:|---:|---:|---:|---:|
| 40 camas | 30,8 | 29,2 | 31,8 | 35,4 | 17,7 | 14,2 |
| 45 camas | 41,7 | 42,2 | 41,4 | 42,4 | 41,7 | 16,4 |
| 40 de Essência (Casa de Ofícios), com 40 camas | 20,5 | 20,4 | 21,7 | 22,0 | 15,8 | 13,9 |

Oito casas comuns são 40 camas, então o marco sai na mesma hora de hoje. "Correndo" é quem só faz casa até completar (4 sementes). Quem adianta a Casa de Ofícios no jogo normal são os 25 moradores, não este marco.

**Popular com -5 no lugar de -10:** vitória do mau em 49,6 e não 50,0; felicidade 29 e não 25.

**Cidade que já começa com 150 moradores** (`tests/cidade_sim.gd`, 160 camas, 40 min, 2 sementes; chega a 305 moradores em todo caso; o neutro só faz casa comum nova). Madeira e pedra juntadas, com o que foi pra obra, e trigo colhido:

| Casa | Bom | Neutro | Misto | Mau |
|---|---:|---:|---:|---:|
| Inicial, material | 1188 | 1038 | 1236 | 1041 |
| Popular, material | 1203 | 1046 | 1220 | 1091 |
| Confortável, material | 1210 | 1064 | 1232 | 1072 |
| Inicial, trigo | 2097 | 1944 | 2216 | 2027 |
| Popular, trigo | 2160 | 1996 | 2217 | 2152 |
| Confortável, trigo | 2124 | 1928 | 2241 | 2044 |

| Moradia nova, por cama | Madeira | Pedra | Terreno |
|---|---:|---:|---:|
| Inicial | 2,0 | 0 | 1,38 m² |
| Popular | 1,75 | 0 | 0,86 m² |
| Confortável | 2,8 | 1,2 | 1,38 m² |

- **O medo começa a render, mas pouco:** 4 a 8% mais trigo que o neutro e quase nada de material (0 a 4%). Lá falta árvore (nenhuma livre em 10 a 17% das conferidas de dia) e pedra (36 a 49%), não braço.
- **Quem ganha material é quem faz chover** (+14 a 19%), porque a chuva faz nascer árvore.
- **Obra grande:** 14 prédios de uma vez, com material sobrando, em 3,9 min no neutro e 3,5 com medo 100 (6 sementes): 10% mais rápido, perto dos 12% da vila pequena.
- **A popular deixa de atrasar:** cresce igual às outras e usa um terço a menos de terreno. A madeira poupada é pouca, e terreno não faltou.
- **Acompanhar no balanceamento:** o misto liderou trigo e material nos três tipos de casa (3 a 6% de trigo e 1 a 4% de material acima do bom), com só 2 sementes. Ele não pode virar a escolha óbvia (GPTÉCO, 28 dez).
- A felicidade cai pra perto de 50 no neutro porque a comida guardada não acompanha tanta gente.

**O que eu usaria:** popular em -10, medo caindo 4 por minuto, 40 camas. Nenhum outro número muda.

**Revisão do GPTÉCO até a439db6:** equilíbrio aprovado sem mudar número. Corrigido no ramo: a reforma pela metade agora vai no save com tempo, material entregue e fretes; demolir a casa devolve o material da reforma em andamento; o piso de 40% de ritmo vale depois da felicidade e do medo; tradução reimportada.

## Números da primeira rodada (medo caindo 5 por minuto)

Jogador automático, partida nova, 9 sementes por linha. Com a felicidade desligada o neutro dá 47,8 min, igual ao [histórico](../historico.md#rodada-da-família-27-dez). Vitória: 40 moradores e 80% com casa. A variação entre sementes (46 ou 58 min, conforme os primeiros casais) é maior que qualquer efeito daqui.

| Perfil | Vitória (média) | Mediana | Moradores aos 90 min | Felicidade | Medo |
|---|---:|---:|---:|---:|---:|
| Bom (confortável, chuva no trigo) | 47,3 | 46,0 | 75 | 65 | 0 |
| Neutro (casa inicial) | 47,8 | 46,4 | 73 | 60 | 0 |
| Misto (confortável e medo) | 48,4 | 45,9 | 75 | 40 | 90 |
| Mau (popular e medo) | 50,0 | 47,6 | 69 | 25 | 90 |

Bom e mau ficam a 6% um do outro. Nenhuma crise de comida e nenhuma obra parada por madeira.

| Parte desligada | Bom | Neutro | Misto | Mau |
|---|---:|---:|---:|---:|
| Nada | 47,3 | 47,8 | 48,4 | 50,0 |
| Felicidade sem efeito | 47,9 | 47,8 | 49,1 | 49,1 |
| Medo sem efeito | | | 48,5 | 50,0 |

**Sete prédios encomendados de uma vez, com material sobrando** (minutos de dia): neutro 10,1; felicidade 100, 9,6; medo 100, 8,9; só os +10% de trabalho, 9,5; só os +20% de obra, 9,8.

Medo mantido sem matar ninguém: um ato a cada 2 min segura 90; um a cada 4 min, 57; um a cada 6 min, 13. Uns 17 fogos e 4 arremessos até a vitória.

## O que a simulação mostrou

1. **Está equilibrado, mas quase não se sente antes da vitória.** Quem marca o tempo é só a fila de partos. Madeira sobra (de 190 a 300 guardadas aos 60 min, conforme o perfil), então trabalhar mais rápido não adianta nada ali. Com os bônus do medo multiplicados por 5 (4 sementes) a vitória do mau continua nos mesmos 46 min.
2. **A vantagem do mau existe e aparece em obra grande:** 12% mais rápido. Os +20% de obra sozinhos dão só 3%, porque a maior parte do tempo é buscar material; quem ajuda é o +10%, que vale também no caminho.
3. **A casa popular hoje é um mau negócio.** Sozinha explica o atraso do mau: sem ela a mediana dele é 46,4, igual ao neutro; com -5 de conforto, 46,9; com -10, 47,6. Ela economiza madeira, que sobra. Terreno não medi.
4. **O misto não é o melhor.** Fica entre o bom e o mau, com o dobro de atos pra fazer.
5. **Dá pra tirar sem ninguém notar:** os +5% de trabalho e obra da felicidade (perto de 2% com o que se alcança hoje). A fé dos dois lados não testei em separado; ela não entra na conta da vitória.
6. **Um efeito só por lado e mais forte** (-40% entre filhos, +40% de obra e nada no trabalho) ficou pior: bom 46,8, mau 50,8, e a encomenda cai pra 9,3 min.
7. **De fora desta rodada:** pondo metade dos adultos de reprodutor no primeiro minuto (4 sementes), qualquer perfil vence em 36 min, no máximo com 1 min de crise de comida. É da main de hoje, não daqui, e mostra que braço não falta.

## Abusos

| Tentativa (4 sementes) | Resultado |
|---|---|
| Só pedra jogada perto, de graça, sem parar | Medo médio 10: a repetição mata |
| Demolir e refazer casa | Medo 5 e a vila não vence em 90 min |
| Erguer e derrubar o mesmo totem | **Segurava 83, sem fé e sem pesar no alinhamento. Fechado:** derrubar totem não assusta, e erguer só assusta se a vila nunca teve tantos |
| Só matar (mar) | Não vence em 90 min, 33 moradores |

## Na tela

- **Mural, aba Vila:** felicidade e medo em %, com a explicação na dica.
- **Casa:** com a mão livre parada nela aparece o botão Melhorar, que abre os caminhos já aprendidos no Livro (15 de Essência cada, desde a rodada do armazém nível 2) com vagas, felicidade e custo. Uma escolha por casa, sem volta. Durante a reforma ela ganha o andaime de postes das obras, sem tapar a porta. A casa troca de modelo quando a reforma acaba. O clique continua copiando a casa. Demolir devolve metade da casa e da melhoria, e o que já chegou pra uma reforma em andamento.
- **Medo perto da mão:** a partir de 25%, quem está a até 7 m se encolhe pra longe dela e treme, cada vez mais. A partir de 60%, quem está à toa a até 2,5 m corre uns 5 a 7 m, e só de novo depois de 8 s. Quem trabalha, leva carga ou está grávida não corre: a vila não para por causa da mão.
- **CPU por quadro** (nuvem, 300 moradores de perto): 3,1 ms antes, 3,4 depois, dentro da variação entre medições.

## Não conferido

FPS em placa de vídeo. Jogador automático não tem erro de mira nem distração, e o medo dele vem de chamada direta, menos a pedra jogada, que foi testada com a física. Passo no chão, trocar o caminho depois, trabalho à noite, vizinhança, casa de repouso, armazém 2, creche, revolta e fuga ficaram de fora.

## Repetir

`PERFIL=mau SEMENTE=17 MINUTOS=60 SAIDA=/tmp/r.json godot --headless --fixed-fps 60 --path godot --script res://tests/animo_sim.gd` (opções no topo do arquivo). A cidade: o mesmo com `CASAS=popular` e `cidade_sim.gd`. Regras em `animo_test.gd`. As suítes que medem ritmo (`avora`, `casais`, `fe`) desligam com `animo.ligado = false`.
