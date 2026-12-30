# Ávora · 02 Florestal

![Inicial, popular e confortável na grama](Tres-casas-na-grama.jpg)

Da esquerda para a direita, a inicial, a popular e a confortável na mesma escala, vistas a 48° de elevação. A popular de oito vagas tem dois andares, sacada de madeira, quatro peças no varal e dois montes de folhas em alturas diferentes. A porta fica no centro da frente (+Z).

[Popular em Aurora, Equilíbrio e Eclipse](Popular-alinhamentos.jpg)

Revisão das casas de `cb7eb5e` para teste sobre `b7e650b`. A cabana conserva a forma original. O telhado é ocre no Equilíbrio, mais alaranjado na Aurora e vinho no Eclipse. O arquivo do templo está intacto.

A confortável tem planta quase quadrada, cantos arredondados, porta no eixo central da fachada e uma janela de cada lado. As quatro folhas do telhado têm comprimentos e curvas diferentes. Só a nervura principal leva dourado. Para manter a passagem livre, a entrada tem uma soleira curta.

[Comparar com os modelos do jogo](Comparativo.jpg) · [Ver as casas sobre a grama](Casas-na-grama.jpg) · [Ver os três alinhamentos de cima](Alinhamentos.jpg)

| Arquivo | Escala aplicada pelo jogo | Altura no mundo | Triângulos atuais → teste | Nós |
|---|---:|---:|---:|---|
| [casa.glb](casa.glb) | 0,70 | 2,983 m | 4.520 → 4.496 | Mesh, Vidro |
| [popular.glb](popular.glb) | 1,00 | 4,099 m | 9.886 → 9.687 | Predio, Longe, Vidro |
| [confortavel.glb](confortavel.glb) | 1,00 | 2,686 m | 9.592 → 9.034 | Predio, Longe, Vidro |
| [templo.glb](templo.glb) | 0,85 | 9,084 m | 20.136 → 19.984 | Mesh3, Mesh, Mesh2, Mesh4, Vidro |

As contagens incluem todos os nós instanciados. O templo antigo tem 20.056 triângulos distintos e usa a mesma chama duas vezes. A popular tem 7.793 em Predio, 1.884 em Longe e 10 em Vidro. A confortável nova tem 7.316 em Predio, 1.698 em Longe e 20 em Vidro. Mostrar **Predio ou Longe**, conforme a distância. A prancha usa Predio.

## Para o teste no jogo

- +Y para cima, porta em +Z, base em Y = 0. Manter os lotes e giros. A inicial chega a 1,264 m do centro por eixo. A confortável mede cerca de 2,43 m de parede a parede e 2,52 m na base. Até 1,30 m de altura todas as peças ficam no lote de 2,625 m. Acima disso, a copa mede 2,93 × 2,98 m. Manter a colisão do lote, sem ampliá-la pelo beiral. O templo tem raio máximo de 5,944 m. Na confortável, manter a compensação da escala da casa que o jogo já faz.
- Na popular, manter a mesma escala da confortável. Até 1,30 m, o limite por eixo a partir do centro é 1,013 m em X e 1,289 m em Z. A largura máxima com o beiral é 2,932 m. Os cinco vidros estão juntos em Vidro. A roupa no varal usa o vento do material liso, com até 2,4 cm de deslocamento na barra do pano.
- Todos os nós têm transformação local identidade. A obra pode revelar as peças pelo mesmo corte horizontal. No templo, Mesh3 é a base com a flor, Mesh e Mesh2 são os dois lampiões da entrada e Mesh4 é o miolo âmbar.
- Iluminar **Vidro** à noite. Na inicial e no templo, usar o nó explícito para a luz em vez de procurar uma cor na parede. A inicial não tem flores nem emissão própria.
- Equilíbrio é o padrão. Aurora e Eclipse estão em `KHR_materials_variants` nos quatro GLBs. A troca só altera materiais. Folhas e pétalas são opacas e usam a mesma geometria nas três versões.
- Para o Godot, ligar a seleção das variantes na integração. O carregador atual troca materiais pelos do poço. Para preservar as cores alternativas, usar as paletas embutidas de Aurora e Eclipse nas superfícies `liso` com variante. A paleta tem uma coluna e usa UV.y no centro de cada amostra, sem filtragem ou repetição. Preservar UV.x no liso da popular para o vento. Em espaço linear, multiplicar COLOR_0 pela cor base da variante e somar a emissão correspondente. Vidro fica independente.

As pranchas são renders dos GLBs em Blender, com câmera ortográfica e luz fixa. Cada par usa o mesmo enquadramento a 28° de elevação. A foto anterior das duas casas usa 52° e a prancha Alinhamentos usa 49°. A comparação das três paletas da popular usa 24°. A escala das casas é comum e o templo tem enquadramento próprio. Cores e luz podem variar com os materiais do jogo.

Validação em projeto isolado com Godot 4.7.2, incluindo a montagem da confortável e da popular por `construcoes_modelo.gd`. Faltam o teste em partida, a revelação da obra, a iluminação noturna e a medição de FPS.
