# Compatibility × Forward+ (18 dez, branch `teste/forward-plus`)

Teste em branch separado. A `main` continua em Compatibility até a aprovação do Jean.

## O que mudou no branch
- `project.godot`: `forward_plus`, driver **D3D12 no Windows** (`rendering_device/driver.windows`) e SSAO em qualidade baixa.
- `avora.gd`, `iluminacao()`: sol quente (energia 1,15, sombras com blur 1,5 e transição entre faixas), ambiente frio (0,45), reflexo do fundo desligado, Filmic (exposição 0,82), SSAO leve, a mesma névoa exponencial e saturação 1,08. A cor do fundo continua acompanhando o alinhamento.
- Ficam desligados: GI (SDFGI/VoxelGI), SSIL, SSR, glow e névoa volumétrica.
- Controles, simulação, saves e HUD não mudaram.

## Problema encontrado: Forward+ no Vulkan
No Vulkan (driver AMD 25.10, Radeon 610M), casas, templo, poço, depósito, Tutu e pedras saem com a cor do fundo (azul-claro), por inteiro de perto e em faixas de longe. A profundidade é gravada, mas a cor é descartada. Não depende de sombra, reflexo, MSAA, compressão ou `shadow_mesh`, nem de cache de shader. Está ligado à combinação de malha e material (`vertex_color_is_srgb`). Converter as cores para linear na importação não resolveu e escureceu o Compatibility, então foi revertido.
**No D3D12 e no renderizador Mobile, tudo aparece certo, sem nenhuma mudança.** Por isso o branch usa D3D12 no Windows. Falta conferir o Vulkan numa GTX 1650.

## Prints
Gerados por `comparacao/prints.gd` (mesma semente, cena congelada aos 4 s, 1440×810):

```
Godot --path godot --rendering-method <metodo> --resolution 1440x810 --script res://comparacao/prints.gd -- <pasta> <prefixo>
```

Ficam fora do Git, em `comparacao-render/` na raiz (ignorada em `.git/info/exclude`).

## Desempenho (notebook Radeon 610M, 1280×720, abaixo do mínimo alvo; só como referência)
FPS médio no `Testar-desempenho.cmd`. Variação de até 3 FPS entre rodadas iguais.

| Moradores, vista | Compat (main) | Forward+ D3D12 | Forward+ D3D12 sem SSAO | Forward+ Vulkan (visual quebrado) |
|---|---|---|---|---|
| 40 perto | 25,6 | 21,2–22,1 | 27,1 | 22,3 |
| 40 longe | 26,6 | 23,2–24,1 | 30,2 | 23,8 |
| 75 perto | 22,8 | 18,3–22,6 | 27,2 | 24,0 |
| 75 longe | 20,8 | 20,2–22,0 | 27,3 | 23,7 |
| 150 perto | 13,4 | 16,9–19,2 | 22,6 | 20,8 |
| 150 longe | 15,8 | 15,9–18,0 | 21,3 | 19,1 |
| 300 perto | 8,6 | 10,3–10,7 | 8,4 | 8,1 |
| 300 longe | 7,7 | 9,4–10,0 | 10,6 | 8,2 |

O SSAO custa de 5 a 6 FPS (cerca de 8 ms) com 40 a 75 moradores. Com 300, o limite é a CPU (`andar`), e os renderizadores empatam.
