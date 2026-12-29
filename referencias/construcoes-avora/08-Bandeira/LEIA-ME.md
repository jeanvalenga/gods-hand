# Ávora · Bandeira de obra prioritária

Instanciar `Bandeira.glb` uma única vez, em escala 1. Origem no chão, +Y vertical, pano para +X e face principal em +Z. Altura visível de 2,62 m e espigão enterrado 9 cm. Sem colisão, clique, luz ou rotação para a câmera.

**Construção e reforma.** Em coordenadas do prédio, com a rua em +Z e r = ficha.raio_mundo(), usar (X,Z) = (r − 0,31, r + 0,12) e girar −35° em Y além do giro do prédio. O tecido aponta para fora, em diagonal. Na casa inicial fica em (1,0025, 1,4325). Projetar o pé no solo. Conferir 15 cm livres em torno do eixo contra parede, poste, pilha e passagem. Se faltar espaço, espelhar X e apontar o pano para −X e +Z com giro local de −145°. Se preciso, deslizar pela lateral livre perto da frente, preservando a entrada.

**Estrada.** Usar ponto_da_trilha(trilha, 0.5) e a normal local, como em construcao.priorizar. Afastar do eixo MEIA_LARGURA + LARGURA_DA_BEIRA + 0,18 = 1,15 m. Apoiar no terreno, com +X paralelo ao traçado. Em curva ou cruzamento, conferir a distância aos demais trechos e tentar a outra margem ou as frações 0,35 e 0,65.

**Vento.** Mastro fixo (220 triângulos). Pano separado (120), dupla face, textura embutida. Preservar a transformação local. UV.x vale 0 na costura e 1 nas pontas. Para uma brisa, deslocar Z local até 5 cm com peso UV.x² e fase atrasada ao longo de X. Manter a textura e o verso visível ao trocar o material.

[Vistas](Perspectiva.png) · [Frente](Frente.png) · [Verso](Verso.png) · [Perfil](Perfil.png) · [Cima](Cima.png)

Estudos de encaixe no Blender com cenários de referência, sem integração ao jogo. [Construção](Construcao.png) · [Reforma](Reforma.png) · [Estrada](Estrada.png) · [Distância](Distancia.png)
