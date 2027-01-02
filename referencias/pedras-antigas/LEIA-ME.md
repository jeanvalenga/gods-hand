# Ávora · Pedras antigas

Prancha com os modelos importados no Godot 4.8, na grama da ilha. Cada linha usa o mesmo GLB nas cinco fotos. Unidades em metros, base em Y = 0, face inclinada para +Z. Nas fotos, 6 cm enterrados.

| Arquivo | Largura × altura × fundo | Triângulos |
|---|---|---:|
| Broto.glb | 2,67 × 1,43 × 1,86 | 1.748 |
| Sol.glb | 2,23 × 1,71 × 1,74 | 1.920 |
| Lua.glb | 2,38 × 1,08 × 1,90 | 1.616 |

Pedra e Musgo usam cor de vértice. Simbolo é o fundo do sulco, rebaixado 2,4 cm na vertical. Os GLBs chegam apagados. Usar material próprio por instância em Simbolo para a descoberta de uma pedra não acender as outras. A prancha usa emissão no material Gravura, sem luz adicional.

| Momento | Emissão | Energia |
|---|---|---:|
| Apagada | Desligada | 0 |
| Acendendo | #FFBF63 | 1,35 |
| Descoberta em Equilíbrio | #F5BC60 | 0,51 |
| Descoberta em Aurora | #CEFF82 | 0,77 |
| Descoberta em Eclipse | #CC71FF | 0,68 |

Sugestão de transição contínua, 0,35 s até o pico e 0,85 s para assentar na cor do alinhamento. Sem piscar. As duas últimas colunas são alternativas à terceira.

Colocação prevista de oito pedras entre 15 e 20 pontos. Objetos de descoberta fixos. Manter fora das fontes de pedra, da coleta da mão e da Gravidade. O GLB traz só a arte. A interação, a escolha dos pontos e o estado persistente ficam com o jogo.
