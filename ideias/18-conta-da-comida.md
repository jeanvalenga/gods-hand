# 18 · Quanto tempo temos até faltar comida?

Proposta para 3B–3E · 22/12/2026 · [Decisões](../planejamento.md#decisões-de-economia-da-alpha-22-dez) · [Base de cálculo](15-fase3-fase4-economia.md)

## Uma primeira colheita cedo e uma decisão perto dos 40

Manter o celeiro inicial com **60 de 200** e os três campos em fases diferentes. Para o primeiro ensaio, considerar 100 m² úteis por campo. Cada campo novo custa 2 madeiras. O jogador aprende vendo o primeiro transporte e, conforme a vila cresce, decide entre ampliar a lavoura e usar chuva.

**Consumo proposto na Fase 3.** Cada morador come 0,25 unidade/min em 1×. A cada 5 s, descontar população/48 do celeiro mais cheio, passando ao seguinte se preciso. Acumular frações da cidade em 48 avos, sem arredondar cada pessoa ou perder o resto entre cobranças. Só o estoque entregue conta para a cobertura. Na 3E, falta interrompe nascimentos e gera aviso. As outras consequências chegam na Fase 4.

| Moradores | Comida/min | Duração de 60 sem entregas | Consumo em 5 min de noite |
|---:|---:|---:|---:|
| 16 | 4 | 15 min | 20 |
| 24 | 6 | 10 min | 30 |
| 32 | 8 | 7 min 30 s | 40 |
| 40 | 10 | 6 min | 50 |

## Safra de referência

Proponho 0,30 unidade por m² cultivado, arredondada uma vez por safra. Assim 6×6, 10×10 e 14×14 m rendem 11, 30 e 59. Usar área útil após recortes nas curvas. Uma vaga por 30 m², arredondando para baixo, mínimo 1 e máximo 5. Na 3D os livres reservam essas vagas e saem para outras atividades durante o crescimento.

| Campo de 10×10 m, três trabalhadores | Tempo em 1× |
|---|---:|
| Preparo e semeadura | 1 min 30 s |
| Broto | 3 min |
| Verde | 3 min |
| Dourado | Pronto imediatamente. Colheita em 1 min 30 s, espera se faltar equipe |
| Até colher novamente | 9 min em condições ideais, mais eventuais atrasos |

As três aparências têm **duas transições**. Uma chuva por safra completa o estágio atual de crescimento, economizando até 3 min. Dourado aguarda a colheita, sem bônus de quantidade. De noite o trigo cresce, plantio e colheita param, fretes iniciados terminam. Entregar no celeiro acessível mais próximo com vaga. Se todos lotarem, guardar feixes no campo.

Um campo alimenta **13,3 moradores no ideal** (30 ÷ 9 ÷ 0,25). Com duas safras por dia de 20 min, são **12**. Três campos sustentam aproximadamente 36 nesse ritmo. Para 40, recomendar **quatro campos equivalentes**, com margem para viagens. O quarto exige gente para trabalhar. Antes de expandir, distinguir falta de área de colheita parada por falta de braços.

## Ensaio de mesa para a 3E

Calculei em passos de 5 s, com início no amanhecer, sem chuva, três trabalhadores por campo quando necessário e entrega 1 min após colher, sem atrasar o replantio. Começar com dourado, início do verde e início do broto. Primeiras entregas em 2min30, 5min30 e 8min30. O quarto campo da comparação começa vazio, pronto para semear. Cenário exigente com vagas garantidas e um nascimento a cada 30 s após o consumo, até 40. Todos consomem como adultos.

| Cenário | Resultado calculado |
|---|---|
| Sem colheita | Primeira cobrança incompleta aos 9min35 |
| Três campos | 5 entregas até o primeiro amanhecer seguinte. Sobram 47,5. Aos 60 min restam 7,5 |
| Quatro campos | 6 entregas até o mesmo amanhecer. Sobram 77,5 |

A conta supõe equipes disponíveis e distâncias fixas. **Validar na partida** com a área real dos três campos, trajetos, disputa com obras e início em 1×. Alvo proposto de primeira entrega até 3 min e nenhuma falta no primeiro ciclo normal sem chuva. Se a primeira viagem atrasar, aproximar o dourado do celeiro antes de aumentar a produção. Para 40, separar 50 para a noite e 25 para colher e entregar no amanhecer se já houver trigo maduro.

**Pergunta para o teste:** quem vê a primeira entrega chegar entende a tempo quando precisa plantar mais?

## Referências

O [tempo de trabalho da fazenda em Widelands](https://github.com/widelands/widelands/blob/master/data/tribes/buildings/productionsites/barbarians/farm/init.lua) varia com o percurso do trabalhador. Por isso separei colheita e entrega. A [discussão sobre fome em Banished](https://gog.com/forum/banished/they_die_of_starvation), resumida na ideia 15, indica dificuldade em prever quantos moradores uma fonte sustenta. Fórum indisponível para nova consulta hoje. Os números acima são hipóteses de Ávora.

## E se o jogador esquecer de escolher coletores?

**Pedido do Jean, 22/12.** Manter a dificuldade. Na 3D os livres atendem ao chamado. Na Fase 4, “coletor de trigo” é o agricultor escolhido pelo jogador para plantar, colher e entregar. A tabela anterior mede campo bem atendido. Nove vagas ocupadas ao mesmo tempo são bem diferentes dos três agricultores iniciais sugeridos na [ideia 19](19-vida-da-vila.md).

Hipótese de trabalho para cada 100 m² com equipe fixa de N pessoas. Preparo e colheita exigem 4,5 minutos de trabalho cada, divididos pela equipe. O trigo cresce em 6 min. Sem noite, chuva ou atraso, o ciclo leva 6 + 9/N minutos.

| Coletores por campo | Ciclo | Moradores por campo | Três campos iguais |
|---:|---:|---:|---:|
| 0 | Sem replantio regular | 0 | 0 |
| 1 | 15 min | 8 | 24 |
| 2 | 10,5 min | 11,4 | 34,3 |
| 3 | 9 min | 13,3 | 40 |

São tetos teóricos para equipes fixas. Com um por campo, três campos rendem no máximo 120 por dia em média sem chuva. Aos 40 adultos a demanda é 200, um déficit de pelo menos 80 por dia. Com 16 adultos e campos escalonados, medir se conseguem repor as 80 unidades diárias. Ao crescer, o jogador terá de designar mais gente. Um campo novo vazio de trabalhadores rende zero.

**Sem nenhum coletor**, com 16 adultos constantes, sem ajuda e com 60 de comida, o estoque zera em 15 min mesmo com três campos dourados. Proponho testar uma única ajuda emergencial por crise, um livre colhe e entrega até 4 unidades de trigo maduro, sem replantar. Isso acrescenta **no máximo 1 min** com 16 adultos, ou **24 s** com 40. Só renovar a ajuda depois de uma recuperação sustentada (proposta de 5 min em verde). Se ninguém puder ajudar ou o trigo ainda estiver verde, o prazo continua o mesmo. Chuva não faz transporte.

Comparar na Fase 4 zero, três e nove agricultores, com e sem ajuda. O aviso deve indicar a causa enquanto ainda dá tempo de reagir. **Critério:** esquecer a profissão causa uma crise real, designar gente a tempo resolve, os livres sozinhos não mantêm produção indefinidamente. No Normal a fome desacelera os moradores, sem mortes por fome nem derrota. Medir a recuperação até o ritmo normal, conforme a ideia 19.
