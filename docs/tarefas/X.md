# X. Pesca, pratos, troféu e bumerangue (M28)

Quatro brinquedos novos, um por vez, cada um inteiro antes do seguinte. Nenhum muda o mundo: valem na partida que já existe.

## X1 A pesca: joga, espera, belisca, afunda, puxa
Pedido do dono, em 27/12/2026: itens novos pra se divertir. Uma vara que se faz no primeiro dia, e um aperto só pra tudo.
Ler: CONTRATOS §Pesca, §Mundo (água), §Mira e §Raros.
Teste: `tests/test_pesca.gd`, `tests/test_peixes.gd`
Pode mexer: `scripts/jogador/pesca.gd`, `scripts/sistemas/peixes.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/pedidos.gd`, `scripts/sistemas/status.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `data/itens.json`, `data/receitas.json`, `assets/`, `referencia/modelos/`, `docs/CONTRATOS.md`
Fazer:
- Vara de pesca, feita na mão com 3 gravetos e 3 cipós.
- Com ela na mão, o botão de bater joga a boia na água que se mira, até 14 m. Longe demais, ela cai no mais longe que dá. Passa um tempo, belisca uma a três vezes, e afunda: aí um aperto puxa. Não puxou, ele escapa e a boia continua lá. Apertar antes recolhe.
- Peixes por lugar (mar, rio, pântano, lago da caverna) e por hora, um raro em cada lugar com a chance escrita, e lixo engraçado. O peixe comum vira `peixe` na mochila, mais ou menos conforme o tamanho; o raro é um item só dele. Mochila cheia: cai no pé.
- Peixe assado na fogueira.
- Sons: a linha saindo, a boia caindo, a beliscada, a afundada e o peixe saindo da água.
- Água de bomba, corrente, poça pequena e dungeon não têm peixe, e o jogo diz por quê.
- Trocar de item, levar pancada, rolar, erguer o escudo, embarcar, dormir ou se afastar demais recolhe a linha. O que já vinha voando não se perde.
Pronto quando: os testes passam, e na praia da ilha de casa de 40 sementes se pesca de pé na areia.
Não fazer: barrinha de força, isca, gasto da vara, pescar do barco.

## X2 A pesca que se vê
Ler: CONTRATOS §Pesca; `Corda` e `PoseDeArco`, que são do mesmo tipo.
Teste: `tests/test_linha_de_pesca.gd`
Pode mexer: `scripts/jogador/linha_de_pesca.gd`, `scripts/jogador/pose_de_pesca.gd`, `scripts/jogador/pose_de_descanso.gd`, `scripts/jogador/pesca.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `docs/CONTRATOS.md`
Fazer:
- Em 3ª pessoa a câmera chega um passo pro lado com a linha fora, pro boneco não tapar a boia.
- A boia que balança, a linha da ponta da vara até ela, frouxa na espera e esticada na hora de puxar, a vara que verga, a sombra do peixe que chega nadando, o anel na água a cada beliscada, o respingo, e o peixe que vem voando até a mão.
- Em 1ª e em 3ª pessoa, no modo do PC e no do celular. Sem ninguém pescando, custo zero.
Pronto quando: o teste passa, a linha sai da ponta da vara nas duas visões, e a afundada se vê a 14 m na tela do celular.
Não fazer: água nova, peixe nadando no mundo.

## X3 A pesca no Diário, na Jornada e no dedo
Ler: CONTRATOS §Pesca, §Caminhos; `CadernoDeBichos`, `Dicas`, `Toque` e `ToqueDireto`.
Teste: `tests/test_caderno_de_pesca.gd`, `tests/test_pesca_no_dedo.gd`
Pode mexer: `scripts/ui/caderno_de_pesca.gd`, `scripts/ui/mochila.gd`, `scripts/ui/dicas.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/itens/ficha.gd`, `data/objetivos.json`, `tests/test_caminhos.gd`, `docs/CONTRATOS.md`
Fazer:
- No Diário, embaixo dos bichos, um cartão por lugar: cada peixe em sombra até o primeiro, com a hora em que ele aparece, e o raro com a porcentagem.
- Uma quest na aba da terra: fazer a vara, pescar o primeiro e assar um.
- Dica na praia pra quem ainda não tem vara, e a do gesto com ela na mão, até o primeiro peixe.
- No dedo: o botão diz Jogar, Recolher ou Puxar!; no modo touch, tocar na água joga, e na hora certa encostar já puxa.
Pronto quando: os testes passam, e um robô faz a vara, pesca e assa nos quatro jeitos.
Não fazer: aba nova no Diário.

## X4 Pratos: comida que faz um bem por um tempo
Pedido do dono, em 27/12/2026: a colheita, a caça e a pesca viram prato de fogueira, com cara de comida, e não de poção.
Ler: CONTRATOS §Pratos, §Craft, §Ficha, §Caminhos; `Status`, `Barra`, `CadernoDePesca`.
Teste: `tests/test_pratos.gd`, `tests/test_prato_na_tela.gd`
Pode mexer: `scripts/sistemas/pratos.gd`, `scripts/sistemas/status.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/rolamento.gd`, `scripts/jogador/escudo.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/itens/ficha.gd`, `scripts/ui/prato_na_tela.gd`, `scripts/ui/barra.gd`, `scripts/ui/caderno_de_pratos.gd`, `scripts/ui/mochila.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `assets/`, `referencia/modelos/`, `tests/test_craft.gd`, `tests/test_caminhos.gd`, `tests/test_paridade.gd`, `docs/CONTRATOS.md`
Fazer:
- Cinco pratos, na fogueira: espetinho de cogumelo (a vida volta mais depressa), ensopado (mais fôlego), moqueca (a fome não cai), torta de fruta (corre mais) e figo em calda (rolar e defender cansam menos).
- Um efeito por vez: comer outro prato troca, comer o mesmo recomeça a conta. Dormir gasta o tempo, desmaiar acaba com ele, e ele vai no save.
- De barriga cheia ainda se come um prato, pelo efeito; o mesmo, só da metade do tempo em diante.
- Na tela, embaixo das barras, o desenho do prato com o que ele faz e uma barrinha que esvazia. Na ficha, o que faz e por quanto tempo.
- No Diário, os cinco, em sombra até cozinhar o primeiro de cada. Uma quest na aba da casa e uma dica perto da fogueira.
- O figo-da-índia, que é comida, passa a dar pra comer.
Pronto quando: os testes passam, e um robô cozinha e come nos quatro jeitos.
Não fazer: nada que esquente (só fogo e casaco), que faça minerar mais rápido ou bater mais forte; panela como móvel.

## X5 Troféu: o bicho dourado, o chefe e o peixe raro na parede de casa
Pedido do dono, em 27/12/2026. A vitória grande vira enfeite.
Ler: CONTRATOS §Trofeus, §Construcao, §Esqueleto, §Raros.
Teste: `tests/test_trofeus.gd`
Pode mexer: `scripts/sistemas/trofeus.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/raros.gd`, `scripts/sistemas/progressao.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/modelos.gd`, `scripts/ui/caderno_de_trofeus.gd`, `scripts/ui/mochila.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `data/objetivos.json`, `assets/icones/`, `tests/test_caminhos.gd`, `docs/CONTRATOS.md`
Fazer:
- A cabeça é a do próprio bicho, tirada do modelo dele, numa tábua: a do chefe na cor dele, a do bicho dourado em ouro. O peixe raro se pendura como é.
- O dourado sempre deixa o seu. O chefe deixa na primeira vitória, também pra quem já o tinha vencido antes, e uma em quatro nas outras.
- Vai só em parede, em bloco ou na casa de peças, olhando pra fora. A parede caiu, ele cai junto. Pegar de volta é como a tocha.
- Também a raposa, a cabra, o mímico, o slime e o slime rei, que chegaram depois.
- No Diário, todos, em sombra até ganhar. Uma quest na aba da casa, e uma dica com um na mão.
Pronto quando: o teste passa, e um robô pendura e pega de volta nos quatro jeitos.
Não fazer: troféu que dá bônus, receita de troféu, troféu de bicho comum.

## X6 Bumerangue: vai, bate e volta
Pedido do dono, em 27/12/2026: arma de médio alcance, entre a espada e o arco, que também busca coisa longe.
Ler: CONTRATOS §Bumerangue, §Flechas, §Régua do dano, §Mira.
Teste: `tests/test_bumerangue.gd`
Pode mexer: `scripts/jogador/bumerangue.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/itens/ficha.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `assets/`, `referencia/modelos/`, `tests/test_caminhos.gd`, `docs/CONTRATOS.md`
Fazer:
- Feito na mão com 4 madeiras, 2 gosmas e 1 cipó.
- Um aperto joga; vai até 13 m, gira, faz a curva e volta pra mão de quem jogou, mesmo que ele ande. Segurando, sai de novo quando chega. No ar, a mão fica vazia.
- Cada bicho apanha uma vez por jogada, e o bando inteiro no caminho apanha. Bateu num bicho, ele não vai muito mais longe. Bloco para a ida.
- Traz item solto, flecha fincada, fruta e cogumelo; quebra pote; e dispara na dungeon o que flecha dispara.
- Contra um bicho só, mais devagar que a espada de cobre; e o arco segue sendo quem acerta de mais longe.
Pronto quando: o teste passa, a luta medida fica entre a espada e o arco, e um robô joga e traz nos quatro jeitos.
Não fazer: gasto, bumerangue melhor, dois no ar.

## X7 O adubo na árvore e na gruazinha
Pedido do dono, em 27/12/2026: o adubo de morcego também em árvore, e a gruazinha adubando sozinha. Vem aí um segundo adubo, mais fraco: o de morcego é o melhor.
Ler: CONTRATOS §Pomar, §Braco, §Morcego (o adubar do canteiro).
Teste: `tests/test_adubo.gd`, `tests/test_plantacao.gd`, `tests/test_mudas.gd`, `tests/test_colocador.gd`, `tests/test_farm_sozinha.gd`
Pode mexer: `scripts/mundo/pomar.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/colocador.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/jogador.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/itens/ficha.gd`, `data/itens.json`, `data/objetivos.json`, `data/receitas.json`, `docs/CONTRATOS.md`
Fazer:
- Quanto da espera um adubo tira está no campo `aduba` do item: 0,5 no de morcego.
- Na mão, vale em canteiro, muda e árvore nova que alguém plantou, com a mesma regra. Em árvore da ilha, não. Já crescida, esperando espaço ou selada: diz por quê e não gasta.
- Na gruazinha: vazio na frente, planta; crescendo, aduba, uma vez por planta, e o melhor adubo primeiro; no ponto, espera. A que já foi adubada na mão conta como adubada.
- Adubo sobrando dentro dela não segura a muda que vem atrás na esteira: com a frente vazia e nada pra plantar, ela aceita adubo além do limite.
- O save lembra quem já foi adubado. Partida antiga abre igual.
- Os textos da ficha, da quest do morcego e do colocador falam de árvore também.
Pronto quando: os testes passam; em 12 dias a farm de uma árvore rende mais com adubo, e nunca mais que uma árvore a cada dia e meio.
Não fazer: o segundo adubo, a composteira, crescer na hora.

## X8 A composteira: o que sobra da planta vira composto
Pedido do dono, em 27/12/2026. Ele escolheu o desenho: o tambor deitado que uma pedra na corda gira. O que sai é o composto, mais fraco que o adubo de morcego.
Ler: CONTRATOS §Fabrica, §Braco (as máquinas da farm), §Pomar, §Construcao.
Teste: `tests/test_composteira.gd`, `tests/test_composteira_no_jogo.gd`, `tests/test_farm_leve.gd`, `tests/test_caminhos.gd`, `tests/test_paridade.gd`, `tests/test_som_de_tudo.gd`, `tests/test_icones.gd`
Pode mexer: `scripts/sistemas/composteira.gd`, `scripts/sistemas/composteira_viva.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/pecas.gd`, `scripts/sistemas/emendas.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/ui/painel_dentro.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, os modelos `composteira`, `composteira_leve` e `composto`, os ícones dos dois, `docs/CONTRATOS.md`
Fazer:
- Entra muda (as sete), cipó e semente (as três). Uma planta vira um `composto` em meio dia (120 s). Até 20 plantas, de 5 tipos, e até 20 compostos; cheia de composto, ela espera.
- Sem energia: rede em falta ou desligada não muda o ritmo dela, e o quadro de força não a lista. Recebe da esteira e do funil, e a esteira que sai dela leva só o composto. Anda longe e dormindo, e o save guarda o meio do caminho.
- `composto`: `aduba` 0,25. Vale onde o de morcego vale, e na gruazinha o de morcego vai primeiro.
- O desenho lê a conta: a altura da pedra é quanto falta. O tambor dá uma volta inteira a cada quarto do caminho e sempre para com a janela na frente; o verde de dentro abaixa enquanto a terra sobe; o monte na bica diz que tem composto pra tirar. Para longe da câmera, e volta no lugar certo.
- Receita à mão, sem bronze: 8 madeiras, 4 pedras, 4 cipós e 4 terras (com a terra ela só aparece pra quem já cava, e não enche a lista do primeiro dia). Quest na aba Terra, que a Tecnologia está cheia: depois do remédio de ervas, onde cabe nas 3 fileiras sem trancar quest nenhuma que alguém já tenha aberta. Dica com a primeira na mão.
Pronto quando: os testes passam; a farm de uma árvore com ela rende mais em 12 dias, menos que com adubo de morcego; e um robô põe, enche e tira nos quatro jeitos.
Não fazer: energia, manivela que acelera, planta com uso (flor, cogumelo, comida) virar composto.
