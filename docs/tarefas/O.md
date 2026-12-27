# O – Acessórios

Pedido do dono em 27/12/2026: "coloca uns itens novos (a teu gosto e criterio) sipa uns equipaveis tipo o baubles do minecraft e os acessorios do terraria". Três lugares livres: qualquer acessório vai em qualquer um. Cada um se sente no primeiro segundo, aparece no boneco e parece coisa física, nunca magia.

## O1 Três lugares pra acessório, e o primeiro deles: o ímã de cobre
Ler: CONTRATOS §Inventario, §Drop, §Vestuario, §Tamanhos.
Teste: `tests/test_acessorios.gd`, `tests/test_slots_do_corpo.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/craft.gd`, `scripts/itens/drop.gd`, `scripts/itens/drops.gd`, `scripts/itens/ficha.gd`, `scripts/ui/mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/slot.gd`, `scripts/ui/oficina.gd`, `scripts/ui/tamanhos.gd`, `scripts/ui/ficha_do_item.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/enfeites.gd`, `scripts/jogador/enfeites.gd.uid`, `scripts/jogador/pose_de_dormir.gd`, `scripts/sistemas/caido.gd`, `data/itens.json`, `data/receitas.json`, `assets/modelos/ima_de_cobre.glb`, `assets/modelos/ima_de_cobre.glb.import`, `referencia/modelos/ima_de_cobre.json`, `assets/icones/ima_de_cobre.png`, `assets/icones/ima_de_cobre.png.import`, `tests/test_acessorios.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Três lugares novos no corpo, só pra acessório, e qualquer um serve em qualquer um deles. Shift + clique veste no primeiro livre; dois iguais não somam. Partida antiga abre com eles vazios e grava igual. Desmaiar não tira.
- Na mochila, os três ficam do outro lado do boneco no PC, e do lado dos do corpo no celular, sem encolher os slots.
- O que se veste aparece no boneco, no retrato e no corpo de quem desmaiou, por cima da camisa, do casaco e das armaduras.
- O ímã puxa item do chão de 8 m, sem atravessar parede. O que a pessoa largou de propósito, não. Com a mochila cheia, também não.
- Ele se faz na oficina mecânica, com ferro e fio de cobre.
Pronto quando: os testes passam, e nas fotos do PC e do celular nada fica cortado nem em cima de nada.
Não fazer: os outros nove, quest.
