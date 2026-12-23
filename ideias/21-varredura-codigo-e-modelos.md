# 21 · Varredura do jogo: o que deixa mais leve, mais limpo e mais bonito?

Análise de 22/12/2026, conferida com a main em 18385f5. **Aprovada pelo Jean em 22 dez ("Pode seguir com tudo"): rodadas 1 e 2 antes da 3D, 3 a 5 depois.** As ideias futuras do fim ficam em discussão. Os números são de antes da rodada 1. O protótipo está na branch `prototipo/varredura-modelos`.

## Recomendação

Fazer as rodadas 1 e 2 **antes da 3D**. A 1 é faxina de baixo risco no código em que a 3D vai mexer. A 2 troca chão, mar, grama e árvores, que é onde está o maior ganho de visual e de desempenho ao mesmo tempo, e quase não encosta na agricultura. As rodadas 3, 4 e 5 podem esperar a 3D.

| Rodada | O que entra | Ganho | Risco | Suítes que cobrem |
|---|---|---|---|---|
| **1 · Faxina** (antes da 3D) | Código morto, trechos repetidos, chapéus leves, mapa de caminhos sem raios | Uns 270 linhas a menos, 250 mil triângulos a menos de perto, 170 ms a menos no tranco do começo | Baixo | avora, render, armazens, celeiro, campo, demolicao, lenha, salvar |
| **2 · Paisagem** (antes da 3D) | Chão, mar, grama, flores e árvores novos | Metade dos triângulos do jogo, 21 MB de modelos a menos, visual novo da ilha inteira | Médio | chao, campo, celeiro, salvar, demolicao, avora. Aparência e FPS só na tela do Jean |
| **3 · Construções** (depois) | Santuário, totem e celeiro novos | Visual. Celeiro de 160 mil para uns 20 mil triângulos | Baixo | celeiro, demolicao, menu_construcoes, avora |
| **4 · Opções de vídeo e trancos** (depois) | Qualidade gráfica, aquecimento de shaders, molde parado, salvamento | FPS no PC fraco | Médio | desempenho, salvar, avora, ima |
| **5 · Pedra com a física da árvore** (depois) | Uma física só para pedra e tronco | Comportamento igual e menos código para manter | Alto, pede revisão separada | avora, lenha, salvar |

## Como foi medido

- **Medido:** triângulos e chamadas de desenho, pelo contador do Godot com o jogo desenhado na nuvem, 1280×720, 300 moradores, mesma semente e mesma câmera (32 m e 92 m). Tempos de CPU, na nuvem, sem tela.
- **Não medido:** FPS. A nuvem não tem placa de vídeo. Menos triângulos ajudam, mas o chão e a grama novos fazem mais conta por pixel. Só a 1050 Ti e a RX 7600 dizem o saldo.
- **Contado ou estimado:** linhas de código. Onde é estimativa, está escrito "uns".

## Para onde vão os triângulos (300 moradores)

| | Perto, hoje | Perto, protótipo | Longe, hoje | Longe, protótipo |
|---|---:|---:|---:|---:|
| Tela | 658 mil | 574 mil | 733 mil | 513 mil |
| Sombra | 1.791 mil | 616 mil | 1.326 mil | 389 mil |
| **Total** | **2.449 mil** | **1.190 mil** | **2.058 mil** | **902 mil** |
| Chamadas de desenho | 1.745 | 1.726 | 531 | 509 |

- **O chão é o maior gasto:** 980 mil triângulos por quadro em qualquer câmera (196 mil na tela e 784 mil nas quatro faixas de sombra), 40% do total de perto.
- Uns 66% dos vértices do chão estão **debaixo do mar**, até 109 m de fundo. Ninguém vê e a placa desenha todo quadro.
- O mar tem 39 mil triângulos para ser plano, e ainda projeta sombra.
- O celeiro, que parece simples, custa 160 mil: a espiga e as folhas usam esferas e cápsulas no detalhe máximo do Godot.
- As peças de chapéu de 300 aldeões custam 308 mil triângulos.
- As chamadas de desenho quase não mudam. De perto quem manda nelas são os aldeões (seis pedaços cada) e o Tutu (59 malhas). Isso fica para os modelos definitivos.

## Rodada 1 · Faxina

**Tirar (mesmo comportamento):**

- `construcao.gd`: `arco_na_estrada`, `botao_de`, `cancelar_obra` e `devolver_pilhas` (só testes usam, o jogo demole por `demolicao.gd`; os testes passam a usar a demolição), `destacar_ponta` e `marca_ponta` (nunca acendem: só são chamadas com a mão livre e exigem o tipo Estrada).
- `demolicao.gd`: `malha_do_trecho`, `caminhos_do_trecho`, `demolir_trecho`.
- `escala.de_predio`, `miniaturas.sem_tela`, `madeira.armazenar`, `ceu.NEBLINA_DIA`.
- `avora.atualizar_voos` e `pedra_fisica.gd`: o ramo antigo de tronco (`quedas`). As quatro árvores já usam `arvore_fisica.gd`, então ele não é mais alcançado.
- Total contado: uns 190 linhas.

**Juntar (uns 80 linhas):** a espera da dica, copiada em armazéns, celeiros e campos; `tinta_efeito` e `milagres.tinta`; os dois filtros iguais em `assustar`; o desenho de faixa repetido em molde, caminho e guia; o teste de "é pedra?" pelo caminho do arquivo.

**Ficar mais leve:**

- Chapéus com 12 lados em vez de 20 e copa simples. Medido: 308 mil para 51 mil triângulos com 300 aldeões. A silhueta não muda.
- O brilho da oração usa uma esfera de 4 mil triângulos por partícula, com material próprio em cada aldeão. Dividir uma só e simples.
- Mapa de caminhos no começo da partida: 90.601 raios de física num quadro só. Medido: 207 ms. Ler a altura direto da grade do chão deu 40 ms com diferença máxima de 2,6 cm.
- Painel de cima: hoje é refeito duas vezes por quadro. Quatro vezes por segundo basta. Ganho pequeno com 100 moradores (0,02 ms) e de 0,4 ms com 1.500.

**Só cosmético, não recomendo agora:** quebrar funções enormes (`desenhar_faixa` tem 239 linhas, `distribuir` 169, `andar` 162). Não muda desempenho e arrisca quebrar rota e estrada. Melhor dividir quando a próxima mecânica passar por elas.

**Testado e descartado:** `avora.nitidez` roda a cada nó criado e parecia caro. Medindo o nascimento com e sem ela deu 0,59 contra 0,64 ms, dentro da variação.

## Rodada 2 · Paisagem

Está no protótipo, jogável, com as 17 suítes passando.

- **Chão em blocos.** Só desenha o que a câmera vê e nada do fundo do mar. Aplainar o terreno para um prédio refaz só os blocos tocados: de 29–42 ms para 16–29 ms na nuvem (some mais um pouco quando o mato antigo sair).
- **Cor do chão por regra.** Grama, terra, areia na praia e rocha na encosta, com textura de perto. Respeita a pintura original da ilha.
- **Grama e flores.** Um canteiro só, repetido em volta da câmera, com vento. Altura, cor e lugares proibidos vêm de três imagens. Substitui o `mato.glb` (12 MB), o `vegetacao.gd` (191 linhas) e o recorte de malha em `construcao.gd` e `chao.gd` (uns 120 linhas).
- **Mar plano** com raso claro, fundo escuro, espuma na praia e brilho.
- **Árvores.** Mesmos troncos, copa arredondada em tufos, luz mais macia e vento. Quase o mesmo número de triângulos. Física, coleta e lotes iguais.
- `campo.glb` (9,2 MB) já não aparece desde a 3C. Sai junto.

**Falta para ir à main:** a grama sumir já no molde da estrada e voltar ao cancelar (M2); as flores da chuva (M7) usarem o sistema novo; repor arbustos e samambaias; conferir o corte de grama em estradas com save antigo; apagar o sistema velho; medir na 1050 Ti.

**Conta honesta das linhas:** saem uns 310, entram uns 650 (chão, mar, grama e copas). O jogo fica mais leve, mas o código não fica menor nessa rodada.

## Rodada 3 · Construções

No protótipo: santuário com colunas, altar e cúpula verde igual ao templo; totem com cabeça de fera, chifres e brasas; celeiro com pedra, vigas, telha e a espiga, nas mesmas medidas, com a mesma porta e as mesmas baias. Cada um vira uma malha só. A peça que monta (`moldador.gd`) serve para os próximos prédios da Alpha.

## Rodada 4 · Opções de vídeo e trancos

- **Qualidade gráfica** (já prevista): sombra de 4096, 2048 ou 1024, alcance da sombra e MSAA. É o que mais deve pesar na placa de perto. Nenhum aldeão some por causa disso.
- **Aquecer os shaders** na tela de carregamento, para os trancos de 150 a 818 ms do começo. É hipótese. Parte deles é o mapa de caminhos (rodada 1).
- **Molde parado** na mão refaz tudo todo quadro: 0,26 ms para prédio, 0,69 ms para campo e 0,40 ms para estrada. Esticando a estrada, 5,7 ms por passo. Recalcular só quando o cursor ou a vila mudar.
- **Salvamento automático** a cada 15 s custa uns 3 ms de uma vez, 1,9 deles procurando vértice de chão mexido. Guardar a lista dos mexidos resolve.
- **Passeio na grama** procurar por setor (já previsto no planejamento).

## Rodada 5 · Pedra com a física da árvore

A árvore usa o corpo rígido do Godot e a pedra usa uma conta própria. A regra do Jean é fazer para a pedra o que se faz para a madeira, e hoje cada ajuste sai duas vezes. Unificar mexe em arremesso, colisão, missão da pedra e save. Fazer sozinha, com revisão separada.

## Modelos: o que tem hoje

| Modelo | Como é feito | Triângulos | Avaliação | Destino |
|---|---|---:|---|---|
| Chão | GLB, cor por vértice e textura | 156.800 | Borrado de perto, manchas sem forma | Rodada 2 |
| Mar | GLB | 39.200 | Azul chapado, faixas de longe, sem praia | Rodada 2 |
| Grama e flores | GLB em 16 setores | 112.483 | Rala, escura, flor em palito | Rodada 2 |
| Árvores (2), frutífera e pinheiro | GLB com cartões de folha | 528 a 2.188 | Copa parece papel amassado. Pinheiro bom | Rodada 2 |
| Pedra | GLB | 504 | Boa | Fica |
| Santuário e totem | Caixas no código | 100 | Os mais fracos do jogo | Rodada 3 |
| Celeiro | Uns 50 pedaços no código | 54.500 | Liso, destoa das casas | Rodada 3 |
| Casas (2), depósito, poço | GLB | 1.094 a 4.520 | Bons e coerentes | Higgsfield, se quiser |
| Templo | GLB | 20.136 | O melhor da vila | Fica |
| Estradas e praça | GLB e código | 3.200 | Boas | Praça já está na lista de refazer |
| Trigo | Código, em lote | — | De perto a espiga é um losango | Junto da 3D, na colheita |
| Aldeão | GLB CC0 | 1.852 | Cor chapada, sem rosto de perto | Higgsfield |
| Tutu | GLB, 59 malhas | 35.205 | Bom, caro em chamadas | Higgsfield, mantendo o esqueleto |
| Mão | GLB, 15 malhas | 8.400 | Boa | Higgsfield |

**Por que não esperar o Higgsfield para a paisagem.** Ele faz objetos. Chão, mar e grama são regra de cor e repetição, e continuam valendo com modelos novos em cima.

## Física, lógica e funções

- **Novo:** o chão desenhado precisa usar a mesma diagonal da colisão. O protótipo já usa. Qualquer troca de terreno que ignore isso faz o aldeão afundar até 1 m na encosta.
- **Novo, para o balanceamento:** o jogo procura altura com raio de física em quase tudo (2,4 µs cada). A leitura pela grade deu cinco vezes mais rápido e pode virar o `solo_em` padrão quando o alvo for só o chão.
- **Já registrado, sem repetir trabalho:** nascimento quando a casa termina (Fase 4), ponto de entrega do celeiro e molde do ímã em rua curva (backlog), árvore arrancada rendendo menos que a cortada (balanceamento), Tutu e aldeão em casos raros (bugs raros).

## Ideias futuras em cima do que já existe

Fora das rodadas. Cada uma aproveita algo que a varredura deixou pronto.

1. **Trilha marcada na grama.** Onde os aldeões mais passam, a grama gasta e vira terra. O jogador vê onde falta rua e pode clicar para calçar. A imagem de "onde não nasce grama" já faz isso. Em [Foundation](https://www.pcgamer.com/you-dont-have-to-place-roads-in-this-medieval-city-builder-thanks-to-your-citizens-feet) as ruas surgem assim. No Ávora seria uma dica, sem substituir a construção de estradas. **É a que eu faria primeiro**, junto da 2.3.
2. **A ilha mostra quem é o deus.** Bondoso: grama viva e mais flor. Cruel: grama seca, terra escura, mar pesado. São cores do mesmo chão novo e combinam com o céu, que já muda. Em volta do santuário e do totem o efeito pode ser mais forte.
3. **Fogo e chuva deixam marca.** Bola de fogo queima um círculo de grama. A chuva faz crescer de volta, com flor. Primeiro passo barato do fogo que se espalha, que já está previsto.
4. **Chão molhado depois da chuva**, brilhando e escuro por um minuto. Ajuda a ver quais campos já receberam água.
5. **Lago de peixes (4.6) com o mar novo.** O mesmo shader faz lago raso com margem de areia.
6. **Pegada do Tutu e da pedra que rola**, amassando a grama por alguns segundos.
7. **Decorações da ideia 17 com o moldador:** bancos, tochas e braseiros no estilo do celeiro, sem esperar arte.

Não consegui confirmar em fonte como Black & White 2 muda a terra com o alinhamento, então a ideia 2 não se apoia nisso.

## O que eu deixaria de fora

- Chão com níveis de detalhe: com os blocos, ele cai para uns 20 mil triângulos de sombra. Não compensa.
- Trocar para Forward+ agora: segue dependendo da 1050 Ti. As cores novas foram feitas para bater nos dois.
- Refazer aldeão, Tutu, casas e mão por código: é o que o Higgsfield faz melhor.
- Reescrever `construcao.gd` e `rotinas.gd` só para ficar bonito.

## Conferir na tela do Jean

1. FPS de perto e de longe com 300 moradores, main contra protótipo, na 1050 Ti e na RX 7600.
2. Se o verde está no ponto ou forte demais, de dia, no entardecer e de noite.
3. Se a grama aparecendo longe da câmera incomoda ao andar.
4. Se o totem está cruel na medida.

**Pergunta:** fazer as rodadas 1 e 2 antes da 3D?
