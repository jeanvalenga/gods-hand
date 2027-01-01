# Ávora · revisão ee1b252..4403c6c

Só revisão. Nenhuma correção nesta parte.

- 🔴 `godot/lareira.gd:38–40` e `sono.gd:64`. Com casas vagas perto do trabalho, o solteiro pode dormir na casa vazia que não pagou lenha e descansar como se estivesse quente. A residência dele paga ou fica fria, mas o efeito incide na outra. Até haver uma distribuição de camas antes da cobrança, usar a residência também para o efeito da noite.
- 🟡 `godot/camas.gd:136`. Demolir a residência enquanto o morador dorme de visita e reabrir a vila lotada. Reproduzido com 35 pessoas em captura e restauração. O visitante continua em_casa, mas perde a cama e a porta. Aceitar o índice válido da visita mesmo com casa nula.
- 🟡 `godot/rotinas.gd:488–492`. Se a rota até a cama emprestada falhar e outro visitante já tiver tomado a última vaga da residência, a volta força a própria cama sem conferir lotação. Liberar a reserva e escolher outra cama acessível com vaga, com a praça como último recurso.
- 🟡 `godot/rezas.gd:51–55`. Ao demolir um templo lotado, as filas de quem estava dentro avançam para fora do lote. Um prédio colado na frente pode receber gente dentro da parede. Procurar células livres e usar também a área liberada pelo templo.
- 🔵 `godot/arvore_desejos.gd:250–253`. A caixa comum resolve a troca, mas o vento e a expansão de 35% das pétalas na festa passam dos limites estáticos. Dar a mesma margem às duas caixas para evitar corte na borda da tela.
