# 19 · Como dar trabalho à vila sem administrar cada morador?

Desenho da Fase 4 · 22/12/2026 · [Decisões](../planejamento.md#população-fome-e-autonomia-antes-da-22) · [Comida por equipe](18-conta-da-comida.md)

## 1. Escolha da profissão

Começar com 16 adultos de idades variadas, oito homens e oito mulheres. Testar a distribuição da [ideia 15](15-fase3-fase4-economia.md) com 3 agricultores, um por campo, 3 lenhadores, 3 construtores e 7 livres. A divisão inicial dá tempo de aprender. A expansão depende das escolhas do jogador.

A mão antecipa a função antes de soltar. Roupa ou símbolo confirma a mudança. Qualquer adulto pode trocar de ofício. Se o destino não aceitar, conservar o anterior. Ao trocar, liberar a reserva anterior e preservar o material transportado.

| Onde soltar | Resultado |
|---|---|
| Campo com vaga | Agricultor, o coletor de trigo. Planta, colhe e entrega no celeiro acessível mais próximo com espaço. |
| Floresta | Lenhador. Substitui o limite provisório, prioriza troncos caídos que bloqueiam ruas e verifica capacidade acessível. |
| Obra | Construtor. Reserva a quantidade disponível, busca material e constrói. Sem material pode atender outra obra. |
| Rochas | Coleta básica pontual. Especialização em pedra fica para depois. |
| Monumento marcado da praça | Volta a ser livre. Soltar em outra parte da praça preserva o ofício. |

## 2. Autonomia com limite

Livres decidem em intervalos individuais de 3 a 8 s. Consideram urgência, distância e tarefa disponível. Só sai quem reservou vaga e quantidade. Se travar, a reserva expira. Sem urgência, há passeio e coleta ocasional. A vila usa os recursos existentes. O jogador abre campos e define profissões.

**Situação de jogo.** Há trigo maduro e o último agricultor virou construtor. Avisar cedo “Trigo pronto, sem agricultor. Solte um adulto no campo”. Se nem há trigo plantado, indicar a falta de plantio. Se há carga parada, indicar falta de espaço ou de acesso. Mostrar a mesma causa quando há pouca gente para colher a tempo.

No laranja, propor uma única ajuda de até 4 unidades por crise e cidade, conforme a conta da ideia 18. O livre volta à rotina após entregar. Evitar a reposição automática de vagas permanentes. A simulação antiga em [Famílias e autonomia](../planejamento.md#famílias-e-autonomia) já mostrou o risco de ajuda excessiva esconder a escassez em todas as sementes. Testar a recuperação quando o jogador corrige a distribuição.

## 3. Famílias e idades

Casal espontâneo de dois adultos elegíveis de sexos diferentes, com comida e uma vaga reservada para a criança. Casas seguem com três vagas. O coração prioriza um casal da casa e aumenta a chance de iniciar o ciclo. Desligá-lo preserva a gravidez. Ambos mantêm as profissões. Não rastrear linhagem.

Em 1×, reservar 2 min para formar casal, 10 para gestação e 5 para recuperação. Ambos podem trabalhar. Três estágios de barriga, produtividade menor no fim e parto em casa. Chance de menino igual à proporção feminina entre jovens e adultos, limitada a 35–65%. Bebê por 5 min, infância por mais 15, depois adulto livre. Vida adulta média de 120 min e velhice de 30, com variação. Crianças ocupam vaga, comem e contam para os 40 desde o nascimento. Só trabalham na idade adulta.

Medir o tempo até 40 moradores, alvo de 40–60 min. Separar falta de vagas, falta de comida e demora na formação de casais. Conferir se demolição e recarga preservam família e vaga, sem duplicar nascimentos.

## 4. Fome e descanso

**Atualização do Jean em 22/12. No Normal, fome causa lentidão progressiva, sem morte por fome e sem game over.** Uma derrota por fome fica como possibilidade para um futuro Desafiador opcional. Esta decisão substitui a mortalidade aos 10 e 15 min e a proteção restrita aos seis últimos em [Crises da Alpha](../planejamento.md#crises-da-alpha). O planejamento ainda contém a regra anterior. Atualizá-lo quando reabrir a documentação geral.

Na 3E, manter a condição de comida para nascimentos e o aviso de escassez. Na Fase 4, manter comida e vaga como requisitos para iniciar uma família. Preservar gestações em andamento. A penalidade direta da fome será lentidão, sem perda adicional de fé. O agricultor continua comendo e fica isento da lentidão por fome enquanto planta, colhe e entrega. A isenção permite recuperar a vila mesmo quando o estoque chega a zero.

**Calibração proposta.** Testar amarelo abaixo de 10 min de reserva e laranja abaixo de 5. A praça informa a causa e como agir. No vermelho com demanda sem comida, voltar uma vez a 1× por crise. Contar só minutos efetivos de falta. Reduzir gradualmente o ritmo de deslocamento e trabalho até 75% do normal aos 2 min e 40% aos 5 min. Preservar esse piso mesmo com cansaço, para evitar travar os transportes. Ajustar prazos de reserva à caminhada mais lenta. Recuperar o ritmo em até 1 min de refeições atendidas. Uma entrega isolada de 4 unidades não apaga toda a fome da vila.

**Teste decisivo.** Manter uma cidade sem agricultores e sem comida por um dia inteiro. Conferir que ninguém morre de fome, as tarefas continuam devagar e o jogo segue aberto. Designar agricultores e verificar a recuperação sem reiniciar a partida. Testar com espaço para uma nova lavoura e também com trigo já maduro.

Sem possibilidade demográfica de recuperação por 30 min, chegam refugiados sem recursos e sem casa. Mínimo de 30 min entre grupos. Recuperação antes da chegada cancela o chamado. Sem-teto descansam pior na praça. Preservar prazos e estado da crise em pausa e recarga.

Sono depende do descanso efetivo. Ao anoitecer, terminar a entrega em curso e recolher. Testar a noite de 5 min com quem mora longe. Um dia comum deve permitir recuperação. Cansados bocejam e desaceleram. Exaustos entregam ou deixam a carga em segurança, liberam a tarefa e dormem mesmo de dia. Alterar o horário pelo [relógio solar](16-relogio-solar-divino.md) fica para depois.

**Pergunta:** o jogador percebe a falta de coletores antes da primeira noite e consegue resolver com a mão?

## Referências

Em [Widelands](https://github.com/widelands/widelands/blob/master/data/tribes/workers/barbarians/farmer/init.lua), o agricultor procura trigo maduro, caminha até ele e gera a carga após colher. A [atribuição direta em Black & White 2](https://www.gamespot.com/articles/black-and-white-2-walkthrough/1100-6135701/) e a [gestão por contagem em Banished](https://www.gamepressure.com/banished/assigning-professions/z16083) vêm da pesquisa da ideia 15, com páginas indisponíveis para nova consulta. Preferir o gesto direto e medir se a prévia evita trocas acidentais.
