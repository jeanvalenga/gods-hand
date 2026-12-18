# Planejamento de Ávora

O [backlog](backlog.md) define a entrega da Alpha 0.1 e acompanha o andamento. Aqui ficam as especificações completas, inclusive as partes adiadas. O plano de longo prazo cobre nove fases. As caixas abaixo descrevem o escopo completo. Registrar o andamento da Alpha somente no backlog. A [Fase 1](historico.md#fase-1-base-da-cidade) está aprovada. A 2.1 foi implementada com o catálogo de prédios.

**Depois da Alpha.** Rever os resultados de uma partida completa antes de ampliar as fases 2 a 4 ou abrir as fases 5 a 9. Usar modelos substituíveis. Ver [direção visual e referências](referencias.md).

## Equivalência com a numeração antiga

| Fase | Entrega | Correspondência com o plano de 15 dez |
|---|---|---|
| 2 | Construção, estradas, reformas e demolição | Obras 2.4 e circulação 2.6 |
| 3 | Construções e objetos por categoria | Estruturas das antigas 2.1, 2.5 e 3.1 a 3.4 |
| 4 | Agricultura, mineração, economia e profissões | Trigo 2.1, comida 2.2, profissões 2.3, pesca 2.5 e produção 3.1 e 3.2 |
| 5 | Reprodução, envelhecimento e famílias | Parte familiar da antiga 2.3 |
| 6 | Rotinas sociais e uso dos objetos | Convívio da antiga 3.4 |
| 7 | Memórias e personalidade do Tutu | Novo |
| 8 | Felicidade, medo e cultura | Efeitos sociais e antiga proposta de sociedade e política |
| 9 | Conquista, guerras e ilhas | Antiga Fase 4 |

## Fase 2 — Sistema modular de construções

- [x] 2.1 · Sistema modular entregue. Ver [histórico](historico.md) e checklist da Alpha para a conferência manual.
- [ ] 2.2 (Jean 16 dez) Obra de verdade: ao construir aparece só a fundação; os construtores andam até lá, vão gastando os recursos aos poucos (não tudo de uma vez) e a construção sobe em etapas visíveis; o tempo depende do tamanho e da quantidade de recurso (segundos a minutos); só no fim vira a construção pronta. Pronto quando: nenhuma construção (casa, santuário, totem, e as da Fase 3) aparece pronta na hora; sem construtor a obra fica parada na fundação; os recursos baixam conforme a obra avança; dá pra ver a obra subindo. (Jean 16 dez) Material buscado no depósito: o construtor vai ao depósito, pega madeira/pedra até o limite de carga (mesmo da coleta), leva até a obra e faz quantas viagens precisar; a obra só avança com o material que chegou. (Jean 16 dez) Visual por etapa, em vez de a casa subir do chão: 0–30% só a fundação; 30–70% paredes até a metade; 70–100% paredes completas sem telhado; 100% construção completa. Vale pra todas as construções. Pronto quando: obra grande exige várias viagens visíveis e para se o depósito ficar sem material.
- [ ] 2.3 **Estradas disponíveis desde o início.** Cada 5 m de terra custa 1 madeira e dá +20% de velocidade. Cada 5 m de calçada custa 1 pedra e dá +50%. Permitir pavimentar a terra preservando traçado, curvas e junções. Conferir custo e velocidade após salvar e carregar.
- [ ] 2.4 Reduzir a caminhada de 1,70 para 1,45 m/s na grama. Esperado 1,74 m/s na terra e cerca de 2,18 m/s na pedra. Ajustar a ida à oração na mesma proporção, sincronizar a passada e manter a fuga a 5 m/s.
- [ ] 2.5 (Jean 16 dez) Aldeões preferem a rua: indo a um lugar (coletar, construir, depósito), andam pelas ruas/estradas até o ponto mais perto do destino e só então saem pela grama. Pronto quando: com rua ligando os dois pontos, o aldeão não corta pela grama; sem rua até o destino, ele usa a rua até onde dá.
- [ ] 2.6 **Reforma ou obra nova.** Construir diretamente qualquer modelo liberado, manter bairros antigos ou reformar com construtores e economia de materiais. Permitir visualizar o espaço de futuras ampliações ao posicionar. Mostrar em vermelho o lote inválido e destacar os obstáculos. Testar a ampliação vertical de casa melhorada para sobrado entre vizinhos colados.
- [ ] 2.7 **Demolição.** Martelo para construções do jogador e trechos individuais de estrada. Destacar em vermelho, mostrar materiais recuperáveis e pedir confirmação. Exibir desmoronamento, poeira e entulho. Recuperar 100% do reservado em projeto sem início, 75% do aplicado em obra parcial e 50% em obra pronta ou estrada. Evitar crédito em dobro de material ainda no depósito.
- [ ] 2.8 **Moradores.** Avisar quantos ficarão sem vaga antes de demolir. Redistribuir conforme vagas livres e aplicar perda de felicidade a quem permanecer sem teto até encontrar casa. Testar seis moradores com apenas duas vagas disponíveis e conferir as reservas de gestação.

Aproveitar a coleta e as equipes de obra atuais até a especialização da Fase 4. Nesta fase, testar a reforma com dois modelos compatíveis. A Fase 3 amplia o catálogo. Validar reservas de gestação na Fase 5 e a perda de felicidade na Fase 8. Até lá, conferir o aviso e a redistribuição de moradores com as vagas disponíveis.

## Fase 3 — Construções e objetos por categoria

Trabalhar em um item por vez dentro de cada grupo. As [43 referências](referencias.md) orientam modelos e variantes. Não é preciso produzir as 43 antes de testar a primeira construção.

**Critério comum de pronto.** Cada item tem modelo provisório, custo, implantação, etapas de obra, função básica, salvamento e demolição. Quando aplicável, conferir acesso pela entrada, lotação e pontos de interação mesmo após girar, reformar e recarregar. Ao demolir, liberar o terreno e os pontos ocupados. Uma taverna, por exemplo, já recebe aldeões e reserva assentos. Conversas e amizades entram depois.

- [ ] **3.1 · Moradias.** Integrar as sete opções abaixo, uma por vez. Testar construção direta após a liberação, ampliação com vizinhos e capacidade por modelo. Validar os requisitos econômicos e familiares à medida que esses sistemas entrarem.

Usar população e infraestrutura para evoluir. Os requisitos exatos de infraestrutura por nível continuam em aberto. Felicidade e medo ficam fora dos requisitos por enquanto. Os marcos contam os moradores de cada cidade. Ao atingir Império com 1.500 habitantes, a cidade pode continuar crescendo conforme o espaço e o desempenho permitirem. Os números abaixo substituem os marcos atuais apenas quando a progressão for implementada.

| Nível | Habitantes | Nova moradia liberada | Vagas | Terreno |
|---|---:|---|---:|---|
| Acampamento | 16 | Cabana | 3 | 4 × 4 m |
| Povoado | 40 | Casa simples | 6 | 5 × 5 m |
| Aldeia | 80 | Casa melhorada | 10 | 6 × 6 m |
| Vila | 150 | Sobrado | 16 | 6 × 6 m |
| Cidade | 300 | Residência | 24 | 8 × 8 m |
| Cidade Grande | 500 | Residência coletiva | 36 | 10 × 10 m |
| Metrópole | 750 | Edifício residencial | 50 | 10 × 10 m |
| Capital | 1.000 | — | — | — |
| Império | 1.500 | — | — | — |

- [ ] **3.2 · Abastecimento e trabalho.** Preparar depósito, campo, lago, celeiro, oficina, fundição, posto de prospecção, mina e escavadora. Campo e lago ficam em Vegetação. Conferir limites, locais de trabalho, acesso e entrega. A produção completa entra na Fase 4.
  - [ ] **Campos delimitados por estradas.** Ao arrastar o trigo na aba Vegetação, as fileiras acompanham as curvas até a borda da via. Testar um campo entre duas ruas, sem invadir o piso nem atravessar construções. Preservar o contorno ao recarregar.
- [ ] 3.3 **Serviços e objetos.** Organizar praça, taverna, feira, espaços de culto, recinto do Tutu, serviços públicos e mobiliário. Conferir entradas, interação básica e capacidade. Uma banca deve ter local de atendimento e um banco deve permitir sentar.
- [ ] 3.4 Muralha e portão: desenhar arrastando como estrada, gastando pedra; aldeões só atravessam pelo portão; perde pedaços com pedra jogada ou milagre de fogo; valor de defesa na tela aumenta.
- [ ] **3.5 · Estruturas especiais.** Preparar por grupo os espaços de defesa, arsenais, monumentos e demais categorias aprovadas. Testar a implantação e a função básica de cada item escolhido. Reservar efeitos políticos, tropas e poderes para as fases correspondentes.

## Fase 4 — Agricultura, mineração, economia e profissões

- [ ] 4.1 **Velocidade.** Pausa, 1×, 2× e 3×. Acelerar a simulação mantendo mão, câmera e interface em tempo real. Comparar produção, obras e nascimentos depois do mesmo tempo simulado. Cada ilha deve render horas em 1×. Medir a curva de população antes de fechar durações por ilha.
- [ ] 4.2 (Jean 16 dez: começo com profissões) O jogo já começa com alguns aldeões em cada profissão básica: lenhador, agricultor (trigo), construtor e reprodutor. A reprodução em casal entra na Fase 5. Profissões: soltar aldeão no campo/floresta/obra vira agricultor/lenhador/construtor; perto das pedras faz coleta básica automática até a futura especialização; visível pela roupa/ícone; trabalha sozinho; troca soltando em outro lugar. (Jean 16 dez) Coleta com estoque e carga: cada árvore/pedra tem uma quantidade de recurso (sugestão: árvore 12 madeira, pedra grande 20 pedra); o coletor fica um tempo trabalhando nela (~2 s por unidade), sai com no máximo o que carrega (sugestão: 4 madeira ou 3 pedra), leva ao depósito e volta pro restante; o recurso some da árvore/pedra conforme é tirado; árvore com estágios de crescimento (Jean 16 dez; valores sugeridos): muda (0 madeira, não dá pra cortar) → jovem (6) → adulta (12) → velha (16), uns 3 min de jogo por estágio; árvore esgotada: 30% de chance de virar toco que rebrota como muda depois de um tempo, 70% some; de tempos em tempos brota uma muda em grama livre aleatória (chance baixa, ~1 a cada 2 min no mapa, nunca em rua/plantação/construção, com teto de árvores no mapa pra não virar floresta). Pronto quando: dá pra ver o coletor indo e voltando com carga, a árvore/pedra mostrando quanto resta e acabando; estágios visíveis; toco em ~30% das árvores esgotadas; mudas novas aparecendo raramente sem passar do teto.
- [ ] 4.3 Campos (Jean 16 dez: campo de trigo é construído, segue a obra da 2.2, mas NÃO fica na aba Construções; vai na aba Vegetação): construir; cresce em estágios visíveis; colheita vai pro depósito.
- [ ] 4.4 Comida: contador na tela; cada aldeão come por dia; falta = ícone de fome, rezam menos, param de nascer, depois vão embora.
- [ ] 4.5 Celeiro: construir; limite de comida na tela aumenta; agricultores levam a colheita pra ele.
- [ ] 4.6 (Jean 16 dez) Lago de peixes, na aba Vegetação: construir um lago; aldeão solto perto vira pescador e pesca sozinho; o peixe conta como comida. Guardar no depósito/celeiro junto com o resto da comida (APROVADO pelo Jean 16 dez). Regras (aprovadas pelo Jean 16 dez): trigo rende mais mas é por safra (planta, cresce, colhe tudo de uma vez; precisa terreno plano e construtor); peixe rende pouco mas entra todo dia; o lago tem estoque de peixe que baixa com pesca demais e se repõe devagar; aldeão que come trigo e peixe fica mais feliz e reza mais (bônus de variedade, mostrado na tela). Pronto quando: lago construível, pescador visível trabalhando, contador de comida sobe com o peixe, estoque do lago visível e caindo com muitos pescadores e voltando devagar, bônus de variedade aparece quando há os dois tipos de comida.
- [ ] 4.7 Oficina: construir; aldeão nela transforma madeira em tábuas (contador na tela); casas, celeiro e muralha gastam tábuas além de madeira; com tábua no estoque obras sobem mais rápido.
- [ ] 4.8 **Recursos finitos.** Manter a coleta simples de superfície. Planejar pedra, ferro e ouro em fontes esgotáveis, com jazidas expostas junto às montanhas e veios subterrâneos com pistas visuais. Sortear por partida, garantir recursos iniciais acessíveis e conservar reservas e descobertas no save. Quantidades a definir.
- [ ] 4.9 **Especialização posterior.** Introduzir pedreiro, mineiro e prospector. Soltar um aldeão no Posto de Prospecção o torna prospector. Ele explora áreas inéditas e prioriza a região onde o jogador o soltar. Marcar achados com bandeira, tipo e quantidade estimada. O jogador escolhe se abre a mina.
- [ ] 4.10 **Mina desde Vila.** Instalar sobre jazida, empregar 1 a 5 trabalhadores, produzir bastante sem manutenção e parar ao esgotar a reserva. Conferir que a mesma jazida não se renova ao demolir ou recarregar.
- [ ] 4.11 **Escavadora desde Cidade Grande.** Máquina medieval de madeira com engrenagens animadas e 1 a 8 trabalhadores. Consome madeira e entrega um fluxo pequeno e contínuo de pedra e ferro, raramente ouro. Produz mais em solo rico. Deve funcionar em terreno livre adequado mesmo sem reservas naturais. Verificar que a construção e o caminho até o desbloqueio não dependem de minério já esgotado. Mostrar cratera 3D progressiva. Testar deformação real do terreno em protótipo separado antes de decidir.

Ao ativar a economia, testar a primeira oficina sem exigir tábuas que só ela produz. Conferir o efeito da variedade sobre a felicidade na Fase 8.

## Fase 5 — Reprodução, envelhecimento e famílias

- [ ] 5.1 **Famílias.** Começar com 16 adultos de idades variadas, oito homens e oito mulheres. Qualquer profissão serve para ambos. Para formar um casal, exigir dois adultos de sexos diferentes, pelo menos um reprodutor, comida e vaga reservada para a criança. O parceiro volta ao trabalho. Sortear o sexo dos bebês com distribuição equilibrada.
- [ ] 5.2 **Gestação e idade.** A mulher pode engravidar em qualquer profissão. Mostrar três estágios de barriga no modelo, reduzir a produtividade no fim e voltar para casa para o parto. Salvar casal, vaga, gestação, idade e recuperação. Conferir que retomar uma partida não duplica nascimentos. Variar idades e longevidade para evitar mortes em bloco.
- [ ] 5.3 **Tempo de simulação.** Em 1×, contar 2 min para formar o casal, 10 min de gestação e 5 min de recuperação da mãe após o parto. A criança passa 5 min como bebê e 15 min na infância. A vida adulta dura em média 120 min e a velhice 30 min. Total aproximado desde o nascimento de 2h50.
- [ ] **5.4 · Integração.** Acompanhar uma família da gestação à velhice, incluindo troca de moradia, demolição e recarga. Conferir que a mesma vaga não recebe duas crianças.

## Fase 6 — Rotinas sociais e interação com objetos

- [ ] 6.1 Praça ou taverna: construir; aldeões sem trabalho vão descansar lá; felicidade e admiração na tela aumentam enquanto funciona.
- [ ] 6.2 **Praça com pedidos.** Mostrar as necessidades por maquetes na praça. Ao apontar a mão, detalhar a demanda, como o número de famílias sem casa. Atualizar o pedido ao resolver a falta.
- [ ] **6.3 · Uso compartilhado.** Testar dois moradores disputando o último assento, troca de atividade e demolição durante o uso. Ao sair, o aldeão libera a vaga. Conferir os efeitos de felicidade e admiração da 6.1 na Fase 8.

## Fase 7 — Memórias e personalidade do Tutu

- [ ] **7.1 · Memórias.** Prototipar um acontecimento que um morador recorde e que altere uma reação posterior. Conferir que a lembrança sobrevive à recarga. Decidir depois quais histórias passarão entre gerações.
- [ ] **7.2 · Tutu.** Ampliar o aprendizado por carinho e repreensão com hábitos e preferências. Testar se experiências diferentes produzem comportamentos observáveis e persistentes. Definir os traços com o Jean antes da implementação.

## Fase 8 — Felicidade, medo e cultura

- [ ] 8.1 **Governo.** Felicidade e medo são independentes, de 0 a 100%, com efeitos graduais. Uma cidade pode ser rica e temer o deus. Medo aumenta o esforço e reduz a felicidade, com risco de queda na reprodução. Bem-estar favorece crescimento e trabalho sustentado. Começar por produtividade e reprodução. Testar extremos e governo misto. Percentuais de bônus e penalidades continuam em aberto.
- [ ] 8.2 **Densidade.** Casas próximas favorecem o crescimento populacional e reduzem a felicidade. Comparar dois bairros com os mesmos serviços e lotes mais ou menos espaçados. Definir raio e intensidade depois de testar, respeitando comida e vagas.
- [ ] **8.3 · Cultura.** Definir com o Jean como escolhas recorrentes influenciam os costumes. Comparar duas vilas de mesma população sob decisões diferentes e verificar se a diferença persiste após recarregar.
- [ ] 8.4 **Proposta · Sociedade e política.** Avaliar revoltas, sabotagem, doenças, exaustão, consumo, longevidade e pressão para manter o medo. No caminho da prosperidade, explorar exigências de lazer e serviços, pressão sobre comida e resistência à guerra. Validar os efeitos com o Jean antes de detalhar tarefas.

## Fase 9 — Conquista, guerras e ilhas

- [ ] 9.1 Mapa com 3 ilhas, só a 1ª liberada, progresso salvo.
- [ ] 9.2 Cada ilha: cidade inimiga maior (cresce sozinha, tem admiração) + cidades pequenas conquistáveis.
- [ ] 9.3 Conquista por admiração (bondoso) ou força (cruel); conquistar libera a próxima ilha.
- [ ] 9.4/9.5/9.6 Ilhas 1–3: história de abertura, objetivos próprios, ≥3 quests completáveis.
- [ ] 9.7 **Relações entre cidades.** Explorar imigração, fugas, influência entre cidades, obediência e mobilização militar. Relacionar com conquista por admiração ou força.
- [ ] **9.8 · Guerras.** Integrar defesa, recrutamento, cerco e poderes aprovados às cidades da campanha. Testar a conclusão de uma ilha por força e por admiração em partidas separadas.

## Fora das fases
- Dia e noite; casas/telhados/paredes mais caprichados.
- A ideia das duas ruas de 17 dez entrou no planejamento da 2.3.

- [ ] Feature futura (pedido do Jean, 17 dez): ilha inicial com layout aleatório, com posição das casas e direção das estradas sorteadas. Regras: a praça sempre no centro, as estradas sempre ligadas a ela, as casas viradas para a rua. Usar uma semente (código) para dar para repetir uma ilha de que o jogador gostou.
- [ ] Publicar na Steam (pedido do Jean, 16 dez; depois das fases): empacotar como instalável (Electron ou Tauri), three.js e arquivos dentro do pacote pra rodar offline, conferir licença de tudo (inclusive o modelo do aldeão), Steamworks (conquistas, save na nuvem) e página da loja. A conta de desenvolvedor e a taxa são do Jean.


## Hipóteses para balancear com o Jean

Valores para simular e revisar antes de adotar. Não são critérios de pronto.

- **Duração em 1×.** Experimentar 3–5 h, 5–8 h e 8–12 h nas ilhas 1, 2 e 3. Medir se o jogador continua tomando decisões entre safras, obras e nascimentos. Comparar com a aceleração em 3×.
- **Infraestrutura.** Avaliar comida para Povoado, celeiro e templo para Aldeia, oficina e estradas para Vila, mercado e praça para Cidade, monumentos e comércio nos níveis avançados e várias cidades para Império. Evitar exigir algo que só o próprio nível libera. Avaliar preservar desbloqueios após queda populacional.
- **Governo.** Como ponto de partida, comparar felicidade alta (+10% de produtividade e +20% de reprodução) com medo alto (+30% e −20%, respectivamente). Medir o efeito combinado antes de definir a fórmula. Observar se os dois caminhos permitem prosperar.

## Estudos antes de fechar o balanceamento

- **População.** Usar os tempos da Fase 5 como hipóteses. Simular coortes de ambos os sexos, novos adultos que também formam casais, recuperação, envelhecimento e mortes. Comparar disponibilidade de reprodutores, comida e vagas. Registrar população ao longo do tempo e tempo até 50, 100, 150 e 300 habitantes, inclusive quando um marco não for alcançado. Separar os resultados do crescimento simplificado da Alpha.
- **Desempenho.** Começar com 40, 150 e 300 moradores. Considerar 75, 500, 1.000 e 1.500 conforme a margem observada. Comparar a mesma câmera, resolução, velocidade e carga de trabalho. Medir FPS, tempo por quadro, memória e custo de movimentação e caminhos no notebook. 30, 45 e 60 FPS são referências a discutir. Só avaliar simulação simplificada a distância se a medição indicar necessidade.
- **Mato nas estradas.** Comparar o tempo dos quadros comuns com o dos quadros em que começa um trecho de 5 m. Se houver picos, investigar processamento por setor ou em lotes e reconferir a limpeza e a recarga.
- **Escala.** Os 1.500 moradores de Império são uma meta de design. A viabilidade e o ritmo até lá dependem desses estudos.

### Simulação da população

Executar `node ferramentas/populacao.js` e testar com `node --test tests/populacao.test.cjs`. Estudo separado do jogo. Foram 100 sementes por cenário (10001 a 10100), cinco horas em 1×, com observações a cada minuto. As colunas 1h a 5h mostram a população mediana. As cinco últimas mostram **minutos até o primeiro alcance** entre as partidas que chegaram lá. Sem percentual, todas chegaram. Travessão indica zero de 100. Usamos a mediana inferior.

| Cenário | 1h | 2h | 3h | 4h | 5h | 40 | 50 | 100 | 150 | 300 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Godot atual | 79 | 139 | 199 | 259 | 319 | 21 | 31 | 81 | 130 | 280 |
| Sem obras | 21 | 18 | 19 | 21 | 19 | — | — | — | — | — |
| Uma casa / 10 min | 33 | 48 | 67 | 83 | 98 | 82 | 120 | 296 (51%) | — | — |
| Uma casa / 3 min | 44 | 96 | 145 | 169 | 170 | 52 | 65 | 125 | 187 | — |
| Comida para 80 | 44 | 77 | 78 | 69 | 77 | 52 | 65 | — | — | — |
| Um casal por vez | 40 | 63 | 83 | 85 | 85 | 59 | 80 | — | — | — |
| Quatro reprodutores | 44 | 123 | 186 | 237 | 269 | 48 | 63 | 105 | 145 | — |
| Pausa igual | 43 | 93 | 142 | 168 | 170 | 52 | 67 | 128 | 192 | — |
| Pausa igual · 4 | 43 | 116 | 186 | 238 | 271 | 48 | 63 | 112 | 146 | — |
| Quatro · vagas livres | 44 | 123 | 231 | 311 | 340 | 48 | 63 | 103 | 136 | 230 |
| Dupla fixa · mista | 42 | 69 | 92 | 98 | 100 | 56 | 74 | 226 (90%) | — | — |
| Dupla fixa · mulheres | 22 | 24 | 23 | 24 | 25 | — | — | — | — | — |
| Dupla fixa · homens | 44 | 97 | 147 | 174 | 179 | 52 | 65 | 124 | 184 | — |
| Dupla mista · pausa igual | 22 | 23 | 21 | 22 | 22 | — | — | — | — | — |
| Dois homens · pausa igual | 22 | 24 | 23 | 25 | 25 | — | — | — | — | — |
| Seis fixos · pausa igual | 33 | 50 | 58 | 61 | 62 | 80 | 114 | — | — | — |

**Hipóteses, ainda sem efeito no jogo**

- Base da Fase 5 com dois reprodutores em rodízio, 21 vagas iniciais e uma nova casa de três vagas a cada 3 min, inclusive após a vitória. Comida suficiente, salvo indicação. Cada formação ocupa um reprodutor por 2 min. A profissão pode passar para outro adulto disponível. A mãe volta a formar casal após 17 min. O pai pode voltar em 2 min ou, nos cenários de pausa igual, em 17 min. O intervalo restringe a reprodução, não o trabalho.
- Nos grupos fixos, os primeiros adultos elegíveis de cada sexo mantêm a profissão durante a gestação e a recuperação até envelhecerem. Substitutos assumem por ordem de entrada na população. Cada par inclui pelo menos um titular. O cenário de duas mulheres fixas já inclui a recuperação das duas mães.
- Os 16 fundadores começam com 0 a 60 minutos de vida adulta. Sexo sorteado com 50% de chance por nascimento. Aos 20 min os filhos entram no grupo adulto. Vida adulta de 108 a 132 min e velhice de 25 a 35 min. O modelo combina adultos disponíveis sem simular parentesco, deslocamento, fidelidade ou tempo ocioso do jogador.
- Cada formação reserva uma vaga e alimentação até o parto. Comida para 80 representa capacidade de sustento, sem estoque, produtividade, emigração ou morte por fome. A cadência de obras é imposta. Não inclui custo de madeira, terrenos, equipes ou reformas.
- O cenário Godot atual usa a lógica anterior à alimentação, com um morador ao concluir cada casa, primeiro nascimento automático em 12 s e tentativas a cada 8–13 s enquanto houver espaço. Sem envelhecimento. A Alpha futura ainda precisa de balanceamento próprio.

**Leitura para discutir.** Dois postos em rodízio com pausa igual permitem aproximadamente um nascimento por minuto, sustentando perto de 170 pessoas com vida média de 170 min. A mediana atingiu 150 em 192 min. Quatro postos com a regra original chegaram a 300 apenas quando retiramos a restrição de moradia. No cenário de uma casa a cada 10 min, só 51 das 100 partidas chegaram a 100 pessoas. Testar o rodízio com pausa igual antes de alterar gestação ou infância. A meta provisória de 40 habitantes do Godot atual chegou em 21 min com construção regular. Ela não garante uma ilha de 3–5 h. Avaliar objetivos de abastecimento e expansão em partida real antes de ajustar a vitória.

## Sugestões aguardando aprovação do Jean

- Explorar pedidos individuais e lembranças entre gerações, hábitos e vínculos do Tutu, efeitos ecológicos, rotinas espontâneas e culturas que mudam com as escolhas do jogador. Prototipar cada proposta separadamente para avaliar se produz histórias perceptíveis.
- Avaliar um modo livre, uma demonstração e acesso antecipado depois de testar a primeira ilha. Nenhuma data de lançamento foi definida.
