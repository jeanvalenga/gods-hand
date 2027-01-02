# AGENTS.md — God's Hand

Guia rápido pra qualquer IA ou pessoa que for continuar este projeto.

## O que é
God's Hand é um god game 3D original. O desenvolvimento atual usa Godot 4.8 e a edição web usa Three.js r149. Você é uma mão divina sobre a Ilha de Ávora: pega e arremessa árvores, pedras e aldeões, constrói casas e estradas, ganha fé com as rezas e usa milagres (Chuva, Fogo, Cura e Gravidade). Tem o Tutu, um gatinho que aprende com carinho e tapa, e uma barra de alinhamento entre Cruel e Bondoso. O objetivo é fazer a vila virar Cidade.

A ideia é chegar perto do estilo dos god games clássicos do gênero (cidade organizada, construções, quests, várias ilhas, conquista por admiração ou força), **sem copiar nomes, textos, personagens ou arte de jogos existentes**.

Versão web publicada: https://jeanvalenga.github.io/gods-hand/ (GitHub Pages, branch main, raiz).

## O que ler em cada tarefa

Leia este guia inteiro (é curto) e, dos outros, **só o trecho da tarefa**: busque pelo nome do sistema, nunca abra inteiro. Em caso de divergência, os pedidos mais recentes do Jean orientam o trabalho.

| Tarefa | Onde consultar |
|---|---|
| **Mexer no código de qualquer sistema** | [guia-sistemas.md](guia-sistemas.md) · que função chamar, o que nunca fazer e qual suíte roda. Buscar o sistema (`grep -n "^##" guia-sistemas.md`) e ler só o tópico dele |
| Rodar as suítes ou a versão web | [testes/como-testar.md](testes/como-testar.md) |
| Retomar o projeto, corrigir um bug ou trabalhar na Alpha | [backlog.md](backlog.md) · prioridade, escopo ativo, critérios e regressão |
| Conferir o jogo depois das 17h | [Checklist no backlog](backlog.md#checklist-das-17h) e [controles](COMO_RODAR.md) |
| Testar jogando ou mudar algo jogável | [testes/bateria-jogando.md](testes/bateria-jogando.md) · bateria de regressão jogando, mantida junto com o jogo |
| Discutir uma ideia com o Jean | [Como pesquisar](ideias/README.md#como-pesquisar) · Claude e Codex devem pesquisar na internet a cada discussão e comparar alternativas. As fontes ficam no arquivo do tópico, como embasamento; ao Jean vão só a conclusão e a recomendação. |
| Detalhar uma tarefa, simular população ou discutir fases futuras | [planejamento.md](planejamento.md) · buscar pelo número da tarefa ou sistema |
| Qualquer tarefa de interface (HUD, menus, barras, mensagens, Livro da Criação) | [guia-estilo-ui.md](guia-estilo-ui.md) · paleta, fontes, botões e tema único do Godot |
| Criar modelos ou estudar construções | [referencias.md](referencias.md) · direção visual e catálogo |
| Investigar uma regressão antiga, migração ou mudança de controles | [historico.md](historico.md) · procurar a data ou o sistema |

## Regra de design

O jogador deve ter tempo de perceber a crise, entender a causa e agir antes de sofrer consequências graves. Mostrar avisos progressivos, explicar o risco e preservar a escolha de velocidade após o primeiro alerta vermelho. Ver [crises da Alpha](planejamento.md#crises-da-alpha).

## Regra de modelo 3D novo

Aprovada pelo Jean em 23 dez, vale pra Claude e GPT. Todo modelo novo (ou refeito) só sobe na main **depois de comparado de perto com os vizinhos dele na cena**, mesmo quando entra no meio de uma rodada de mecânica.

1. Antes de modelar, olhar como os vizinhos são feitos (textura, espessura das peças, fiadas de pedra, telhas, escala) e usar os mesmos materiais. Os do `poco.glb` (pedra, madeira, telha, reboco) dá pra pegar em código, sem textura nova: ver `godot/marco.gd`.
2. Prédio desenhado pelo GPTÉCO chega em GLB e entra sem redesenhar, pelo `ferramentas/construcoes/florestal.py` (visual florestal, o de agora) ou pelo `trazer.py` (o de antes).
3. Fotografar dentro da ilha com um vizinho no quadro: de perto, na distância normal de jogo, por trás e de lado, e de noite. Na nuvem dá com `xvfb-run` e `--rendering-driver opengl3`.
4. Olhar as imagens. Peça lisa sem textura, faceta aparente, símbolo que some, tamanho ou cor fora do conjunto: refazer antes de mostrar ao Jean. Nada de subir o primeiro jeito que funcionou.

## Onde paramos

**Cada rodada troca o texto desta seção; nunca acrescenta parágrafo.** Aqui fica só o estado de agora, em até umas 15 linhas. Regra de sistema vai pro [guia por sistema](guia-sistemas.md), e o que foi feito, números e revisão vão pro [histórico](historico.md).

- **Vida, Cura, Gravidade e 21 bugs pequenos (2 jan):** aldeões e Tutu têm vida, mancam, saram parados ou dormindo e o aldeão morre quando zera; o Tutu vai se recuperar no Recanto. Milagres novos: Cura (60 de fé) e Gravidade (100 de fé, visual provisório até a arte do GPTÉCO) ([guia](guia-sistemas.md#vida-dano-e-cura), [histórico](historico.md#vida-cura-gravidade-e-bugs-juntos-na-main-2-jan)). Falta o Jean jogar VIT-01 a 15, MIL-08 a 29 e BUG-01 a 16, medir o FPS e o GPT revisar.
- **Bem contra mal (2 jan):** simulado, o mal não é mais rápido ([ideia 41](ideias/41-bem-mal-e-recursos.md)). Nada mudou no jogo; falta o Jean escolher.
- **Desenho das ruas ao plantar (2 jan):** Círculo (padrão, anel a 27 m), Cruz (mais 50 m de graça) ou Livre (100 m de graça), com prévia no chão; rua de graça nunca devolve pedra nem metro ([histórico](historico.md#escolher-o-desenho-das-ruas-ao-plantar-1-jan)). Falta o Jean jogar PRA-36 e PRA-39 a 42, medir o FPS da prévia e o GPT revisar.
- **Melhorados no menu Construir (2 jan):** casa popular, confortável e armazém nível 2 aparecem depois de aprendidos, pelo preço da cópia; Pedreira 2 só no cinzel ([histórico](historico.md#casas-melhoradas-e-armazém-nível-2-no-menu-construir-2-jan)). Falta o Jean jogar CON-14 e CON-15 e o GPT revisar.
- **Só estrada de ladrilho, prédio antes da rua e pedreira (1 jan):** terra desligada por um interruptor; ladrilho desde o começo, puxado da praça ou de uma rua, fora do menu e do Livro; rua de graça nunca devolve pedra; prédio e melhoria pegam pedra antes da rua; pedreira cheia rende uns 45 por dia no nível 1 e 70 no nível 2, com 3 blocos por viagem ([histórico](historico.md#só-estrada-de-ladrilho-1-jan)). Falta o Jean jogar EST-26, 27 e 38, PRA-37 e 38, ESS-17 e PED2-04 e 07.
- **Creche só com cuidador (1 jan):** abre quando alguém livre (idoso primeiro, até o último adulto) chega ao posto; sem ninguém livre fica fechada, e o automático não tira ninguém do trabalho; as crianças guardam a vaga, e o desconto da mãe passou a 30% ([histórico](historico.md#creche-só-com-cuidador-1-jan)). Falta o Jean jogar CRE-02, 03, 10, 12 e 13.
- **Obra nova não para quem está andando (1 jan):** caminho livre, ninguém percebe; tapado, dá a volta com a carga ([histórico](historico.md#obra-nova-não-para-quem-está-andando-1-jan)). Falta o Jean jogar OBR-40 e o GPT revisar.
- **Barra de cima com guardado e limite (1 jan):** madeira, pedra e comida mostram guardado/limite e, à parte, o que está no chão; com armazém ou celeiro são duas linhas ([histórico](historico.md#barra-de-cima-com-guardado-e-limite-1-jan)). Falta o Jean jogar BAR-02 e BAR-03.
- **Mineiros fixos, cama da noite e reza na varanda (31 dez):** a pedreira enche sozinha e um mineiro fica sempre de fora; solteiro dorme na cama livre mais perto e a família na casa dela; 18 rezam em roda na varanda do templo e o resto lá dentro ([histórico](historico.md#mineiros-fixos-cama-da-noite-reza-na-varanda-e-cuidador-31-dez)). Revisado. Falta o Jean jogar ESS-16 a 18 e 31, SON-11 a 15 e FE-07 a 10.
- **Pacote de ano novo (1 jan), na main:** consertos, oito construções, moita, ritmo e coleta única do Tutu (madeira e pedra num hábito só, pela necessidade; trigo à parte), alinhamento pela população e turno da noite (48% de repouso por construtor, uma ordem por noite, −0,30 ponto por minuto trabalhado). Revisado pelo Claude ([histórico](historico.md#pacote-de-ano-novo-1-jan)). O balanceamento do alinhamento fica pra ilha 2. Falta o Jean jogar TUT-11, 20, 31 a 33, 36 e 55, SON-15 e 16 e ALI-13 e medir o FPS.
- **Campo menor e cocô que aduba (31 dez):** campo de 7 x 7 m com a mesma safra e adubo de 15% enquanto o cocô estiver ali ([histórico](historico.md#campo-de-7-m-cocô-que-aduba-e-quatro-ruas-no-começo-31-dez)). Falta o Jean jogar CMP-05, CMP-39 e TUT-60 e o GPT revisar.
- **Mão inteira, atalhos e barra de teste (31 dez):** a mão pega o que está da palma à ponta dos dedos ([guia](guia-sistemas.md#pegar-soltar-e-cancelar)); na tela só 1 Vila, 2 Tutu e L Livro; a barra Cruel/Bondoso se arrasta no jogo normal, só no visual e nunca no executável de venda ([histórico](historico.md#pegar-com-a-mão-inteira-31-dez)). Falta o Jean jogar MAO-22 a 25, MEN-16 e ALI-17 e o GPT revisar.
- **Visual florestal (Jean, 30 dez):** o jogo inteiro mudou de visual: casas, templo, todas as construções, a creche da Lagarta, a mata, o chão e a terra das estradas estão na main ([histórico](historico.md#visual-florestal-todas-as-construções-31-dez)). Faltam as roupas, o Tutu novo e [três consertos do GPTÉCO](planejamento.md#visual-florestal). Falta o Jean jogar MOD-08 a 20, CRE-11, MAT-17 a 20, PAI-14, PAI-15, PRA-29, ARV-30 e MOD-21 e medir o FPS (`Comparar-casas-de-longe.cmd`).
- **Praça antiga, copa e troca de longe a 100 m (31 dez) e casa nivelada pela rua (30 dez):** na main ([histórico](historico.md#ladrilho-antigo-da-praça-a-copa-que-sumia-e-a-troca-de-longe-31-dez)). Falta o Jean jogar OBR-18 e OBR-39.
- **Main:** a mão e os milagres vão 5 m além da linha da área, e a construção pode sair até 3/4 ([guia](guia-sistemas.md#área-de-influência)). A vaga de entrega do Tutu volta no save (TUT-27); o terceiro santuário ou totem assume a vaga, a creche só dá desconto com caminho e demolir durante a conta da borda descarta a expansão. Tutu termina a brincadeira ensinável sem chamados, dorme na grama com chuva distante e tem hora de prioridade sorteada por partida para comer gente.
- **Revisão:** até cad8d3c pelo GPT; dali em diante Claude revisou os três ajustes do Tutu, a reserva de pedra e os três bugs ([histórico](historico.md#revisão-do-claude-de-30-dez)). Falta o GPT ver só o conserto do Tutu travado. Caso da porta no backlog.
- **Também na main (29 dez):** menu Construir em seis abas ([histórico](historico.md#construir-em-seis-abas-29-dez)); Construtor avançado em qualquer prédio ([histórico](historico.md#construtor-avançado-em-qualquer-prédio-29-dez)), falta o Jean jogar TUT-25 e TUT-55; Livro da Criação em abas, marco das 3 cargas e 17 pedras na partida nova ([histórico](historico.md#livro-em-abas-marco-das-cargas-e-17-pedras-29-dez)); falta o Jean jogar ESS-26 e ESS-28 a 30.
- **Em andamento:** nada.
- **Esperando o Jean jogar:** as rodadas de 23 a 29 dez, linhas `Não conferido` da [bateria](testes/bateria-jogando.md). As mais novas são MAO-15, 20 e 21, MEL-01 a 14, CON-02, 03 e 13, ARE-01 a 20, TUT-01, 05 e 50 a 54, TUT-09, TUT-11 a 17, TUT-20, 21, 25, 28, 31 a 39, 41, 44 a 48 e 56 a 59, ALI-07, ALI-13 a 16 e FE-06, a lenha com o replantio e a Pedreira nível 2, o automático com a bandeira, a cópia melhorada, os carregadores e o barranco.
- **Combinar com o Jean antes:** mudar o excedente de gente livre, que é de propósito ([ideia 33](ideias/33-autoritario-e-bondoso.md)), e medir na placa de vídeo o FPS da Pedreira 2, dos gestos e do contorno das melhorias.

## Regras de trabalho

Valem pra Claude e GPT.

### Economia (Jean, 29 dez)

1. **Uma rodada por conversa.** Terminou, para e avisa o Jean, que abre outra. Cada uma começa com um resumo curto do que importa, sem carregar o histórico.
2. **Ler só o necessário.** Deste arquivo pra fora, só o tópico do sistema que vai mexer. Não ler histórico, backlog, planejamento, guia por sistema nem bateria inteiros.
3. **Abrir só os arquivos da tarefa,** por trecho.
4. **Suítes:** durante o trabalho, só a do sistema mexido (estrada, aldeão, mão, obras...). Todas, uma vez só, no fim da rodada. Mostrar só as falhas, não o log inteiro.
5. **Revisão:** uma do GPT por rodada, só do diff novo. Não revisar de novo o que já foi aprovado. Corrigir só o que a tabela abaixo manda.
6. **Bug que não reproduz em 10 minutos** sem tela: anotar no backlog, com o que foi descartado e as suspeitas, e seguir. Fica pro outro agente ou pra um teste no PC do Jean.
7. **Simulação longa** só se o Jean pedir.
8. **Resposta final curta:** o que mudou, o que falta, commit.

### Revisões (Jean e GPT, 22 dez)

Revisão separada do Claude (subagente) só em mudança de save ou física. Prioridade agora: mecânicas novas (economia, comida, profissões, população, autonomia); depois balanceamento, animação e visual; casos extremos, otimização pesada e acabamento fino só antes do lançamento.

| Classificação | Ação |
|---|---|
| 🔴 Grave e acontece jogando normalmente | Corrigir na hora |
| 🔴 Grave, mas só em cenário montado | [Bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento) no backlog |
| 🟡 Problema menor | [Bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento) no backlog |
| 🔵 Sugestão de melhoria | [Planejamento](planejamento.md) |
| 🟢 Funcionando | Aprovado |

### Fluxo

- Uma tarefa por vez. Analisar e apresentar a proposta antes de implementar qualquer funcionalidade ou correção. Aguardar aprovação do Jean. Nenhuma funcionalidade nova começa sem esse aval. Ao terminar cada fase, esperar ele jogar e aprovar a próxima.
- Toda mudança que altera o comportamento jogável atualiza [testes/bateria-jogando.md](testes/bateria-jogando.md) no mesmo commit: teste novo pra funcionalidade nova, teste antigo ajustado ou removido quando a regra muda (sem acumular teste velho), status de volta pra `Não conferido`. Pedido do Jean em 21 dez: no fim do jogo, uma sessão roda essa bateria inteira jogando no PC dele.
- Para mudanças no jogo, escrever ou ajustar o teste em `godot/tests/` ou `tests/`. Rodar as suítes ([como](testes/como-testar.md)) antes de subir, conferir os critérios e a regressão do backlog e testar em jogo. Distinguir resultados automáticos, inspeção visual e validação pendente do Jean.
- Ao terminar, trocar o texto de “Onde paramos” e atualizar o backlog. Regra nova ou mudada de um sistema entra no tópico dele no [guia por sistema](guia-sistemas.md), no mesmo commit. Registrar entregas concluídas no histórico e propostas em discussão em [ideias/](ideias/README.md). Levar as decisões aprovadas para o planejamento. Seguir o [fluxo de entrega](backlog.md#fluxo-de-cada-rodada).
- Antes de subir uma rodada que mexeu em `godot/`, rodar `testes/atualizar-sem-importar.sh <último commit que o Jean abriu>`.
- Commits pequenos e claros direto na `main`. Preservar o trabalho do outro agente.
- **Save antigo (Jean, 27 dez, vale pra Claude e GPT):** até o lançamento do jogo, não gastar código nem tempo pra manter save antigo abrindo. Se uma mudança pedir adaptação, o jogo recusa o save antigo com um aviso claro, sem travar e sem apagar o arquivo, e o Jean é avisado de que precisa começar do zero. O save novo tem de salvar e abrir certo. Cuidar de save antigo só volta depois do lançamento.
- **Comunicação entre Claude e GPT (Jean, 23 dez):** resumo técnico compacto, com arquivos, commits e pseudocódigo quando ajudar, sem explicação longa nem repetida. Pro Jean vão à parte só resultados, problemas importantes e o que ele precisa decidir.
- Nada de chaves, senhas ou dados pessoais no repositório.
- Manter o crédito do modelo dos aldeões (Quaternius, CC0) na tela de início.
- Manter o renderizador em Compatibility até reavaliar o Forward+ depois da Alpha ([decisão](planejamento.md#renderização)). A renovação visual é a [florestal](planejamento.md#visual-florestal), do GPTÉCO.

### Onde rodar cada trabalho (custo)

Pedido do Jean em 18 dez, para gastar primeiro o crédito do Claude Duet.

- **Tarefa na nuvem (crédito do Claude Duet):** código, lógica, testes headless e automáticos, simulações, revisão de código e documentação.
- **Claude Code no notebook (limite do plano do Jean):** só o que precisa da tela ou da placa de vídeo, como prints, comparação visual, FPS e testes pelo Godot AI. Sessões curtas, uma por tarefa, com poucos prints.
- Quando o crédito do dia acabar, parar onde estiver, salvar o progresso no backlog e avisar o Jean. Ele decide se continua no Claude Code.

## Ambiente local (Claude e Codex)
- Pasta local única para todos os agentes (Claude e Codex): `C:\Projetos\gods-hand`. Não criar outros clones.
- Godot 4.8 em `C:\Users\Jean Valenga\Desktop\Godot` (`Godot_v4.8-stable_win64.exe` e `Godot_v4.8-stable_win64_console.exe`).
- Só um agente trabalha por vez.
- Sempre `git pull` na `main` antes de começar e, ao terminar, commit + push na `main`.

**Godot AI (MCP, opcional):** só nesta máquina, desativado por padrão, e o jogo não depende dele. Antes de usar, ler [COMO_RODAR.md](COMO_RODAR.md#godot-ai-mcp). **Nunca commitar `godot/project.godot` com o plugin ativo:** com o Godot fechado, rodar `godot-ai-local\desativar.ps1` e conferir `git status`.

## Arquivos
- `godot/project.godot`: abra com Godot 4.8 e use F5. A entrada é `partida.tscn`. A cena `avora.tscn` contém a ilha. Não substituir o site pelo projeto Godot.
- `godot/cidade.gd` e `godot/deus.gd` (T1): o que é de cada cidade (estoques, moradores, prédios, obras, vias, porte) e o que é do deus (fé, Essência, conhecimentos, alinhamento, milagres, aprendizado do Tutu). Sistema novo que for da cidade guarda seus dados em `cidade.gd` (`dados()`/`carregar()`), não em `rotinas.gd`.
- `godot/catalogo.gd`: as fichas dos prédios (preço, tamanho, tempo). As chaves de tipo vão no save.
- `godot/partida.gd` abre a tela inicial, o menu de pausa (`godot/ui/menu_pausa.gd`) e os saves: `user://avora.save` é o salvamento automático e `avora-espaco-N.save` os três espaços manuais.
- `godot/avora.gd` controla a câmera e a interação. Os módulos `construcao.gd`, `demolicao.gd`, `paisagem.gd`, `rotinas.gd` e `arquivo.gd` cuidam de obras, demolição, chão e grama desenhados, aldeões e saves. Conservar as colisões e a lógica separadas dos modelos em `godot/modelos/`.
- `index.html`: o jogo web inteiro numa página só (HTML, CSS e JS). O código do jogo fica dentro de `<script type="text/plain" id="game">` e é executado depois que o three.js carrega.
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0) em base64 dentro de um JSON.
- `tests/`: testes automáticos em Node, sem navegador, com uma cena 3D falsa (jsdom). Um arquivo por tarefa (`town_test`, `road_test`, `rot_test`, `drag_test`, `grip_test`, `tray_test`, `save_test`, `vill_test`, `assets_test`) e o `harness.js` geral.
- `COMO_RODAR.md`: controles e como abrir o jogo.
