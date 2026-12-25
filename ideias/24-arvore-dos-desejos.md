# Árvore dos Desejos

**Aprovada pelo Jean em 25 dez.** Arte conceito do GPTÉCO, modelo 3D do Claude. No jogo desde 25 dez: [resultado e simulações](../historico.md#árvore-dos-desejos-e-templo-construído-25-dez).

## Decidido

- Fica na praça desde o início, no lugar do templo. **Ninguém reza nela.** Saves antigos mantêm o templo.
- **Templo:** construção básica, liberada desde o começo. Enquanto ele não existe, ninguém reza (santuário ou totem prontos valem). Fé por segundo: templo 0,30, santuário e totem 0,18. Custa 20 madeiras e 12 pedras, um por vila.
- Desejos da primeira versão: comida, casa e crianças. Sem recompensa, sem número na tela, sem festa com gente reunida.
- Ignorar comida ou casa muda o alinhamento por dia: 0, -0,10, -0,25 e -0,50 do quarto em diante. Crianças: -0,05 por dia a partir do terceiro.
- Dois desejos ignorados não somam: vale só o maior. A árvore não pode ser demolida.
- Começou a resolver, o relógio para (obra avançando, produção maior, gravidez). Resolveu de verdade, zera. Obra largada volta a contar.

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
- **Árvore do Eclipse** (GPTÉCO), conforme o alinhamento cai: -25 folhas avermelhadas; -50 tronco escuro e correntes nos desejos; -75 espinhos e rachaduras incandescentes; -100 eclipse completo, raízes pontiagudas e braseiros vermelhos. Mesma silhueta, sempre saudável. No bondoso: flores brancas, folhas verde-esmeralda, borboletas e brilho dourado.
- Desejos de sol, chuva e proteção, quando houver mecânica.
