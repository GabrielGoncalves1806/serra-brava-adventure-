# J: o capricho (M22, M20, M27)
Consertos do que ele viu jogando, e o jogo mais bonito.

## J1 A flecha da 1ª pessoa aponta pra cruz
O tiro sempre foi reto. Torto era o desenho: na mão ela apontava 10,6° pra esquerda e 21° pra cima, e a que saía aparecia no meio da tela, pulando do arco, que está na direita.
Ler: CONTRATOS §Arco, §Flechas.
Teste: `tests/test_arco.gd`
Pode mexer: `scripts/jogador/arco.gd`, `scripts/jogador/corda.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/sistemas/flecha.gd`, `docs/CONTRATOS.md`
Fazer:
- A flecha na mão aponta pra onde se olha, com qualquer puxada, e passa por cima do punho em vez de por dentro.
- A que sai aparece onde a da mão estava, e em poucos metros o desenho encontra o caminho dela.
Pronto quando: os testes passam, e as fotos mostram a flecha apontando pra cruz.
Não fazer: mexer no caminho, no dano ou na ajuda da mira; mexer na 3ª pessoa.

## J2 O lobo deixa os outros bichos em paz
Pedido dele: "tira o lobo de cacar outros bixos".
Ler: CONTRATOS §Animal e Fauna.
Teste: `tests/test_caca.gd`
Pode mexer: `scripts/sistemas/lobo.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/animal.gd`, `docs/CONTRATOS.md`
Fazer: sai a caça e o que só existia por ela. Com gente o lobo é o mesmo. Coelho e cervo ainda saem de perto dele.
Pronto quando: os testes passam, com os de matilha e de lobo sem mudança.

## J3 Terra, barro e pedra são blocos também na mão e na mochila
Pedido dele: "o bloco de terra com textura de bloco no inventario". Os três se põem como bloco e apareciam como montinho; os outros já eram blocos.
Ler: CONTRATOS §Fila e Sombra.
Teste: `tests/test_bloquinho.gd`, `tests/test_fila.gd`
Pode mexer: `scripts/mundo/bloquinho.gd`, `scripts/mundo/bloquinho.gd.uid`, `scripts/mundo/bloquinho.gdshader`, `scripts/mundo/bloquinho.gdshader.uid`, `scripts/mundo/bloquinho_leve.gdshader`, `scripts/mundo/bloquinho_leve.gdshader.uid`, `scripts/mundo/modelos.gd`, `scripts/mundo/mapa_da_luz.gd`, `scripts/nucleo/pintura.gd`, `scripts/jogador/sombra.gd`, `assets/icones/terra.png`, `assets/icones/barro.png`, `assets/icones/pedra.png`, `docs/CONTRATOS.md`, `tests/test_bloquinho.gd.uid`
Fazer: um cubo com o mesmo desenho que o bloco tem no mundo, no ícone, na mão e no chão, nas duas pinturas; e a sombra de colocar aparece pra eles também.
Pronto quando: os testes passam, e a folha mostra os três ao lado dos outros blocos.
Não fazer: mexer no desenho dos blocos de construção, que é do M20; mexer na pedrinha que fica solta no campo.

## J4 O drop raro, com porcentagem
Pedido dele: "coloca mobs com drops mais raros e com porcentagens".
Ler: CONTRATOS §Raros.
Teste: `tests/test_raros.gd`
Pode mexer: `scripts/sistemas/raros.gd`, `scripts/sistemas/animal.gd`, `scripts/itens/drop.gd`, `scripts/itens/drops.gd`, `scripts/itens/brilho_raro.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/raro_1.wav`, `assets/sons/raro_1.wav.import`, `assets/sons/dourado_1.wav`, `assets/sons/dourado_1.wav.import`, `docs/CONTRATOS.md`
Fazer: cada bicho de hoje com pelo menos um raro, de item que já existe; ao cair, aviso com o nome e a porcentagem, som e um facho da cor da raridade.
Pronto quando: em mil bichos a conta bate com a porcentagem escrita.
Não fazer: raro em chefe de dungeon, que já tem o baú dele, nem na aranhinha que a rainha chama sem parar.

## J5 O caderno de bichos no Diário
Ler: CONTRATOS §Raros.
Teste: `tests/test_caderno.gd`
Pode mexer: `scripts/ui/caderno_de_bichos.gd`, `scripts/ui/mochila.gd`, `scripts/sistemas/raros.gd`, `scripts/sistemas/animal.gd`, `tools/icones_da_arvore.gd`, `assets/icones/ui_aranha.png`, `assets/icones/ui_aranha.png.import`, `assets/icones/ui_cervo.png`, `assets/icones/ui_cervo.png.import`, `assets/icones/ui_coelho.png`, `assets/icones/ui_coelho.png.import`, `assets/icones/ui_javali.png`, `assets/icones/ui_javali.png.import`, `assets/icones/ui_sapo.png`, `assets/icones/ui_sapo.png.import`, `docs/CONTRATOS.md`
Fazer: na aba do Diário, um cartão por bicho. Antes de vencer o primeiro, só a sombra; depois, o que ele solta sempre e os raros com a porcentagem. O raro fica em sombra até cair. Ao vencer o primeiro, um aviso leva até lá.
Pronto quando: os testes passam, e as fotos mostram a aba no PC e no celular.
Não fazer: caderno de item, nem de chefe de dungeon.

## J6 O bicho dourado
Um em cada quarenta nasce dourado e solta o raro dele na certa.
Ler: CONTRATOS §Raros.
Teste: `tests/test_dourado.gd`
Pode mexer: `scripts/sistemas/dourado.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/raros.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/tocaias.gd`, `scripts/sistemas/tocas.gd`, `scripts/sistemas/breu.gd`, `scripts/sistemas/sons.gd`, `scripts/itens/brilho_raro.gd`, `scripts/ui/caderno_de_bichos.gd`, `docs/CONTRATOS.md`
Fazer: a cor da malha vira ouro, com uma luz e umas faíscas em volta; de tempos em tempos ele tilinta, e a tela avisa quando ele está à vista. Serve pro corpo de peças e pro de pele inteira. O golem que finge de pedra só brilha de pé.
Pronto quando: os testes passam, e a folha mostra cada um do lado do comum.
Não fazer: modelo novo; mudar vida, golpe ou jeito; chefe dourado.

## J7 A tábua bonita sozinha, com borda fina que se liga
Pedido dele: "o bloco de madeira não parece bonito, a pegada de construir e ela se ligar é boa mas o bloco sozinho fica feio [...] olha como alguns blocos a borda fina se conecta, hoje tá bem grosso".
Ler: CONTRATOS §Vigamento, §Formas, §Blocos.
Teste: `tests/test_vigamento.gd`, `tests/test_bloquinho.gd`
Pode mexer: `scripts/mundo/vigamento.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/bloquinho.gd`, `scripts/mundo/amostra.gd`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `assets/chao_leve.png`, `assets/icones/bloco_tabua.png`, `docs/CONTRATOS.md`
Fazer:
- A borda tem 1/16 do bloco e só corre no contorno do grupo, também em cima e embaixo. O pilar grosso fica só na quina de parede com três blocos ou mais de altura.
- Desenho novo da tábua, do tijolo de pedra e do de barro: tons próximos, e bonito num bloco só.
- A tábua na mão, no chão e no ícone é o mesmo bloco do mundo, com a borda.
Pronto quando: os testes passam, a casa pesa igual ou menos, e a folha mostra a tábua sozinha, em fila, em parede e na casa, antes e depois, no PC e no celular.
Não fazer: mudar número de bloco, save, receita ou caixa de colisão.

## J8 Todos os outros blocos de construir, com a mesma cara
Ler: CONTRATOS §Formas, §Vigamento.
Teste: `tests/test_cortes.gd`, `tests/test_bloquinho.gd`
Pode mexer: `scripts/mundo/cortes.gd`, `scripts/mundo/toras.gd`, `scripts/mundo/esteios.gd`, `scripts/mundo/bloquinho.gd`, `scripts/mundo/bloquinho.gdshader`, `scripts/mundo/bloquinho_leve.gdshader`, `scripts/mundo/amostra.gd`, `scripts/mundo/carpintaria.gd`, `docs/CONTRATOS.md`, `assets/icones/bloco_tronco.png`, `assets/icones/tijolo_pedra.png`, `assets/icones/tijolo_barro.png`, `assets/icones/tabua_lisa.png`, `assets/icones/meio_tabua.png`, `assets/icones/meio_pedra.png`, `assets/icones/meio_tijolo.png`, `assets/icones/meio_barro.png`, `assets/icones/escada_tabua.png`, `assets/icones/escada_pedra.png`, `assets/icones/escada_tijolo.png`, `assets/icones/escada_barro.png`, `assets/icones/pilar_madeira.png`, `assets/icones/pilar_pedra.png`, `assets/icones/viga.png`, `assets/icones/arco_tijolo.png`, `assets/icones/arco_barro.png`, `assets/icones/areia.png`, `assets/icones/terra_vermelha.png`
Fazer:
- Meio bloco e escada com a borda fina do bloco inteiro, que em fila também só corre no contorno.
- O corte da tora com anel e coração; sozinha, ela mostra o corte. O pilar de madeira com corpo claro, e a viga com o corte na ponta que se vê.
- Na mão, no chão e no ícone, cada um é o mesmo bloco do mundo. Porta, telha, vidro e janela seguem com o desenho próprio.
Pronto quando: os testes passam, e a folha mostra cada bloco sozinho, em fila e em parede, antes e depois, no PC e no celular.
Não fazer: mudar número de bloco, save, receita ou caixa de colisão.

## J9 A tábua mais quente, e um charme no bloco solto
Voto nas opções da J7: a B, com dois acertos.
Ler: CONTRATOS §Vigamento.
Teste: `tests/test_vigamento.gd`
Pode mexer: `scripts/mundo/vigamento.gd`, `scripts/mundo/malha_chunk.gd`, `docs/CONTRATOS.md`, `assets/icones/bloco_tabua.png`, `assets/icones/meio_tabua.png`, `assets/icones/escada_tabua.png`
Fazer: o lado da tábua no mesmo tom quente do topo, e o canto da moldura reforçado só no bloco sozinho e na ponta da fila.
Pronto quando: os testes passam, e a casa não fica laranja.

## J10 A serra sem xadrez
A neve e a pedra (e, mais embaixo, a grama e a pedra) se sorteiam bloco a bloco num andar só, e a encosta vira tabuleiro.
Ler: CONTRATOS §MalhaChunk.
Teste: `tests/test_cobertura.gd`
Pode mexer: `scripts/mundo/cobertura.gd`, `scripts/mundo/cobertura.gd.uid`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `assets/chao_leve.png`, `docs/CONTRATOS.md`, `tests/test_cobertura.gd.uid`
Fazer: a pedra que nasceu no topo ganha neve ou grama por cima, como a que está do lado. Um andar abaixo da neve, e um acima da grama, a cobertura vem em manchas; e no barranco ela escorre um pouco.
Pronto quando: os testes passam, e a folha mostra a serra antes e depois, no PC e no celular.
Não fazer: mudar bloco, save, o que se quebra ou o que cai. Pedra posta ou descoberta por alguém fica limpa.

## J11 A costa e a água
O mar encosta no paredão com um azul só, e as mesmas minhocas claras cobrem tudo até o horizonte. O poço do pântano é azul de piscina.
Ler: CONTRATOS §MalhaAgua.
Teste: `tests/test_beira_da_agua.gd`
Pode mexer: `scripts/mundo/agua.gdshader`, `scripts/mundo/agua_leve.gdshader`, `scripts/mundo/mapa_da_luz.gd`, `docs/CONTRATOS.md`
Fazer: faixa rasa turquesa encostada na terra, de beira que ondula; espuma quebrada em pedaços; ao largo, metade dos riscos, que somem com a distância; e no pântano, água de brejo, sem espuma.
Pronto quando: os testes passam, e a folha mostra a costa, o rio e o pântano antes e depois, no PC e no celular.
Não fazer: mudar bloco, nível ou correnteza; ler mais textura por ponto no celular.

## J12 O céu com nuvens, e a fumaça sem discos
Os discos cinza eram a coluna do acampamento do ogro vista de perto: bolas de 2 m, chapadas.
Ler: CONTRATOS §Horizonte.
Teste: `tests/test_ceu.gd`
Pode mexer: `scripts/mundo/nuvens.gd`, `scripts/mundo/nuvens.gd.uid`, `scripts/mundo/nuvens.gdshader`, `scripts/mundo/nuvens.gdshader.uid`, `scripts/sistemas/bolota.gd`, `scripts/sistemas/bolota.gd.uid`, `scripts/sistemas/bolota.gdshader`, `scripts/sistemas/bolota.gdshader.uid`, `scripts/sistemas/fogo.gd`, `scripts/nucleo/principal.gd`, `scripts/mundo/agua.gdshader`, `scripts/mundo/agua_leve.gdshader`, `docs/CONTRATOS.md`
Fazer: fumaça em bolotas de poucas faces, claras em cima, que de perto encolhem e somem; nuvens de faces, num desenho só, que mudam de cor com a hora e somem na névoa da mata e da nevasca. A poça do pântano um pouco mais clara que a lama.
Pronto quando: os testes passam, e a folha mostra o céu de dia, no poente e de noite, e a fumaça de perto e de longe, no PC e no celular.
Não fazer: nuvem que faz sombra ou chuva; transparência na nuvem.

## J13 A mata mais clara, e a árvore da frente com um furo em vez de vidro
As copas eram quase pretas e iguais, e a árvore entre a câmera e o boneco virava um vidro gigante.
Ler: CONTRATOS §Objetos.
Teste: `tests/test_mata.gd`
Pode mexer: `scripts/mundo/folhagem.gd`, `scripts/mundo/folhagem.gd.uid`, `scripts/mundo/modelo_furado.gdshader`, `scripts/mundo/modelo_furado.gdshader.uid`, `scripts/mundo/modelo_furado_leve.gdshader`, `scripts/mundo/modelo_furado_leve.gdshader.uid`, `scripts/mundo/malha.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/mapa_da_luz.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/bosque.gd`, `scripts/mundo/lascas.gd`, `scripts/nucleo/pintura.gd`, `docs/CONTRATOS.md`
Fazer: copa de topo claro e barriga escura, em três formatos; e em 3ª pessoa, um furo de beira pontilhada em volta do boneco, sem transparência, com a sombra inteira.
Pronto quando: os testes passam, e a folha mostra a mata e o furo antes e depois, no PC e no celular.
Não fazer: mudar onde nasce árvore, o tamanho dela pra quem anda, ou o que ela solta.

## J14 O capim nas outras ilhas
Só a ilha de casa e a do cânion tinham mato: nas outras o chão era um tapete liso.
Ler: CONTRATOS §O que se monta em volta de quem joga.
Teste: `tests/test_capim_nas_ilhas.gd`
Pode mexer: `scripts/nucleo/principal.gd`, `scripts/mundo/relva.gd`, `docs/CONTRATOS.md`
Fazer: a `Relva` de toda ilha que chega; e fora de casa ela acha o chão pela altura em que a coluna nasceu, em vez de descer o céu inteiro.
Pronto quando: os testes passam, e a folha mostra a Terra Grande e a do farol antes e depois, com a conta do celular.
Não fazer: mais mato por bloco do que em casa.

## J15 O mapa pinta a serra como ela aparece
A neve e a pedra trocadas bloco a bloco sumiram do mundo (J10), mas o mapa ainda as pintava.
Ler: CONTRATOS §MalhaChunk.
Teste: `tests/test_mapa.gd`
Pode mexer: `scripts/mundo/cobertura.gd`, `scripts/mundo/folhas_do_mapa.gd`
Fazer: a pedra que nasceu no topo e se veste de neve ou de grama sai no mapa com a cor do que veste. Onde alguém mexeu, segue pedra.
Pronto quando: os testes passam, e o mapa da ilha não tem pontinho de pedra na divisa da neve.

## J16 Na Leve, a mata das outras ilhas fica sem capim
Medido em 24 vistas: no campo da Terra Grande o capim cabe com folga, mas na mata de lá ele passa do que a mata de casa já desenha.
Ler: CONTRATOS §O que se monta em volta de quem joga.
Teste: `tests/test_capim_nas_ilhas.gd`
Pode mexer: `scripts/mundo/relva.gd`, `docs/CONTRATOS.md`
Fazer: com o mato ralo da Leve, pedaço de mata fora de casa não mostra a relva; nas outras qualidades, mostra. Em casa nada muda.
Pronto quando: os testes passam, e a mata da Terra Grande na Leve conta o mesmo de antes do capim.

## J17 O pilar da quina é inteiro, também do lado da janela e da porta
Visto na casa de dois andares do README: o pilar grosso sumia no bloco da altura da janela, e voltava em cima e embaixo.
Ler: CONTRATOS §Vigamento.
Teste: `tests/test_vigamento.gd`
Pode mexer: `scripts/mundo/vigamento.gd`, `docs/CONTRATOS.md`
Fazer: a quina olha a coluna, e não só os vizinhos daquela altura. Mureta, ponta de muro solto e batente de vão seguem com a borda fina.
Pronto quando: os testes passam, a casa não pesa mais do que o teto do teste, e a foto da quina mostra o pilar inteiro.

## J18 O que a visita na partida dele achou
Cinco coisas vistas jogando, cada uma num commit: o rio parecia vidro quebrado; em 3ª pessoa, três copas viravam tela de mosquito; a encosta de neve ainda parecia tabuleiro de longe; a copa era quase preta por baixo; e o sol tinha dois quadros duros em volta.
Ler: CONTRATOS §MalhaAgua, §O que se monta em volta de quem joga.
Teste: `tests/test_beira_da_agua.gd`, `tests/test_mata.gd`, `tests/test_cobertura.gd`
Pode mexer: `scripts/mundo/agua.gdshader`, `scripts/mundo/agua_leve.gdshader`, `scripts/mundo/modelo_furado.gdshader`, `scripts/mundo/modelo_furado_leve.gdshader`, `scripts/mundo/objetos.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/folhagem.gd`, `scripts/nucleo/ceu.gdshader`, `scripts/nucleo/principal.gd`, `scripts/mundo/malha.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/mapa_da_luz.gd`, `scripts/nucleo/pintura.gd`, `docs/CONTRATOS.md`
Fazer: no rio e no poço, água lisa com um fio de espuma; um furo só, pequeno e de beira macia, e a copa em que a câmera entrou sai inteira; a lateral da neve pega a luz quase como o topo; a barriga da copa um tom mais clara; em volta do sol, um brilho redondo que some aos poucos (o sol continua quadrado, que é o jeito do jogo).
Pronto quando: os testes passam, e as mesmas fotos da visita saem limpas, no PC e no celular.

## J19 As dungeons da Terra Grande ficam de pé aos poucos
Medido no celular: a ilha chegando dava um quadro de 629 ms, contra 74 antes de haver dungeon lá. Metade era a conta do tronco da árvore oca; o resto, os móveis das duas dungeons no mesmo quadro.
Ler: CONTRATOS §Alvenaria, §SalasVivas.
Teste: `tests/test_dungeon_aos_poucos.gd`
Pode mexer: `scripts/sistemas/masmorras.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/recheio_da_mata.gd`, `scripts/sistemas/recheio_da_geleira.gd`, `scripts/sistemas/berco.gd`, `scripts/mundo/copa.gd`, `scripts/mundo/arquipelago.gd`, `docs/CONTRATOS.md`
Fazer: a conta do tronco sai junto com a ilha, fora da linha principal; e o que tem dentro de cada dungeon entra peça por peça, uns poucos ms por quadro. `Arquipelago.garantir` continua sendo na hora: quem chama encontra as dungeons daquela ilha inteiras.
Pronto quando: os testes passam, e nenhum quadro da ilha chegando passa de 25 ms no Mac, com janela, no OpenGL.
Não fazer: mudar o que tem na dungeon, o lugar dela ou o save; mandar malha pra placa fora da linha principal.

## J20 A luta não trava na primeira vez de cada efeito
Medido no celular: um quadro de 1441 ms com dois sapos, 946 no sopro do dragão, 536 no Rei da mina. Não é conta: é o OpenGL preparando o shader de um material na primeira vez que ele aparece, e outra vez quando ele aparece perto de luz ou no escuro da caverna.
Ler: CONTRATOS §Aquecimento.
Teste: `tests/test_aquecimento.gd`
Pode mexer: `scripts/nucleo/aquecimento.gd`, `scripts/nucleo/aquecimento.gd.uid`, `scripts/nucleo/principal.gd`, `scripts/sistemas/marca_de_golpe.gd`, `scripts/sistemas/ponto_fraco.gd`, `scripts/sistemas/sapo.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/rastro.gd`, `scripts/sistemas/animal.gd`, `docs/CONTRATOS.md`
Fazer: assim que a partida abre, ainda atrás do "Montando a ilha...", cada efeito de luta aparece uma vez, miúdo demais pra se ver, nos quatro casos de luz. Só no OpenGL.
Pronto quando: os testes passam, e no Mac, no OpenGL, nenhum efeito da lista custa mais de 25 ms na primeira vez que aparece (eram de 90 a 150).
Na mão: a primeira abertura depois de instalar demora mais; as seguintes, não.
Não fazer: mudar a cara de efeito nenhum; preparar o que já aparece sozinho na abertura.

## J21 O quadro parado custa menos conta
No celular a lógica de cada quadro subiu de 5,3 pra 8,6 ms num campo vazio. No Mac, versão contra versão: o slime rei e o cavaleiro pensando longe e fora da tela, e 85 arbustos conferindo a fruta todo quadro. E, com frio, a fogueira do cavaleiro era procurada de novo a cada quadro, sozinha um terço da conta.
Ler: CONTRATOS §Redutos, §Fauna.
Teste: `tests/test_quadro_parado.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/redutos.gd`, `scripts/sistemas/covil.gd`, `scripts/mundo/objeto_mundo.gd`, `docs/CONTRATOS.md`
Fazer: mini chefe e ogro calmos, inteiros, a mais de 30 m de todo mundo e fora da tela ficam parados até alguém chegar, olhar ou acertar; arbusto só roda depois de colhido, até a fruta voltar; e a fogueira do cavaleiro só se procura com alguém perto dela.
Pronto quando: os testes passam, e o campo vazio gasta no Mac pelo menos 60 us a menos por quadro.
Não fazer: mexer em bicho que anda solto, no lobo, em pose ou em luta.

## J22 O chão do celular só faz a conta do que tem
Medido na placa do Mac, na Leve, versão contra versão: a pintura do chão ficou 8% mais cara no campo, 7% na mata e 20% na caverna. Faixa do cânion, neve por cima da pedra, brilho de gelo e de brasa: tudo se calculava em cada ponto da tela, também onde só há grama e pedra.
Ler: CONTRATOS §MalhaChunk.
Teste: `tests/test_chao_liso.gd`
Pode mexer: `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/chao_leve.gdshaderinc`, `scripts/mundo/chao_liso_leve.gdshader`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/malha.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/mapa_da_luz.gd`, `scripts/nucleo/pintura.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/aquecimento.gd`, `docs/CONTRATOS.md`
Fazer: duas tintas de um arquivo só. O pedaço com neve, gelo, brasa, terra vermelha ou serra leva a completa, que pula a conta rara onde ela não muda nada; os outros levam a lisa.
Pronto quando: os testes passam, a mesma vista sai igual ponto por ponto com a tinta de antes, e a caverna custa pelo menos 12% menos placa.
Não fazer: mudar cor, desenho ou malha; mexer na pintura do PC.

## J23 A fruta some junto com a moita
De longe a moita do arbusto deixa de ser desenhada, e a fruta dela não: na Leve eram de 21 a 30 cachos boiando no ar por vista, e uns 33 desenhos por quadro.
Ler: CONTRATOS §Objetos.
Teste: `tests/test_fruta_longe.gd`
Pode mexer: `scripts/mundo/objeto_mundo.gd`
Fazer: a fruta tem o mesmo alcance da moita, desde que nasce e quando a qualidade muda.
Pronto quando: os testes passam, e na foto da Leve não sobra fruta sem moita.
Não fazer: mudar o alcance da moita; mexer na colheita.

## J24 O número do golpe não enche a placa de vídeo
Medido no celular: a memória de vídeo foi de 96 pra 177 MB depois de umas lutas. O número do golpe cresce e encolhe, e cada tamanho de letra novo é outra folha de letras, de uns 5 MB, que o motor nunca joga fora: numa luta com duas aranhas entraram 23, uns 120 MB.
Ler: CONTRATOS §Régua do dano.
Teste: `tests/test_letra_do_golpe.gd`
Pode mexer: `scripts/ui/luta_na_tela.gd`
Fazer: a fonte se desenha sempre num tamanho só, e quem cresce e encolhe é o desenho.
Pronto quando: os testes passam, e a mesma luta não aumenta a memória de textura em mais de 15 MB.
Na mão: o número pula e some como antes, e o do golpe forte continua maior.
Não fazer: mudar cor, tamanho na tela, tempo ou lugar do número; mexer na barra de vida.

## J25 O chão novo não segura o quadro
Medido no celular: chegando na Terra Grande a lógica do quadro fica em 70 ms enquanto o chão monta, e andando nela 14 quadros em 4 s passam de 50. Nos núcleos lentos do Mac, cada pedaço custa uns 16 ms na linha principal, 10 só copiando os blocos da janela, linha por linha; o capim dele, mais uns 6, com pior de 11; e os enfeites de caverna, quando tem, de 6 a 30.
Ler: CONTRATOS §Mundo, §O que se monta em volta de quem joga.
Teste: `tests/test_chao_aos_poucos.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/arredores.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/grutas.gd`, `docs/CONTRATOS.md`
Fazer: a janela do pedaço que cai inteira numa terra só se copia direto; a luz e os blocos dele se leem em quadros separados; e o capim e os enfeites de caverna de um pedaço entram um pouco por vez, até onde o quadro deixa.
Pronto quando: os testes passam, e nos núcleos lentos o quadro chegando na Terra Grande gasta perto de metade da lógica de antes, sem o chão levar mais tempo pra ficar pronto nem faltar chão mais perto.
Na mão: de barco até a Terra Grande, na Leve, não se vê buraco no chão.
Não fazer: mudar o que se vê, a ordem em que os pedaços aparecem ou até onde se monta.

## J26 Uma tinta lisa só
Medido no emulador: cada material diferente custa quase 2 s de preparo na primeira vez. O "!" do golpe, o rastro da espada, o clarão de quem apanha e o pó da ravina são quatro materiais padrão sem luz, quase iguais, cada um pago à parte. A sombra do bloco na mão, o fantasma da construção, a brasa da garganta do dragão e o facho do item raro usam os mesmos quatro: têm que vir junto, senão passam a travar.
Ler: CONTRATOS §Aquecimento.
Teste: `tests/test_tinta_lisa.gd`
Pode mexer: `scripts/sistemas/lisa.gdshader`, `scripts/sistemas/lisa.gdshader.uid`, `scripts/sistemas/tinta_lisa.gd`, `scripts/sistemas/tinta_lisa.gd.uid`, `scripts/sistemas/marca_de_golpe.gd`, `scripts/jogador/rastro.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/parede_que_sopra.gd`, `scripts/sistemas/ponto_de_escama.gd`, `scripts/jogador/sombra.gd`, `scripts/sistemas/construcao.gd`, `scripts/itens/brilho_raro.gd`, `docs/CONTRATOS.md`
Fazer: um shader só, com chaves pro que muda de um pro outro.
Pronto quando: os testes passam, a mesma cena sai igual ponto por ponto com a tinta de antes no "!", no rastro, no clarão e no pó, e no emulador as quatro juntas custam menos da metade.
Não fazer: mudar cor, forma ou tempo de efeito nenhum; mexer no `aquecimento.gd`.

## J27 O mar não some quando a ilha aparece
De barco, no instante em que a ilha nova fica de pé, a placa de mar liso some de todo o quadrado dela, e a água própria só entra pedaço por pedaço: por meio segundo ou mais a linha do mar fica torta, com céu aparecendo embaixo da ilha.
Ler: CONTRATOS §O que se monta em volta de quem joga.
Teste: `tests/test_mar_da_ilha_nova.gd`
Pode mexer: `scripts/mundo/mar_liso.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/mundo.gd`, `docs/CONTRATOS.md`
Fazer: no pedaço que é só mar, a placa fica até a água própria dele aparecer, e sai no mesmo quadro.
Pronto quando: os testes passam, e na foto quadro a quadro a linha do mar não se mexe quando a ilha chega.
Não fazer: placa em pedaço que tem terra; mudar a cor ou a onda da água.

## J28 O fosco e o polido num desenho só
Pedido da coordenadora, pra aliviar a farm no celular. Cada modelo que mistura fosco e polido (94 deles: máquina, veio, baú, espada, armadura, peixe) se desenha duas vezes, e mais duas na sombra, só porque o brilho mora no material. Na qualidade Leve os dois saem iguais, e o segundo desenho é à toa.
Ler: CONTRATOS §Malha e Modelos, §NoChao.
Teste: `tests/test_modelo_num_so.gd`
Pode mexer: `scripts/mundo/malha.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/modelo.gdshader`, `scripts/itens/no_chao.gd`, `scripts/sistemas/trofeus.gd`, `docs/CONTRATOS.md`
Fazer: o polido entra na mesma superfície do fosco, marcado na transparência da cor de cada ponto, e quem lê a marca é o shader do PC. O que acende sozinho continua à parte.
Pronto quando: os testes passam; na Leve a imagem sai igual ponto por ponto; e na Alta o brilho é o mesmo de hoje em metal, cristal, arma na mão, armadura, baú e chefe.
Na mão: no PC, a espada de ferro brilha na lâmina e não no cabo.
Não fazer: juntar o que acende; mudar cor, forma ou brilho de nada; mexer em como a máquina se monta, que é a J29.

## J29 As construções iguais num desenho só
Pedido da coordenadora: a mira é 6 desenhos por máquina na qualidade Leve, e a J28 deixou em 12. Vinte máquinas desenham vinte corpos, vinte mastros e vinte isoladores, e só há quatro corpos diferentes, um mastro e um isolador. Esteira, poste e baú são o mesmo caso.
Ler: CONTRATOS §Repetidas, §O que se monta em volta de quem joga.
Teste: `tests/test_repetidas.gd`
Pode mexer: `scripts/sistemas/repetidas.gd`, `scripts/sistemas/repetidas.gd.uid`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/engenho.gd`, `docs/CONTRATOS.md`
Fazer: na Leve, o que não se mexe nas construções de um pedaço de 32 m e tem a mesma malha se desenha de uma vez. Quem está tremendo da pancada, muda de forma ou sai volta a ser sozinho, ou sai do monte, no quadro seguinte.
Pronto quando: os testes passam; a imagem sai igual ponto por ponto de dia, de noite com tochas e na caverna; e as 20 máquinas ficam com menos desenhos.
Na mão: no celular, bater numa máquina no meio de outras treme só ela; quebrar tira só ela.
Não fazer: mexer no que anda (braço, engrenagem, carga da esteira), que é a J30; mudar a Média e a Alta; juntar onde chega luz demais: no celular cada desenho só recebe 8, e as peças perderiam o clarão das tochas.
