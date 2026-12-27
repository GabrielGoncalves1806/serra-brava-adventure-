# H: os bichos de corpo inteiro (M19)
O bicho deixa de ser peça que gira e vira uma pele só, com juntas de verdade: a pata planta no chão, a espinha dobra, o rabo atrasa. Continua low poly, facetado e com as cores de hoje. Nada da luta muda.

## H1 O esqueleto aceita os ossos prontos, e diz onde uma reta encosta na pele
Quem anda de quatro já faz a conta de cada osso contado do pé do bicho; mandar giro por giro seria fazer de novo.
Ler: CONTRATOS §Esqueleto.
Teste: `tests/test_ossos_prontos.gd`, `tests/test_esqueleto.gd`
Pode mexer: `scripts/mundo/esqueleto.gd`, `docs/CONTRATOS.md`, `tests/test_ossos_prontos.gd.uid`
Fazer:
- `vestir_pronto(ossos)`: a pele recebe os ossos já calculados e sai igual à do `vestir()`. O que está preso num osso vai junto, e `agora` responde com o que veio.
- `encostar(de, dir)`: onde uma reta bate na pele como ela está dobrada agora, e em que osso. É pra flecha cravar no lugar certo e ir junto.
Pronto quando: os testes passam, e o do dragão também, sem mudança.
Não fazer: mudar o que o dragão usa.

## H2 O lobo novo, no jogo
Ele viu o piloto ao lado do lobo de hoje e disse "Aprovado, segue assim" (D118).
Ler: CONTRATOS §Animal e Fauna, §Esqueleto, §Ataque, §Atencao.
Teste: `tests/test_quadrupede.gd`
Pode mexer: `assets/modelos/lobo.glb`, `referencia/modelos/lobo.json`, `referencia/modelos/lobo.py`, `referencia/modelos/pele.py`, `scripts/sistemas/quadrupede.gd`, `scripts/sistemas/quadrupede.gd.uid`, `scripts/sistemas/corpo_de_lobo.gd`, `scripts/sistemas/corpo_de_lobo.gd.uid`, `scripts/sistemas/animal.gd`, `scripts/sistemas/bicho_caindo.gd`, `scripts/sistemas/olhos_no_escuro.gd`, `scripts/sistemas/flechas.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`, `tests/test_quadrupede.gd.uid`, `scripts/mundo/esqueleto.gd`
Fazer:
- O corpo novo no lugar do de peças: passo, trote e galope, e as poses de sempre com vida nova. A pata no chão não escorrega, nem em ladeira de bloco, meio bloco e escada.
- De perto, a pose é feita todo quadro; de longe, a cada 2 ou 3; fora da vista, nada.
- A flecha crava na pele, no osso em que bateu, e vai com ele.
- O aviso do bote se distingue da ameaça de longe, na tela do celular.
- `Quadrupede` serve pros outros da família: as medidas saem dos ossos, e cada bicho traz só o jeito e as poses.
Pronto quando: os testes passam, com os de luta, atenção, matilha, flecha e desmaio sem mudança; a partida dele abre igual.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, ícone ou som.

## H3 O javali, o cervo e o coelho, no mesmo jeito
Da mesma família do lobo: o andar é o mesmo, com as medidas de cada um.
Ler: CONTRATOS §Quadrupede, §Esqueleto.
Teste: `tests/test_familia.gd`, `tests/test_quadrupede.gd`
Pode mexer: `assets/modelos/javali.glb`, `assets/modelos/cervo.glb`, `assets/modelos/coelho.glb`, `referencia/modelos/javali.json`, `referencia/modelos/cervo.json`, `referencia/modelos/coelho.json`, `referencia/modelos/javali.py`, `referencia/modelos/cervo.py`, `referencia/modelos/coelho.py`, `referencia/modelos/pele.py`, `scripts/sistemas/quadrupede.gd`, `scripts/sistemas/corpo_de_javali.gd`, `scripts/sistemas/corpo_de_cervo.gd`, `scripts/sistemas/corpo_de_coelho.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/pose_de_bicho.gd`, `scripts/sistemas/pose_de_bicho.gd.uid`, `scripts/sistemas/ataque.gd`, `docs/CONTRATOS.md`
Fazer:
- Javali: corcova, cunha de cabeça, presa. Fuça a terra; na ameaça ergue a cabeça e bate o queixo; no aviso da chifrada enfia o focinho no chão e raspa a pata.
- Cervo: perna fina, galhada, garganta clara. Pasta com o focinho na grama, ergue a cabeça e escuta, e foge aos saltos de rabo branco em pé.
- Coelho: anda aos pulos, as duas de trás juntas; parado, senta de mão no peito.
- Quem não usa mais a pose de peças sai do código, se não sobrar ninguém nela.
Pronto quando: os testes passam, com os de luta, caça, atenção e flecha sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo, carne, pele ou som.

## H4 A mesma pose, com menos conta
No celular dele quem trabalha é o processador, e agora são quatro espécies assim.
Ler: CONTRATOS §Quadrupede, §Esqueleto.
Teste: `tests/test_pose_barata.gd`, `tests/test_quadrupede.gd`, `tests/test_familia.gd`, `tests/test_ossos_prontos.gd`, `tests/test_esqueleto.gd`
Pode mexer: `scripts/sistemas/quadrupede.gd`, `scripts/mundo/esqueleto.gd`, `scripts/sistemas/animal.gd`, `docs/CONTRATOS.md`
Fazer:
- Osso por número, e não por nome; a mistura dos passos só enquanto troca; a moldura de repouso guardada; canal que já chegou não custa.
- Parado e em paz, a mais de `POSE_CALMO` m da câmera, a pose é feita quadro sim, quadro não.
Pronto quando: os testes passam, e a pose sai a mesma de antes, osso por osso.
Não fazer: tirar osso, mudar pose ou passo.

## H5 O goblin de corpo inteiro, e o andar de duas pernas
O primeiro da família que anda em pé: depois dele vêm o ogro e o golem.
Ler: CONTRATOS §Quadrupede, §CorpoVivo e Bipede, §Goblin, §Esqueleto.
Teste: `tests/test_bipede.gd`, `tests/test_quadrupede.gd`, `tests/test_familia.gd`, `tests/test_goblin.gd`, `tests/test_flechado.gd`
Pode mexer: `assets/modelos/goblin.glb`, `referencia/modelos/goblin.json`, `referencia/modelos/goblin.py`, `scripts/sistemas/corpo_vivo.gd`, `scripts/sistemas/corpo_vivo.gd.uid`, `scripts/sistemas/quadrupede.gd`, `scripts/sistemas/bipede.gd`, `scripts/sistemas/bipede.gd.uid`, `scripts/sistemas/corpo_de_goblin.gd`, `scripts/sistemas/corpo_de_goblin.gd.uid`, `scripts/sistemas/corpo_de_javali.gd`, `scripts/sistemas/corpo_de_cervo.gd`, `scripts/sistemas/corpo_de_coelho.gd`, `scripts/sistemas/pose_de_goblin.gd`, `scripts/sistemas/pose_de_goblin.gd.uid`, `scripts/sistemas/goblin.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/bicho_caindo.gd`, `scripts/sistemas/flechas.gd`, `scripts/sistemas/tocas.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`, `tests/test_bipede.gd.uid`
Fazer:
- O que serve a quatro patas e a duas pernas vai pra `CorpoVivo`; lobo, javali, cervo e coelho saem iguais, osso por osso.
- `Bipede`: joelho, cotovelo, espinha que dobra aos poucos, a mão que alcança um ponto, o pulo com os dois pés. O pé no chão não escorrega.
- O goblin com as poses de sempre: em casa, provocando, com medo, a facada e a paulada, agora com as duas mãos no porrete. O olho pisca, a boca ri, a orelha e a barriga atrasam.
- Uma pele só: as duas armas, a panela e o topete estão nela, e só aparece o que é dele.
Pronto quando: os testes passam, com os do goblin, das tocas, das dungeons, do escudo e do dano sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, som, ícone ou comportamento.

## H6 A crina do javali acompanha o pescoço
Na ameaça, de cabeça erguida, o tufo da nuca ficava preso no ombro e boiava, com um vão embaixo.
Ler: CONTRATOS §Quadrupede.
Teste: `tests/test_familia.gd`, `tests/test_quadrupede.gd`, `tests/test_bipede.gd`
Pode mexer: `assets/modelos/javali.glb`, `referencia/modelos/javali.py`, `scripts/sistemas/corpo_de_javali.gd`
Fazer:
- Os dois tufos da frente vão com o pescoço, e a ponta deles fica dentro da pele.
- Na ameaça ele ergue um pouco menos a cabeça, e a orelha deita sem entrar na nuca.
Pronto quando: os testes passam, e a foto de perto, de lado e de trás, não mostra fresta em pose nenhuma.
Não fazer: mudar tempo, alcance ou as outras poses.

## H7 O ogro de corpo inteiro
O grandão da serra, e o guarda da ruína, que é o mesmo corpo com um olho na barriga.
Ler: CONTRATOS §CorpoVivo e Bipede, §Ogro, §Esqueleto.
Teste: `tests/test_corpo_de_ogro.gd`, `tests/test_ogro.gd`, `tests/test_covil.gd`, `tests/test_bipede.gd`
Pode mexer: `assets/modelos/ogro.glb`, `referencia/modelos/ogro.json`, `referencia/modelos/ogro.py`, `scripts/sistemas/corpo_de_ogro.gd`, `scripts/sistemas/corpo_de_ogro.gd.uid`, `scripts/sistemas/pose_de_ogro.gd`, `scripts/sistemas/pose_de_ogro.gd.uid`, `scripts/sistemas/ogro.gd`, `scripts/sistemas/queda_do_ogro.gd`, `scripts/sistemas/bipede.gd`, `scripts/sistemas/corpo_de_goblin.gd`, `scripts/sistemas/animal.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`, `tests/test_corpo_de_ogro.gd.uid`
Fazer:
- O mesmo ogro, de barriga cheia, com o pinheirinho, o coque com osso, a caveira e a presa quebrada, e as poses de sempre com vida nova: a boca urra, o pinheirinho verga e balança, o porrete vai nas duas mãos.
- O barulho do passo sai quando o pé bate.
- A queda: cambaleia, cai de joelhos e de cara, sem entrar na terra.
- O goblin e o ogro nascem já com a arma na mão.
Pronto quando: os testes passam, com os da luta, do covil e das ruínas sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, marca no chão, som ou comportamento.

## H8 Preso na teia, o bicho se debate
O Arco da rainha nasceu sem conhecer os corpos novos: enrolado, o cervo pastava e o coelho sentava.
Ler: CONTRATOS §Quadrupede, §CorpoVivo e Bipede.
Teste: `tests/test_teia_nos_corpos.gd`, `tests/test_premios_da_rainha.gd`, `tests/test_quadrupede.gd`, `tests/test_bipede.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/corpo_vivo.gd`, `scripts/sistemas/quadrupede.gd`, `scripts/sistemas/corpo_de_goblin.gd`, `docs/CONTRATOS.md`, `tests/test_teia_nos_corpos.gd.uid`
Fazer:
- Enquanto `enrolado`, a pose de quem tem pele inteira é `_enrolado`: encolhe dentro da teia, se contorce, orelha pra trás, e nenhum pé sai do lugar.
- Preso no meio do golpe ou no ar, e solto depois, o corpo passa de uma pose pra outra sem tranco.
Pronto quando: os testes passam, e na foto de cada um a teia está em volta do corpo.
Não fazer: mudar quanto tempo prende, em quem pega ou a malha da teia.

## H9 A pança do ogro
O corpo inteiro da H7 perdeu o que fazia ele simpático: a barriga redonda que pula pra frente e cai por cima do cinto.
Ler: CONTRATOS §Ogro, §CorpoVivo e Bipede.
Teste: `tests/test_corpo_de_ogro.gd`, `tests/test_ogro.gd`, `tests/test_covil.gd`
Pode mexer: `assets/modelos/ogro.glb`, `referencia/modelos/ogro.py`, `scripts/sistemas/corpo_de_ogro.gd`, `scripts/sistemas/ogro.gd`, `docs/CONTRATOS.md`
Fazer:
- A pança é um volume próprio, no osso que balança, com a mancha clara redonda e a pele escura em volta. A alça passa por cima dela, e a caveira pende embaixo.
- O olho do guarda da ruína fica encaixado nela, inteiro, em pé e curvado.
Pronto quando: os testes passam, e a silhueta de lado e de frente tem a barriga do antigo.
Não fazer: mudar caixa, golpe, tempo ou o resto do corpo.

## H10 O golem de pedra solta
Pedra não dobra: cada uma é inteira, encosta na vizinha, e encolhido todas viram uma só.
Ler: CONTRATOS §CorpoVivo e Bipede, §Golem, §Esqueleto.
Teste: `tests/test_corpo_de_golem.gd`, `tests/test_golem.gd`, `tests/test_breu.gd`, `tests/test_corpo_de_ogro.gd`, `tests/test_bipede.gd`, `tests/test_quadrupede.gd`
Pode mexer: `assets/modelos/golem.glb`, `assets/modelos/ogro.glb`, `referencia/modelos/ogro.py`, `referencia/modelos/golem.json`, `referencia/modelos/golem.py`, `scripts/mundo/modelo_vivo_leve.gdshader`, `scripts/sistemas/corpo_de_golem.gd`, `scripts/sistemas/corpo_de_golem.gd.uid`, `scripts/sistemas/pose_de_golem.gd`, `scripts/sistemas/pose_de_golem.gd.uid`, `scripts/sistemas/golem.gd`, `scripts/sistemas/queda_do_golem.gd`, `scripts/sistemas/corpo_vivo.gd`, `scripts/sistemas/bipede.gd`, `scripts/sistemas/corpo_de_ogro.gd`, `scripts/sistemas/animal.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`, `tests/test_corpo_de_golem.gd.uid`
Fazer:
- Dormindo, a cabeça some dentro da pedra, e nada entrega ele além do que já entregava: a respiração, o pó e o minério. Espiando, os olhos acendem na frente. Ele se desdobra pedra por pedra.
- O soco e a pedrada de sempre, e agora se vê a pedra que ele arranca do chão. O barulho do passo sai do pé que bate.
- Vencido, cada pedra cai pro seu lado.
- O olho e a rachadura brilham com halo, como os do antigo; e o olho do ogro também. No celular, que não tem halo, ficam da cor deles, e não brancos.
Pronto quando: os testes passam, com os da luta, do sono e das cavernas sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, marca no chão, som, minério que solta ou comportamento.

## H11 Os bichos sem a normal no arquivo
A normal de cada face o `Esqueleto` já sabe contar (L142): não precisa ir no GLB, nem o importador fazer versão de longe, malha de sombra e tangente que ninguém usa.
Ler: CONTRATOS §Esqueleto.
Teste: `tests/test_esqueleto.gd`, `tests/test_quadrupede.gd`, `tests/test_bipede.gd`
Pode mexer: `referencia/modelos/pele.py`, `assets/modelos/lobo.glb`, `assets/modelos/javali.glb`, `assets/modelos/cervo.glb`, `assets/modelos/coelho.glb`, `assets/modelos/goblin.glb`, `assets/modelos/ogro.glb`, `assets/modelos/golem.glb`, `assets/modelos/lobo.glb.import`, `assets/modelos/javali.glb.import`, `assets/modelos/cervo.glb.import`, `assets/modelos/coelho.glb.import`, `assets/modelos/goblin.glb.import`, `assets/modelos/ogro.glb.import`, `assets/modelos/golem.glb.import`
Pronto quando: os testes passam, e a foto de cada um, no modo do celular, sai igual à de antes: nenhum ponto muda mais de 1 em 255, que é o arredondamento da conta.
Não fazer: mudar forma, cor ou osso.

## H12 O Rei da mina de corpo inteiro
Ele e o carrinho viram uma pele só: a cara, a coroa e o carrinho continuam os dele, e agora ele vive lá dentro.
Ler: CONTRATOS §CorpoVivo e Bipede, §ReiDaMina, §Esqueleto.
Teste: `tests/test_corpo_do_rei.gd`, `tests/test_rei_da_mina.gd`, `tests/test_depois_do_rei.gd`, `tests/test_esqueleto.gd`, `tests/test_flecha.gd`, `tests/test_flechado.gd`
Pode mexer: `assets/modelos/rei_da_mina.glb`, `assets/modelos/rei_da_mina.glb.import`, `referencia/modelos/rei_da_mina.json`, `referencia/modelos/rei_da_mina.py`, `scripts/sistemas/corpo_do_rei.gd`, `scripts/sistemas/corpo_do_rei.gd.uid`, `scripts/sistemas/pose_do_rei.gd`, `scripts/sistemas/pose_do_rei.gd.uid`, `scripts/sistemas/queda_do_rei.gd`, `scripts/sistemas/rei_da_mina.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/dinamite.gd`, `scripts/mundo/esqueleto.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`, `tests/test_corpo_do_rei.gd.uid`
Fazer:
- Coroa, presas, dente e argola de ouro, gola, manto vermelho, pança, picareta e cristais de antes, mais bonitos. O carrinho de tábuas e ferro, do mesmo tamanho, com roda que gira o que andou.
- Ele se segura na beira, olha em volta, gargalha pulando, bate a picareta com as duas mãos e puxa até soltar; na disparada o manto voa; na trombada a coroa cai no olho, e ele ajeita; a dinamite sai da mão esquerda, na volta do trilho também.
- Vencido: o carrinho tomba, ele cai de cambalhota, e a coroa quica e roda no chão até parar.
Pronto quando: os testes passam, com os da luta sem mudança, e a lanterna fica onde ficava em cada golpe.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, ordem dos golpes, marca no chão, som ou a lanterna.

## H13 O slime, no campo e no pântano
O primeiro bicho novo da noite (M24): uma gota de gosma que anda pulando perto da casa de quem joga, também em partida antiga.
Ler: CONTRATOS §CorpoVivo e Bipede, §Atencao, §Ataque, §Régua do dano, §Esqueleto.
Teste: `tests/test_slime.gd`, `tests/test_visitas.gd`, `tests/test_dano.gd`, `tests/test_aviso.gd`, `tests/test_som_de_tudo.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `assets/icones/ui_slime.png`, `assets/icones/ui_slime.png.import`, `assets/modelos/slime.glb`, `assets/modelos/slime.glb.import`, `assets/sons/slime_1.wav`, `assets/sons/slime_1.wav.import`, `assets/sons/slime_2.wav`, `assets/sons/slime_2.wav.import`, `assets/sons/ploft_1.wav`, `assets/sons/ploft_1.wav.import`, `assets/sons/ploft_2.wav`, `assets/sons/ploft_2.wav.import`, `assets/sons/borbulha_1.wav`, `assets/sons/borbulha_1.wav.import`, `assets/sons/borbulha_2.wav`, `assets/sons/borbulha_2.wav.import`, `assets/sons/gosma_aperta_1.wav`, `assets/sons/gosma_aperta_1.wav.import`, `data/constantes.json`, `data/itens.json`, `data/objetivos.json`, `data/receitas.json`, `docs/CONTRATOS.md`, `referencia/modelos/slime.py`, `referencia/sons/gerar.py`, `scripts/mundo/ilhas.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/corpo_de_slime.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/slime.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/visitas.gd`, `tools/icones_da_arvore.gd`
Fazer:
- Só sai do lugar no ar, a cada pulo. Cuida da vida, encara quem chega perto demais, e desiste logo de quem vai embora. O golpe: achata, treme, salta e se esparrama.
- O grande, vencido, vira dois pequenos, que respiram antes do primeiro bote. O grande solta o que tinha engolido, e às vezes um raro; o pequeno, gosma.
- `Visitas`: quem aparece em volta de quem joga, logo que a partida abre, fora da vista, longe de obra e de fogueira, e sem tirar o lugar da caça.
- A quest "Geleia no campo", na aba Luta.
Pronto quando: os testes passam, e na partida antiga aparece um em menos de meio minuto.
Não fazer: mudar quem já nasce hoje, ou o sorteio da Fauna.

## H14 A borboleta e o vagalume
Vida no campo: borboleta de dia, vagalume de noite, em volta de quem joga. Dá pra pegar com a mão e guardar num pote.
Ler: CONTRATOS §Interagivel, §ObjetoMundo e Estrutura, §Caminhos e Progressao.
Teste: `tests/test_bichinhos.gd`, `tests/test_caminhos.gd`, `tests/test_paridade.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `assets/icones/borboleta.png`, `assets/icones/borboleta.png.import`, `assets/icones/vagalume.png`, `assets/icones/vagalume.png.import`, `assets/icones/pote_borboleta.png`, `assets/icones/pote_borboleta.png.import`, `assets/icones/pote_vagalume.png`, `assets/icones/pote_vagalume.png.import`, `assets/modelos/borboleta.glb`, `assets/modelos/borboleta.glb.import`, `assets/modelos/vagalume.glb`, `assets/modelos/vagalume.glb.import`, `assets/modelos/pote_borboleta.glb`, `assets/modelos/pote_borboleta.glb.import`, `assets/modelos/pote_vagalume.glb`, `assets/modelos/pote_vagalume.glb.import`, `data/itens.json`, `data/objetivos.json`, `data/receitas.json`, `docs/CONTRATOS.md`, `referencia/modelos/solto.py`, `referencia/modelos/bichinhos.py`, `scripts/jogador/interacao.gd`, `scripts/mundo/bichinho.gdshader`, `scripts/mundo/vagalume.gdshader`, `scripts/mundo/lascas.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/bichinhos.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/sons.gd`
Fazer:
- Cada espécie é um desenho só, sem luz de verdade. Aparecem crescendo e somem encolhendo, nunca de estalo; embaixo da terra não tem.
- A mão só vai neles se não tiver mais nada pra usar, nem briga por perto. Quem chega correndo espanta a borboleta.
- Dois potes, no chão ou na parede: o de vagalumes alumia fraco e não gasta. A quest "Luz de vagalume", na aba Casa.
Pronto quando: os testes passam, e na partida antiga eles aparecem em volta da casa.
Não fazer: pôr na conta dos bichos da Fauna, ou no save.

## H15 O slime rei
O primeiro mini chefe solto no mundo: um slime roxo enorme, de coroa, num canto do campo da ilha de casa, também em partida antiga.
Ler: CONTRATOS §Slime, §Ogro, Covil e BarraDeLuta, §Ataque, §Régua do dano, §Caminhos e Progressao.
Teste: `tests/test_slime_rei.gd`, `tests/test_redutos.gd`, `tests/test_slime.gd`, `tests/test_dano.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `assets/icones/trampolim.png`, `assets/icones/trampolim.png.import`, `assets/icones/ui_slime_rei.png`, `assets/icones/ui_slime_rei.png.import`, `assets/modelos/slime_rei.glb`, `assets/modelos/slime_rei.glb.import`, `assets/modelos/trampolim.glb`, `assets/modelos/trampolim.glb.import`, `assets/sons/slime_rei_1.wav`, `assets/sons/slime_rei_1.wav.import`, `assets/sons/slime_rei_2.wav`, `assets/sons/slime_rei_2.wav.import`, `assets/sons/slime_rei_ronca_1.wav`, `assets/sons/slime_rei_ronca_1.wav.import`, `assets/sons/slime_rei_aperta_1.wav`, `assets/sons/slime_rei_aperta_1.wav.import`, `assets/sons/slime_rei_urra_1.wav`, `assets/sons/slime_rei_urra_1.wav.import`, `assets/sons/slime_rei_cai_1.wav`, `assets/sons/slime_rei_cai_1.wav.import`, `assets/sons/trampolim_1.wav`, `assets/sons/trampolim_1.wav.import`, `data/constantes.json`, `data/itens.json`, `data/objetivos.json`, `docs/CONTRATOS.md`, `referencia/modelos/bichinhos.py`, `referencia/modelos/slime.py`, `referencia/sons/gerar.py`, `scripts/mundo/lascas.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/corpo_de_slime.gd`, `scripts/sistemas/corpo_do_slime_rei.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/mola.gd`, `scripts/sistemas/queda_do_slime_rei.gd`, `scripts/sistemas/redutos.gd`, `scripts/sistemas/slime.gd`, `scripts/sistemas/slime_rei.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/visitas.gd`, `scripts/ui/dicas.gd`, `tools/icones_da_arvore.gd`
Fazer:
- A luta ensina uma coisa só: sair do círculo em que ele vai cair, e bater enquanto ele está esparramado. Escudo não segura o pulão; quem fica é jogado pra fora, nunca engolido.
- Ele encolhe conforme perde vida, e a cada quinto dela solta dois filhotes, no máximo quatro vivos. Longe de casa desiste e sara.
- Só ele dá o trampolim de gosma: sempre na primeira vitória, e às vezes depois. Posto no chão, joga quem pisa quatro blocos pra cima.
- `Redutos`: onde mora cada mini chefe, na ilha de casa, longe de obra, caverna, ruína, dungeon e do ogro; vencido, volta dias depois. Nenhum bloco muda.
Pronto quando: os testes passam, e na partida antiga ele tem um lugar.
Não fazer: mexer no Covil ou no ogro.

## H16 A raposa e a cabra-montesa
Dois bichos de quatro patas, da mesma família do lobo e do cervo: a raposa na mata e no campo, a cabra na serra.
Ler: CONTRATOS §Quadrupede, §Visitas, §Atencao, §Ataque, §Régua do dano.
Teste: `tests/test_raposa.gd`, `tests/test_cabra.gd`, `tests/test_visitas.gd`, `tests/test_aviso.gd`, `tests/test_dano.gd`, `tests/test_raros.gd`, `tests/test_caderno.gd`
Pode mexer: `assets/icones/ui_raposa.png`, `assets/icones/ui_raposa.png.import`, `assets/icones/ui_cabra.png`, `assets/icones/ui_cabra.png.import`, `assets/modelos/raposa.glb`, `assets/modelos/raposa.glb.import`, `assets/modelos/cabra.glb`, `assets/modelos/cabra.glb.import`, `assets/sons/raposa_1.wav`, `assets/sons/raposa_1.wav.import`, `assets/sons/raposa_2.wav`, `assets/sons/raposa_2.wav.import`, `assets/sons/berra_1.wav`, `assets/sons/berra_1.wav.import`, `assets/sons/berra_2.wav`, `assets/sons/berra_2.wav.import`, `assets/sons/cabra_1.wav`, `assets/sons/cabra_1.wav.import`, `assets/sons/cabra_2.wav`, `assets/sons/cabra_2.wav.import`, `assets/sons/cabra_raspa_1.wav`, `assets/sons/cabra_raspa_1.wav.import`, `data/constantes.json`, `docs/CONTRATOS.md`, `referencia/modelos/raposa.py`, `referencia/modelos/cabra.py`, `referencia/sons/gerar.py`, `scripts/mundo/ilhas.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/cabra.gd`, `scripts/sistemas/corpo_de_cabra.gd`, `scripts/sistemas/corpo_de_raposa.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/raposa.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/visitas.gd`, `tools/icones_da_arvore.gd`
Fazer:
- Raposa: arisca. Vem buscar carne largada no chão, uma só, e nunca a da mochila; larga na hora se alguém chega nela ou acerta ela. Em paz, come, caça rato no capim, e não volta tão cedo.
- Cabra: pasta em paz; quem encosta leva uma marrada que dói pouco e joga longe. O escudo segura a dor e metade do tranco.
Pronto quando: os testes passam, e as poses de cada uma foram olhadas de perto, de lado e de trás.
Não fazer: raposa que rouba da mochila, ou cabra que caça de longe.

## H17 O mímico
Um baú que não é baú, num canto de caverna ou de ruína. Quem repara não cai.
Ler: CONTRATOS §Tocas, §Golem, §Interagivel, §CorpoVivo e Bipede, §Ataque.
Teste: `tests/test_mimico.gd`, `tests/test_breu.gd`, `tests/test_tocas.gd`, `tests/test_aviso.gd`, `tests/test_dano.gd`, `tests/test_raros.gd`, `tests/test_caderno.gd`
Pode mexer: `assets/icones/ui_mimico.png`, `assets/icones/ui_mimico.png.import`, `assets/modelos/mimico.glb`, `assets/modelos/mimico.glb.import`, `assets/sons/mimico_1.wav`, `assets/sons/mimico_1.wav.import`, `assets/sons/mimico_2.wav`, `assets/sons/mimico_2.wav.import`, `assets/sons/mimico_abre_1.wav`, `assets/sons/mimico_abre_1.wav.import`, `assets/sons/mimico_fecha_1.wav`, `assets/sons/mimico_fecha_1.wav.import`, `assets/sons/mimico_range_1.wav`, `assets/sons/mimico_range_1.wav.import`, `data/constantes.json`, `docs/CONTRATOS.md`, `referencia/modelos/mimico.py`, `referencia/sons/gerar.py`, `scripts/jogador/interacao.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/baus_falsos.gd`, `scripts/sistemas/corpo_de_mimico.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/mimico.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/tocas.gd`, `tools/icones_da_arvore.gd`
Fazer:
- Fechado, é o baú do jogo, face por face, e a mão oferece "Abrir baú". O que entrega: a tampa respira, a dobradiça range, e de bem perto um olho espia pela fresta.
- Abrir ou bater acorda ele. A dentada tem o aviso inteiro, como a de qualquer bicho. Vencido, solta o que um baú teria.
- `BausFalsos`: as salas de caverna em que não mora ninguém, e algumas ruínas, também em partida antiga. Perdeu a pessoa de vista, volta pro canto e fecha.
Pronto quando: os testes passam, e fechado do lado de um baú de verdade não se diz qual é qual sem reparar.
Não fazer: pôr mímico no lugar de baú que já existe, ou mudar quem mora nas salas de hoje.

## H18 O cavaleiro esquecido
O segundo mini chefe solto no mundo: um homem vivo e velho, de barba, espada e escudo, que mora do lado de uma ruína da ilha de casa, com uma fogueira. Também em partida antiga.
Ler: CONTRATOS §SlimeRei, §Redutos, §Ogro, Covil e BarraDeLuta, §CorpoVivo e Bipede, §Ataque, §Escudo, §Régua do dano.
Teste: `tests/test_cavaleiro.gd`, `tests/test_redutos.gd`, `tests/test_escudo.gd`, `tests/test_dano.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_frio.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `assets/icones/escudo_do_cavaleiro.png`, `assets/icones/escudo_do_cavaleiro.png.import`, `assets/icones/ui_cavaleiro.png`, `assets/icones/ui_cavaleiro.png.import`, `assets/modelos/cavaleiro.glb`, `assets/modelos/cavaleiro.glb.import`, `assets/modelos/escudo_do_cavaleiro.glb`, `assets/modelos/escudo_do_cavaleiro.glb.import`, `assets/sons/cavaleiro_1.wav`, `assets/sons/cavaleiro_1.wav.import`, `assets/sons/cavaleiro_2.wav`, `assets/sons/cavaleiro_2.wav.import`, `assets/sons/cavaleiro_chama_1.wav`, `assets/sons/cavaleiro_chama_1.wav.import`, `assets/sons/cavaleiro_ergue_1.wav`, `assets/sons/cavaleiro_ergue_1.wav.import`, `assets/sons/cavaleiro_ombro_1.wav`, `assets/sons/cavaleiro_ombro_1.wav.import`, `assets/sons/cavaleiro_rende_1.wav`, `assets/sons/cavaleiro_rende_1.wav.import`, `data/constantes.json`, `data/itens.json`, `data/objetivos.json`, `docs/CONTRATOS.md`, `referencia/modelos/cavaleiro.py`, `referencia/sons/gerar.py`, `scripts/jogador/escudo.gd`, `scripts/jogador/pose_de_escudo.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/baus_falsos.gd`, `scripts/sistemas/cavaleiro.gd`, `scripts/sistemas/cavaleiro_em_paz.gd`, `scripts/sistemas/corpo_de_cavaleiro.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/frio.gd`, `scripts/sistemas/redutos.gd`, `scripts/sistemas/sons.gd`, `tools/icones_da_arvore.gd`
Fazer:
- De frente, com a guarda fechada, o escudo dele segura tudo, também flecha. A guarda abre depois que ele bate, quando é aparado, e pelas costas.
- Dois golpes: o corte, em arco, e a trombada de escudo, em linha. Cada um com aviso inteiro e marca no chão, e depois dele a guarda fica aberta mais de um segundo.
- Vencido não morre: ajoelha, dá o escudo dele, volta andando pra fogueira e senta. Três dias depois quer revanche.
- O escudo dele segura como o de ferro e dá mais tempo de aparar. Só na primeira vitória, e só ele tem.
Pronto quando: os testes passam, e na partida antiga ele tem um lugar.
Não fazer: homem que ataca sem ser provocado de longe, ou bloco mudado na ruína.

## H19 A aranha de corpo inteiro
A da mata vira uma pele só, filha da rainha: a cara, a meia laranja e o topete continuam os dela, e as pernas ganham joelho.
Ler: CONTRATOS §Aranha, §Esqueleto, §CorpoVivo e Bipede.
Teste: `tests/test_corpo_de_aranha.gd`, `tests/test_aranha.gd`, `tests/test_tocaias.gd`, `tests/test_teia_nos_corpos.gd`, `tests/test_dourado.gd`, `tests/test_arvore_viva.gd`
Pode mexer: `assets/modelos/aranha.glb`, `assets/modelos/aranha.glb.import`, `referencia/modelos/aranha.json`, `referencia/modelos/aranha.py`, `scripts/sistemas/corpo_de_aranha.gd`, `scripts/sistemas/pose_de_aranha.gd`, `scripts/sistemas/aranha.gd`, `scripts/sistemas/animal.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`
Fazer:
- Oito pés que plantam e não escorregam, em duas turmas de quatro; a barriga atrasa e balança; os palpos tateiam; ela pisca, e à toa lava a cara.
- Pendurada, o fio sai da barriga; subindo, ela puxa o fio com as da frente. No aviso, as da frente lá em cima e os dentes abertos. Vencida, vira de costas e fecha as pernas.
- Vale também pra `aranhinha` e pra que espera no teto da dungeon.
Pronto quando: os testes passam, com os da luta e da tocaia sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, marca no chão, som ou comportamento.

## H20 O sapo gigante de corpo inteiro
O do pântano vira uma pele só: o bocão, o olho amarelo e o nenúfar com a flor continuam, e agora ele pula de verdade.
Ler: CONTRATOS §Sapo, §Esqueleto, §CorpoVivo e Bipede.
Teste: `tests/test_corpo_de_sapo.gd`, `tests/test_sapo.gd`, `tests/test_tocaias.gd`, `tests/test_teia_nos_corpos.gd`, `tests/test_bicho_na_agua.gd`
Pode mexer: `assets/modelos/sapo.glb`, `assets/modelos/sapo.glb.import`, `assets/modelos/aranha.glb`, `referencia/modelos/aranha.py`, `referencia/modelos/sapo.json`, `referencia/modelos/sapo.py`, `scripts/sistemas/corpo_de_sapo.gd`, `scripts/sistemas/pose_de_sapo.gd`, `scripts/sistemas/sapo.gd`, `scripts/sistemas/animal.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`
Fazer:
- No pulo a perna de trás estica inteira e se recolhe, as mãos chegam primeiro, e a barriga amassa na queda. Nadando, dá pernada; boiando, só o olho de fora.
- O papo enche pra baixo e pra frente, coaxando ou encarando; o nenúfar atrasa e balança; ele pisca, e engole de olho fechado.
- A língua sai de dentro da boca, onde quer que ela esteja. Vencido, vira de barriga pra cima.
Pronto quando: os testes passam, com os da luta e da tocaia sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, marca no chão, som, a língua ou comportamento.

## H21 O morcego de corpo inteiro
O da caverna vira uma pele só: o orelhão, o olho que acende e a asa cor de vinho continuam, e agora a asa dobra.
Ler: CONTRATOS §Morcego, §Esqueleto, §CorpoVivo e Bipede.
Teste: `tests/test_corpo_de_morcego.gd`, `tests/test_morcego.gd`, `tests/test_breu.gd`, `tests/test_teia_nos_corpos.gd`
Pode mexer: `assets/modelos/morcego.glb`, `assets/modelos/morcego.glb.import`, `referencia/modelos/morcego.json`, `referencia/modelos/morcego.py`, `scripts/sistemas/corpo_de_morcego.gd`, `scripts/sistemas/pose_de_morcego.gd`, `scripts/sistemas/morcego.gd`, `scripts/sistemas/animal.gd`, `tools/icones_da_arvore.gd`, `docs/CONTRATOS.md`
Fazer:
- A asa tem braço, punho e dedos: desce aberta, sobe recolhida, com a ponta atrasada, e o corpo sobe quando ela desce. Na curva ele deita pro lado; orelha e pé ficam pra trás.
- Pendurado, dorme embrulhado nela, de olho fechado, cada um respirando na sua hora, e às vezes se espreguiça. Desconfiado, espia; bravo, abre as asas ainda no teto e guincha.
- No aviso abre tudo de frente; no mergulho, varre pra trás. Vencido, dá uma cambalhota no ar.
Pronto quando: os testes passam, com os do voo, da luta e das cavernas sem mudança.
Não fazer: mudar caixa, alcance, dano, tempo de aviso, som, voo ou comportamento.

## H22 A dica do morcego é a luz
Com quem encara, a dica manda recuar andando. Com o morcego isso não adianta: é a luz que chama ele.
Teste: `tests/test_rotina.gd`, `tests/test_dicas_e_teclas.gd`, `tests/test_dica_da_caverna.gd`, `tests/test_dica_no_dedo.gd`
Pode mexer: `scripts/ui/dicas.gd`
Fazer:
- Só morcego encarando: "É a sua luz que chama o morcego. Apague ou guarde, e ele perde a graça". Em sala de dungeon, em que a luz não é a de quem joga, nenhuma das duas.
- Aprender uma não apaga a outra.
Pronto quando: os testes passam.
Não fazer: mudar o morcego ou as outras dicas.
