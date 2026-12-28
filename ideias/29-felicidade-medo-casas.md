# Felicidade, medo e dois caminhos de casa

**Só simulação, em discussão (28 dez).** Está no ramo `felicidade-medo`, nada na main. Desenho do Jean com o GPTÉCO, regras e números do Claude. Não tem tela, botão, modelo nem reação dos aldeões: quem joga é o `godot/tests/animo_sim.gd`.

## Regras simuladas (`godot/animo.gd`)

- **Felicidade** (0 a 100, média da vila, anda 5 pontos por minuto): cama 20, comida 25 (cheia com 6 min guardados), descanso 15, mais o conforto da casa de cada um. A vila bem cuidada em casa inicial dá 60, e **60 é o neutro**: assim o jogo de hoje não muda de ritmo.
- **Medo** (0 a 100, da vila, separado do alinhamento): some 5 pontos por minuto, 100 acaba num dia. Em 100 tira 30 de felicidade, mas os nascimentos olham a felicidade sem esse desconto.
- **Efeito no máximo:** felicidade +5% de trabalho e de obra, -20% de um parto ao outro, +15% de fé por reza (em 0, o contrário). Medo +10% de trabalho, +20% de obra (quem constrói recebe só os 20%), +15% de fé. Na fé vale o maior dos dois.
- **Atos:** pedra perto 10, pedrada 14 (criança 20), arremesso 16 (24), fogo 25, totem 30, mar 30 (40), demolir até 20 pelo custo do prédio. Só conta o que um morador acordado vê a até 15 m. Cada repetição vale 0,85 da anterior e é esquecida em 4 min.
- **Casas** (reforma da inicial, com os moradores dentro, um caminho por casa): popular 8 vagas, -10, por 4 madeiras e 30 s; confortável 5 vagas, +15, por 4 madeiras e 6 pedras e 40 s.

## Números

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

## Valores que eu usaria

Os das regras acima, com a popular em -5 e sem os +5% de trabalho e obra da felicidade.

## Em aberto

1. Entra agora, sabendo que o ganho é o que se vê (mural, aldeões com medo) e não o tempo da vitória, ou espera existir obra cara que precise de braço?
2. A casa popular entra junto ou só quando terreno e madeira apertarem?
3. O medo por ato a cada 2 min está fácil, difícil ou bom?

## Não conferido

Nada visto na tela. Jogador automático não tem erro de mira nem distração, e o medo dele vem de chamada direta, menos a pedra jogada, que foi testada com a física. Passo no chão, trocar o caminho depois, trabalho à noite, vizinhança, casa de repouso, armazém 2, creche, revolta e fuga ficaram de fora.

## Repetir

`PERFIL=mau SEMENTE=17 MINUTOS=60 SAIDA=/tmp/r.json godot --headless --fixed-fps 60 --path godot --script res://tests/animo_sim.gd` (opções no topo do arquivo). Regras em `animo_test.gd`. As suítes que medem ritmo (`avora`, `casais`, `fe`) desligam com `animo.ligado = false`.
