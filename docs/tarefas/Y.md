# Y – A ilha do cânion

Pedido do dono em 27/12/2026, na noite das novidades: "biomas novos [...] coisas tipo as ravinas do minecraft, enfim, da um grau ai". Das ideias, a mais votada foi a do cânion: terra vermelha em faixas, mesas de topo reto, um arco furado, e um cânion fundo com uma ponte de corda. Quem já joga também ganha a ilha, e nada do que é de alguém muda de lugar.

## Y1 A ilha aparece: a forma, a areia e a terra vermelha
Ler: CONTRATOS §Blocos, da §Trecho à §Barco, §Terreno.
Teste: `tests/test_canion.gd`, `tests/test_c1_blocos.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/mundo/canion.gd`, `scripts/mundo/canion.gd.uid`, `tests/test_canion.gd.uid`, `scripts/mundo/ilha.gd`, `scripts/mundo/ilhas.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/horizonte.gd`, `scripts/mundo/terreno.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/amostra.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/nucleo/Salvar.gd`, `scripts/sistemas/clima.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/sombra.gd`, `data/itens.json`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `assets/icones/areia.png`, `assets/icones/areia.png.import`, `assets/icones/terra_vermelha.png`, `assets/icones/terra_vermelha.png.import`, `docs/CONTRATOS.md`
Fazer:
- A ilha no canto do mundo oposto ao da Terra Grande, com o cânion virado pra casa. As outras três não saem do lugar.
- Três mesas de topo reto em alturas diferentes, uma com o arco furado; pedras finas de chapéu; praia de areia em rampa; o mar entrando no cânion até uma praia de dentro, e o resto dele seco até o outro lado. Da praia se sobe a pé na mesa mais alta.
- Areia e terra vermelha se pegam e se põem. A terra vermelha muda de cor com a altura, em faixas: a parede que a pessoa levanta com ela também sai em faixas.
- De longe, a silhueta é dela mesma: topo reto, parede em pé, faixas e o arco vazado.
- Partida antiga: ela entra se não tem nada de ninguém no quadrado dela. Se tem, ali continua mar, e o jogo olha de novo na próxima vez que abrir. Depois que entrou, não sai mais.
Pronto quando: os testes passam, e ela é bonita do barco, de cima da mesa e do fundo do cânion, no PC e na pintura do celular.
Não fazer: regra de calor, planta, ponte, baú e bicho novo (são as próximas).

## Y2 A ponte de corda, o que nasce lá, e o vento
Ler: CONTRATOS §Blocos, §Formas, §Ilhas, §Sons.
Teste: `tests/test_ponte_de_corda.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/mundo/ponte_de_corda.gd`, `scripts/mundo/canion.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/horizonte.gd`, `scripts/nucleo/principal.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/clima.gd`, `scripts/sistemas/moitas.gd`, `scripts/sistemas/sons.gd`, `data/itens.json`, `referencia/sons/gerar.py`, `referencia/modelos/agave.json`, `referencia/modelos/arbusto_seco.json`, `referencia/modelos/cacto.json`, `referencia/modelos/cacto_2.json`, `referencia/modelos/cacto_bola.json`, `referencia/modelos/figo_cacto.json`, `referencia/modelos/palmeira.json`, `referencia/modelos/pedra_vermelha.json`, `referencia/modelos/pedra_vermelha_2.json`, `assets/modelos/agave.glb`, `assets/modelos/agave.glb.import`, `assets/modelos/arbusto_seco.glb`, `assets/modelos/arbusto_seco.glb.import`, `assets/modelos/cacto.glb`, `assets/modelos/cacto.glb.import`, `assets/modelos/cacto_2.glb`, `assets/modelos/cacto_2.glb.import`, `assets/modelos/cacto_bola.glb`, `assets/modelos/cacto_bola.glb.import`, `assets/modelos/figo_cacto.glb`, `assets/modelos/figo_cacto.glb.import`, `assets/modelos/palmeira.glb`, `assets/modelos/palmeira.glb.import`, `assets/modelos/pedra_vermelha.glb`, `assets/modelos/pedra_vermelha.glb.import`, `assets/modelos/pedra_vermelha_2.glb`, `assets/modelos/pedra_vermelha_2.glb.import`, `assets/icones/figo_cacto.png`, `assets/icones/figo_cacto.png.import`, `assets/sons/canion.ogg`, `assets/sons/canion.ogg.import`, `assets/sons/range_corda_1.wav`, `assets/sons/range_corda_1.wav.import`, `assets/sons/range_corda_2.wav`, `assets/sons/range_corda_2.wav.import`, `assets/sons/range_corda_3.wav`, `assets/sons/range_corda_3.wav.import`, `assets/sons/passo_areia_1.wav`, `assets/sons/passo_areia_1.wav.import`, `assets/sons/passo_areia_2.wav`, `assets/sons/passo_areia_2.wav.import`, `assets/sons/passo_areia_3.wav`, `assets/sons/passo_areia_3.wav.import`, `docs/CONTRATOS.md`
Fazer:
- Ponte de corda da varanda da mesa alta até a outra mesa, por cima do cânion: tem barriga, balança com o vento e com quem passa, range, e ninguém quebra.
- Palmeira na praia de dentro e em grupos na de fora; cacto de braço, cacto redondo com flor, agave, arbusto seco e pedra vermelha em cima. Pouca coisa, bem espalhada, e nunca no caminho.
- O cacto dá figo-da-índia, que enche mais que fruta. O agave dá fibra, que vale cipó.
- Ar quente e parado de cor, poeira que o vento leva, moita seca que passa rolando, e um vento que assobia mais no fundo do cânion do que em cima.
- O chão embaixo do arco recebe a luz do dia.
Pronto quando: os testes passam, e a travessia é bonita e dá um friozinho, no PC e na pintura do celular.
Não fazer: calor que machuca, baú, bicho e quest (são a próxima).

## Y3 O que se acha lá: a aldeia no paredão, a turquesa e as quests
Ler: CONTRATOS §Blocos, §Ilhas, §Caminhos e Progressao.
Teste: `tests/test_aldeia.gd`, `tests/test_c1_blocos.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/mundo/aldeia_do_paredao.gd`, `scripts/mundo/canion.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/ilhas.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/ponte_de_corda.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/amostra.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/caminhos.gd`, `scripts/sistemas/berco.gd`, `scripts/sistemas/clima.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `tools/icones_da_arvore.gd`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `referencia/modelos/turquesa.json`, `referencia/modelos/veio_turquesa.json`, `referencia/modelos/pote.json`, `assets/modelos/turquesa.glb`, `assets/modelos/turquesa.glb.import`, `assets/modelos/veio_turquesa.glb`, `assets/modelos/veio_turquesa.glb.import`, `assets/modelos/pote.glb`, `assets/modelos/pote.glb.import`, `assets/icones/turquesa.png`, `assets/icones/turquesa.png.import`, `assets/icones/azulejo.png`, `assets/icones/azulejo.png.import`, `assets/icones/ui_canion.png`, `assets/icones/ui_canion.png.import`, `docs/CONTRATOS.md`
Fazer:
- Uma gruta grande no paredão do leito seco, com três casas de barro claro, potes e uma fogueira apagada. Pote se quebra e dá semente.
- Três baús: na casa do meio, na mesa do outro lado da ponte (no círculo de barro) e no alto do arco, onde só chega quem der um jeito de subir.
- Turquesa: uns 15 veios por ilha, no pé dos paredões, só lá. Pede picareta de pedra. Com areia, na mesa de pedreiro, vira azulejo: um bloco de parede e de chão em que o desenho se completa com os vizinhos.
- De cima da mesa alta o mapa se abre em volta, como no Farol. De noite tem lobo, poucos.
- Duas quests na Exploração, depois da do Farol: chegar e atravessar a ponte; achar turquesa e fazer azulejo. Na partida em que a ilha não coube, elas não aparecem.
Pronto quando: os testes passam, a aba da Exploração continua cabendo na tela, e a partida do dono abre com tudo que tinha.
Não fazer: bicho novo (é o M24), acessório (é o M23).

## Y4 Areia, terra vermelha e azulejo são cubo na mochila
O dono pediu que o bloco de terra tivesse a textura de bloco no inventário, e o J3 fez isso com terra, barro e pedra. Os três blocos do cânion nasceram antes dele, com desenho próprio, e do lado dos outros pareciam de outro jogo.
Ler: CONTRATOS §Formas (o parágrafo do `Bloquinho`).
Teste: `tests/test_bloquinho.gd`
Pode mexer: `scripts/mundo/bloquinho.gd`, `scripts/mundo/amostra.gd`, `assets/icones/areia.png`, `assets/icones/terra_vermelha.png`, `assets/icones/azulejo.png`, `docs/CONTRATOS.md`
Fazer:
- Os três são um `Bloquinho`: na mão, no chão, na mochila e no ícone, com o desenho do mundo. A terra vermelha mostra quatro das faixas dela.
Pronto quando: o teste passa, e os seis ícones parecem da mesma família.
Não fazer: mexer nos cubos de terra, barro e pedra.

## Y5 Dois prêmios pra quem procura: a ramada do mirante e a gruta do mar
Ler: CONTRATOS §Ilhas.
Teste: `tests/test_aldeia.gd`
Pode mexer: `scripts/mundo/segredos_do_canion.gd`, `scripts/mundo/ilha.gd`, `docs/CONTRATOS.md`
Fazer:
- No alto da mesa mais alta, uma ramada de esteio e viga: sombra pra descansar, um banco, uma mesa velha e um baú. É ali que o mapa se abre em volta.
- No braço de mar, uma boca no paredão que só se vê de dentro do barco. O barco entra. Lá no fundo, no escuro, uma praia pequena com cristal, turquesa e um baú.
Pronto quando: o teste passa, e em mais de cem ilhas se chega nos dois.
Não fazer: quest ou marca no mapa pra gruta: é segredo.

## Y6 O bosque de outono aparece: a ilha, as árvores e o cogumelo gigante
A segunda ilha nova da noite, pequena e sossegada. O cânion é seco, de pé e vermelho; esta é macia, redonda e dourada.
Ler: CONTRATOS §Formas, §Ilhas, §Pomar.
Teste: `tests/test_outono.gd`, `tests/test_canion.gd`, `tests/test_mudas.gd`
Pode mexer: `scripts/mundo/outono.gd`, `scripts/mundo/outono.gd.uid`, `scripts/mundo/cogumelo_gigante.gd`, `scripts/mundo/cogumelo_gigante.gd.uid`, `scripts/mundo/cogumelo_mola.gd`, `scripts/mundo/cogumelo_mola.gd.uid`, `scripts/mundo/folha_caindo.gdshader`, `scripts/mundo/folha_caindo.gdshader.uid`, `scripts/sistemas/folhas_caindo.gd`, `scripts/sistemas/folhas_caindo.gd.uid`, `tests/test_outono.gd.uid`, `scripts/mundo/ilha.gd`, `scripts/mundo/ilhas.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/horizonte.gd`, `scripts/mundo/terreno.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/pomar.gd`, `scripts/nucleo/principal.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/clima.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/visitas.gd`, `scripts/sistemas/bichinhos.gd`, `scripts/sistemas/berco.gd`, `data/itens.json`, `data/objetivos.json`, `tools/icones_da_arvore.gd`, `referencia/modelos/sem_miolo.py`, `referencia/modelos/arvore_outono.json`, `referencia/modelos/arvore_outono_2.json`, `referencia/modelos/bordo.json`, `referencia/modelos/bordo_2.json`, `referencia/modelos/muda_dourada.json`, `referencia/modelos/muda_bordo.json`, `assets/modelos/arvore_outono.glb`, `assets/modelos/arvore_outono.glb.import`, `assets/modelos/arvore_outono_2.glb`, `assets/modelos/arvore_outono_2.glb.import`, `assets/modelos/bordo.glb`, `assets/modelos/bordo.glb.import`, `assets/modelos/bordo_2.glb`, `assets/modelos/bordo_2.glb.import`, `assets/modelos/muda_dourada.glb`, `assets/modelos/muda_dourada.glb.import`, `assets/modelos/muda_bordo.glb`, `assets/modelos/muda_bordo.glb.import`, `assets/icones/muda_dourada.png`, `assets/icones/muda_dourada.png.import`, `assets/icones/muda_bordo.png`, `assets/icones/muda_bordo.png.import`, `assets/icones/ui_outono.png`, `assets/icones/ui_outono.png.import`, `docs/CONTRATOS.md`
Fazer:
- Uma ilha pequena num canto livre do mar, vizinha da Ilha do Farol. As outras não saem do lugar, e em partida antiga ela entra pela mesma regra do cânion.
- Morro baixo e manso, com uma clareira plana em cima. Da praia sai uma alameda, passa por um lago parado e sobe até ela.
- Copa alta e oval em tronco fino e claro: seis em dez douradas, o resto ferrugem e vinho, em manchas. Folha no chão, na água do lago e caindo devagar.
- No meio da clareira, um cogumelo de chapéu achatado com o dobro da altura das árvores. Em volta dele, cinco cogumelos que quicam quem pisa, um mais alto que o outro: é por eles que se sobe no chapéu, onde tem um baú e o mapa se abre em volta. Ninguém quebra nenhum deles.
- Cortar uma árvore de lá dá a muda dela, dourada ou de bordo: planta-se em casa, e o outono vai junto.
- Uma quest, na aba Ilhas, depois da do Farol: chegar e subir no chapéu.
Pronto quando: os testes passam, e ela é bonita do barco, de dentro da mata, do alto do chapéu e de cima, no PC e na pintura do celular; o pior lugar dela não pesa mais que o pior do cânion.
Não fazer: bicho novo, dungeon, bloco novo.

## Y7 O som do bosque de outono
Ler: CONTRATOS §Sons.
Teste: `tests/test_outono.gd`, `tests/test_som_de_tudo.gd`
Pode mexer: `referencia/sons/gerar.py`, `scripts/sistemas/sons.gd`, `assets/sons/outono.ogg`, `assets/sons/outono.ogg.import`, `assets/sons/passo_folha_1.wav`, `assets/sons/passo_folha_1.wav.import`, `assets/sons/passo_folha_2.wav`, `assets/sons/passo_folha_2.wav.import`, `assets/sons/passo_folha_3.wav`, `assets/sons/passo_folha_3.wav.import`
Fazer:
- Um vento manso na copa, em ondas, com folha seca correndo e um passarinho longe. Só na ilha e no lago dela, mais baixo que o vento do cânion.
- O pé na grama de lá estala como folha seca. Em cima do chapéu, na areia e na pedra, continua como era.
Pronto quando: os testes passam.
Não fazer: música.
