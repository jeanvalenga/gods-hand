# Alinhamento pelo jeito que a vila vive, e quem reza

**No jogo desde 29 dez, com o ok do Jean ("Pôr as duas"): a regra do alinhamento e quem trabalha parar de rezar. O rezador ficou de fora.** Pedido do Jean: "Pode dar sequencia você", sobre simular a bondade vindo mais do cuidado do dia a dia que do santuário, e o rezador.

## O problema (cc6d766: santuário +6%, totem −5%)

- **Empilhar prédio enche a barra.** Um jogador neutro que só levanta santuário (15 numa ilha, 8 madeiras cada) chega a **+86% na primeira ilha**, e a vitória sai no mesmo minuto. Com 16 totens, −72%. Voltar pra 2% e −3% só diminui: +31% e −42% por ilha.
- **Cuidar da vila não vale quase nada.** Quem joga bem e não faz santuário para em +10% depois de três ilhas.
- **Casa e colheita valendo mais não resolve.** Casa todo mundo faz: a 1% cada, o neutro termina com +28%, o bom com +42% e o mau perde força (−24%). A colheita de socorro só conta na crise de comida, e nenhuma das 24 partidas simuladas teve crise. Pedido na árvore também não apareceu em nenhuma, nem com um jogador que só olha a vila a cada 4 min; por isso dar alinhamento por desejo atendido não mudaria a conta, e a regra do Jean (desejo só dá ajuda) fica como está.

## Proposta

A barra anda sozinha, devagar, conforme a vila vive. Nenhuma tela, aviso ou prédio novo: usa a felicidade e o medo que já existem.

```
a cada segundo, por cidade:
  bom = 2,0%/min × rampa(felicidade, 65 → 0, 80 → 1) × (1 − medo/50, no mínimo 0)
  mau = 0,5%/min × medo/100
  cidade.vida += bom − mau, sempre entre −25% e +25%   # teto por ilha; vai no save
  o alinhamento anda o mesmo tanto que cidade.vida andou
santuário +2%, totem −3%; só os dois primeiros de pé de cada tipo contam (como já é na Fé)
a ajuda do deus (+0,3 por santuário) também só nos dois primeiros
o resto de ATOS, as travas e desfazer() ficam como estão
```

**Por que 65:** a vila só bem cuidada, em casa inicial, para em 62 a 66 de felicidade. Passa disso quem dá conforto, vizinhança e ajuda, sem assustar.

## Números

Alinhamento no fim das ilhas 1, 2 e 3, com 60 min simulados em cada (`alinhamento_sim`; três sementes no bom, no mau e no neutro, uma ou duas nos outros).

| Jogador | Hoje | Proposta |
|---|---:|---:|
| Bom, 2 santuários | 17 / 31 / 46 | **34 / 65 / 97** |
| Bom, nenhum santuário | 5 / 7 / 10 | **30 / 57 / 85** |
| Bom, 5 santuários | 35 / 67 / 100 | **34 / 65 / 97** |
| Bom desatento, 1 santuário | 11 / 19 / 28 | **32 / 61 / 91** |
| Mau, 2 totens | −17 / −33 / −49 | **−38 / −75 / −100** |
| Mau, nenhum totem | −8 / −15 / −22 | **−33 / −65 / −97** |
| Mau leve (medo perto de 50) | −9 / −18 / −28 | **−23 / −46 / −70** |
| Neutro | 3 / 6 / 8 | **3 / 6 / 12** |
| Chove e assusta | −4 / −10 / −16 | **−17 / −35 / −53** |
| Só empilha santuário | 86 / 100 / 100 | **32 / 64 / 95** |
| Só empilha totem | −72 / −100 / −100 | **−27 / −55 / −83** |

- **De onde vem:** no bom com 2 santuários, 75 dos 97 vêm do jeito que a vila vive, 12 dos santuários, 9 das casas e 1 e pouco de chuva e carinho.
- **Quem empilha santuário** ainda termina alto porque a vizinhança e a ajuda deixam a vila feliz de verdade; só não pula mais a primeira ilha.
- **Saindo de cada ilha na vitória** (uns 46 min): bom 26 / 51 / 76, mau −31 / −68 / −98. O medo começa aos 3 min e a felicidade só passa de 65 depois dos 25, então o mau chega antes.
- **Ficar 150 min na mesma ilha:** para em +40% e −45%. Sem o teto de 25%, o bom faria +55% já na primeira hora e 100% na segunda ilha.
- **Construir e demolir:** o prédio devolve o que deu, e só há dois lugares que contam. Demolir assustando gente gera medo, que é maldade mesmo.

## O que é incerto

- O jogador automático é regular demais: nunca deixa faltar comida nem casa e assusta no relógio. O Jean jogando vai dar uma felicidade e um medo mais irregulares.
- A conta da proposta foi refeita por cima das partidas anotadas (`regras.py`), que bate com o valor do jogo na regra de hoje. Depois de pronta, a regra rodou dentro do jogo e bateu: três sementes por perfil, fim das ilhas 1, 2 e 3 em +34 / +67 / +100 no bom, −38 / −76 / −100 no mau e +3 / +6 / +12 no neutro.
- Dois botões pra acertar depois: 0,5%/min do medo e 65 de felicidade.

## Quem reza

**Achado:** quem tem ofício passa de 12 a 25% do dia indo rezar ou rezando. Um dia inteiro, vila pronta com o automático, templo no meio, média de duas sementes (madeira e pedra que entraram no armazém no dia; sem a Fé parada e a dos prédios):

| Vila | Quem reza | Fé por min | Obras no dia | Madeira | Pedra |
|---:|---|---:|---:|---:|---:|
| 40 | todos (hoje) | 20 | 21 | 127 | 91 |
| 40 | só quem não tem trabalho | 11 | 23 | 138 | 98 |
| 160 | todos (hoje) | 54 | 57 | 287 | 228 |
| 160 | só quem não tem trabalho | 38 | 67 | 367 | 253 |
| 160 | 10 rezadores e mais ninguém | 58 | 68 | 370 | 250 |
| 300 | todos (hoje) | 84 | 71 | 335 | 247 |
| 300 | só quem não tem trabalho | 62 | 73 | 384 | 254 |
| 300 | 20 rezadores e mais ninguém | 89 | 74 | 383 | 257 |

O trigo não muda em nenhum caso. O tempo até a vitória também não (seis sementes: 46 min em cinco, 57 em uma, nos dois jeitos). Na de 40, a diferença em obras e madeira é pequena e está dentro do acaso.

- **O ganho vem de o trabalhador não rezar, e não do rezador.** Dá pra ter sem profissão nova: livre, idoso e reprodutor rezam; agricultor, lenhador, construtor e mineiro não.
- **O rezador só devolve a Fé que isso tira,** uns 16 por minuto na vila de 160. Hoje ela sobra: o neutro termina a ilha com 530 guardados, com o limite cheio, e só há dois milagres, de 40.
- **Com a força de hoje ele é forte demais:** 4 rezadores numa vila de 40 dão 47 por minuto, mais que o dobro da vila inteira.

**Primeiro milagre, no jogo** (`GASTA=1`, três sementes, lançando toda vez que dá): aos 2,5 min, antes e depois, porque é a Fé parada que paga. O templo sai entre 12 e 19 min; daí em diante o milagre passa de um a cada 1,5 min pra um a cada 3. Em 45 min foram de 19 a 26 milagres pra 13 a 16.

**Decidido:** entrou só a regra de quem reza; o rezador fica pra quando houver milagre novo ou mais caro. Aí:

- 1 a cada 16 moradores empata com a Fé de hoje; no máximo 20, que é o que cabe em volta do templo (21 lugares; passando disso, um reza dentro do outro, e com 300 moradores isso já acontece).
- Sem templo, ele fica como livre: ajuda nas obras e volta quando o templo ficar pronto.
- No automático, entra por último, só com gente livre sobrando, e para com a Fé no limite.
- Sem prédio nem modelo novo. O uniforme seria do GPTÉCO.

## Pra rodar de novo

`partidas.txt`, `regras.py` e `rezador-prototipo.diff` em `ferramentas/alinhamento/`. Cada linha de `partidas.txt` é nome, simulador e variáveis; `regras.py` lê os resultados. O diff do rezador é só protótipo: aplicar numa cópia, nunca na main.
