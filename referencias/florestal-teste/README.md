# Ávora · 02 Florestal

Três modelos para teste sobre `b7e650b`. A cabana começa com folhas presas por uma amarra de madeira. A casa confortável abre as pontas da cobertura, ganha nervuras e flores no peitoril. No templo, os pilares se ramificam e sustentam uma flor de oito pétalas altas.

[Comparar com os modelos atuais](Comparativo.jpg) · [Ver os três alinhamentos de cima](Alinhamentos.jpg)

| Arquivo | Escala aplicada pelo jogo | Altura no mundo | Triângulos atuais → teste | Nós |
|---|---:|---:|---:|---|
| [casa.glb](casa.glb) | 0,70 | 2,983 m | 4.520 → 4.496 | Mesh, Vidro |
| [confortavel.glb](confortavel.glb) | 1,00 | 3,118 m | 9.592 → 9.362 | Predio, Longe, Vidro |
| [templo.glb](templo.glb) | 0,85 | 9,084 m | 20.136 → 19.984 | Mesh3, Mesh, Mesh2, Mesh4, Vidro |

As contagens incluem todos os nós instanciados. O templo antigo tem 20.056 triângulos distintos e usa a mesma chama duas vezes. A confortável nova tem 7.516 em Predio, 1.826 em Longe e 20 em Vidro. Mostrar **Predio ou Longe**, conforme a distância. A prancha usa Predio.

## Para o teste no jogo

- +Y para cima, porta em +Z, base em Y = 0. Manter os lotes e giros. As casas chegam a 1,264 m e 1,287 m do centro por eixo. O templo tem raio máximo de 5,944 m. Na confortável, manter a compensação da escala da casa que o jogo já faz.
- Todos os nós têm transformação local identidade. A obra pode revelar as peças pelo mesmo corte horizontal. No templo, Mesh3 é a base com a flor, Mesh e Mesh2 são os dois lampiões da entrada e Mesh4 é o miolo âmbar.
- Iluminar **Vidro** à noite. Na inicial e no templo, usar o nó explícito para a luz em vez de procurar uma cor na parede. A inicial não tem flores nem emissão própria.
- Equilíbrio é o padrão. Aurora e Eclipse estão em `KHR_materials_variants` nos três GLBs. A troca só altera materiais. Folhas e pétalas são opacas e usam a mesma geometria nas três versões.
- Para o Godot, ligar a seleção das variantes na integração. O carregador atual troca materiais pelos do poço. Para preservar as cores alternativas, usar as paletas embutidas de Aurora e Eclipse nas superfícies `liso` com variante. A coluna da paleta usa UV.x = 0 e UV.y no centro de cada amostra, sem filtragem ou repetição. Em espaço linear, multiplicar COLOR_0 pela cor base da variante e somar a emissão correspondente. Vidro fica independente.

As pranchas são renders dos GLBs em Blender, com câmera ortográfica e luz fixa. Cada par usa o mesmo enquadramento a 28° de elevação. A segunda prancha usa 49°. A escala das casas é comum e o templo tem enquadramento próprio. Cores e luz podem variar com os materiais do jogo.

Validação em projeto isolado com Godot 4.7.2, incluindo a montagem da confortável por `construcoes_modelo.gd`. Faltam o teste em partida, a revelação da obra, a iluminação noturna e a medição de FPS.
