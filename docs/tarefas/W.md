# W – Construir com blocos

Pedido do dono em 26/12/2026: "construcao acho que vamos pelo caminho dos blocos ta, melhor, faz aquele esquema que a gente viu de pilares, e o player usa a criatividade". As peças prontas ele achou bonitas, "mas não tão legal". Madeira clara, viga escura e telha avermelhada, que é do que ele gostou.

## W1 A parede de bloco se emenda sozinha
Ler: CONTRATOS §Blocos, §MalhaChunk, §Cristais.
Teste: `tests/test_vigamento.gd`, `tests/test_c1_blocos.gd`, `tests/test_carvao.gd`
Pode mexer: `scripts/mundo/vigamento.gd`, `scripts/mundo/vigamento.gd.uid`, `scripts/mundo/formas.gd`, `scripts/mundo/formas.gd.uid`, `tests/test_vigamento.gd.uid`, `scripts/mundo/molde.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sons.gd`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `docs/CONTRATOS.md`
Fazer:
- Parede de tábua e de tijolo ganha, só no desenho: pilar na quina, no encontro e na ponta, viga no alto e no pé, moldura em volta de vão, e duas vigas na altura do piso de cima. Tirou ou pôs um bloco, tudo se acerta.
- A tábua de lado vira tábua larga, clara, em pé. A do naufrágio passa a ser a `LISA`, sem viga, e solta a mesma coisa.
- Casa não é caverna: por dentro, um andar alto não escurece nem perde o sol.
- Tudo na malha do pedaço, sem nó por bloco, e só olhando os vizinhos.
Pronto quando: o teste passa, e nas fotos não tem quina sem pilar nem viga solta.
Não fazer: telhado, formas, receita, mudar colisão ou save.

## W2 O telhado inclina sozinho
Ler: CONTRATOS §Blocos, §MalhaChunk, §CorpoVoxel, §Mira, §Vigamento.
Teste: `tests/test_telhas.gd`
Pode mexer: `scripts/mundo/telhas.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/vigamento.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/corpo_voxel.gd`, `scripts/jogador/mira.gd`, `scripts/jogador/contorno.gd`, `scripts/jogador/rachadura.gd`, `scripts/jogador/golpe.gd`, `scripts/jogador/camera_rig.gd`, `scripts/itens/drop.gd`, `scripts/sistemas/construcao.gd`, `docs/CONTRATOS.md`
Fazer:
- Bloco que não enche a célula tem número de 64 pra cima. A face do vizinho aparece, e o corpo, a mira, o contorno, o golpe, a câmera e o que cai no chão respeitam as caixas dele, de meio em meio metro.
- A telha olha as do lado, um degrau acima e um abaixo, e vira água, quina, encontro, cumeeira ou beiral. A parede embaixo sobe até encostar nela, e na empena não corre viga.
- Nada pra guardar: a forma sai das vizinhas. Telhado, piso e parede erguidos abrigam, como as peças prontas.
- Tocha e móvel não se apoiam em telha.
Pronto quando: o teste passa, e nas fotos em L, em T e em cruz não tem buraco nem viga solta.
Não fazer: receita, meio bloco, escada, janela.

## W3 Meio bloco e escada
Ler: CONTRATOS §Formas, §CorpoVoxel, §Blocos.
Teste: `tests/test_cortes.gd`
Pode mexer: `scripts/mundo/cortes.gd`, `scripts/mundo/amostra.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/vigamento.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/carpintaria.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sons.gd`, `data/itens.json`, `docs/CONTRATOS.md`
Fazer:
- De tábua, pedra, tijolo de pedra e tijolo de barro, que entra agora como bloco inteiro também, com cantaria clara.
- Meio bloco: na metade de cima da face, ou no teto, fica em cima; dois do mesmo material viram o bloco inteiro. Escada: sobe pra onde se olha, e no teto fica de cabeça pra baixo.
- Quebrou, volta o item, depressa. Quem anda sobe de meio em meio metro.
- Os itens já existem, com o desenho na mão; a receita vem depois.
Pronto quando: o teste passa, e nas fotos os cortes encostam na parede sem viga espetada.
Não fazer: quina de escada, receita, ícone.

## W4 Colocar em fila, e a sombra do bloco
Ler: CONTRATOS §Pessoa e Pedidos, §Toque, §Telhas, §Mira.
Teste: `tests/test_fila.gd`
Pode mexer: `scripts/jogador/fila.gd`, `scripts/jogador/sombra.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/acoes.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/cortes.gd`, `scripts/mundo/telhas.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/amostra.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `data/itens.json`, `docs/CONTRATOS.md`
Fazer:
- Segurar o botão de colocar põe um bloco atrás do outro, em linha reta, até onde a mira for: pro lado, pra frente ou pra cima. Todos entram do jeito do primeiro. Segurar parado é um só, e a fila para no que encontra.
- No modo touch, o dedo põe um com o toque; tocou de novo na hora e arrastou, é fila, e a câmera não gira.
- Telha sobre telha vai um degrau acima, pra dentro: a fileira de cima se põe mirando na de baixo.
- A sombra mostra o bloco no lugar, já com a emenda e a inclinação, verde ou vermelha. Terra e pedra bruta vão sem.
Pronto quando: o teste passa, e nos quatro jeitos de jogar uma fileira de parede e duas de telha saem com um aperto cada.
Não fazer: apagar em fila, preencher área.

## W5 Janela, porta, toras, pilar, viga e arco
Ler: CONTRATOS §Formas, §Vigamento, §Construcao.
Teste: `tests/test_pecas_de_bloco.gd`
Pode mexer: `assets/icones/arco_barro.png`, `assets/icones/arco_barro.png.import`, `assets/icones/arco_tijolo.png`, `assets/icones/arco_tijolo.png.import`, `assets/icones/bloco_tabua.png`, `assets/icones/bloco_tronco.png`, `assets/icones/bloco_tronco.png.import`, `assets/icones/escada_barro.png`, `assets/icones/escada_barro.png.import`, `assets/icones/escada_pedra.png`, `assets/icones/escada_pedra.png.import`, `assets/icones/escada_tabua.png`, `assets/icones/escada_tabua.png.import`, `assets/icones/escada_tijolo.png`, `assets/icones/escada_tijolo.png.import`, `assets/icones/janela.png`, `assets/icones/janela.png.import`, `assets/icones/meio_barro.png`, `assets/icones/meio_barro.png.import`, `assets/icones/meio_pedra.png`, `assets/icones/meio_pedra.png.import`, `assets/icones/meio_tabua.png`, `assets/icones/meio_tabua.png.import`, `assets/icones/meio_tijolo.png`, `assets/icones/meio_tijolo.png.import`, `assets/icones/pilar_madeira.png`, `assets/icones/pilar_madeira.png.import`, `assets/icones/pilar_pedra.png`, `assets/icones/pilar_pedra.png.import`, `assets/icones/porta.png`, `assets/icones/porta.png.import`, `assets/icones/tabua_lisa.png`, `assets/icones/tabua_lisa.png.import`, `assets/icones/telha.png`, `assets/icones/telha.png.import`, `assets/icones/tijolo_barro.png`, `assets/icones/tijolo_barro.png.import`, `assets/icones/ui_calor.png`, `assets/icones/ui_folego.png`, `assets/icones/ui_vida.png`, `assets/icones/vidro.png`, `assets/icones/vidro.png.import`, `assets/icones/viga.png`, `assets/icones/viga.png.import`, `data/itens.json`, `scripts/jogador/acoes.gd`, `scripts/mundo/amostra.gd`, `scripts/mundo/arcos.gd`, `scripts/mundo/carpintaria.gd`, `scripts/mundo/cortes.gd`, `scripts/mundo/esteios.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/toras.gd`, `scripts/mundo/vidraca.gd`, `scripts/mundo/vigamento.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/emendas.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/porta.gd`, `scripts/sistemas/sons.gd`, `docs/CONTRATOS.md`
Fazer:
- Vidro que se junta com o do lado, sem transparência: só o caixilho e o reflexo. A janela tem folha de madeira, que vai sempre pra rua, posta de dentro ou de fora.
- Porta de 1 × 2 que se põe no vão, com a emenda da parede de moldura. Duas lado a lado abrem juntas, uma pra cada canto. Bicho não abre.
- Parede de tronco: toras redondas que se cruzam na quina e mostram o corte no vão.
- Pilar solto de madeira e de pedra, viga que desce até ele e se escora no do lado, e arco que fecha vão de qualquer largura.
- Tábua lisa, sem viga, pra quem quiser.
- Cada item com o seu desenho na mão e o seu ícone.
Pronto quando: o teste passa, e nas fotos nada flutua, fura nem deixa fresta.
Não fazer: receita, vidro transparente, luz de janela.

## W6 De cima, a casa de bloco se abre
A de peças prontas já se abria. A de bloco deixava a câmera presa embaixo do telhado.
Ler: CONTRATOS §CameraRig, §Mira, §O que se monta em volta de quem joga.
Teste: `tests/test_casa_de_cima.gd`
Pode mexer: `scripts/mundo/visao_mundo.gd`, `scripts/jogador/camera_rig.gd`, `scripts/jogador/mira.gd`, `docs/CONTRATOS.md`
Fazer:
- Na visão de cima, com o boneco debaixo de telhado ou piso, o que é de obra da cabeça dele pra cima não se desenha, a câmera não esbarra e a mira passa. Saiu, fecha.
- O mundo não muda: só a malha dos pedaços em volta dele, um por quadro.
Pronto quando: o teste passa, e na foto se vê o andar em que ele está.
Não fazer: mexer em caverna; rocha continua empurrando a câmera.

## W7 A casa de bloco se fabrica, e as peças prontas saem da lista
Decidido antes (D20): dois jeitos de construir ao mesmo tempo confundem, e nada do que ele fez pode sumir.
Ler: CONTRATOS §Craft, §Caminhos, §Descobertas, §Formas.
Teste: `tests/test_mesa_de_pedreiro.gd`, `tests/test_receitas_que_aparecem.gd`, `tests/test_caminhos.gd`, `tests/test_acontecimentos.gd`, `tests/test_quadro_e_recompensa.gd`, `tests/test_dicas_e_teclas.gd`, `tests/test_fila.gd`, `tests/test_pecas.gd`, `tests/test_paridade.gd`, `tests/test_fornalha.gd`, `tests/test_tela_fornalha.gd`
Pode mexer: `assets/icones/barro.png`, `assets/icones/barro.png.import`, `data/itens.json`, `data/objetivos.json`, `data/receitas.json`, `scripts/jogador/acoes.gd`, `scripts/jogador/fila.gd`, `scripts/jogador/sombra.gd`, `scripts/mundo/amostra.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/modelos.gd`, `scripts/sistemas/caminhos.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/progressao.gd`, `scripts/ui/dicas.gd`, `scripts/ui/oficina.gd`, `docs/CONTRATOS.md`
Fazer:
- Tudo que se assenta tem receita: na mesa de pedreiro, ou na fornalha (o barro do pântano vira tijolo, a pedra vira vidro). Uma madeira dá 4 tábuas ou 4 telhas, e duas pedras dão 4 tijolos: a pedra agora custa a sair do morro.
- O bloco do pântano solta barro, e não terra.
- Fundação, parede, porta, janela, piso, escada e telhado prontos saem da lista. Quem já pôs continua com eles; quebrados, devolvem a madeira e a pedra.
- Na jornada, a casa e o segundo andar se cumprem com bloco. Quem já fechou, continua fechado.
- Uma dica, com um monte de bloco na mão, ensina a pôr em fila, até ele fazer uma.
Pronto quando: o teste passa.
Não fazer: mudar o que as outras coisas custam.

## W8 A casa grande pesa menos, e bicho não nasce no telhado
Ler: CONTRATOS §MalhaChunk, §Vigamento, §Formas, §Animal e Fauna.
Teste: `tests/test_bicho_no_telhado.gd`
Pode mexer: `scripts/mundo/formas.gd`, `scripts/mundo/malha.gd`, `scripts/mundo/vigamento.gd`, `scripts/sistemas/fauna.gd`, `docs/CONTRATOS.md`
Fazer:
- Pôr ou quebrar um bloco na casa grande refaz o pedaço mais depressa: a mesma vizinhança dá sempre a mesma forma, então cada uma se faz uma vez só, e o meio da parede sai antes da conta.
- Bicho não nasce em cima do que é de obra. O telhado de bloco agora aguenta gente, e lobo em cima da casa não dá.
Pronto quando: o teste passa, e a casa sai igualzinha.
Não fazer: mudar o desenho de nada.

## W9 As folhas da janela no lugar
Ler: CONTRATOS §Formas.
Teste: `tests/test_folhas_da_janela.gd`
Pode mexer: `scripts/mundo/vidraca.gd`, `scripts/mundo/amostra.gd`, `assets/icones/janela.png`, `docs/CONTRATOS.md`
Fazer:
- A folha de madeira só existe onde tem parede pra ela encostar. Do lado de porta, de vão ou no ar, a janela vai sem ela: hoje ela cobre a porta.
- Na mão, no chão e no ícone, as folhas ficam presas no caixilho por dobradiças, em vez de soltas na frente dele.
Pronto quando: o teste passa, e nas fotos nada flutua nem tapa a porta.
Não fazer: mudar a janela no meio da parede.

## W10 A planta da dungeon, e a prova de que ela sempre se termina
O pedido do dono: "dungeons, com salas que o player vai explorando, um boss no final, tipo zelda, pega uma chave abre a porta de uma sala, enfrenta uns inimigo, acha uma sala central com uma porta grande por exemplo que pede uma chave mestre". Da W10 em diante, o alicerce de todas elas, provado numa de prova que não aparece no jogo.
Ler: CONTRATOS §Pastas, §Gerador.
Teste: `tests/test_planta.gd`, `tests/resolvedor.gd`
Pode mexer: `data/masmorras.json`, `data/salas.json`, `scripts/mundo/planta.gd`, `scripts/nucleo/Dados.gd`, `docs/CONTRATOS.md`
Fazer:
- O plano, só conta: salas numa grade, a sala central com a porta grande de frente pra quem chega, os galhos com chave, porta trancada e a chave mestra no fim do último, e um atalho que se abre por dentro.
- Chave pequena serve em qualquer porta trancada, e a pessoa nunca fica presa, abrindo na ordem que quiser.
- A dungeon é uma linha em `data/masmorras.json`; o recheio de cada sala é um desenho em letras em `data/salas.json`.
- A planta inteira vai e volta no save: mexer no gerador depois não muda a dungeon de quem já tem uma.
Pronto quando: o teste passa em 700 sementes.
Não fazer: bloco, porta, bicho, tela.

## W11 A planta vira pedra, no lugar em que cabe
Ler: CONTRATOS §Planta, §Mundo, §Trecho, §Persistência, §Cavernas.
Teste: `tests/test_alvenaria.gd`, `tests/test_lote.gd`, `tests/test_planta.gd`
Pode mexer: `scripts/mundo/alvenaria.gd`, `scripts/mundo/lote.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/arredores.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/principal.gd`, `data/salas.json`, `docs/CONTRATOS.md`
Fazer:
- As salas, os vãos e a escada em pedra de ruína, com casca de 2 blocos em volta, escuras como caverna.
- Achar onde ela cabe: rocha inteira, sem cortar caverna, com a escada saindo em chão plano, longe de tudo que alguém mexeu, construiu, plantou ou largou.
- A pedra entra como se a ilha tivesse nascido com ela: não vai pras diferenças do save. A planta e o lugar vão.
- Partida sem dungeon grava igual a antes.
Pronto quando: o teste passa, e nas fotos dá pra andar da rua até a sala do chefe.
Não fazer: porta, chave, selo, bicho, tocha.

## W12 Portas, chaves, alavancas e a sala que tranca
Ler: CONTRATOS §Planta, §Alvenaria, §ObjetoMundo, §Interagivel, §Animal e Fauna, §Sons.
Teste: `tests/test_salas_vivas.gd`, `tests/dungeon_de_teste.gd`, `tests/robo_de_dungeon.gd`
Pode mexer: `assets/sons/alavanca_1.wav`, `assets/sons/alavanca_1.wav.import`, `assets/sons/arca_1.wav`, `assets/sons/arca_1.wav.import`, `assets/sons/chave_1.wav`, `assets/sons/chave_1.wav.import`, `assets/sons/destranca_1.wav`, `assets/sons/destranca_1.wav.import`, `assets/sons/grade_desce_1.wav`, `assets/sons/grade_desce_1.wav.import`, `assets/sons/grade_sobe_1.wav`, `assets/sons/grade_sobe_1.wav.import`, `assets/sons/porta_grande_1.wav`, `assets/sons/porta_grande_1.wav.import`, `assets/sons/porta_sobe_1.wav`, `assets/sons/porta_sobe_1.wav.import`, `assets/sons/sala_feita_1.wav`, `assets/sons/sala_feita_1.wav.import`, `assets/sons/trancada_1.wav`, `assets/sons/trancada_1.wav.import`, `referencia/sons/gerar.py`, `scripts/mundo/ferragem.gd`, `scripts/mundo/mundo.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/estado_da_masmorra.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/porta_de_masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/sons.gd`, `docs/CONTRATOS.md`
Fazer:
- Quatro portas: a que gasta uma chave, a grande da chave mestra, o atalho que só abre por dentro, e a grade que desce quando se entra numa sala de luta e sobe quando todos caem.
- A chave aparece quando a sala é vencida, ou com todas as alavancas ligadas; pega-se passando por ela, e não vai pra mochila.
- Baú que se abre uma vez, braseiro que só gasta luz perto de quem joga, inimigos que não saem da sala deles.
- O que se fez vai e volta no save.
Pronto quando: o robô sai da entrada e chega no chefe só andando e abrindo com o que pegou, em várias sementes, e nas fotos se conhece cada porta de longe.
Não fazer: selo, chefe, altar, chave na tela.

## W13 A pedra selada, e o chefe com ponto fraco
"regra nao deixa quebrar os blocos da dungeon ate matar o boss daquela dungeon"; "o boss tem um olho que abre sempre que ele termina o ataque, nesse momento ele tá vulnerável e toma dano, fase 2 de boas".
Ler: CONTRATOS §Masmorra, §SalasVivas, §Ataque, §Ogro, §Régua do dano, §Agua.
Teste: `tests/test_selo.gd`, `tests/test_ponto_fraco.gd`, `tests/test_dungeon_no_jogo.gd`, `tests/test_salas_vivas.gd`
Pode mexer: `assets/sons/olho_abre_1.wav`, `assets/sons/olho_abre_1.wav.import`, `assets/sons/olho_fecha_1.wav`, `assets/sons/olho_fecha_1.wav.import`, `assets/sons/selo_1.wav`, `assets/sons/selo_1.wav.import`, `assets/sons/selo_2.wav`, `assets/sons/selo_2.wav.import`, `assets/sons/selo_cai_1.wav`, `assets/sons/selo_cai_1.wav.import`, `data/masmorras.json`, `data/salas.json`, `referencia/sons/gerar.py`, `scripts/jogador/acoes.gd`, `scripts/mundo/pomar.gd`, `scripts/sistemas/agua.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/encaixe.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/ogro.gd`, `scripts/sistemas/ponto_fraco.gd`, `scripts/sistemas/ponto_fraco.gdshader`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/selo.gd`, `scripts/sistemas/selo.gdshader`, `scripts/sistemas/sons.gd`, `scripts/ui/barra_de_luta.gd`, `docs/CONTRATOS.md`
Fazer:
- Nada da dungeon se quebra, se cobre nem se molha, por dentro, por fora ou por baixo, até o chefe daquela cair. Quem tenta vê a runa acender na pedra, ouve e lê por quê. Em cima de cada vão, uma runa acesa enquanto está selada.
- O chefe caiu: a onda de runas corre as paredes e some, as portas se destrancam, o baú dele aparece. A sala dele continua inquebrável.
- O chefe só apanha com o olho aberto, que abre quando o golpe dele termina e dura uns três golpes de espada. Fechado, o golpe resvala com faísca, sem número. Na metade da vida, outra ordem de golpes.
- Tudo do chefe em dados, por cima da linha de um bicho que já existe. O ogro da serra não muda.
Pronto quando: os testes passam, e nas fotos se lê de longe, também em 3ª pessoa, quando o olho abriu.
Não fazer: altar, chave na tela.

## W14 O altar que chama o chefe de novo
"deixa um altar simples em cada dungeon que aceite um 'invocador' e tenha um cooldown que aí eu posso voltar na Dungeon pra tentar pegar o drop raro do Boss por exemplo".
Ler: CONTRATOS §SalasVivas, §Selo e PontoFraco, §Sono.
Teste: `tests/test_altar.gd`, `tests/dungeon_de_teste.gd`
Pode mexer: `assets/sons/altar_chama_1.wav`, `assets/sons/altar_chama_1.wav.import`, `referencia/sons/gerar.py`, `scripts/mundo/ferragem.gd`, `scripts/sistemas/altar_do_chefe.gd`, `scripts/sistemas/estado_da_masmorra.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/sons.gd`, `docs/CONTRATOS.md`
Fazer:
- O altar acorda quando o chefe cai pela primeira vez. Gasta um invocador e chama ele de novo, com a grade descendo.
- Três dias de espera, contados da vitória, que dormir adianta. Sem abrir tela: três pedras que acendem, o item que ele pede flutuando em cima, e de perto quanto falta.
- Desmaiou na revanche: o chefe vai embora e pede outro invocador.
- O raro: sorteado a cada vitória, sempre o mesmo pra mesma ilha e a mesma vitória, com a chance subindo a cada vez sem ele.
Pronto quando: o teste passa, com save antes, no meio e depois.
Não fazer: receita de invocador, tabela de raridade.

## W15 Desmaiar, salvar em qualquer ponto, e o que se vê na tela lá dentro
Ler: CONTRATOS §SalasVivas, §Caido, §Sono, §Persistência, §Mapa, §Toque.
Teste: `tests/test_desmaio_na_dungeon.gd`, `tests/test_planta_na_tela.gd`
Pode mexer: `scripts/jogador/jogador.gd`, `scripts/sistemas/masmorras.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/chaves_na_tela.gd`, `scripts/ui/minimapa.gd`, `scripts/ui/planta_na_tela.gd`, `data/masmorras.json`, `docs/CONTRATOS.md`
Fazer:
- Quem desmaia lá dentro acorda na sala da entrada. Porta aberta continua aberta, chave achada continua achada, e o corpo se alcança a pé.
- Salvar e abrir depois de qualquer coisa que se faz não dá nem tira chave, porta ou sala.
- Junto da vida, enquanto se está lá dentro: quantas chaves, e a mestra quando já se tem.
- No minimapa, as salas em que já se pisou, com as portas trancadas, a grade, a chave à vista, o baú por abrir e onde é o chefe.
Pronto quando: os testes passam, com o robô salvando a cada passo, e nas fotos se lê nos quatro jeitos de jogar, também a 1600 x 720.
Não fazer: mudar o desmaio lá fora, planta na tela do mapa grande.

## W16 De cima a sala da dungeon se abre, e luz só onde se vê
Ler: CONTRATOS §SalasVivas, §CameraRig, §Mira, §O que se monta em volta de quem joga.
Teste: `tests/test_dungeon_de_cima.gd`, `tests/test_salas_vivas.gd`, `tests/test_lote.gd`, `tests/test_alvenaria.gd`
Pode mexer: `scripts/jogador/camera_rig.gd`, `scripts/jogador/mira.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/salas_vivas.gd`, `docs/CONTRATOS.md`
Fazer:
- Na visão de cima, dentro de uma sala, o teto e o morro em cima dele não se desenham: ficam 4 blocos de parede, a câmera sobe e a mira passa. O mundo não muda, e na rua tudo volta.
- O braseiro de sala atrás de porta trancada não gasta luz.
- Os testes que faltavam: inimigo empurrado pra fora na beira da porta, a folga em volta de cada bloco de alguém, a luz do dia na escada depois de abrir a partida, e parede de ruína também embaixo de rio.
Pronto quando: os testes passam, e na foto de cima se vê a sala inteira em volta do boneco.
Não fazer: abrir caverna de cima.

## W17 Dungeon em qualquer ilha
Ler: CONTRATOS §Alvenaria, §Ilhas.
Teste: `tests/test_dungeon_noutra_ilha.gd`
Pode mexer: `scripts/sistemas/masmorras.gd`
Fazer:
- Prova de que ela cabe em volta do terreiro da Terra Grande, vai no save, e na partida aberta espera a ilha chegar, sem levantar a ilha à toa. O código da W11 já dá conta.
Pronto quando: o teste passa.
Não fazer: pôr dungeon no jogo.

## W18 Vencer a sala de fora, pela porta, também vale
Derrubar o bando inteiro sem entrar fazia nascer outro, sem fim, e a chave nunca aparecia.
Ler: CONTRATOS §SalasVivas.
Teste: `tests/test_salas_vivas.gd`
Pode mexer: `scripts/sistemas/salas_vivas.gd`, `docs/CONTRATOS.md`
Fazer:
- Bando que nasceu e caiu inteiro vence a sala, esteja a pessoa onde estiver.
- O contrato diz que sala publicada não se edita: a dungeon salva guarda o nome do desenho.
Pronto quando: o teste passa.
Não fazer: inimigo que volta depois de uns dias.

## W19 As salas vivas divididas, e o nome do chefe fora da borda
Da W19 em diante, a primeira dungeon que se joga: a mina antiga.
Ler: CONTRATOS §SalasVivas.
Teste: `tests/test_salas_vivas.gd`
Pode mexer: `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/recheio.gd.uid`, `scripts/sistemas/moradores.gd`, `scripts/sistemas/moradores.gd.uid`, `scripts/ui/barra_de_luta.gd`, `docs/CONTRATOS.md`
Fazer:
- Pôr portas e móveis vai pro `Recheio`, e quem mora em cada sala, pro `Moradores`. Nada muda pra quem joga.
- Na `BarraDeLuta`, o nome do chefe não encosta mais na borda que acende quando o ponto fraco abre.
Pronto quando: os testes da dungeon passam.
Não fazer: letra, sala ou regra nova.

## W20 A mina antiga: a cara dela, as salas e os enigmas
A primeira dungeon que se joga: "pega uma chave abre a porta de uma sala, enfrenta uns inimigo, acha uma sala central com uma porta grande". Esta parte ainda não aparece no jogo.
Ler: CONTRATOS §Planta, §Alvenaria, §SalasVivas, §Formas, §Sons.
Teste: `tests/dungeon_de_teste.gd`, `tests/robo_de_dungeon.gd`, `tests/test_planta.gd`, `tests/test_mina.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `docs/CONTRATOS.md`, `data/masmorras.json`, `data/salas.json`, `referencia/sons/gerar.py`, `scripts/mundo/alvenaria.gd`, `scripts/mundo/ferragem.gd`, `scripts/mundo/planta.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/sons.gd`, `assets/modelos/cristais_mina.glb`, `assets/modelos/cristais_mina.glb.import`, `assets/modelos/lanterna_mina.glb`, `assets/modelos/lanterna_mina.glb.import`, `assets/modelos/rei_da_mina.glb`, `assets/modelos/rei_da_mina.glb.import`, `assets/modelos/torre_da_mina.glb`, `assets/modelos/torre_da_mina.glb.import`, `assets/modelos/tralha_mina.glb`, `assets/modelos/tralha_mina.glb.import`, `assets/modelos/vagonete.glb`, `assets/modelos/vagonete.glb.import`, `assets/sons/acende_lanterna_1.wav`, `assets/sons/acende_lanterna_1.wav.import`, `assets/sons/apaga_lanterna_1.wav`, `assets/sons/apaga_lanterna_1.wav.import`, `assets/sons/batida_de_ferro_1.wav`, `assets/sons/batida_de_ferro_1.wav.import`, `assets/sons/estouro_1.wav`, `assets/sons/estouro_1.wav.import`, `assets/sons/pavio_1.wav`, `assets/sons/pavio_1.wav.import`, `assets/sons/rei_apita_1.wav`, `assets/sons/rei_apita_1.wav.import`, `assets/sons/rei_ri_1.wav`, `assets/sons/rei_ri_1.wav.import`, `assets/sons/vagonete_1.wav`, `assets/sons/vagonete_1.wav.import`, `referencia/modelos/cristais_mina.json`, `referencia/modelos/lanterna_mina.json`, `referencia/modelos/rei_da_mina.json`, `referencia/modelos/torre_da_mina.json`, `referencia/modelos/tralha_mina.json`, `referencia/modelos/vagonete.json`, `scripts/mundo/trilhos.gd`, `scripts/sistemas/chave_do_trilho.gd`, `scripts/sistemas/lanterna_apagada.gd`, `scripts/sistemas/vagonete.gd`
Fazer:
- Tema: cada dungeon tem a sua pedra, o seu chão e as suas salas. O da mina é rocha com minério, chão batido, escora de madeira em toda porta, trilho, vagonete, lanterna no poste e cristal.
- A sala da entrada ensina sem texto: a grade do salão só sobe quando o vagonete para em cima da placa.
- Dois enigmas por mina, um pra cada chave pequena, sorteados de três: um desvio, dois desvios, e as lanternas que se acendem todas antes que a primeira apague. Errou, tudo volta pro começo sozinho.
- Uma sala com um painel de pedra vazio, reservado pra história.
Pronto quando: o robô vai da entrada ao chefe empurrando, virando e acendendo por tentativa, e nas fotos se lê o que mexe e o que é enfeite.
- A pedra da dungeon é só do mundo dela: não vaza pra cópia que o gerador guarda, nem pra próxima partida aberta na mesma sessão.
Não fazer: chefe próprio, baú com raridade, entrada na ilha.

## W21 O Rei da mina
"o boss tem um olho que abre sempre que ele termina o ataque, nesse momento ele tá vulnerável e toma dano, fase 2 de boas". O deste é a lanterna do carrinho em que ele anda.
Ler: CONTRATOS §Ataque, §Ogro, §Selo e PontoFraco, §Régua do dano.
Teste: `tests/test_frio.gd`, `tests/test_salas_vivas.gd`, `tests/test_rei_da_mina.gd`
Pode mexer: `assets/modelos/rei_da_mina.glb`, `data/masmorras.json`, `data/salas.json`, `docs/CONTRATOS.md`, `referencia/modelos/rei_da_mina.json`, `referencia/sons/gerar.py`, `scripts/mundo/lascas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/marca_no_chao.gd`, `scripts/sistemas/ponto_fraco.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/sons.gd`, `assets/sons/rei_da_mina_1.wav`, `assets/sons/rei_da_mina_1.wav.import`, `assets/sons/rei_da_mina_2.wav`, `assets/sons/rei_da_mina_2.wav.import`, `scripts/sistemas/dinamite.gd`, `scripts/sistemas/ponto_de_lanterna.gd`, `scripts/sistemas/pose_do_rei.gd`, `scripts/sistemas/queda_do_rei.gd`, `scripts/sistemas/rei_da_mina.gd`
Fazer:
- Um goblin de coroa num carrinho blindado, com quatro golpes, sempre na mesma ordem: a disparada em linha reta, a picaretada, a dinamite em quem está longe e, da metade da vida em diante, a volta no trilho jogando dinamite.
- A lanterna do carrinho se abre no fim de cada golpe, e fica aberta bem mais tempo quando ele bate de frente numa pedra ou no fim da linha: chamar ele pra trombar é o jeito de vencer depressa.
- Encostar no recuo da porta, por dentro, não é sair da sala: a grade não sobe, e o chefe chamado no altar não vai embora.
Pronto quando: os testes passam, a luta dura perto de um minuto e meio com bronze, e nas fotos se lê de longe a lanterna aberta e a fechada.
Não fazer: prêmio, invocador.

## W22 Os prêmios da mina, e motivo pra voltar
"Um pouco de tudo, armas unicas, itens raros, comuns, loot aleatorio, material", com a arma única garantida só no baú do chefe; e "aí eu posso voltar na Dungeon pra tentar pegar o drop raro do Boss por exemplo".
Ler: CONTRATOS §Planta, §SalasVivas, §AltarDoChefe, §Golpe, §Ficha, §Craft, §Lampiao, §Descobertas.
Teste: `tests/test_lampiao.gd`, `tests/test_mina.gd`, `tests/test_paridade.gd`, `tests/test_ponto_fraco.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_depois_do_rei.gd`, `tests/test_saque.gd`
Pode mexer: `data/itens.json`, `data/masmorras.json`, `data/receitas.json`, `docs/CONTRATOS.md`, `scripts/itens/craft.gd`, `scripts/itens/ficha.gd`, `scripts/itens/inventario.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/golpe.gd`, `scripts/jogador/lampiao.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/mundo/ferragem.gd`, `scripts/nucleo/Dados.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/chave_do_trilho.gd`, `scripts/sistemas/estado_da_masmorra.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/moradores.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/vagonete.gd`, `scripts/ui/barra.gd`, `scripts/ui/ficha_do_item.gd`, `assets/icones/cristal_mina.png`, `assets/icones/cristal_mina.png.import`, `assets/icones/ferrao_de_cristal.png`, `assets/icones/ferrao_de_cristal.png.import`, `assets/icones/lanterna_do_rei.png`, `assets/icones/lanterna_do_rei.png.import`, `assets/icones/malho_da_mina.png`, `assets/icones/malho_da_mina.png.import`, `assets/icones/sineta_do_rei.png`, `assets/icones/sineta_do_rei.png.import`, `assets/modelos/cristal_mina.glb`, `assets/modelos/cristal_mina.glb.import`, `assets/modelos/ferrao_de_cristal.glb`, `assets/modelos/ferrao_de_cristal.glb.import`, `assets/modelos/lanterna_do_rei.glb`, `assets/modelos/lanterna_do_rei.glb.import`, `assets/modelos/malho_da_mina.glb`, `assets/modelos/malho_da_mina.glb.import`, `assets/modelos/sineta_do_rei.glb`, `assets/modelos/sineta_do_rei.glb.import`, `data/saque.json`, `referencia/modelos/cristal_mina.json`, `referencia/modelos/ferrao_de_cristal.json`, `referencia/modelos/lanterna_do_rei.json`, `referencia/modelos/malho_da_mina.json`, `referencia/modelos/sineta_do_rei.json`, `scripts/jogador/faro.gd`, `scripts/jogador/faro.gdshader`, `scripts/sistemas/grades.gd`, `scripts/sistemas/saque.gd`
Fazer:
- A tabela por raridade em `data/saque.json`, e em cada baú quanto se tira de cada uma. A sorte sai da ilha e da sala: abrir de novo não muda.
- A raridade se vê: a cor do nome do item, e a luz que sai pela fresta do baú antes de abrir.
- Duas armas únicas, cada uma com o seu jeito: o malho, lento, que bate em volta toda; e o ferrão de cristal, rápido, que machuca o dobro quem acabou de atacar. A que já saiu no caminho não se repete no baú do chefe, e nenhuma esconde a receita das espadas.
- Os goblins das salas de luta voltam depois de três dias, sem trancar ninguém e sem dar chave nem baú de novo. Onde se construiu, não voltam.
- A sineta que o altar pede se faz com cristal da mina, que o rei solta quando cai, e que os goblins que voltam trazem: a receita aparece quando ele cai, e quem desmaia na revanche consegue outra.
- O raro dele é a lanterna do carrinho: vai na cintura, alcança mais que o lampião, e faz o minério perto brilhar através da pedra.
Pronto quando: os testes passam em centenas de sementes, com save no meio da espera.
Não fazer: pôr a mina na ilha.

## W23 A mina nasce na ilha, com a torre que se vê de longe e as quests dela
Ler: CONTRATOS §Alvenaria, Lote e Masmorras, §O que se monta em volta de quem joga, §Persistência, §Caminhos e Progressao.
Teste: `tests/rodar_testes.gd`, `tests/test_caminhos.gd`, `tests/test_berco.gd`, `tests/test_trapaca_na_mina.gd`
Pode mexer: `data/masmorras.json`, `data/objetivos.json`, `docs/CONTRATOS.md`, `scripts/mundo/lote.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/lanterna_apagada.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/porta_de_masmorra.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/ui/dicas.gd`, `scripts/ui/ficha_do_no.gd`, `tools/icones_da_arvore.gd`, `assets/icones/ui_mina.png`, `assets/icones/ui_mina.png.import`, `assets/icones/ui_porta.png`, `assets/icones/ui_porta.png.import`, `assets/icones/ui_rei.png`, `assets/icones/ui_rei.png.import`, `scripts/sistemas/berco.gd`, `scripts/sistemas/entrada_da_mina.gd`
Fazer:
- Toda ilha de casa ganha a mina uma vez, na partida nova e na antiga, ao abrir: num lugar bom de achar cedo, longe do que alguém construiu, e fora da serra e do pântano quando dá. O lugar se escolhe na hora, olhando o que existe. Sem lugar, desiste sem travar as próximas aberturas.
- Uma torre de madeira em cima da escada, com uma lanterna que se vê de noite, e uma dica que diz pra que lado ela fica.
- O graveto e a flor que nasciam onde a escada abriu não ficam no ar, e não contam como colhidos.
- Quatro, em fila, saindo de "Um lugar pra voltar": achar a mina, abrir a porta grande, vencer o rei, e vencer de novo pelo altar. A primeira diz pra que lado a torre fica.
- A prova de quem trapaceia: picareta em tudo, bloco em todo canto, e o save aberto de novo pra trocar o baú.
Pronto quando: os testes passam, cabe em dezenas de ilhas, numa partida cheia nada do que é de alguém muda, e na foto a aba Exploração continua cabendo inteira.
Não fazer: texto de história.

## W24 A Lanterna do rei mostra todo minério, e a boca da mina respeita quem constrói
Ler: CONTRATOS §Lampiao, §Alvenaria, Lote e Masmorras.
Teste: `tests/test_depois_do_rei.gd`, `tests/test_berco.gd`, `tests/rodar_testes.gd`
Pode mexer: `docs/CONTRATOS.md`, `scripts/jogador/faro.gd`, `scripts/jogador/faro.gdshader`, `scripts/sistemas/entrada_da_mina.gd`, `scripts/sistemas/moradores.gd`
Fazer:
- O veio que nasce no chão da caverna também brilha, uma vez cada um: pra quem joga ele é minério igual ao da parede, e metade das salas só tem dele por perto. E o brilho maior e mais forte, que se lê a 9 m e na tela do celular.
- Quem faz piso ou telhado na boca da mina acha tudo como deixou ao abrir a partida: a torre e a tralha em volta contam o chão da ilha, não a obra.
- Saber se alguém construiu numa sala custa pouco também em partida com milhares de blocos cavados.
- Os testes repartidos de novo pelo peso: com o arco e a mina, uma parte passava do tempo da trava.
Pronto quando: os testes passam, e na foto de uma caverna de verdade se vê o minério atrás da pedra.
Não fazer: aumentar o alcance da lanterna.

## W25 A dica da torre não entra por baixo do minimapa
Pode mexer: `scripts/ui/dicas.gd`
Fazer:
- A frase que diz pra que lado fica a mina mais curta: no celular, com o quadro de "Feito!" aberto, ela encostava no minimapa. O que ela perde (a lanterna acesa de noite) já está na quest.
Pronto quando: na foto, com o quadro aberto, sobra espaço dos dois lados.
Não fazer: mexer nas outras dicas.

## W26 O último goblin de uma sala trancada se vira e briga
Sozinho ele foge a 5,2 m/s, e quem joga anda a 4,2: numa sala que só abre quando ele cair, virava um pega-pega sem fim. Um robô que só anda ficou 17 minutos nisso.
Ler: CONTRATOS §Goblin, §SalasVivas.
Teste: `tests/test_goblin.gd`, `tests/test_salas_vivas.gd`
Pode mexer: `docs/CONTRATOS.md`, `scripts/sistemas/goblin.gd`, `scripts/sistemas/grades.gd`
Fazer:
- Com a grade descida e sem mais ninguém do bando, ele corre uns segundos, apavorado, e aí se vira e briga como em bando: vai, bate e sai de perto.
- Só com a grade descida. Na caverna, e na dungeon com a sala aberta, o medroso continua o mesmo.
Pronto quando: os testes passam, e o robô que só anda termina todas as salas de luta em centenas de brigas.
Não fazer: mudar vida, dano ou velocidade.

## W27 De longe, a mina não se desenha
Medido olhando pra ela do lugar em que se começa a jogar: 63 dos 426 desenhos do quadro eram móvel, trilho e porta embaixo da terra, que ninguém via.
Ler: CONTRATOS §SalasVivas.
Teste: `tests/test_salas_vivas.gd`
Pode mexer: `docs/CONTRATOS.md`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/salas_vivas.gd`
Fazer:
- Sem ninguém dentro nem embaixo da terra ali do lado, só se desenham a torre, o que está no chão de fora e a sala da entrada.
- Vencido o rei a parede se quebra: aí basta estar perto, também por cima.
Pronto quando: o teste passa, e do começo da ilha a conta de desenhos volta a ser quase a de antes da mina.
Não fazer: mexer na luz.

## W28 O jogo passa a se chamar Valbrava
O nome da pasta onde ficam as partidas sai do nome do jogo: trocar um sem prender a outra abria o jogo vazio.
Teste: `tests/test_nome_do_jogo.gd`
Pode mexer: `project.godot`, `export_presets.cfg`, `scripts/ui/menu.gd`, `README.md`, `LICENSE`, `CLAUDE.md`, `docs/JOGO.md`
Fazer:
- Valbrava na janela, no menu, no nome do app no celular e nos textos. O lugar da história também muda; "a serra", o lugar com neve, continua "a serra".
- No PC a pasta das partidas fica presa na de sempre, a "Serra Brava": partida, opções e cópias continuam onde estão, e a versão de antes ainda abre tudo.
- O `com.serrabrava.jogo` não muda: é ele que guarda a partida no celular.
Pronto quando: o teste passa, e por cima da versão de antes, no Mac e no Android, a mesma partida abre inteira.
Não fazer: logo desenhado, mudar pasta de lugar, trocar o nome do arquivo do APK.

## W29 A capa: três lutas com o ogro, e o nome feito do próprio lugar
O nome era texto comum e a imagem, um boneco parado de costas. O dono viu três propostas e escolheu "as 3 cenas alternando, com a logo do C".
Teste: `tests/test_capa.gd`
Pode mexer: `scripts/ui/capa.gd`, `scripts/ui/menu.gd`, `assets/menu.jpg`, `assets/menu.jpg.import`, `assets/capa/manha.jpg`, `assets/capa/manha.jpg.import`, `assets/capa/tarde.jpg`, `assets/capa/tarde.jpg.import`, `assets/capa/noite.jpg`, `assets/capa/noite.jpg.import`, `assets/capa/logo_manha.png`, `assets/capa/logo_manha.png.import`, `assets/capa/logo_tarde.png`, `assets/capa/logo_tarde.png.import`, `assets/capa/logo_noite.png`, `assets/capa/logo_noite.png.import`, `referencia/modelos/logo.json`, `README.md`
Fazer:
- Três imagens da mesma briga: manhã com neve, fim de tarde com o pulo na frente do sol, noite com fogo. O lado esquerdo fica calmo, pros botões.
- O nome é um desenho nosso, letra por letra, em peças: o V é um vale com o sol, os A são picos com neve, o L, o B e o R são barranco com grama e janela acesa. Uma versão de luz pra cada cena, com as mesmas peças. A receita fica em `referencia/modelos/logo.json`.
- Trocam sozinhas a cada 11 s, na ordem do dia, com passagem suave. Cada vez que o menu se abre, começa pela seguinte à da última vez.
- A troca não mexe em botão, foco nem texto que se está escrevendo. A imagem seguinte é lida em paralelo, pouco antes, e a que passou sai da memória.
- Nas opções, que ocupam a tela toda, o logo encolhe pro tamanho que o texto tinha.
- O README abre com a do fim de tarde.
Pronto quando: o teste passa; nas fotos das quatro páginas, no PC e a 1600 x 720, nada fica tapado nem fora da tela; o menu abre no mesmo tempo de antes e o APK cresce menos de 3 MB.
Não fazer: animar o logo, trocar o ícone do app, baixar fonte ou imagem, opção pra desligar.

## W30 A abertura é do Valbrava, e os créditos do motor
O dono: "no mobile tira aquela intro do godot". A licença do Godot não pede a imagem dele na abertura, mas pede o aviso junto do jogo, e não havia nenhum.
Teste: `tests/test_abertura.gd`
Pode mexer: `project.godot`, `scripts/ui/capa.gd`, `assets/capa/abertura.png`, `assets/capa/abertura.png.import`, `CREDITOS.md`, `export_presets.cfg`, `README.md`
Fazer:
- Enquanto o motor liga: um fundo liso com o logo no meio, no celular e no PC.
- A primeira cena da capa muda a cada vez que se abre, e nenhuma cor casa com as três: o menu nasce da cor da abertura e clareia em meio segundo. Só ao abrir o jogo, não ao voltar da partida.
- `CREDITOS.md` com a licença do Godot e a do que vem dentro dele, tirada do próprio motor, também dentro do app.
Pronto quando: o teste passa, e nas fotos do emulador nada do Godot aparece entre o ícone e o menu.
Não fazer: segurar a abertura na tela por mais tempo, trocar o ícone do app (o Android 12 em diante mostra ele antes de tudo, e isso não se tira).

## W31 A planta desenhada: sala de qualquer forma, porta em qualquer lugar, uma por cima da outra
A mina, vista de cima, são só salas quadradas numa grade. As duas dungeons novas têm forma própria: a da mata é uma raiz, a da serra gelada é um bicho enrolado.
Ler: CONTRATOS §Planta, §Alvenaria, Lote e Masmorras, §SalasVivas.
Teste: `tests/test_planta_desenhada.gd`, `tests/confere_planta.gd`, `tests/resolvedor.gd`, `tests/test_planta.gd`
Pode mexer: `data/plantas.json`, `data/masmorras.json`, `data/salas.json`, `docs/CONTRATOS.md`, `scripts/nucleo/Dados.gd`, `scripts/mundo/chao_da_sala.gd`, `scripts/mundo/chao_da_sala.gd.uid`, `scripts/mundo/planta_desenhada.gd`, `scripts/mundo/planta_desenhada.gd.uid`, `scripts/mundo/planta.gd`, `scripts/mundo/alvenaria.gd`, `scripts/mundo/lote.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/moradores.gd`, `scripts/sistemas/estado_da_masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `tests/test_planta_desenhada.gd.uid`, `tests/confere_planta.gd.uid`
Fazer:
- Uma planta escrita à mão em `data/plantas.json`: cada sala diz em que bloco fica (x, altura, z), e o desenho dela tem o tamanho e a forma que quiser. Espaço em branco é a pedra do morro. O chão pode ter degrau e rampa.
- Porta em qualquer bloco da parede, virada pra um dos quatro lados, na altura que for.
- Uma sala passa por cima da outra, com pedra no meio ou à vista, como ponte e poço. Quem está em cima está na de cima.
- Porta que pede mais de uma chave: conta quantas faltam.
- A planta pode sair espelhada, pra caber em mais lugares, e cada sala pode ter mais de um desenho, sorteado.
- A mina e a ruína de prova saem iguais ao que eram, bloco por bloco, e o save delas também.
Pronto quando: os testes passam, com a toca de prova inteira alcançável a pé nos quatro lados e espelhada, sem buraco na casca.
Não fazer: minimapa, visão de cima e bicho preso no contorno (é a W32); pôr dungeon na Terra Grande (é a W33).

## W32 Quem lia a grade lê também a sala de forma livre
Ler: CONTRATOS §PlantaDesenhada, §SalasVivas, §PlantaNaTela, §Animal e Fauna.
Teste: `tests/test_planta_livre.gd`, `tests/test_planta_desenhada.gd`, `tests/dungeon_de_teste.gd`, `tests/robo_de_dungeon.gd`
Pode mexer: `docs/CONTRATOS.md`, `scripts/mundo/planta.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/moradores.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/selo.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/aranha.gd`, `scripts/sistemas/morcego.gd`, `scripts/ui/planta_na_tela.gd`
Fazer:
- O bicho fica no contorno da sala dele, e não na caixa em volta: nem empurrado, nem voando ele passa pra vizinha.
- O minimapa desenha cada sala com a forma que ela tem. A de outro andar aparece apagada, por baixo.
- Na visão de cima se abre o andar em que a pessoa está. Na rampa o corte sobe com ela, aos poucos.
- Sala que se vê da outra sem porta no meio, como a ponte e o poço: a luz se acende e quem mora lá acorda junto.
- Desmaiou, acorda no lugar marcado na entrada.
- Na grade, tudo como era.
Pronto quando: os testes passam, com o robô jogando a toca inteira pros quatro lados e com um save no meio.
Não fazer: sala nova pro jogo; pôr dungeon na Terra Grande (é a W33).

## W33 Dungeon que nasce em outra ilha, sem travar a tela
Hoje só nasce dungeon na ilha de casa, ao abrir, atrás da tela de carregar. Na Terra Grande a conta leva de 2 a 8 segundos no Mac, e no celular passaria do tempo da viagem de barco.
Ler: CONTRATOS §Alvenaria, Lote e Masmorras, §Ilhas, §PlantaDesenhada.
Teste: `tests/test_nasce_na_ilha.gd`, `tests/rodar_testes.gd`
Pode mexer: `docs/CONTRATOS.md`, `scripts/mundo/terra_de_ilha.gd`, `scripts/mundo/lote.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/arquipelago.gd`, `scripts/sistemas/berco.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/nucleo/principal.gd`
Fazer:
- A dungeon diz em `data/masmorras.json` em que ilha nasce, perto de quê, em que bioma e com que escada.
- Quem levanta a ilha, fora da linha principal, acha o lugar e já põe a pedra: a ilha chega com a dungeon de pé.
- O lugar se procura antes, uns segundos depois de abrir a partida, em segundo plano, e vai pro save. Quem sair de barco no meio da conta fica com a ilha que ela estava fazendo.
- Na partida antiga também. Se alguém já tem coisa na ilha, ela nasce ao abrir e não encosta em nada dele.
- Duas na mesma ilha não se encostam. A que não cabe é tentada em duas partidas abertas e desiste.
Pronto quando: os testes passam, e a mina continua nascendo onde nascia.
Não fazer: pôr no jogo uma dungeon de verdade; as de prova não nascem.

## W34 A planta que cresce: a raiz desvia da caverna
O mapa da dungeon da mata foi aprovado pelo dono com a planta crescendo de um jeito em cada ilha. Planta fixa de 90 m não coube embaixo do terreiro em nenhuma de 12.
Ler: CONTRATOS §PlantaDesenhada, §Alvenaria, Lote e Masmorras.
Teste: `tests/test_raizame.gd`, `tests/confere_planta.gd`, `tests/rodar_testes.gd`
Pode mexer: `data/salas.json`, `data/masmorras.json`, `data/saque.json`, `docs/CONTRATOS.md`, `scripts/mundo/raizame.gd`, `scripts/mundo/gomo.gd`, `scripts/mundo/caracol.gd`, `scripts/mundo/lote.gd`, `scripts/mundo/planta.gd`, `scripts/mundo/planta_desenhada.gd`, `scripts/mundo/alvenaria.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`
Fazer:
- O tronco procura um chão plano perto do terreiro da mata, com rocha inteira pro salão em volta dele e pro ninho do lado. Cada raiz sai do salão peça por peça, e só vai por onde não tem caverna, nem outra raiz, nem coisa de alguém.
- Três raízes abertas, cada uma com uma chave, e a funda, que pede as três e guarda a mestra. Ninguém pula nenhuma.
- Se der, uma raiz passa por baixo da outra. Sempre tem ao menos um baú fora do caminho.
- Desce-se por dentro do tronco, numa escada que roda encostada na parede, com o meio aberto.
- A mesma ilha dá sempre a mesma planta, e ela vai inteira no save.
Pronto quando: os testes passam, e ela cabe em toda ilha de centenas, contando as do dono.
Não fazer: móvel, inimigo, chefe e a árvore em cima do chão. A dungeon continua fora do jogo.

## W35 A árvore oca: a cara da mata, a entrada e os enigmas
O dono viu o mapa ("dungeon legal hein") e pediu capricho: "mesmo sendo low poly [...] mais organico e mais bonitinho". Aqui raiz, teia e casulo seguem curva e afunilam, sem quina de caixote.
Ler: CONTRATOS §Raizame, §SalasVivas, §Selo, §Flechas.
Teste: `tests/test_arvore_oca.gd`, `tests/test_raizame.gd`, `tests/dungeon_de_teste.gd`, `tests/robo_de_dungeon.gd`, `tests/rodar_testes.gd`
Pode mexer: `data/salas.json`, `data/masmorras.json`, `docs/CONTRATOS.md`, `scripts/mundo/torno.gd`, `scripts/mundo/mata.gd`, `scripts/mundo/copa.gd`, `scripts/mundo/alvenaria.gd`, `scripts/mundo/chao_da_sala.gd`, `scripts/mundo/raizame.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/recheio_da_mata.gd`, `scripts/sistemas/forro_da_sala.gd`, `scripts/sistemas/teia_do_vao.gd`, `scripts/sistemas/cogumelo_da_ordem.gd`, `scripts/sistemas/ponte_de_casulo.gd`, `scripts/sistemas/no_do_fio.gd`, `scripts/sistemas/fio_que_sobe.gd`, `scripts/sistemas/entrada_da_arvore.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/berco.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/flechas.gd`
Fazer:
- Parede de terra forrada de raiz grossa, vão com arco de raiz, e cogumelo que ilumina.
- Em cima do chão, uma árvore enorme que se vê de longe, com porta no tronco. Desce-se por dentro dela.
- Teia que tapa o vão: lâmina corta, tocha queima e o fogo corre, e com qualquer coisa se rasga. Ninguém fica preso.
- Cinco cogumelos que piscam numa ordem, e a pessoa toca neles na mesma.
- Um buraco que atravessa a sala, com um casulo pendurado em cima: cortado ou queimado o nó, ou acertado de flecha, ele cai e vira ponte. Quem cai no buraco volta por uma rampa.
- O fio que sobe do poço da chave mestra pro salão: o atalho.
Pronto quando: os testes passam, com o robô jogando a árvore inteira até a porta grande, e nas fotos nada parece caixote.
Não fazer: a Aranha-rainha, os prêmios, a quest. A dungeon continua fora do jogo.

## W36 O corpo da Aranha-rainha
O dono pediu modelo mais orgânico e animação mais complexa, e o dragão é a régua. Aqui só o corpo e o movimento: a luta é a W37.
Ler: CONTRATOS §Esqueleto, §Dragao, §Aranha.
Teste: `tests/test_corpo_de_rainha.gd`
Pode mexer: `referencia/modelos/pele_de_tubos.py`, `referencia/modelos/aranha_rainha.py`, `assets/modelos/aranha_rainha.glb`, `assets/modelos/aranha_rainha.glb.import`, `scripts/sistemas/pose_de_rainha.gd`, `scripts/sistemas/corpo_de_rainha.gd`, `docs/CONTRATOS.md`
Fazer:
- Uma pele só, dobrada no nosso shader. Mãe das outras: roxa, de meia laranja, com coroa e gola de pelo claro, e uma marca laranja na barriga que só se vê com ela de costas.
- Oito pernas de três gomos. Cada pé fica onde pisou, no chão ou no fio, e sai em onda, nunca com o vizinho no ar.
- Pendurada, a barriga vai pros fios: de baixo só se vê o casco. Ela cai de costas, se debate, fecha as pernas, embala e se vira.
- Barriga que respira e balança, olhos que acompanham, presas e palpos que mexem, o corpo que se recolhe antes do bote.
Pronto quando: os testes passam, e no vídeo do ninho ela anda, pendura e cai sem pé escorregando nem perna no chão.
Não fazer: a luta, a teia, o prêmio.

## W37 A luta com a Aranha-rainha
O chefe da árvore oca. O dono pediu ponto fraco que use o lugar (D26, D27); a coordenadora aprovou o desenho da luta. O gesto é o do enigma do casulo: cortar o que segura.
Ler: CONTRATOS §Selo e PontoFraco, §Ataque, §Dragao, §CorpoDeRainha, §A árvore oca por dentro.
Teste: `tests/test_rainha.gd`, `tests/ninho_da_rainha.gd`, `tests/test_frio.gd`
Pode mexer: `data/salas.json`, `data/masmorras.json`, `docs/CONTRATOS.md`, `referencia/sons/gerar.py`, `assets/sons/aranha_rainha_1.wav`, `assets/sons/aranha_rainha_1.wav.import`, `assets/sons/aranha_rainha_2.wav`, `assets/sons/aranha_rainha_2.wav.import`, `assets/sons/rainha_chia_1.wav`, `assets/sons/rainha_chia_1.wav.import`, `assets/sons/rainha_cospe_1.wav`, `assets/sons/rainha_cospe_1.wav.import`, `assets/sons/rainha_cai_1.wav`, `assets/sons/rainha_cai_1.wav.import`, `assets/sons/rainha_passo_1.wav`, `assets/sons/rainha_passo_1.wav.import`, `assets/sons/rainha_morre_1.wav`, `assets/sons/rainha_morre_1.wav.import`, `assets/sons/teia_arrebenta_1.wav`, `assets/sons/teia_arrebenta_1.wav.import`, `assets/sons/teia_gruda_1.wav`, `assets/sons/teia_gruda_1.wav.import`, `scripts/mundo/mata.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/rainha.gd`, `scripts/sistemas/teia_da_rainha.gd`, `scripts/sistemas/amarra_da_rainha.gd`, `scripts/sistemas/ovo_da_rainha.gd`, `scripts/sistemas/cuspe_de_teia.gd`, `scripts/sistemas/queda_da_rainha.gd`, `scripts/sistemas/ponto_da_barriga.gd`, `scripts/sistemas/ponto_fraco.gd`, `scripts/sistemas/pose_de_rainha.gd`, `scripts/sistemas/corpo_de_rainha.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/flechas.gd`, `scripts/sistemas/aranha.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/sons.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/rolamento.gd`, `scripts/jogador/teia_no_pe.gd`
Fazer:
- Ela mora de barriga pra teia, presa por três cabos que descem até tocos de raiz. No casco dela golpe nenhum entra.
- O cabo se corta no toco (lâmina, tocha, ou a mão no dobro do tempo), com flecha no nó que brilha, ou fazendo ela mergulhar em cima do toco. Sem nenhum, ela cai de costas e a barriga abre uns 5 segundos.
- Todo golpe avisa: mergulho, cuspe que prende o pé, bote e varrida. Na escada ela não pula, cospe.
- Da metade da vida em diante são quatro cabos, e cada casulo que ninguém quebrou solta uma aranhinha de um golpe, no máximo três vivas.
- Depois da queda ela sobe e tece em outros tocos. Nunca falta o que cortar.
Pronto quando: os testes passam, e um robô vence de espada, de arco, de tocha, e só chamando o mergulho, sem que ficar parado ou longe vença de graça.
Não fazer: o prêmio, o altar e o invocador dela; pôr a dungeon no jogo.

## W38 O que a Aranha-rainha deixa: o arco que enrola e o fio que puxa
Arma única que combina com o lugar, garantida só no baú do chefe (D22, D23), e drop raro que muda como se explora (D27, D68).
Ler: CONTRATOS §Flechas, §Arco, §Modelo de arma e ferramenta, §Animal.
Teste: `tests/test_premios_da_rainha.gd`
Pode mexer: `data/itens.json`, `data/saque.json`, `docs/CONTRATOS.md`, `referencia/modelos/arco_da_rainha.json`, `referencia/modelos/arco_da_rainha_puxado.json`, `referencia/modelos/fio_da_rainha.json`, `referencia/modelos/seda_da_rainha.json`, `referencia/modelos/isca_da_rainha.json`, `assets/modelos/arco_da_rainha.glb`, `assets/modelos/arco_da_rainha.glb.import`, `assets/modelos/arco_da_rainha_puxado.glb`, `assets/modelos/arco_da_rainha_puxado.glb.import`, `assets/modelos/fio_da_rainha.glb`, `assets/modelos/fio_da_rainha.glb.import`, `assets/modelos/seda_da_rainha.glb`, `assets/modelos/seda_da_rainha.glb.import`, `assets/modelos/isca_da_rainha.glb`, `assets/modelos/isca_da_rainha.glb.import`, `assets/icones/arco_da_rainha.png`, `assets/icones/arco_da_rainha.png.import`, `assets/icones/fio_da_rainha.png`, `assets/icones/fio_da_rainha.png.import`, `assets/icones/seda_da_rainha.png`, `assets/icones/seda_da_rainha.png.import`, `assets/icones/isca_da_rainha.png`, `assets/icones/isca_da_rainha.png.import`, `scripts/mundo/mata.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/morcego.gd`, `scripts/sistemas/golem.gd`, `scripts/sistemas/flecha.gd`, `scripts/sistemas/flechas.gd`, `scripts/jogador/arco.gd`, `scripts/jogador/corda.gd`, `scripts/jogador/pose_de_arco.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/puxao.gd`, `scripts/jogador/jogador.gd`, `scripts/itens/ficha.gd`, `scripts/ui/toque.gd`
Fazer:
- Arco da rainha: puxado da metade em diante, a flecha enrola o bicho em teia por uns 2,6 s. Preso, não anda nem bate, e quem voa cai. Chefe rasga na hora, e quem saiu da teia não é preso de novo em seguida.
- Fio da rainha: atira um gancho de teia até 15 m e puxa a pessoa pra lá. Na beira, sobe nela; segurando, fica pendurada. Gasta fôlego.
- O fio não fura nada: nem pedra, nem grade, nem porta, nem selo.
Pronto quando: os testes passam, nos quatro jeitos de jogar, com foto dos dois na mão.
Não fazer: o altar e a receita da isca (é a W39).

## W39 A árvore oca com gente dentro, e o motivo pra voltar
Ler: CONTRATOS §SalasVivas, §AltarDoChefe, §Aranha, §Raizame.
Teste: `tests/test_arvore_viva.gd`, `tests/test_paridade.gd`
Pode mexer: `data/masmorras.json`, `data/receitas.json`, `docs/CONTRATOS.md`, `scripts/mundo/planta_desenhada.gd`, `scripts/mundo/ferragem.gd`, `scripts/sistemas/moradores.gd`, `scripts/sistemas/porta_de_masmorra.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/aranha.gd`
Fazer:
- Cada peça com o seu bando: morcego na sala dos morcegos, aranhinha no berçário, golem no poço. Uma aranha sim, outra não, espera no teto.
- A porta dos três fechos acende um por chave que a pessoa já tem.
- Três dias depois, os inimigos voltam e deixam seda. Com ela se faz a isca, que chama a rainha de novo no altar. O raro dela é o fio.
Pronto quando: os testes passam, com o robô jogando a árvore até a porta grande.
Não fazer: pôr no jogo, quest e dica (é a W40).

## W40 A árvore oca no jogo
Ler: CONTRATOS §Raizame, §Alvenaria, Lote, Masmorra e Masmorras, §Caminhos e Progressao.
Teste: `tests/test_arvore_no_jogo.gd`, `tests/test_nasce_na_ilha.gd`
Pode mexer: `data/masmorras.json`, `data/objetivos.json`, `docs/CONTRATOS.md`, `tools/icones_da_arvore.gd`, `assets/icones/ui_arvore.png`, `assets/icones/ui_arvore.png.import`, `assets/icones/ui_rainha.png`, `assets/icones/ui_rainha.png.import`, `assets/icones/ui_fechos.png`, `assets/icones/ui_fechos.png.import`, `scripts/sistemas/berco.gd`, `scripts/mundo/raizame.gd`, `scripts/ui/dicas.gd`
Fazer:
- Ela nasce sozinha na mata da Terra Grande, uma vez por partida, também na antiga e em ilha já visitada. Nunca em cima de ruína: a porta fica sempre livre.
- As quatro quests (achar, abrir a porta grande, vencer a rainha, e vencer de novo) entram depois, com a aba Dungeons: na Exploração não cabem sem arrastar. Aqui ficam os ícones delas, e o `Berco.dizer`, que troca `{arvore_oca}` pelo lado.
- Na Terra Grande, com arma na mão, a dica diz pra que lado ela está.
Pronto quando: os testes passam, ela cabe em centenas de ilhas e na do dono, e a partida dele abre com tudo que tinha.
Não fazer: mexer na mina e na geleira.

## W41 A árvore oca em qualquer terreno: a soleira, e a raiz que passa embaixo do mar
Dois defeitos achados abrindo partida de verdade e com o robô que joga a visita. O chão em volta do tronco pode ser um bloco mais alto que o piso dele, e sobra terra no vão da porta. E numa sala que passa embaixo do mar a pessoa boiava, cansava e se afogava no seco.
Ler: CONTRATOS §Raizame, §Alvenaria, Lote, Masmorra e Masmorras; o parágrafo do `Nado`.
Teste: `tests/test_arvore_no_jogo.gd`, `tests/test_cai_no_mar.gd`
Pode mexer: `scripts/sistemas/masmorra.gd`, `scripts/mundo/mundo.gd`, `docs/CONTRATOS.md`
Fazer:
- No vão da porta e até onde se fica de pé lá fora (`Caracol.PORTA`), a terra acima do piso sai junto com a pedra da dungeon.
- Se o morro continua subindo dali em diante, o corte sobe com ele, um degrau por bloco: nunca sobra parede na frente da porta.
- `Mundo.mar_aberto(p)` só vale se de p até a tona for tudo água.
Pronto quando: os testes passam, nas 240 ilhas se entra a pé sem degrau no vão, e o robô joga a visita na ilha 12345, que tem raiz embaixo do mar.
Não fazer: mexer no lugar em que ela nasce, nem no mar de verdade.

## W42 A árvore de cima some pra quem está no fundo
Medido na Leve: no salão das raízes, a sala mais pesada, a árvore lá de cima custava 50 dos 287 mil triângulos do quadro, com 24 m de rocha no meio.
Ler: CONTRATOS §SalasVivas, §Raizame.
Teste: `tests/test_arvore_viva.gd`
Pode mexer: `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/entrada_da_arvore.gd`
Fazer:
- Com todo mundo nas salas de baixo, a `EntradaDaArvore` não se desenha. No tronco, no caminho entre as salas e lá fora, sim.
Pronto quando: o teste passa, e a conta de triângulos do salão cai.
Não fazer: mudar o desenho da árvore.

## W43 A mata de cima não se desenha pra quem está no fundo
Contado na Leve, sala por sala: nas salas de baixo, mais da metade dos triângulos era a mata da superfície e a sombra dela, com 20 m de rocha no meio. A pior dava 263 mil; as da mina ficam entre 58 e 99.
Ler: CONTRATOS §SalasVivas, §Raizame, §Alvenaria, Lote, Masmorra e Masmorras.
Teste: `tests/test_arvore_no_jogo.gd`, `tests/test_arvore_viva.gd`
Pode mexer: `scripts/nucleo/principal.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/entrada_da_arvore.gd`, `scripts/sistemas/recheio_da_mata.gd`, `docs/CONTRATOS.md`
Fazer:
- Com todo mundo nas salas de baixo (ou no vão entre duas delas), árvore, pedra, mato e horizonte não se desenham, nem a árvore oca de cima. No tronco, sim: pela porta se vê a copa vizinha.
- O chão de cima fica sempre: o teto das salas é do mesmo desenho, e é ele que não deixa o sol entrar.
- Depois da vitória a pedra se solta: com um buraco na casca, volta tudo.
- A raiz que forra uma sala só se desenha pra quem está nela ou numa vizinha.
Pronto quando: os testes passam, a pior sala de baixo fica perto de 150 mil ou menos, e a foto de cada sala é a mesma de antes.
Não fazer: simplificar modelo, mexer na forma das salas ou na luta.

## W44 As quests da árvore oca, na aba Dungeons
Ler: CONTRATOS §Caminhos e Progressao.
Teste: `tests/test_arvore_no_jogo.gd`
Pode mexer: `data/objetivos.json`
Fazer:
- Achar e descer, abrir a porta grande, vencer a rainha, e vencer de novo pelo altar. A primeira pede `entrada`; cada uma das outras, a anterior.
Pronto quando: os testes passam, com a aba inteira na tela sem arrastar, no PC e no celular.
Não fazer: mexer em abas nem nas quests da mina e da geleira.

## W45 A câmera de trás não fica atrás da raiz, nem dentro do teto
Medido com a câmera do jogo, na borda de cada sala da árvore: a raiz da parede tapava mais de um quarto da tela em 47% dos olhares. E em lugar de teto baixo, em qualquer caverna, a lente entrava na pedra e se via céu.
Ler: CONTRATOS §Raizame, §Alvenaria, Lote, Masmorra e Masmorras.
Teste: `tests/test_camera.gd`
Pode mexer: `scripts/jogador/camera_rig.gd`, `scripts/mundo/malha.gd`, `scripts/mundo/molde.gd`, `scripts/mundo/mata.gd`, `scripts/mundo/mapa_da_luz.gd`, `scripts/mundo/modelo.gdshader`, `scripts/mundo/modelo_leve.gdshader`, `scripts/nucleo/pintura.gd`, `scripts/sistemas/forro_da_sala.gd`, `scripts/sistemas/recheio_da_mata.gd`, `scripts/sistemas/teia_da_rainha.gd`, `scripts/sistemas/selo.gd`, `scripts/sistemas/salas_vivas.gd`, `docs/CONTRATOS.md`
Fazer:
- Em 3ª pessoa, raiz de parede, moldura de porta e cabo da teia não se desenham entre a lente e quem joga. Nas outras visões, nada muda.
- Com teto baixo a lente, que fica acima do ponto que ela segue, desce em vez de entrar na pedra. O recuo não muda por causa do teto.
- A câmera chega perto na hora, e volta pro lugar com calma, em meio segundo: não vai e volta a cada viga.
- Os avisos do selo falam o nome da dungeon, e não "ruína" nem "pedra".
Pronto quando: os testes passam, a raiz tapa mais de um quarto da tela em menos de 5% dos olhares, e em 1ª pessoa a foto de cada sala é a mesma. Andando a céu aberto, no barco, em casa com telhado, na caverna, na mina e na árvore, os solavancos não aumentam em lugar nenhum.
Não fazer: mudar o recuo de quem está longe de parede e de teto.

## W46 Sai a visão de cima
Pedido do dono, em 27/12/2026: "Vamos remover a visão de cima". O botão de trocar a visão passa a alternar entre a 1ª e a 3ª pessoa. Primeira de duas passadas: aqui sai o modo e quem pergunta por ele; o que ficar sem ninguém chamar sai na W47.
Ler: CONTRATOS §CameraRig.
Teste: `tests/test_camera.gd`
Pode mexer: `scripts/jogador/camera_rig.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/arco.gd`, `scripts/jogador/escudo.gd`, `scripts/jogador/golpe.gd`, `scripts/nucleo/controle.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/morcego.gd`, `scripts/sistemas/casario.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/ui/barra.gd`, `scripts/ui/desenho_mapa.gd`, `scripts/ui/mira_do_arco.gd`, `scripts/ui/dicas.gd`, `scripts/ui/toque.gd`, `README.md`, `docs/CONTRATOS.md`, `docs/ROADMAP.md`
Fazer:
- `CameraRig.Modo` fica com `PRIMEIRA` e `TERCEIRA`. Sai tudo que só perguntava pela terceira opção: o cursor solto jogando, o zoom e a lente próprios, o giro por analógico e direcional, a mira no cursor, o escudo e o golpe sem câmera, o teto da casa e o da dungeon.
- Partida gravada na visão de cima (`"camera": 2`) abre em 3ª pessoa, com a inclinação de quem acaba de entrar nela. 0 e 1 continuam valendo o mesmo.
- Textos: a dica da visão, o README (tecla V), CONTRATOS e ROADMAP.
Pronto quando: os testes passam, e nos quatro jeitos de jogar o botão alterna as duas.
Não fazer: mudar o recuo, a lente que desce nem a raiz que some da 3ª pessoa (W45).

## W47 Sai o que só existia pra visão de cima
Segunda passada da W46: o corte da casa e da dungeon e a ação "Girar" ficaram sem ninguém chamar. Em 1ª e 3ª pessoa nada muda.
Ler: CONTRATOS §Teclas e §Mira.
Teste: `tests/test_inputmap.gd`
Pode mexer: `project.godot`, `scripts/nucleo/comandos.gd`, `scripts/ui/toque.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/mundo.gd`, `scripts/jogador/mira.gd`, `scripts/sistemas/flechas.gd`, `scripts/sistemas/masmorra.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/entrada_da_arvore.gd`
Fazer:
- Sai a ação `girar` ("Girar, na visão de cima"). `girar_peca` e o botão de girar do celular ficam.
- Sai o corte: `VisaoMundo.cortar`, `Mundo.corte`, `Mira.teto` e `Mira.inteiro`, `Masmorra.corte_em`, e as constantes que só eles usavam.
Pronto quando: os testes passam, e a mira e a flecha batem nos mesmos lugares que antes, em casa, na mina, na árvore e na geleira.
Não fazer: mudar o que a mira acerta, a câmera ou o desenho do chão.

## W48 O boneco não tapa a tela
Em 3ª pessoa, com a câmera encostada numa parede, a cabeça e as costas do boneco viravam um bloco enorme e escuro na frente de tudo.
Ler: CONTRATOS §CameraRig.
Teste: `tests/test_camera.gd`
Pode mexer: `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `docs/CONTRATOS.md`
Fazer:
- Com a lente perto demais do corpo, o boneco some da câmera e a sombra fica. Arma, escudo, elmo, mochila e lampião somem junto; a luz do lampião continua.
- Volta sem piscar: a distância de voltar é maior que a de sumir.
Pronto quando: o teste passa, e na borda do ninho da rainha e do ninho do dragão nenhum olhar tem o boneco tapando um quarto da tela.
Não fazer: mudar o recuo, a 1ª pessoa, o retrato da mochila nem o desenho do boneco.
