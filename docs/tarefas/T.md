# T – A ravina e o que tem nas cavernas

Pedido do dono em 27/12/2026: "mais coisas nas cavernas, tipo as ravinas do minecraft". Na votação da noite a ravina ganhou, com o geodo, o acampamento abandonado, o lago e a parede que sopra. Achar uma tem que ser um "caraca".
Vale na partida que já existe, e a ilha de casa de quem já joga não muda um bloco. `Cavernas`, `Gerador` e `Terreno` ficam como estão: um sorteio a mais muda a ilha inteira.

## T1 A ravina
Ler: CONTRATOS §Mundo, §Ilhas, §Alvenaria, Lote, Masmorra e Masmorras, §O que se monta em volta de quem joga.
Teste: `tests/test_ravina.gd`, `tests/test_ravina_na_ilha.gd`, `tests/test_ravina_nova.gd`
Pode mexer: `scripts/mundo/ravina.gd`, `scripts/mundo/ravina.gd.uid`, `scripts/sistemas/ravinas.gd`, `scripts/sistemas/ravinas.gd.uid`, `tests/test_ravina.gd.uid`, `tests/test_ravina_na_ilha.gd.uid`, `tests/test_ravina_nova.gd.uid`, `scripts/mundo/mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/sistemas/berco.gd`, `scripts/sistemas/masmorras.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- `Ravina` é o plano: um rasgo de uns 78 m, torto, de 10 m de largura e quase 30 de fundo. Parede em degraus com minério à vista, trilha que desce encostada na parede, uma ponte de pedra no alto e outra no meio, e mato no fundo. A luz do dia chega embaixo.
- `Ravinas` guarda onde ela fica. Uma na Terra Grande, na partida nova e na antiga, perto de onde se desembarca vindo de casa, no campo ou na mata; e uma menor na ilha de casa, só em mundo novo.
- Procura lugar depois das dungeons, e longe delas, do que é de alguém, da água, das ruínas, dos terreiros e das bocas de caverna. O lugar vai pro save uma vez, e a pedra vale como se a ilha tivesse nascido assim.
- Do fundo se volta a pé, sem cavar nem pôr bloco: lugar em que não dá não serve.
- O mapa mostra o rasgo, mais escuro onde é mais fundo.
Pronto quando: o teste passa; em centenas de ilhas ela não encosta em nada de ninguém e dá pra subir; a ilha de casa da partida dele tem o mesmo hash antes e depois.
Não fazer: escada de corda, salas, bicho, quest, som.

## T2 A escada de corda
Ler: CONTRATOS §Construcao, §CorpoVoxel, §ObjetoMundo e Estrutura.
Teste: `tests/test_escada_de_corda.gd`, `tests/test_receitas_que_aparecem.gd`, `tests/test_som_de_tudo.gd`
Pode mexer: `scripts/sistemas/sons.gd`, `scripts/sistemas/escada_de_corda.gd`, `scripts/sistemas/escada_de_corda.gd.uid`, `scripts/jogador/pose_de_escada.gd`, `scripts/jogador/pose_de_escada.gd.uid`, `tests/test_escada_de_corda.gd.uid`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/corpo_voxel.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `data/itens.json`, `data/receitas.json`, `assets/icones/escada_corda.png`, `assets/icones/escada_corda.png.import`, `docs/CONTRATOS.md`
Fazer:
- Mira no chão da beirada ou no alto de uma parede, e ela se prende ali e desenrola até o chão, até 40 m. Cavou embaixo, desce mais; puseram um bloco no caminho, para nele. Some a pedra que segura, ela cai.
- Andar pra parede sobe, andar pra longe dela desce, parado fica, de lado sai, e pular também sobe. É só isso: vale igual no teclado, no controle, no botão da tela e no toque direto. No alto, põe o pé na beirada sozinho.
- Quem passa pelo pé dela não é agarrado, e bicho não sobe.
- Na mão, 8 cipós e 3 madeiras. "Recolher a escada" devolve ela inteira.
- O boneco sobe de degrau em degrau, com a mão e o pé no pau.
Pronto quando: o teste passa, e o robô sobe a ravina inteira com a tecla de andar.
Não fazer: escada que se põe de baixo pra cima, bicho subindo, quest.

## T3 O que a ravina tem dentro da rocha
Ler: CONTRATOS §Ravina e Ravinas, §O que se monta em volta de quem joga, §Fabrica.
Teste: `tests/test_salas_da_ravina.gd`, `tests/test_andar_com_acessorio.gd`
Pode mexer: `scripts/jogador/acessorios.gd`, `scripts/mundo/salas_da_ravina.gd`, `scripts/mundo/ravina.gd`, `scripts/mundo/grutas.gd`, `scripts/sistemas/ravinas.gd`, `scripts/sistemas/lago_da_ravina.gd`, `scripts/sistemas/parede_que_sopra.gd`, `scripts/sistemas/sons.gd`, `scripts/nucleo/principal.gd`, `referencia/sons/gerar.py`, `assets/sons/sopro_1.wav`, `assets/sons/sopro_1.wav.import`, `assets/sons/sopro_2.wav`, `assets/sons/sopro_2.wav.import`, `assets/sons/degrau_1.wav`, `assets/sons/degrau_1.wav.import`, `assets/sons/degrau_2.wav`, `assets/sons/degrau_2.wav.import`, `assets/sons/degrau_3.wav`, `assets/sons/degrau_3.wav.import`, `docs/CONTRATOS.md`
Fazer:
- **Acampamento,** na outra ponta da ponte do meio: barraca, fogo apagado, mesa e um baú, com uma escada de corda dentro.
- **Geodo,** no fundo: por fora, pedra comum com uma rachadura que brilha; por dentro, uma bola de cristal.
- **Lago,** no fim de um túnel que sai do fundo: dois blocos de água, estalactite, cogumelo e peixes que brilham e fogem de quem chega.
- **Parede que sopra,** na trilha: rachadura com poeira e assobio. Atrás de uma pedra só, uma salinha com um baú melhor. Quebrou, para de soprar pra sempre.
- Cada sala só existe se a rocha em volta é inteira e de ninguém. Quais couberam se decide uma vez, quando a ravina nasce, e vai pro save com ela.
- O baú entra uma vez só, quando alguém chega perto. A escada de corda range a cada degrau, e nela a garra não crava nem a capa abre.
Pronto quando: o teste passa, dá pra ir a pé a cada sala, e em centenas de ilhas a Terra Grande quase sempre tem as quatro.
Não fazer: bicho novo, pesca, item novo.

## T4 A ravina na jornada
Ler: CONTRATOS §Caminhos e Progressao.
Teste: `tests/test_ravina_na_jornada.gd`, `tests/test_caminhos.gd`
Pode mexer: `data/objetivos.json`, `scripts/sistemas/berco.gd`, `scripts/sistemas/ravinas.gd`, `scripts/sistemas/pegadas.gd`, `scripts/ui/dicas.gd`, `tools/icones_da_arvore.gd`, `assets/icones/ui_ravina.png`, `assets/icones/ui_ravina.png.import`, `assets/icones/ui_geodo.png`, `assets/icones/ui_geodo.png.import`, `docs/CONTRATOS.md`, `README.md`, `docs/ROADMAP.md`, `docs/fotos/ravina.jpg`, `docs/fotos/geodo.jpg`
Fazer:
- Duas quests na aba Ilhas (D160), a primeira depois do marcador no mapa: achar a ravina e descer até o fundo; e achar o que ela esconde, o geodo e a sala atrás da parede que sopra. A primeira diz em que ilha e pra que lado fica a mais perto.
- Uma dica pra quem passa perto sem ver, uma com a escada na mão, e outra na primeira vez em que se sobe nela.
Pronto quando: os testes passam, com a aba inteira na tela sem arrastar, no PC e no celular.
Não fazer: aba nova.

## T5 A parede da ravina ganha vida
Pedido de olho da coordenadora: "de perto a parede é um cinza só, do alto ao chão".
Ler: CONTRATOS §Ravina e Ravinas.
Teste: `tests/test_verde_da_ravina.gd`
Pode mexer: `scripts/mundo/verde_da_ravina.gd`, `scripts/sistemas/bica_da_ravina.gd`, `scripts/mundo/ravina.gd`, `scripts/sistemas/ravinas.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`, `docs/fotos/ravina.jpg`
Fazer:
- A terra de cima escorre pela parede em línguas, umas curtas e outras de até 12 m.
- Cipó pendurado na borda, raiz saindo da terra, musgo na pedra em manchas, franja de musgo escorrendo da beira das saliências e samambaia. Tudo enfeite, uma malha por pedaço, e some se o apoio some.
- Uma bica: um fio d'água que sai de um buraco no alto, do lado que não tem trilha, e cai até o fundo, com respingo, poça e barulho.
- Na falta de lugar pras quatro salas, a busca prefere a ravina que tem o geodo e a parede que sopra, que são os que a quest pede.
Pronto quando: o teste passa, a trilha continua livre, e na Leve o verde inteiro fica abaixo de 30 mil triângulos.
Não fazer: água de verdade, planta que se colhe.

## T6 Mini chefe longe da ravina
Os dois procuram o mesmo chão liso: em mundo novo, uma ilha em vinte punha o slime rei na beira dela, e outra, o cavaleiro.
Ler: CONTRATOS §Ravina e Ravinas.
Teste: `tests/test_reduto_e_ravina.gd`
Pode mexer: `scripts/sistemas/redutos.gd`
Fazer:
- Quem escolhe o canto de um mini chefe pula o que fica perto de uma ravina, como já pula boca de caverna, ruína, dungeon e o covil.
Pronto quando: o teste passa. Partida antiga não tem ravina na ilha de casa, e nela o canto dele não muda.
Não fazer: mudar o lugar da ravina.

## T7 No celular a bica cai em riscos
Com a água nova, na Leve, a bica virou uma fita lisa com borrões quase parados. No PC ela ficou boa.
Ler: CONTRATOS §Ravina e Ravinas.
Teste: `tests/test_bica_da_ravina.gd`
Pode mexer: `scripts/sistemas/bica_da_ravina.gd`, `scripts/mundo/bica_leve.gdshader`, `scripts/mundo/bica_leve.gdshader.uid`, `docs/CONTRATOS.md`
Fazer:
- Na pintura de celular, um desenho só da queda: riscos finos, claros e escuros, cada coluna na sua pressa, sempre pra baixo, e espuma no pé. Sem textura e sem transparência.
- Trocou a qualidade no meio do jogo, ela troca junto. No PC segue o material da água.
- A poça só cobre chão: não passa da beira do degrau, nem entra na pedra do lado. Cavaram ali em volta, ela se refaz.
Pronto quando: o teste passa, e em foto se vê água caindo nos dois modos.
Não fazer: mexer no desenho da água do jogo.

## T8 O ar dentro da ravina
Na visita, uma coluna verde-clara e leitosa aparecia no meio da ravina, como um bloco de vidro. É a neblina da mata, clara e perto, vista de dentro de um buraco de pedra na sombra: a parede de longe some nela, e a de perto recorta a borda.
Ler: CONTRATOS §Ravina e Ravinas.
Teste: `tests/test_ar_da_ravina.gd`, `tests/test_clima.gd`
Pode mexer: `scripts/sistemas/clima.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- Quem desce num rasgo a céu aberto vai saindo do ar do bioma: a neblina começa mais longe e fica da cor da pedra na sombra. Devagar, como toda troca de ar, e de noite escurece junto.
- Na beirada e na ponte a cor é a do lugar, mas a neblina já recua; a uns passos dali, tudo é o do bioma. Na caverna e nas salas, o ar de caverna.
- O céu que se vê lá de baixo não muda de cor.
Pronto quando: o teste passa, e em foto a parede de longe é parede, nos dois modos.
Não fazer: mexer na neblina de nenhum bioma.

## T9 O musgo da parede com o desenho dos blocos
Na visita: "placas grandes, chapadas e de borda dura, como adesivo".
Ler: CONTRATOS §Ravina e Ravinas.
Teste: `tests/test_verde_da_ravina.gd`
Pode mexer: `scripts/mundo/verde_da_ravina.gd`, `scripts/mundo/musgo.gdshader`, `scripts/mundo/musgo_leve.gdshader`, `scripts/mundo/musgo.gdshaderinc`, `docs/CONTRATOS.md`
Fazer:
- O musgo é pintado em pontinhos do tamanho dos do bloco (1/16 m), em vários verdes, com a borda comida e um pouco escorrido. Da cor da grama daquele lugar.
- Ele não passa da pedra: onde a parede acaba, ou vem pra frente, ele para.
- Um quadro só por mancha, nos dois modos.
Pronto quando: o teste passa, e na Leve o verde inteiro continua abaixo de 30 mil triângulos.
Não fazer: mudar onde ele nasce, nem bloco nenhum.

## T10 O musgo do chão com o desenho dos blocos
Na visita: "um tapete de quadrados lisos, sem o desenho dos outros blocos".
Ler: CONTRATOS §Ravina e Ravinas.
Teste: `tests/test_verde_da_ravina.gd`
Pode mexer: `scripts/mundo/verde_da_ravina.gd`, `scripts/mundo/musgo.gdshaderinc`
Fazer:
- O tapete da beira das saliências e o que escorre dela seguem o mesmo desenho do musgo da parede: pontinhos, a borda de trás comida, e pingos de tamanhos diferentes na beira, como a grama faz no lado do bloco.
Pronto quando: o teste passa, e em foto se vê musgo, e não papel recortado.
Não fazer: mudar onde ele nasce, nem bloco nenhum.
