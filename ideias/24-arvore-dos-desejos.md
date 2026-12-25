# Árvore dos Desejos

**Aprovada pelo Jean em 25 dez.** Arte conceito do GPTÉCO, modelo 3D do Claude. No jogo desde 25 dez: [resultado e simulações](../historico.md#árvore-dos-desejos-e-templo-construído-25-dez).

## Decidido

- Fica na praça desde o início, no lugar do templo. **Ninguém reza nela.** Saves antigos mantêm o templo.
- **Templo:** construção básica, liberada desde o começo. Enquanto ele não existe, ninguém reza (santuário ou totem prontos valem). Fé por segundo: templo 0,30, santuário e totem 0,18. Custa 20 madeiras e 12 pedras, um por vila.
- Desejos da primeira versão: comida, casa e crianças. Sem recompensa, sem número na tela, sem festa com gente reunida.
- **Só a árvore avisa (Jean, 25 dez):** os avisos de comida e de casa saíram da tela. A comida entra com 10% ou menos do que cabe nos celeiros, desde que dê menos de 5 min, ou com menos de 2 min guardados; sai com o dobro. Com 500 por celeiro, o trigo aparece uns 5 min antes do zero até 40 moradores e 2 min com 150 num celeiro só. Um campo novo leva uns 10 min pra dar comida, então quem só age pelo pedido passa por falta.
- Ignorar comida ou casa muda o alinhamento por dia: 0, -0,10, -0,25 e -0,50 do quarto em diante. Crianças: -0,05 por dia a partir do terceiro.
- Dois desejos ignorados não somam: vale só o maior. A árvore não pode ser demolida.
- **Começou a resolver, conta como atendido (Jean, 25 dez):** obra avançando, produção maior ou gravidez fazem a árvore florescer e o pedido sair. Uma festa por falta. A frase "Eles já viram que você está cuidando disso" saiu.
- **O pedido volta** se a obra ficar 10 min sem material nem martelada, se as obras já tiverem segurado 20 min ao todo sem nenhuma ficar pronta, ou se elas acabarem e a falta continuar. O tempo ignorado fica guardado e só zera quando a falta acaba de verdade.
- **Comida com campos e agricultores que bastam:** a árvore não pede, a não ser que o celeiro chegue a zero. Aí o pedido aparece sem contar tempo ignorado.

## Modelo

`godot/arvore_desejos.gd`: `criar()`, `anoitecer(raiz, 0..1)` e `estado(raiz, ignorado, festa)`. Malhas em `.res`, sem importar. Geração em `ferramentas/arvore_desejos/gerar.sh`. Base de 12 m, uns 10 m de altura, frente no +Z.

- Partes separadas: tronco, folhas, flores, base, metal, tigelas, sol e os três desejos, com a origem no gancho (dá pra balançar). Dois ganchos vagos atrás, para desejos futuros.
- A luz da noite é calculada fora do jogo e gravada no alfa da cor do vértice: nenhuma luz de verdade.
- De longe (58 m) a copa troca para uma versão leve. Sombra por malhas próprias, mais simples.

- **Ajustes da crítica do GPTÉCO (25 dez):** desejos 50% maiores e mais para fora, vão aberto de lado a lado, sol 30% maior, tufos mais chatos e separados, verde oliva, tronco mais claro, copa com luz suave e fagulhas douradas à noite (uma malha só, animada no shader).
- `icones(raiz, [nomes])` mostra medalhas flutuantes por cima da copa. Aparecem com a câmera alta ou longe.
- **Peças pretas:** com suavização de bordas, a cor do vértice passava de zero para negativa na beirada dos triângulos e `pow` dava valor inválido. Todo `pow(COLOR.rgb, ...)` precisa de `max(..., 0.0)`.

## Futuro, não implementar agora

- **Rezador** (Jean, 25 dez, nome em aberto): profissão que reza o dia todo; aí quem não tem profissão reza menos.
- **Árvore do Eclipse:** no jogo desde 25 dez ([abaixo](#árvore-do-eclipse)). No bondoso, ainda só ideia: folhas verde-esmeralda, borboletas e brilho dourado.
- Desejos de sol, chuva e proteção, quando houver mecânica.

## Árvore do Eclipse

**Modelo aprovado pelo Jean e pelo GPTÉCO em 25 dez, e no jogo.** Ajustes pedidos por eles: 60% das folhas verdes em -25%, enfeites próprios na árvore do mal e 30% menores nas duas.

`godot/arvore_eclipse.gd`: `vestir(raiz)` põe as peças a mais e `escurecer(raiz, mal)` recebe de 0 a 1 (1 = -100%), sem salto entre os estágios. Com zero, tudo é a árvore aprovada.

| Alinhamento | O que se vê |
|---|---|
| -25% | 4 de cada 10 folhas ruivas; a lua começa a morder o sol |
| -50% | Tronco escuro, copa toda vermelha, correntes no lugar das cordas, enfeites escurecendo |
| -75% | Copa vinho, flores cor de brasa, espinhos, rachaduras acesas, piso e metal escurecendo |
| -100% | Eclipse inteiro com a coroa, garras nos tufos, raízes pontudas, piso negro, braseiros acesos de dia |

- **Desejo ignorado:** a folha desbota e cai igual em qualquer estágio, e a coroa do eclipse apaga. **Atendido:** floresce, em branco até -50% e cor de brasa depois.
- **Enfeites do mal:** berço de ferro com colchão e sóis vermelhos e espinhos pequenos por fora; trigo de ouro queimado, pontas de carvão e fita preta; casa de carvão, telhado vinho e janela em brasa. As medalhas têm as mesmas cores nas duas versões.
- **Peso:** as malhas são as mesmas e mudam de cor no shader. A mais, em -100%: uns 14,7 mil triângulos (+1,7% a +2% do quadro) e 11 desenhos. FPS no PC do Jean não medido.
- **Peças** (`espinhos`, `corrente_*`): cada uma cresce do próprio pé (`CUSTOM0` = pé e hora de nascer). Geração: `eclipse.py` (só numpy) e `eclipse_converter.gd`; fotos com `eclipse_foto.gd`, em `ferramentas/arvore_desejos/`.
- **No jogo:** `desejos.escurecer` segue `deus.fracao()` devagar (o caminho inteiro leva 60 s) e pula direto ao abrir a ilha ou o save. Nada novo no save.
