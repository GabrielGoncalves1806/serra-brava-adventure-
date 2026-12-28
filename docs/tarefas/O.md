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

## O3 Quatro acessórios de luta e de sorte
Ler: CONTRATOS §Acessorios, §Enfeites, §Régua do dano, §Arco.
Teste: `tests/test_lutar_com_acessorio.gd`, `tests/test_acessorios.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/ficha.gd`, `scripts/jogador/acessorios.gd`, `scripts/jogador/enfeites.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/arco.gd`, `scripts/jogador/acoes.gd`, `data/itens.json`, `assets/modelos/coracao_de_pedra.glb`, `assets/modelos/coracao_de_pedra.glb.import`, `referencia/modelos/coracao_de_pedra.json`, `assets/modelos/enfeite_coracao_de_pedra.glb`, `assets/modelos/enfeite_coracao_de_pedra.glb.import`, `referencia/modelos/enfeite_coracao_de_pedra.json`, `assets/icones/coracao_de_pedra.png`, `assets/icones/coracao_de_pedra.png.import`, `assets/modelos/luva_de_arqueiro.glb`, `assets/modelos/luva_de_arqueiro.glb.import`, `referencia/modelos/luva_de_arqueiro.json`, `assets/modelos/enfeite_luva_de_arqueiro.glb`, `assets/modelos/enfeite_luva_de_arqueiro.glb.import`, `referencia/modelos/enfeite_luva_de_arqueiro.json`, `assets/icones/luva_de_arqueiro.png`, `assets/icones/luva_de_arqueiro.png.import`, `assets/modelos/colar_de_presas.glb`, `assets/modelos/colar_de_presas.glb.import`, `referencia/modelos/colar_de_presas.json`, `assets/modelos/enfeite_colar_de_presas.glb`, `assets/modelos/enfeite_colar_de_presas.glb.import`, `referencia/modelos/enfeite_colar_de_presas.json`, `assets/icones/colar_de_presas.png`, `assets/icones/colar_de_presas.png.import`, `assets/modelos/pe_de_coelho.glb`, `assets/modelos/pe_de_coelho.glb.import`, `referencia/modelos/pe_de_coelho.json`, `assets/icones/pe_de_coelho.png`, `assets/icones/pe_de_coelho.png.import`, `tests/test_lutar_com_acessorio.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Coração de pedra: segura um quinto de cada golpe de bicho, somando com a armadura, e deixa o andar um tico mais lento. A "Defesa" embaixo do boneco já conta com ele.
- Luva de arqueiro: o arco puxa em dois terços do tempo.
- Colar de presas: bicho com menos da metade da vida leva 30% a mais, de espada e de flecha, com o número em dourado.
- Os quatro aparecem no boneco: o coração no peito, a luva nas duas mãos (também na 1ª pessoa), o colar no pescoço e o pé pendurado do lado da mochila.
Pronto quando: os testes passam, e nas fotos nada fura o casaco nem as quatro armaduras.
Não fazer: de onde eles vêm, e a sorte do pé de coelho (O4).

## O4 De onde cada acessório vem, e a quest que apresenta os três lugares
Medido com robô no lago da geleira, sem o gelo, em 40 tentativas: mola, garra e capa juntas passam 17; só a garra, de lado pela parede, 12; só a mola, nenhuma; sem nada, nenhuma.
Ler: CONTRATOS §Raros, §Acessorios, §Caminhos, §SalasVivas (`Saque`).
Teste: `tests/test_de_onde_vem_acessorio.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/raros.gd`, `scripts/sistemas/pegadas.gd`, `scripts/jogador/acessorios.gd`, `scripts/jogador/enfeites.gd`, `scripts/ui/dicas.gd`, `assets/modelos/capa_de_morcego.glb`, `assets/modelos/enfeite_capa_de_morcego.glb`, `assets/modelos/chapeu_de_pena.glb`, `assets/modelos/enfeite_chapeu_de_pena.glb`, `referencia/modelos/capa_de_morcego.json`, `referencia/modelos/enfeite_capa_de_morcego.json`, `referencia/modelos/chapeu_de_pena.json`, `referencia/modelos/enfeite_chapeu_de_pena.json`, `assets/icones/capa_de_morcego.png`, `assets/icones/chapeu_de_pena.png`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `data/saque.json`, `tests/test_de_onde_vem_acessorio.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Fabricados: chapéu de pena (4 peles e 3 cipós, na mão, no primeiro dia), bota de mola e coração de pedra (caros, na oficina), além do ímã.
- Drop raro: pé de coelho 2%, colar do lobo 4%, luva do goblin 3%, capa do morcego 4%, nadadeira do sapo 8%, garra da aranha 5%. Os seis têm cor de coisa rara, e o Diário mostra a porcentagem.
- Baú das dungeons: garra na mina, capa na árvore oca, luva na geleira, entre os raros.
- O pé de coelho dobra a chance do drop raro.
- Dentro de dungeon a capa não abre (o ar lá embaixo é parado) e a garra não crava (a pedra é dura demais). A mola lá sobe 1,7 m, em vez de 2 blocos: com o pulo inteiro, o robô passou por cima do parapeito da geleira pra sala de baixo. Cada uma avisa uma vez.
- Duas quests na Exploração: vestir um acessório, e encher os três lugares. Com um na mochila e nenhum no corpo, uma dica diz onde se põe.
Pronto quando: os testes passam, a aba cabe na tela, e o robô com mola, garra e capa não pula porta, grade, teia nem o lago nas três dungeons.
Não fazer: juntar dois acessórios num só.

## O5 A mão da 1ª pessoa com dedos
Pedido do dono em 27/12/2026 (D135): "da uma olhada com carinho pro jogo, deixa mais bonito em termos de modelagem algumas coisas". A mão de hoje, a coisa mais feia da votação, é um tijolo sem dedos, com uma fresta preta no polegar.
Ler: CONTRATOS §Esqueleto, §Enfeites, §PoseDeLuta.
Teste: `tests/test_mao_viva.gd`, `tests/test_vestuario.gd`, `tests/test_lutar_com_acessorio.gd`
Pode mexer: `scripts/jogador/mao_viva.gd`, `scripts/jogador/mao_viva.gd.uid`, `scripts/jogador/mao_de_perto.gd`, `referencia/modelos/mao.py`, `assets/modelos/mao.glb`, `assets/modelos/mao.glb.import`, `assets/modelos/mao_luva.glb`, `assets/modelos/mao_luva.glb.import`, `assets/modelos/mao_garra.glb`, `assets/modelos/mao_garra.glb.import`, `tests/test_mao_viva.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Mão de pele inteira, com quatro dedos e polegar que dobram, pulso mais fino que a palma, e o punho da camisa aparecendo. Uma cor de pele só, em toda luz.
- Ela se fecha no cabo de tudo que tem cabo; apoia na palma aberta o que não tem (comida, bloco, barco); vazia, fica solta; dá soco de punho fechado; puxa a corda do arco com os dedos; e na parede a palma vai na pedra, com as unhas da garra à vista.
- Trocando de item, os dedos abrem e fecham. O pulso acompanha o cabo no golpe, e o cotovelo nunca entra na tela.
- Casaco, as quatro armaduras, a garra e a luva de arqueiro nas duas mãos. O item continua onde estava.
- Um desenho por mão, no lugar de dois ou três. Parada, não custa conta nenhuma.
Pronto quando: os testes passam, e nas fotos do PC e do celular nada fura e nada fica solto da mão.
Não fazer: o boneco da 3ª pessoa (D24), as poses dos golpes.

## O6 O item no chão, que cai, quica e reluz
Hoje tudo flutua em pé a um palmo do chão: a espada some de tão pequena, o bloco é enorme, e nada parece ter caído.
Ler: CONTRATOS §Drop.
Teste: `tests/test_no_chao.gd`
Pode mexer: `scripts/itens/no_chao.gd`, `scripts/itens/no_chao.gd.uid`, `scripts/itens/drop.gd`, `tests/test_no_chao.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- O tamanho sai do formato: cubo menor, coisa comprida maior. Espada, ferramenta, tocha e flecha ficam deitadas, com a ponta um pouco pra cima.
- Cai aos tombos, quica, e fica girando devagar, rente ao chão, onde o capim não esconde.
- O que tem metal reluz de vez em quando, só se tem luz. Sem facho: esse é do drop raro.
- Pegar, ímã, correnteza, save e flecha fincada continuam iguais.
Pronto quando: o teste passa, e nas fotos do PC e do celular nada entra no chão.
Não fazer: juntar pilhas, som.

## O7 O minério nasce de uma fenda na pedra
Hoje os cristais parecem adesivo: pedaços grandes, de cor chapada, espalhados na face.
Ler: CONTRATOS §Cristais.
Teste: `tests/test_cristais.gd`
Pode mexer: `scripts/mundo/cristais.gd`, `scripts/mundo/lascas.gd`, `docs/CONTRATOS.md`
Fazer:
- Cada face ganha uma fenda escura, e os cristais saem dela em fila, uns 20% menores, mais fundos na pedra e escuros na base.
- Cobre menos neon, com uma face de zinabre. Ferro com menos quina clara. As lascas acompanham a cor.
- Nenhum bloco muda. O golem usa as mesmas peças.
Pronto quando: o teste passa, uma face não passa de 100 triângulos, e a 7 m cada minério ainda se conhece.
Não fazer: os veios do chão e os ícones.

## O8 A tocha na parede sem os triângulos de sombra
A luz nasce dentro da tocha, colada na parede: a sombra dela mesma cobre metade do cômodo em triângulos.
Teste: `tests/test_sombra_da_tocha.gd`
Pode mexer: `scripts/sistemas/fogo.gd`, `scripts/sistemas/estrutura.gd`, `scripts/jogador/mao_de_perto.gd`
Fazer:
- A luz da tocha e do lampião presos nasce 25 cm mais pra fora da parede, e eles não fazem sombra de si.
- A sombra do resto tem borda macia e não chega ao preto.
- Na pintura do celular, a mão que segura a tocha não fica mais branca que a outra.
Pronto quando: o teste passa, e na foto da casa de noite não sobra triângulo. No celular, tocha presa segue sem sombra.
Não fazer: a luz da mão, da fogueira e das dungeons.

## O9 O que a visita à partida do dono mostrou na mão
Ler: CONTRATOS §MaoViva.
Teste: `tests/test_mao_viva.gd`
Pode mexer: `scripts/jogador/mao_viva.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/sistemas/fogo.gd`, `referencia/modelos/mao.py`, `assets/modelos/mao.glb`, `assets/modelos/mao_luva.glb`, `assets/modelos/mao_garra.glb`, `docs/CONTRATOS.md`
Fazer:
- No escuro, só com a tocha presa na parede, a mão e a ferramenta não viram mais um vulto preto.
- Peça larga (fundação, bloco, baú) se segura pela beirada, com o polegar à vista: antes a mão sumia embaixo dela.
- A barra de pelo do casaco menor e menos branca.
Pronto quando: os testes passam, e a foto da caverna e a da primeira tela da partida dele mostram a mão.
Não fazer: mudar onde o item fica.

## O10 A mira na árvore vira uma cinta no tronco
A caixa de mira em volta da árvore inteira passa da tela: de perto, são só riscos pretos de cima a baixo.
Teste: `tests/test_contorno.gd`
Pode mexer: `scripts/jogador/contorno.gd`
Fazer:
- Coisa da natureza mais alta que a pessoa ganha uma cinta de meio bloco de altura, na altura da mira, sem sair do tamanho dela. Com a lente encostada, nada.
- Bloco, coisa baixa, construção, bicho e chefe continuam iguais.
Pronto quando: o teste passa, e na foto de perto se vê uma cinta fechada no tronco.

## O11 O recado de baixo com fundo
O nome do lugar e os outros recados curtos são letra solta: em cima de areia, neve ou do boneco não se lê.
Pode mexer: `scripts/ui/barra.gd`
Fazer: a mesma placa escura das dicas, menor, atrás do texto. Some junto com ele.
Na mão: no cânion e na neve, no PC e no celular.

## O12 A ilha de perto não vira fantasma no celular
Na qualidade Leve a neblina fecha em 68 m e pinta de branco o que é de verdade; a silhueta logo atrás leva só um pouco de ar. O de longe fica mais nítido que o de perto, no cânion, no farol e na Terra Grande.
Ler: CONTRATOS §Ilhas (`Horizonte`).
Teste: `tests/test_horizonte.gd`
Pode mexer: `scripts/mundo/horizonte.gd`, `scripts/mundo/horizonte.gdshader`, `scripts/nucleo/principal.gd`, `tests/test_horizonte.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Fora de casa e onde a vista da qualidade é mais curta que o ar do lugar, a neblina fecha só até 55%, e a silhueta começa nesse mesmo tom.
- Em casa ela fecha toda: atrás não tem silhueta. Na caverna, na mata e na qualidade Alta, nada muda. De um pro outro, aos poucos.
Pronto quando: os testes passam, e nas fotos do celular, chegando de barco nas três ilhas, a de perto tem cor e emenda na de longe, de dia e de noite.
Não fazer: aumentar a vista da qualidade Leve.

## O13 O cristal também clareia a mão
Na gruta e nas salas da ravina, sem luz na mão, ela é um vulto preto do lado de um cristal aceso: só o fogo contava (O9).
Ler: CONTRATOS §MaoViva.
Teste: `tests/test_mao_viva.gd`
Pode mexer: `scripts/jogador/mao_de_perto.gd`, `scripts/sistemas/fogo.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/grutas.gd`, `scripts/sistemas/ravinas.gd`, `docs/CONTRATOS.md`
Fazer: a luz do cristal, da flor do brejo, do cogumelo e das salas da ravina entra no grupo `clareia`, e a mão pega a mais perto, fria ou quente.
Pronto quando: o teste passa, e na foto da gruta sem luz na mão se veem os dedos.
Não fazer: luz mais forte em volta, nem luz nova.

## O14 A serra de casa não some na frente da ilha de longe
Visto pelo dono no celular em 27/12/2026: em casa, a serra perto some na neblina e a ilha lá longe aparece por cima. Além da vista curta (68 m na Leve) nada desenhava a ilha de casa: a silhueta dela só existia pra quem estava no mar, de quando a vista era de 185 m.
Ler: CONTRATOS §Ilhas (`Horizonte`).
Teste: `tests/test_horizonte.gd`
Pode mexer: `scripts/mundo/horizonte.gd`, `scripts/mundo/horizonte.gdshader`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- Onde a vista da qualidade é mais curta que o ar do lugar, a silhueta de casa aparece também pra quem está nela, e a neblina de casa fecha até o mesmo tom de fora (O12).
- De noite a silhueta começa na luz da noite do que é de verdade, e escurece com a distância: senão a neve de perto acaba num corte preto.
- Na Alta e na caverna, nada muda.
Pronto quando: os testes passam, e nas fotos da Leve e da Média a serra tapa a ilha que está atrás dela, de dia e de noite, sem pular quando se anda.
Não fazer: aumentar a vista, mexer em bloco.

## O15 Sombra de tocha sem dono
Visto pelo dono em 27/12/2026: "faz muita sombra, as vezes até projeta sombra de coisa que não existe". Provado em foto, com e sem cada suspeito:
- Em 3ª pessoa, num cômodo, a lente encosta e o boneco some da tela, mas a sombra dele na tocha ficava: um vulto na parede sem ninguém.
- A luz da tocha não olha o alcance de quem só se desenha de longe: a versão distante da árvore oca riscava a porta dela.
Não são causa: tocha e lampião no chão (não fazem sombra de si, como na parede), a 1ª pessoa (o corpo não faz sombra nenhuma) e a casa de peças.
Ler: CONTRATOS §Mundo (`camada`), §CameraRig.
Teste: `tests/test_sombra_da_tocha.gd`, `tests/test_camera.gd`
Pode mexer: `scripts/jogador/boneco.gd`, `scripts/mundo/mundo.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/entrada_da_arvore.gd`, `docs/CONTRATOS.md`
Fazer:
- Camada `Mundo.SO_DO_SOL`: o que está nela faz sombra no sol, e não na tocha. O boneco que some da tela vai pra ela, e volta à dele quando aparece. No fundo da rocha, e pro que nunca fez sombra, nenhuma.
- A árvore oca de longe não faz sombra.
Pronto quando: os testes passam, e na foto do cômodo com a lente colada não sobra vulto.
Não fazer: a força e a maciez da sombra: o dono escolhe por foto.

## O16 Quais tochas fazem sombra
O dono escolheu por foto em 27/12/2026: "Acho que mais clara e só mais de perto estão boas, coloca nas opções". As duas entram, e a de antes, forte, sai. A tela é da faixa das opções; aqui é só a luz.
Ler: CONTRATOS §Qualidade.
Teste: `tests/test_sombra_da_tocha.gd`
Pode mexer: `scripts/sistemas/fogo.gd`, `scripts/nucleo/qualidade.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- `Fogo.mudar_sombra(modo)`, na hora, pra tocha e lampião presos: `SEM`; `PERTO`, só a mais perto de quem joga, a 60%; `TODAS`, mais claras (45%) e mais borradas. Leve = SEM, Média = PERTO, Alta = TODAS.
- Em `PERTO`, andando de uma pra outra, a sombra de uma some enquanto a da outra aparece, e a dona só troca com 1,5 m de folga. Conta do corpo de quem joga: girar a câmera não troca.
Pronto quando: os testes passam, e no filme andando entre duas tochas a sombra não pula.
Não fazer: a tela de opções, a sombra do sol.

## O17 O corte reto na água em volta do barco
Visto na visita à partida do dono, na boca da gruta do cânion, no PC: de barco, a cor da água muda numa linha reta dos dois lados. A água rasa é transparente, e o lado submerso da areia aparecia por ela, de raspão, até acabar na quina do bloco. No celular a água é opaca, e não tem isso.
Teste: `tests/test_agua_de_raspao.gd`, `tests/test_beira_da_agua.gd`
Pode mexer: `scripts/mundo/agua.gdshader`, `tests/test_agua_de_raspao.gd.uid`
Fazer: de raspão a água não deixa ver o que tem embaixo, como a de verdade; olhando pra baixo, o fundo do raso aparece como antes.
Pronto quando: os testes passam, e na mesma foto da boca da gruta o corte some, com praia, rio e pântano sem mudança.
Não fazer: mexer na água do celular, ou ler a profundidade da tela.
Olhado junto, e não é defeito: os pontinhos claros na quina da margem do cânion são o sol passando rente à sombra do paredão, uns 4 segundos por dia.

## O18 Quem desmaia longe acorda com o chão de outro lugar
Achado filmando o trailer: pulando do cânion pro bosque de outono, o chão ficava verde. Quem joga passa por isso ao desmaiar na Terra Grande e acordar em casa: o rio vira mar, o pântano vira piscina, e a luz do dia se conta errado, até ele se afastar. Medido na partida do dono, em 19 pontos da Terra Grande: 15 dão errado na Alta e 2 na Leve. Das outras ilhas, e abrindo a partida longe de casa, não.
O mapa da luz dá a volta a cada 512 colunas. O chão novo é montado antes de o velho ser solto, e o velho, ao sair, apagava o lugar que já era do novo: altura, água, cor da grama e correnteza.
Ler: CONTRATOS §MapaDaLuz.
Teste: `tests/test_mapa_da_luz.gd`, `tests/test_visao_mundo.gd`, `tests/test_mar_da_ilha_nova.gd`
Pode mexer: `scripts/mundo/mapa_da_luz.gd`, `tests/test_mapa_da_luz.gd.uid`, `docs/CONTRATOS.md`
Fazer: cada lugar do mapa sabe de que pedaço é. Quem sai só apaga o que ainda é dele; quem foi e voltou antes de soltar recupera o seu; cavar num pedaço que já não manda ali não suja o do outro.
Pronto quando: os testes passam, e nenhum dos 19 pontos deixa pedaço errado.
Não fazer: aumentar o mapa, ou montar e soltar noutra ordem (J25, J27).

## O19 A linha de pesca prende na boca
Achado filmando o trailer: no peixe-lua a linha vinha amarrada na nadadeira de baixo. Era com os 12 peixes e os 3 lixos: a origem dos modelos fica embaixo da barriga, e a linha prendia nela.
Teste: `tests/test_linha_de_pesca.gd`
Pode mexer: `scripts/jogador/linha_de_pesca.gd`
Fazer: voltando, a linha prende no focinho do peixe, tirado do próprio modelo; no peixe-lanterna, na boca, e não na luz; no lixo, no alto: cano da bota, cabeça do patinho, rolha da garrafa.
Pronto quando: o teste passa com os quinze nas duas visões, e na foto a linha encosta neles.
Não fazer: mexer nos modelos.

## O20 A flecha crava no tronco, e não ao lado dele
Dito pelo dono em 27/12/2026: "a flecha bate na hitbox das árvores e não na árvore em si". Ela parava na caixa da árvore, de 1 m de lado, e o tronco tem uns 60 cm. O contrário também acontecia: galho e tronco torto saem da célula, e ali ela atravessava a madeira. O mesmo com pedra, arbusto, móvel, máquina e moinho, com o bumerangue e com o fio da rainha. A pedra do goblin e a teia não usam esta conta.
Ler: CONTRATOS §Mira, §Flechas, §Bumerangue.
Teste: `tests/test_flecha_no_tronco.gd`, `tests/test_bumerangue.gd`
Pode mexer: `scripts/jogador/encosto.gd`, `scripts/jogador/encosto.gd.uid`, `scripts/jogador/mira.gd`, `scripts/jogador/arco.gd`, `scripts/jogador/puxao.gd`, `scripts/jogador/bumerangue.gd`, `scripts/sistemas/flechas.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/folhagem.gd`, `scripts/mundo/objeto_mundo.gd`, `tests/test_flecha_no_tronco.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- O que voa encosta no desenho: na árvore, só tronco, raiz e galho; no resto, o que se vê. Onde não tem nada, passa.
- Pela folha se passa. No meio da copa, onde o tronco estaria, a flecha para com metade de fora: senão ela atravessava a árvore comum inteira.
- Na peça que gira, bate e cai.
Pronto quando: os testes passam, e na foto a flecha está na madeira.
Não fazer: mexer na caixa. O machado, o corpo e a mira de colher usam ela.

## O21 No modo touch, a flecha aponta pro dedo
Dito pelo dono em 27/12/2026: "a flecha em primeira pessoa fica torta". No PC, no controle e no split ela está reta desde a J1, também de luva e armadura. No modo touch, em que a mira é o dedo, ela seguia apontando pro meio da tela, de 12 a 16 graus fora ou mais, e a que saía nascia perto do dedo, longe do arco.
Ler: CONTRATOS §Arco.
Teste: `tests/test_arco.gd`, `tests/test_pose_de_arco.gd`
Pode mexer: `scripts/jogador/arco.gd`, `scripts/jogador/pose_de_arco.gd`, `scripts/jogador/mao_de_perto.gd`, `docs/CONTRATOS.md`
Fazer: a flecha da mão gira pro dedo, e a que sai aparece saindo do arco. Pra esquerda, pra cima e pra baixo o arco acompanha metade do caminho; pra direita ele fica, senão tapa o alvo.
Pronto quando: os testes passam, e nas fotos a flecha aponta pro anel da mira.
Não fazer: mexer no caminho da flecha, no dano ou na ajuda da mira.

## O22 O chefe da dungeon deixa o troféu
Os três chefes de dungeon nunca davam o deles: lá a espécie se chama `chefe_<dungeon>`, e o troféu se procurava pelo nome do bicho. O teste chamava pelo nome do bicho, e não via.
Ler: CONTRATOS §Trofeus.
Teste: `tests/test_trofeus.gd`
Pode mexer: `scripts/sistemas/trofeus.gd`, `scripts/sistemas/salas_vivas.gd`, `docs/CONTRATOS.md`
Fazer:
- Rei da mina, Aranha-rainha e Dragão dão o deles na primeira vitória, e depois de vez em quando, como os outros chefes.
- Quem já venceu (D239) acha o dele no meio do salão ao entrar lá, com o mesmo aviso, uma vez só. Com o chefe chamado de volta, só depois da briga.
Pronto quando: os testes passam, e nas fotos ele está no chão do salão e na parede.
Não fazer: mudar o Guarda da ruína, que só existe nas dungeons de prova e não dá troféu.

## O23 Quem nunca foi visto cai inteiro
Fora da tela a pose do bicho não se faz, pra economizar. Quem morria ali sem nunca ter aparecido caía sem os pés no lugar: osso a mais de 160 m do corpo, ou conta inválida, e milhares de avisos no log. Acontecia com goblin, ogro, cavaleiro, aranha, sapo e os de quatro patas.
Teste: `tests/test_queda_fora_da_tela.gd`
Pode mexer: `scripts/sistemas/animal.gd`
Fazer: antes de cair, ele se planta no lugar, com a mesma regra de quem volta a aparecer.
Pronto quando: o teste passa com todos, e o `test_dungeon_no_jogo` não solta mais avisos.
Não fazer: fazer pose fora da tela; mudar a queda de quem está à vista.

## O24 Nada solto ao fechar a partida
Cada partida aberta deixava nós soltos na memória: no PC, a faixa da mesa que só o celular usa; no celular, o título da mochila, que só o PC usa, e a caixa do meio de `Tamanhos.placa`, trocada por outra e largada.
Teste: `tests/test_nada_solto.gd`, `tests/test_queda_fora_da_tela.gd`
Pode mexer: `scripts/ui/oficina.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tamanhos.gd`
Fazer: cada um só nasce onde é usado. E o Rei da mina entra no teste da queda (O23).
Pronto quando: os testes passam, no PC e no celular.
Não fazer: mudar a cara de tela nenhuma.

## O25 Cada acessório no seu lugar do corpo
Pedido do dono (D255): os três lugares em que cabia qualquer acessório viram lugares com nome. Cinto, com três: lampião, ímã, coração de pedra e pé de coelho, em qualquer ordem. Costas: a capa. Pescoço: o colar. Luva: a de arqueiro ou a garra. Bota especial: a de mola ou a nadadeira. Capacete: o chapéu de pena. Anel e calça ainda não têm o que receber.
- Shift + clique, dois toques e A duas vezes vestem no lugar certo; com outro já lá, trocam.
- A partida de antes, com três quaisquer, abre com cada um no seu lugar. O que não tem (duas botas) vai pra mochila; com ela cheia, fica onde estava até ter lugar. Nada some.
- A partida gravada agora ainda abre na versão de antes, sem embaralhar: `corpo` continua com a forma de lá, e a lista inteira vai em `lugares`.
Ler: CONTRATOS §Inventario, §Enfeites, §Lampiao.
Teste: `tests/test_lugares_do_corpo.gd`, `tests/test_acessorios.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_lampiao.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/lampiao.gd`, `scripts/jogador/faro.gd`, `scripts/sistemas/pegadas.gd`, `scripts/ui/grade_itens.gd`, `data/objetivos.json`, `data/receitas.json`, `docs/CONTRATOS.md`
Pronto quando: os testes passam, e as duas partidas dele abrem com a mesma soma de itens.
Não fazer: mudar o que acessório nenhum faz, a armadura em peças, ou a mochila das costas.

## O26 O corpo na mochila
A tela que o dono aprovou por foto (D281): o boneco no meio e os lugares em volta, cada um na altura da parte do corpo. Em cima pescoço, casaco e costas; à esquerda 2ª mão, luva e anel; à direita capacete, colete, calça e bota; embaixo o cinto. Vida, fome e fôlego deitam embaixo da barra, e o "Jogar fora", no celular, vai embaixo deles. O "Guardar nos baús" fica ali também, na outra ponta (D287): sempre no mesmo lugar, com a mochila das costas ou sem.
- Até a armadura virar três peças, ela inteira vai no colete. Vestida, o capacete e a calça mostram a parte dela, e tocar num lugar vazio diz o que vai ali.
- Cabe em tela mais estreita que a dele, e com recorte de câmera maior.
Ler: CONTRATOS §Inventario, §Tamanhos, §EscolhaNoDedo.
Teste: `tests/test_corpo_na_mochila.gd`, `tests/test_toque_na_mochila.gd`
Pode mexer: `scripts/ui/corpo_na_mochila.gd`, `scripts/ui/corpo_na_mochila.gd.uid`, `scripts/ui/mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/retrato.gd`, `scripts/ui/tamanhos.gd`, `scripts/ui/slot.gd`, `scripts/ui/escolha_no_dedo.gd`, `assets/icones/ui_elmo.png`, `assets/icones/ui_calca.png`, `assets/icones/ui_anel.png`, `assets/icones/ui_elmo.png.import`, `assets/icones/ui_calca.png.import`, `assets/icones/ui_anel.png.import`, `docs/CONTRATOS.md`
Pronto quando: os testes passam, e a foto no PC e no celular é a aprovada.
Na mão: abra a mochila, toque num acessório duas vezes: ele vai pro lugar dele.
Não fazer: mudar o baú, a barra ou as outras abas.

## O27 A mochila de viajante: seis lugares a mais
Escolha do dono (D286, D287): vai no lugar das costas, no lugar da capa, e a mochila passa de 6 por 3 pra 8 por 3. Se faz com 8 peles, 6 cipós e 2 lingotes de cobre, sem mesa.
- Os seis valem como mochila em tudo: o que se pega, a receita, o Guardar nos baús, o desmaio.
- Tirou, trocou pela capa, largou no chão ou pôs no baú: o que está neles passa pros outros lugares. Não coube tudo, ela não sai, e o jogo diz por quê. Nada some nem dobra, de jeito nenhum.
- No save vão em `bolso`; a partida sem ela grava como antes.
Ler: CONTRATOS §Inventario, §EscolhaNoDedo e Carreto, §Caminhos.
Teste: `tests/test_mochila_de_viajante.gd`, `tests/test_lugares_do_corpo.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_de_onde_vem_acessorio.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/ficha.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/pedidos.gd`, `scripts/sistemas/carreto.gd`, `scripts/sistemas/despensa.gd`, `scripts/sistemas/pegadas.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/tamanhos.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `docs/CONTRATOS.md`
Pronto quando: os testes passam, e nas fotos do PC e do celular as duas colunas aparecem e somem com ela.
Na mão: vista a mochila, encha as duas colunas e tente vestir a capa com o resto cheio.
Não fazer: outra mochila, ou guardar coisa dentro do item.

## O28 A mochila de viajante no boneco
O desenho aprovado (`M41-mochila-concept.jpg`, a 1): couro, manta enrolada, cabaça de um lado e corda do outro. A mochilinha de sempre some quando ela está nas costas.
Ler: CONTRATOS §Enfeites, §Vestuario.
Teste: `tests/test_mochila_de_viajante.gd`
Pode mexer: `scripts/jogador/enfeites.gd`, `scripts/jogador/vestuario.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/pose_de_rolar.gd`, `assets/modelos/mochila_de_viajante.glb`, `assets/modelos/mochila_de_viajante.glb.import`, `assets/modelos/enfeite_mochila_de_viajante.glb`, `assets/modelos/enfeite_mochila_de_viajante.glb.import`, `assets/icones/mochila_de_viajante.png`, `assets/icones/mochila_de_viajante.png.import`, `referencia/modelos/mochila_de_viajante.json`, `referencia/modelos/enfeite_mochila_de_viajante.json`, `docs/CONTRATOS.md`
Pronto quando: os testes passam, e nas fotos ela não fura casaco nem armadura nenhuma, andando, correndo, rolando, dormindo e no corpo caído.
Não fazer: mudar os outros acessórios.

## O29 O inventário em dois arquivos
Passou de 440 linhas com os lugares do corpo e a mochila das costas. Só muda de lugar: nenhuma assinatura, nenhuma regra.
Teste: `tests/test_inventario.gd`, `tests/test_lugares_do_corpo.gd`, `tests/test_mochila_de_viajante.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/lugares_do_inventario.gd`, `scripts/itens/lugares_do_inventario.gd.uid`, `docs/CONTRATOS.md`
Pronto quando: os testes passam sem mudar nenhum.
