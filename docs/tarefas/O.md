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

## O2 Cinco acessórios que mudam o jeito de andar
Ler: CONTRATOS §CorpoVoxel, §CameraRig, §Enfeites, §Inventario.
Teste: `tests/test_andar_com_acessorio.gd`, `tests/test_acessorios.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/jogador/acessorios.gd`, `scripts/jogador/acessorios.gd.uid`, `scripts/jogador/pose_de_acessorio.gd`, `scripts/jogador/pose_de_acessorio.gd.uid`, `scripts/jogador/enfeites.gd`, `scripts/jogador/corpo_voxel.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/nado.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/itens/ficha.gd`, `scripts/ui/grade_itens.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/mola_1.wav`, `assets/sons/mola_1.wav.import`, `data/itens.json`, `assets/modelos/bota_de_mola.glb`, `assets/modelos/bota_de_mola.glb.import`, `referencia/modelos/bota_de_mola.json`, `assets/modelos/enfeite_bota_de_mola.glb`, `assets/modelos/enfeite_bota_de_mola.glb.import`, `referencia/modelos/enfeite_bota_de_mola.json`, `assets/icones/bota_de_mola.png`, `assets/icones/bota_de_mola.png.import`, `assets/modelos/capa_de_morcego.glb`, `assets/modelos/capa_de_morcego.glb.import`, `referencia/modelos/capa_de_morcego.json`, `assets/modelos/enfeite_capa_de_morcego.glb`, `assets/modelos/enfeite_capa_de_morcego.glb.import`, `referencia/modelos/enfeite_capa_de_morcego.json`, `assets/icones/capa_de_morcego.png`, `assets/icones/capa_de_morcego.png.import`, `assets/modelos/garra_de_escalada.glb`, `assets/modelos/garra_de_escalada.glb.import`, `referencia/modelos/garra_de_escalada.json`, `assets/modelos/enfeite_garra_de_escalada.glb`, `assets/modelos/enfeite_garra_de_escalada.glb.import`, `referencia/modelos/enfeite_garra_de_escalada.json`, `assets/icones/garra_de_escalada.png`, `assets/icones/garra_de_escalada.png.import`, `assets/modelos/nadadeira.glb`, `assets/modelos/nadadeira.glb.import`, `referencia/modelos/nadadeira.json`, `assets/modelos/enfeite_nadadeira.glb`, `assets/modelos/enfeite_nadadeira.glb.import`, `referencia/modelos/enfeite_nadadeira.json`, `assets/icones/nadadeira.png`, `assets/icones/nadadeira.png.import`, `assets/modelos/chapeu_de_pena.glb`, `assets/modelos/chapeu_de_pena.glb.import`, `referencia/modelos/chapeu_de_pena.json`, `assets/modelos/enfeite_chapeu_de_pena.glb`, `assets/modelos/enfeite_chapeu_de_pena.glb.import`, `referencia/modelos/enfeite_chapeu_de_pena.json`, `assets/icones/chapeu_de_pena.png`, `assets/icones/chapeu_de_pena.png.import`, `tests/test_andar_com_acessorio.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Bota de mola: o pulo sobe 2 blocos. A mola estica no pé, com som.
- Capa de asa de morcego: no ar, segurando o pulo, ela abre e a pessoa desce devagar e vai mais longe. Soltou, cai. Quem chega no chão planando só pula de novo apertando de novo.
- Garra de escalada: encostado numa parede, segurando o pulo, sobe por ela gastando fôlego; sem segurar, só escorrega devagar. Sem fôlego, cai.
- Nadadeira de sapo: nada bem mais depressa, no mar e no rio, e o fôlego dura quase o triplo.
- Chapéu de pena: corre mais, gastando menos fôlego.
- Os cinco aparecem no boneco, por cima da camisa, do casaco e das armaduras; dois no mesmo canto do corpo, só o primeiro. A capa cai nas costas, balança e abre como asa; na 1ª pessoa se vê a garra na mão e a asa nos cantos de cima.
- A câmera não dá solavanco em nenhum deles.
Pronto quando: os testes passam, e nas fotos de toda pose nada fura a mochila, as quatro armaduras nem o lampião.
Não fazer: de onde eles vêm (O4), os de luta (O3).
