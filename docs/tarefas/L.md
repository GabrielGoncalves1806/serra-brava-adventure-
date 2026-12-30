# L – Combate e inimigos

Pedido do dono em 25/12/2026: combate com espada, golpe animado, rolamento e inimigos que avisam antes de bater. O plano está em `docs/ROADMAP.md`, seção "Combate e inimigos".

## L1 Pedra mais dura e receita velha que some
Hoje o bloco de pedra quebra em 3, 2, 1 e 1 golpes (picaretas 1 a 4): a de ferro não ganha nada da de cobre. E a lista continua oferecendo o machado primitivo pra quem já tem o de pedra.
Ler: CONTRATOS §Craft, §Inventario.
Teste: `tests/test_ferramentas.gd`
Pode mexer: `scripts/jogador/acoes.gd`, `scripts/itens/craft.gd`, `scripts/ui/mochila.gd`
Fazer:
- Bloco de pedra: 8, 5, 3 e 2 golpes com as picaretas 1 a 4, e 12 sem picareta. Bloco de ruína: 10, 7, 4 e 3.
- Só a pedra e a ruína mudam. `ObjetoMundo.DANO` (árvore, pedra solta, veio) e os outros blocos ficam como estão.
- A receita de uma ferramenta some da lista enquanto a pessoa tem ela, ou uma melhor do mesmo tipo (`tool` e `tier` de `data/itens.json`). Volta se perder. Na ponta do mouse conta como ter; no baú não conta.
- Fabricou, a receita some na hora, sem fechar a mochila e sem a rolagem pular. Lista sem nenhuma receita diz "Nenhuma receita aqui.".
- `Craft.superada(receita, inventario)` é a regra; a tela só obedece.
Pronto quando: o teste passa.
Na mão: quebre pedra com cada picareta; fabrique o machado primitivo e veja a receita sumir; jogue ele no chão e veja voltar.
Não fazer: espada, golpe, animação, mexer em árvore ou veio.

## L2 Espadas
Hoje a melhor arma é a lança primitiva, e o bronze quase não tem uso. Dano e alcance estão escritos no código, então arma nova pede código.
Ler: CONTRATOS §Craft, §Inventario.
Teste: `tests/test_espadas.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `scripts/jogador/acoes.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/ui/toque.gd`, `assets/modelos/espada_cobre.glb`, `assets/modelos/espada_cobre.glb.import`, `assets/modelos/espada_bronze.glb`, `assets/modelos/espada_bronze.glb.import`, `assets/modelos/espada_ferro.glb`, `assets/modelos/espada_ferro.glb.import`, `referencia/modelos/espada_cobre.json`, `referencia/modelos/espada_bronze.json`, `referencia/modelos/espada_ferro.json`, `assets/icones/espada_cobre.png`, `assets/icones/espada_cobre.png.import`, `assets/icones/espada_bronze.png`, `assets/icones/espada_bronze.png.import`, `assets/icones/espada_ferro.png`, `assets/icones/espada_ferro.png.import`
Fazer:
- `espada_cobre`, `espada_bronze` e `espada_ferro` (`tool` = `sword`, `tier` 1 a 3), cada uma com a sua silhueta. Cada uma gasta a anterior, e a receita segue a regra da L1 sem código novo. Cobre sai com a fundição (`obj_03`); bronze e ferro com o cobre dominado (`obj_04`).
- Dano e alcance em bicho saem de `dano` e `alcance` em `data/itens.json`; sem eles, 1 e 2,3 m. Machado, picareta, enxada e lança ficam com os números de hoje.
- Espada só serve pra bicho: em árvore, pedra, veio, bloco e construção faz barulho e não tira nada. Coisa de pegar do chão ainda se pega.
- Golpes pra matar, com o fôlego em dia:

| arma | dano | coelho (2) | cervo (3) | javali (7) | lobo (8) |
|---|---|---|---|---|---|
| mão | 1 | 2 | 3 | 7 | 8 |
| machado, picareta e enxada, tier 1 a 4 | 1,5 / 2 / 2,5 / 3 | 2 / 1 / 1 / 1 | 2 / 2 / 2 / 1 | 5 / 4 / 3 / 3 | 6 / 4 / 4 / 3 |
| lança | 4 | 1 | 1 | 2 | 2 |
| espada de cobre | 3 | 1 | 1 | 3 | 3 |
| espada de bronze | 5 | 1 | 1 | 2 | 2 |
| espada de ferro | 7 | 1 | 1 | 1 | 2 |

A lança mata o lobo em menos golpes que a de cobre, mas na L3 ela fica mais lenta e a espada pega vários de uma vez. A folga do bronze pro ferro é pros inimigos grandes que vêm depois.
Pronto quando: o teste passa.
Na mão: fabrique as três em ordem; olhe cada uma na mão, nas duas câmeras, e o ícone na mochila.
Não fazer: golpe novo, som novo, animação.

## L3 O golpe de luta
Hoje bater em bicho é igual a quebrar bloco: o dano sai no instante do aperto, sempre igual, e só em quem está no centro da mira.
Ler: CONTRATOS §Animal, §Pessoa e Pedidos, §Mira.
Teste: `tests/test_golpe.gd`
Pode mexer: `data/itens.json`, `scripts/jogador/golpe.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/animal.gd`
Fazer:
- Golpe de luta = o alvo é bicho, a espada está na mão, ou a lança bate no vazio. Ele levanta, passa e volta, e o dano só sai quando a lâmina passa, uns 0,15 s depois do aperto. Toque rápido termina o golpe; segurar repete.
- Espada: da direita, da esquerda e de cima, em sequência. O de cima demora um pouco mais e vale 1,5. Parou um instante, recomeça.
- `ritmo` (s entre golpes) e `arco` (graus) em `data/itens.json`. Espada 0,45 s e 120 graus; lança 0,7 s; o resto 0,42 s. Com arco, pega todo bicho dentro dele e do alcance, sem atravessar parede. Sem arco, só o mirado.
- Acertou: o golpe trava uns centésimos.
- Trocou de item, abriu menu ou desmaiou no meio: o golpe morre ali.
- Quebrar bloco e bater em árvore, pedra e veio ficam como estão: efeito no aperto e 0,42 s entre golpes.
Pronto quando: o teste passa.
Na mão: bata num javali com cada arma; bata com a espada no meio de dois bichos; minere e corte.
Não fazer: animação nova, rastro, som, rolamento.

## L4 Animação do golpe
Hoje o golpe na 3ª pessoa é só o braço girando, e na 1ª todas as armas batem parecido. Falta peso. E o boneco segura a ferramenta com a mão esquerda, enquanto na 1ª pessoa ela está na direita.
Ler: CONTRATOS §Animal, §Sons.
Pode mexer: `scripts/jogador/golpe.gd`, `scripts/jogador/pose_de_luta.gd`, `scripts/jogador/rastro.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/acoes.gd`, `scripts/ui/retrato.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/bicho_caindo.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/vento_1.wav`, `assets/sons/vento_1.wav.import`, `assets/sons/vento_2.wav`, `assets/sons/vento_2.wav.import`, `assets/sons/vento_3.wav`, `assets/sons/vento_3.wav.import`, `assets/sons/lamina_1.wav`, `assets/sons/lamina_1.wav.import`, `assets/sons/lamina_2.wav`, `assets/sons/lamina_2.wav.import`
Fazer:
- 3ª pessoa com o corpo inteiro: o tronco arma e gira, a perna avança com o pé plantado, o quadril baixa. Um jeito pra cada golpe: da direita, da esquerda, de cima, estocada da lança, pancada de machado e picareta, soco. Andando, as pernas continuam andando.
- 1ª pessoa: a lâmina cruza a tela no mesmo sentido da 3ª.
- Um golpe emenda no outro sem voltar pro descanso.
- Rastro curto da lâmina, sopro no ar, som de lâmina no acerto, e a câmera dá um tranco pequeno.
- O bicho pisca, para com a lâmina, é jogado pro lado em que ela ia e inclina. Morto, tomba e some, em vez de sumir na hora.
- A ferramenta passa pra mão direita do boneco, no jogo e no retrato da mochila.
- Quebrar bloco e cortar árvore ficam com a animação de hoje.
Pronto quando: a trava passa e o vídeo mostra o golpe com peso nas duas câmeras.
Na mão: segure o golpe perto de um lobo, parado e andando, nas três câmeras; olhe o retrato da mochila com tocha na segunda mão.
Não fazer: rolamento, ataque do bicho, opção nova.

## L5 Rolar pra desviar
Hoje não há como sair de um golpe a não ser andando. Rolar é o desvio: rápido, curto, custa fôlego e por um instante nada acerta.
Ler: CONTRATOS §CorpoVoxel, §Golpe, §Pessoa e Pedidos, §Toque, §Teclas.
Teste: `tests/test_rolar.gd`
Pode mexer: `project.godot`, `scripts/jogador/rolamento.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/pessoa.gd`, `scripts/nucleo/controle.gd`, `scripts/ui/toque.gd`, `scripts/ui/desenho_toque.gd`, `scripts/ui/dicas.gd`
Fazer:
- Um aperto = um rolamento, pra onde o boneco está andando; parado, pra trás. Uns 3 m em 0,5 s, mais rápido no começo. O rumo se decide no aperto e não muda no meio. Segurar não repete.
- Nos primeiros 0,3 s nada acerta (`Pessoa.intocavel()`, que `ferir()` respeita).
- Custa 4,5 de fôlego (o cheio é 14, então dá três seguidos), que só volta a encher 0,5 s depois. Sem isso, não rola e avisa.
- Só começa no chão; caiu na água, acaba. Aperto um tantinho antes da hora (até 0,15 s) vale assim que der.
- No meio não bate, não coloca e não pula. Rolar cancela o golpe que estava saindo. Bater seguro continua quando o rolamento acaba.
- Anda pelo `CorpoVoxel`: parede segura, degrau de 1 sobe. Para na beirada de 3 blocos ou mais, pra ninguém cair de barranco desviando. Bicho no caminho segura: escorrega pelo lado, não atravessa.
- Abriu menu, desmaiou: acaba ali.
- Comandos: ação `rolar` na tecla C (Ctrl com clique vira botão direito no Mac, e o dono joga num). Controle: X rola quando não há construção na mão; com ela, continua girando. Celular: botão `rolar` do lado do pular nos dois modos, apagado sem fôlego.
- Dica na primeira vez que um bicho vier pra cima, até a pessoa rolar uma vez.
Pronto quando: o teste passa.
Na mão: role pros quatro lados, contra parede, na beirada de um barranco, na água e em cima de um javali; no controle e com `-- --toque`.
Não fazer: animação, câmera, poeira, som, opção nova.

## L6 Rolamento de verdade nas duas câmeras
Depois da L5 o boneco só desliza em pé.
Ler: CONTRATOS §Golpe, §Sons, §Opcoes.
Pode mexer: `scripts/jogador/rolamento.gd`, `scripts/jogador/pose_de_rolar.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/sons.gd`, `scripts/nucleo/opcoes.gd`, `scripts/ui/tela_opcoes.gd`, `referencia/sons/gerar.py`, `assets/sons/rolar_1.wav`, `assets/sons/rolar_1.wav.import`, `assets/sons/rolar_2.wav`, `assets/sons/rolar_2.wav.import`
Fazer:
- 3ª pessoa e de cima: o boneco vira pro lado do rolamento, encolhe, dá a volta inteira encostado no chão e levanta. Parado, vai de costas, sem virar. O que está na mão não entra no chão.
- 1ª pessoa: a câmera abaixa e inclina pro lado do rolamento, sem dar a volta; a mão some pra baixo e volta.
- Opção "Câmera inclina ao rolar", ligada: desligada, só abaixa um pouco.
- Poeira da cor do chão quando sai e quando levanta. Som de pano e de corpo no chão.
- Interrompido no meio, o boneco termina a volta: nunca fica torto.
Pronto quando: a trava passa e o vídeo mostra o rolamento nas duas câmeras.
Na mão: role com espada, com lança e com tocha na segunda mão, andando e parado, nas três câmeras.
Não fazer: aviso do bicho, golpe novo, esquiva perfeita.

## L7 Caça sem bagunça
O dono jogou em 25/12/2026: "tá cheio de carne no chão pelo mapa, e tem hora que fica uns 3 lobos dentro de um". O lobo mata sem parar, a presa solta tudo como se a pessoa tivesse caçado, a carne nunca some, e nada separa um bicho do outro.
Ler: CONTRATOS §Animal.
Teste: `tests/test_caca.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/lobo.gd`, `scripts/itens/drop.gd`
Fazer:
- Presa que o lobo mata não solta nada: ele comeu. O que a pessoa mata continua soltando carne e pele.
- Lobo que comeu fica 2 minutos sem caçar, e nesse tempo só ataca gente que chegar a 8 m; de resto, passeia.
- Bicho não fica dentro de bicho: quem está perto demais se afasta, inclusive mordendo ou parado, sem entrar em parede nem água.
- Carne crua no chão some depois de 5 minutos de jogo, inclusive a que já estava na partida. Nenhum outro item some.
Pronto quando: o teste passa.
Na mão: passe um dia na mata e veja se sobra carne; de noite, deixe a matilha chegar.
Não fazer: aviso do golpe, matilha nova, lobo de dia fora da mata (é o M4).

## L8 Editor dos botões do celular
Pedido do dono em 25/12/2026: "tem alguma forma de pro celular a gente por um editor de hud? Nas config?"
Ler: CONTRATOS §Toque, §Opcoes.
Teste: `tests/test_editor_toque.gd`
Pode mexer: `scripts/ui/lugares_toque.gd`, `scripts/ui/editor_toque.gd`, `scripts/ui/toque.gd`, `scripts/ui/desenho_toque.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/pausa.gd`, `scripts/nucleo/opcoes.gd`
Fazer:
- Pausa, Opções, linha do Toque: botão "Arrumar". Abre por cima do jogo, com os botões do modo escolhido. Só existe no celular e dentro da partida.
- Arrasta qualquer botão, o direcional e o "Pegar" (que só muda de lugar). Menor e Maior mudam o tamanho do escolhido, de 0,7 a 1,5. "Voltar ao padrão" desfaz tudo daquele modo. "Pronto", ou o voltar do Android, guarda e volta pras opções.
- Cada modo (split e touch) tem a sua arrumação. Fica na opção `botoes`, como distância do lugar padrão, pra servir em outra tela; nunca sai da tela.
- Não deixa largar um botão em cima de outro nem da barra de itens: ele volta pra onde estava.
- Sem arrumar nada, tudo fica onde está hoje, menos dois acertos: o "Pegar" sobe um pouco no split (encostava no pular) e o rolar desce um pouco no touch (encostava no "Pegar").
Pronto quando: o teste passa.
Na mão: `-- --toque`; arrume os dois modos, feche o jogo, abra de novo e jogue.
Não fazer: esconder botão, transparência, editor da tela do PC, mexer nas barras de vida.

## L9 O golpe avisado
Hoje o bicho encosta e a vida some no mesmo instante: não há o que desviar. É a base de todo inimigo que vem depois (goblin, ogro, aranha, sapo, golem).
Ler: CONTRATOS §Animal, §Golpe, §Rolamento, §Pessoa e Pedidos.
Teste: `tests/test_aviso.gd`
Pode mexer: `scripts/sistemas/ataque.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/lobo.gd`, `scripts/jogador/golpe.gd`
Fazer:
- O golpe do bicho tem três momentos: avisa (parado, encarando), bate, descansa (parado, de guarda aberta). Os tempos, o dano e o formato ficam em `golpe`, na linha dele em `Animal.ESPECIES`.
- Dois formatos: `arco` em graus (na frente; 360 = em volta) e `largura` em metros (em linha). `avanca` = quanto o corpo anda batendo.
- A mira trava um tantinho antes de bater, e a área fica presa no chão: quem saiu dela escapou. Rolando na hora, escapou também, e o golpe não pega depois. Parede no meio segura. Pega todo mundo que estiver na área, uma vez cada.
- Pancada forte (`forca` > 1) durante o aviso cancela o golpe, menos em quem é `firme` (o javali).
- Em bando, bate um por vez, e os outros rodeiam de frente pra pessoa. De quatro em diante, dois. Quem acabou de bater dá a vez.
- Lobo: aviso de 0,65 s e bote em linha. Javali: aviso de 0,8 s, chifrada em arco, descanso maior. O dano continua 9 e 7.
- O lobo mordendo coelho e cervo fica como está.
Pronto quando: o teste passa.
Na mão: fique parado, ande e role na frente de um lobo e de um javali; deixe a matilha chegar de noite.
Não fazer: pose, som, lobo de dia fora da mata, inimigo novo.

## L10 Matilha de dia
Hoje o lobo de dia só existe na mata, sozinho, e a serra é calma. O dono quer lobo agressivo também de dia, mas reclamou de bicho demais caçando (L7): a matilha vem, briga, e vai embora.
Ler: CONTRATOS §Animal.
Teste: `tests/test_matilha.gd`, `tests/test_clima.gd`
Pode mexer: `scripts/sistemas/fauna.gd`, `scripts/sistemas/lobo.gd`, `scripts/sistemas/ataque.gd`
Fazer:
- De dia, terra de lobo é a mata e a serra. Quem entra ouve um uivo, e uns 4 s depois chega uma matilha de lá: 2 lobos no primeiro dia, 2 ou 3 depois. Uma por vez, e a próxima só depois de uns 2 minutos sem nenhuma.
- A matilha vai embora de vez se a pessoa sai da mata e da serra, se fica a mais de 30 m, ou se passam 45 s sem ninguém ser mordido.
- Um comeu, a matilha inteira está de bucho cheio.
- Amanheceu: ficam no máximo 3 lobos, só na terra deles; o resto foge e some.
- De noite, o nascimento fica como é. Fogueira espanta também de dia. O campo continua calmo de dia.
Pronto quando: o teste passa.
Na mão: de dia, ande pela mata e pela serra até a matilha chegar; corra pro campo; suba numa torre de 3 blocos e espere.
Não fazer: pose, som novo, aviso na tela.

## L11 O aviso que se vê e se ouve
Depois da L9 o bicho para antes de bater, mas parado de pé: não dá pra saber que vem golpe.
Ler: CONTRATOS §Animal, §Sons.
Pode mexer: `scripts/sistemas/pose_de_bicho.gd`, `scripts/sistemas/marca_de_golpe.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/rosna_1.wav`, `assets/sons/rosna_1.wav.import`, `assets/sons/rosna_2.wav`, `assets/sons/rosna_2.wav.import`, `assets/sons/bufa_1.wav`, `assets/sons/bufa_1.wav.import`, `assets/sons/bufa_2.wav`, `assets/sons/bufa_2.wav.import`
Fazer:
- Lobo: agacha com o peito no chão e a traseira pra cima, tremendo; recua um tantinho na hora em que a mira trava; estica no bote, no ar; cai baixo e ofega de cabeça baixa.
- Javali: abaixa a cabeça e raspa a pata, com poeira; levanta a cabeça na chifrada; descansa balançando a cabeça.
- As patas ficam plantadas no chão em toda pose, menos no ar.
- Um rosnado (lobo) e uma bufada (javali) começam junto com o aviso, e o bote corta o ar. O som é `som`, em `golpe`.
- Uma marca (!) em cima de quem vai bater, que se vê através do boneco: na 3ª pessoa o bicho fica escondido atrás dele. Fica branca na hora em que a mira trava.
- O bicho para antes de entrar no corpo da pessoa.
- O jeito da pose é `jeito`, em `golpe`: `bote` ou `chifrada`.
- Interrompido, morto ou empurrado no meio, nada fica torto.
Pronto quando: a trava passa e, nos quadros do tamanho de uma tela de celular, dá pra saber que vem golpe nas duas câmeras.
Na mão: deixe um lobo e um javali baterem, nas três câmeras, de dia e de noite com tocha.
Não fazer: mexer em tempo, dano ou alcance sem o teste da L9 continuar passando; inimigo novo.

## L12 Lobo que briga não larga a briga
Achado pelo roteiro da noite (`m5`) depois da L9: passa um coelho, o lobo larga a pessoa no meio da briga e vai caçar. A noite sem fogueira deixou de ser perigosa. E o lobo que caça continua segurando a vez de bater.
Ler: CONTRATOS §Animal, §Ataque.
Teste: `tests/test_lobos.gd`
Pode mexer: `scripts/sistemas/lobo.gd`
Fazer:
- Com gente a menos de 10 m, lobo não começa caçada nenhuma. A que já vinha de longe, ele termina.
- Lobo caçando, passeando ou fugindo não segura a vez do bando.
Pronto quando: o teste e o `m5` passam.
Na mão: passe a primeira noite sem fogueira, parado.
Não fazer: mexer em dano, tempo ou quantos lobos nascem.

## L13 Arbusto que se quebra
Pedido do dono em 25/12/2026: "poder quebrar os arbustos". Hoje o golpe no arbusto só colhe, e sem fruta não faz nada.
Junto, um acerto: nas Opções do menu inicial o botão "Arrumar" some sem explicar, e o dono achou que a versão não tinha instalado.
Ler: CONTRATOS §ObjetoMundo, §Sons, §Toque.
Teste: `tests/test_arbusto.gd`
Pode mexer: `scripts/mundo/objeto_mundo.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sons.gd`, `scripts/ui/tela_opcoes.gd`, `referencia/sons/gerar.py`, `assets/sons/golpe_folha_1.wav`, `assets/sons/golpe_folha_1.wav.import`, `assets/sons/golpe_folha_2.wav`, `assets/sons/golpe_folha_2.wav.import`, `assets/sons/quebra_folha_1.wav`, `assets/sons/quebra_folha_1.wav.import`
Fazer:
- O golpe quebra o arbusto: 3 na mão ou com qualquer coisa, 2 com machado primitivo, 1 com os outros machados. A espada também corta: é mato, não madeira.
- Solta 2 gravetos e, se estava com fruta, 2 frutas. Colher com E continua dando 3, com chance de semente, e a fruta volta: quem quer fruta não quebra.
- Quebrado fica quebrado, também no save. Não renasce.
- Lasca verde e som de folha, no golpe e na quebra.
- No modo touch, toque curto colhe e segurar quebra.
- Opções fora da partida: no lugar do botão "Arrumar", um texto diz que os botões se arrumam dentro da partida.
Pronto quando: o teste passa.
Na mão: colha um arbusto, quebre outro com a mão, com machado e com espada; abra as opções no menu inicial com `-- --toque`.
Não fazer: arbusto novo, mexer em árvore, quebrar mato do chão.

## L14 O mapa do que já foi visto
Pedido do dono em 25/12/2026: "vamo por minimapa, acho legal e poder abrir a tela do mapa e marcar como no mod journey maps do Minecraft". Aqui entra só a base, sem tela: o que se viu, o desenho e os marcadores.
Ler: CONTRATOS §Persistência, §Mundo, §Terreno, §Construcao, §Pessoa e Pedidos.
Teste: `tests/test_mapa.gd`
Pode mexer: `scripts/sistemas/mapa.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/objetos.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`
Fazer:
- `Jogo.mapa`. Começa em branco e se revela em volta de cada pessoa na ilha: 42 m a céu aberto (o que cabe no minimapa), 8 m dentro da caverna. Revelado fica revelado.
- O desenho é visto de cima, um pixel por coluna, com a cor do terreno, sombra de altura, água mais escura no fundo, copa de árvore e o que a pessoa construiu. Minério não aparece.
- Refaz só o pedaço que mudou, aos poucos, sem câmera nenhuma. Só guarda desenho de onde já se viu.
- Marcador: nome, cor, lugar e se está à vista. Cria, muda e apaga por `Pedidos`.
- Save: `mapa`. Visto e marcadores contados do centro da ilha, em metros, nunca pelo índice no mapa. Partida antiga abre com o mapa em branco.
- Nenhum tamanho de mapa escrito à mão.
Pronto quando: o teste passa.
Na mão: nada, ainda não tem tela.
Não fazer: tela, minimapa, facho, planta da caverna.

## L15 Minimapa
Depois da L14 o mapa existe e ninguém vê.
Ler: CONTRATOS §Mapa, §Toque, §Opcoes.
Teste: `tests/test_minimapa.gd`
Pode mexer: `scripts/mundo/folhas_do_mapa.gd`, `scripts/ui/desenho_mapa.gd`, `scripts/ui/minimapa.gd`, `scripts/ui/redondo.gdshader`, `scripts/ui/barra.gd`, `scripts/ui/toque.gd`, `scripts/ui/lugares_toque.gd`, `scripts/ui/desenho_toque.gd`, `scripts/ui/editor_toque.gd`, `scripts/ui/desempenho.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/nucleo/opcoes.gd`
Fazer:
- Redondo, norte sempre pra cima, com o boneco no centro e uma seta pra onde ele olha. Mostra uns 40 m pra cada lado; o que não se viu fica escuro.
- Marcador à vista aparece com a cor dele. Longe demais, fica na borda, do lado certo. Escondido não aparece.
- Dentro da caverna, o desenho escurece; a seta continua.
- PC: no canto de cima, à direita, e o objetivo desce pra baixo dele. Celular: à esquerda, entre as barras de vida e o direcional, sem encostar em nada. Entra no editor dos botões: muda de lugar e de tamanho.
- Opção "Minimapa", ligada. Desligada, some, e o objetivo volta pro lugar. As opções continuam cabendo na tela.
- Some com menu aberto. Só se redesenha quando algo mudou.
Pronto quando: o teste passa e, na foto de 1600 × 720, nada tapa nada nos dois modos de toque.
Na mão: ande, gire, entre numa caverna; arrume o minimapa no editor; desligue nas opções.
Não fazer: tela do mapa, facho, bicho no minimapa.

## L16 A tela do mapa e os marcadores
Ler: CONTRATOS §Mapa, §Toque, §Teclas.
Teste: `tests/test_tela_mapa.gd`
Pode mexer: `scripts/ui/tela_mapa.gd`, `scripts/ui/ficha_marcador.gd`, `scripts/ui/minimapa.gd`, `scripts/ui/desenho_mapa.gd`, `scripts/ui/mochila.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/controle.gd`
Fazer:
- Abre com M, tocando no minimapa, com o direcional pra esquerda no controle (na visão de cima ele já gira, então lá não) e pelo botão "Mapa" da mochila, que serve pra todos. Fecha com M, Esc, B e "Fechar". Para o jogo, como a mochila.
- Arrasta pra andar, roda ou pinça pra aproximar, e botões de mais e de menos. "Onde estou" volta pro boneco.
- Toque ou clique num lugar vazio mostra ali um marcador novo, com nome pronto pra trocar num toque, cor e "Guardar". "Marcar aqui" faz o mesmo onde o boneco está. Dá pra digitar outro nome.
- Toque num marcador abre a ficha dele: nome, cor, mostrar ou esconder, apagar. Escondido fica apagadinho no mapa.
- Arrastar nunca cria marcador.
- No PC, uma plaquinha "M" no minimapa diz a tecla.
Pronto quando: o teste passa e, na foto de 1600 × 720, tudo cabe e dá pra tocar.
Na mão: crie três marcadores, mude um, esconda outro e apague o terceiro, no teclado, no controle e com `-- --toque`.
Não fazer: facho no mundo, lista de marcadores, marcador de morte.

## L17 O facho do marcador no mundo
Depois da L16 o marcador só se vê no mapa. No JourneyMap ele também é um facho de luz no lugar, que se vê de longe.
Ler: CONTRATOS §Mapa, §Qualidade.
Teste: `tests/test_fachos.gd`
Pode mexer: `scripts/sistemas/fachos.gd`, `scripts/sistemas/facho.gdshader`, `scripts/nucleo/principal.gd`, `scripts/sistemas/mapa.gd`, `scripts/ui/minimapa.gd`
Fazer:
- Cada marcador à vista tem um facho da cor dele, com o nome e a distância em metros. Escondido ou apagado, some na hora.
- De perto some: inteiro a mais de 14 m, nada a menos de 7 m.
- Longe demais pra câmera do celular desenhar, aparece mais perto, na mesma direção.
- O morro e a parede da frente tapam o facho; o nome não, e fica mais apagado fora do meio da tela.
- O nome fica por baixo dos botões da tela, e some com menu aberto.
- A neblina e a noite não apagam o facho.
- Junto: o mapa revela tudo o que cabe no minimapa (42 m, antes 32), que ficava sempre com um aro preto.
Pronto quando: o teste passa e a foto mostra o facho de dia, de noite, de longe na qualidade Leve e na Alta.
Na mão: marque a base, ande pra longe, volte seguindo o facho.
Não fazer: bússola, caminho até o marcador.

## L18 Minério só em caverna, e dentro da rocha
Pedido do dono em 25/12/2026: "além das versões de minério no chao a gente tem que ter a versão deles na pedra da caverna". Vale em todas as ilhas, inclusive a que ele joga. Hoje cada ilha tem uns 200 veios na superfície, e ninguém precisa descer.
Ler: CONTRATOS §Blocos, §Mundo, §Gerador, §Cavernas.
Teste: `tests/test_filoes.gd`
Pode mexer: `scripts/mundo/filoes.gd`, `scripts/mundo/filoes.gd.uid`, `scripts/mundo/gerador.gd`, `scripts/mundo/objetos.gd`
Fazer:
- Veio deixa de nascer na superfície. O resto (árvore, pedra, planta) fica no mesmo lugar.
- Filão: grupo de 2 a 5 blocos de `COBRE`, `ESTANHO` ou `FERRO` dentro da rocha, na parede de sala e de túnel, na altura da mão. Um terço não aparece: fica uns blocos pra dentro, e só se acha cavando.
- Fundo mais rico: grupos maiores e mais ferro. No andar raso não tem ferro.
- Conta fixa por andar e por metal: nenhuma ilha sai pobre por azar.
- Só troca pedra. Nunca em cima de vazio, chão de caverna, ruína, nem perto do céu: o que é sólido continua igual, e por isso nada que a pessoa cavou, colocou ou construiu muda.
- Com mais uma fonte, o chão da caverna fica com uns 60% dos veios, nos mesmos lugares de antes.
- Some o que transformava bloco de minério em objeto (`Objetos.VEIOS`, `Gerador.gerar_com_veios`).
Pronto quando: o teste passa, e a conta do `tests/test_paridade.gd`, agora com as espadas e uma reserva pra armadura, fecha em todas as ilhas.
Na mão: abra uma cópia de uma partida de verdade, veja a base igual e desça numa caverna.
Não fazer: mexer na forma da caverna ou da ilha, bloco novo, minério no mapa.

## L19 Reconhecer o minério na parede
Depois da L18 o filão existe, mas na pintura Leve ele é um bloco liso, e estanho e ferro se confundem à luz da tocha.
Ler: CONTRATOS §MalhaChunk, §Qualidade.
Pode mexer: `referencia/chao_leve.py`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/malha_chunk.gd`, `scripts/nucleo/pintura.gd`
Fazer:
- Cada metal tem cor e forma próprias, no estilo do veio do chão: cobre em pepita redonda laranja, estanho em cristal azul-claro, ferro em faixa deitada cor de ferrugem.
- O mesmo desenho nas duas pinturas, saído de `referencia/chao_leve.py`.
- Leve não fica mais pesada: nenhuma leitura de textura a mais.
Pronto quando: a trava passa e, na foto de 1600 × 720 com tocha, dá pra dizer qual é qual sem ler nada, na Leve e na Alta.
Na mão: desça com tocha e ache os três.
Não fazer: brilho no escuro, modelo 3D na parede.

## L20 A jornada manda pra caverna
Depois da L18 não há minério na superfície, e nada no jogo diz isso.
Ler: CONTRATOS §Progressao.
Teste: `tests/test_dica_da_caverna.gd`
Pode mexer: `data/objetivos.json`, `scripts/ui/dicas.gd`
Fazer:
- Os objetivos de cobre, estanho e ferro dizem que o minério fica nas cavernas, como achar a entrada (o arco de pedra) e que o ferro fica mais fundo.
- Uma dica a mais, depois da picareta de pedra: o minério fica nas cavernas, procure um arco de pedra e leve tocha. Some ao entrar numa caverna, e não aparece pra quem já tirou minério.
Pronto quando: o teste passa.
Na mão: comece um mundo novo e chegue até a picareta de pedra.
Não fazer: marcador automático no mapa, seta até a caverna.

## L21 Peças que se encaixam: a regra
Pedido do dono em 25/12/2026: "Tava pensando em como fazer a construção não parecer quadradão como no Minecraft" e "E se a gente tivesse pecas prontas? Tipo fundação, parede, parede com porta, com janela... Só não sei como encaixar isso na grade de hoje". Hoje só se coloca terra, e toda construção é sólida por inteiro.
Ler: CONTRATOS §Mundo, §Construcao, §Mira, §CorpoVoxel.
Teste: `tests/test_pecas.gd`
Pode mexer: `scripts/sistemas/peca.gd`, `scripts/sistemas/peca.gd.uid`, `scripts/sistemas/encaixe.gd`, `scripts/sistemas/encaixe.gd.uid`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/construcao.gd`, `scripts/mundo/telhado.gd`, `scripts/mundo/telhado.gd.uid`, `scripts/mundo/molde.gd`, `scripts/mundo/molde.gd.uid`, `scripts/mundo/carpintaria.gd`, `scripts/mundo/carpintaria.gd.uid`, `scripts/mundo/mundo.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/jogador/mira.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/golpe.gd`, `scripts/itens/drop.gd`, `data/itens.json`, `scripts/sistemas/sons.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/obras.gd`
Fazer:
- Sete peças: `fundacao`, `piso`, `piso_escada`, `parede`, `parede_porta`, `parede_janela`, `telhado`. A casa se repete de 4 em 4 blocos: parede de 3 × 3, e entre uma e outra o pilar de 1, dividido por quem encosta. Fundação e piso têm 1 de altura.
- Sólido por célula: o vão da porta aberta deixa passar, o resto da parede não. Porta abre e fecha com E; bicho não abre.
- Fundação vai onde se mira, na altura do ponto mais alto do chão, e enche o vão embaixo dela. Perto de outra, gruda na borda.
- Parede vai em qualquer borda de fundação ou piso. Piso e telhado vão em cima de parede, ou encostados noutro.
- Telhado inclinado: quem dá a forma é o conjunto. Duas águas em cada retângulo de peças, e onde dois se cruzam vale o mais alto. Anda-se nele em degraus.
- Fácil no dedo: quem escolhe a vaga é o jogo, a mais perto de onde se olha. Um toque, uma peça.
- Construção de hoje (baú, mesa, tocha) apoia em fundação, piso e parede. Quebrar a de baixo não derruba a de cima; peça quebrada volta inteira.
Pronto quando: o teste passa e as construções de antes continuam iguais.
Na mão: monte uma casa de um cômodo só com toques.
Não fazer: receita, mesa, ícone, blocos soltos.

## L22 A casa na tela
Depois da L21 a casa existe e ninguém vê. O dono quer que não pareça Minecraft: viga aparente, pilar na quina, telhado inclinado com beiral.
Ler: CONTRATOS §Construcao, §Qualidade, §CameraRig.
Teste: `tests/test_casa_na_tela.gd`
Pode mexer: `scripts/sistemas/casario.gd`, `scripts/sistemas/casario.gd.uid`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/peca.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/encaixe.gd`, `scripts/mundo/carpintaria.gd`, `scripts/mundo/telhado.gd`, `scripts/mundo/molde.gd`, `scripts/jogador/camera_rig.gd`, `scripts/jogador/mira.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/clima.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/nucleo/pedidos.gd`, `scripts/jogador/acoes.gd`
Fazer:
- As peças de um pedaço de 32 m, no mesmo andar, viram uma malha só. A folha da porta é à parte, porque gira.
- Cada peça se desenha pelas vizinhas: pilar uma vez só na quina, borda da fundação e ponta de barrote só pro lado de fora, veneziana só por fora, pedra descendo até o chão no morro.
- A sombra verde ou vermelha tem a forma final da peça, já emendada.
- Um aperto, uma peça: segurar o botão não enche a casa.
- 3ª pessoa: parede e telhado seguram a câmera, como bloco. Visão de cima: dentro de casa, o que está por cima do boneco some, e a mira passa.
- Dentro de casa não neva, bicho não nasce, e o passo soa em madeira. No mapa a casa sai da cor do telhado.
- Tocha na parede encosta na tábua, que é mais fina que o bloco.
Pronto quando: o teste passa e as fotos mostram a casa por fora, por dentro e cada emenda de perto, na Leve e na Alta.
Na mão: monte uma casa em L de dois andares, entre, suba, feche a porta, troque de visão.
Não fazer: mesa, receita, ícone.

## L23 Mesa de pedreiro e as receitas das peças
Pedido do dono em 25/12/2026: "Põe na lista tbm mais blocos pra construir, uma mesa nova tipo masonary".
Ler: CONTRATOS §Craft, §ObjetoMundo.
Teste: `tests/test_mesa_de_pedreiro.gd`, `tests/test_paridade.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `scripts/itens/craft.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/carpintaria.gd`, `scripts/mundo/modelos.gd`, `scripts/mundo/obras.gd`, `scripts/ui/mochila.gd`, `scripts/mundo/lascas.gd`, `assets/icones/mesa_pedreiro.png`, `assets/icones/mesa_pedreiro.png.import`, `assets/icones/fundacao.png`, `assets/icones/fundacao.png.import`, `assets/icones/piso.png`, `assets/icones/piso.png.import`, `assets/icones/piso_escada.png`, `assets/icones/piso_escada.png.import`, `assets/icones/parede.png`, `assets/icones/parede.png.import`, `assets/icones/parede_porta.png`, `assets/icones/parede_porta.png.import`, `assets/icones/parede_janela.png`, `assets/icones/parede_janela.png.import`, `assets/icones/telhado.png`, `assets/icones/telhado.png.import`
Fazer:
- `mesa_pedreiro`, estação `mason`: 8 madeiras e 6 pedras, desde o começo do jogo. Uma célula, com tampo de pedra, marreta e talhadeira.
- Perto dela: fundação (2 madeiras e 6 pedras), piso (3 madeiras), piso com escada (5), parede (3), parede com porta (4), parede com janela (4), telhado (4). Só madeira e a pedra da base.
- A descrição de cada uma diz onde ela vai.
- Com a mesa aberta, a oficina da mochila mostra só as receitas dela.
- Ícone das oito, feito por `tools/icones.tscn`.
Pronto quando: o teste passa e uma casa de um cômodo sai com umas 5 árvores.
Na mão: faça a mesa, abra, fabrique uma casa e monte.
Não fazer: blocos soltos, pedra e tijolo como material de peça.

## L24 Blocos soltos: tábua, pedra e tijolo de pedra
O dono quer "pecas prontas e uns blocos": o bloco solto é pro detalhe, o degrau e o buraco que sobrou.
Ler: CONTRATOS §Blocos, §MalhaChunk, §Mapa.
Teste: `tests/test_blocos_soltos.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/modelos.gd`, `scripts/mundo/carpintaria.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sons.gd`, `scripts/ui/toque.gd`, `scripts/ui/mochila.gd`, `referencia/chao_leve.py`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `data/itens.json`, `data/receitas.json`, `assets/icones/bloco_tabua.png`, `assets/icones/bloco_tabua.png.import`, `assets/icones/tijolo_pedra.png`, `assets/icones/tijolo_pedra.png.import`
Fazer:
- Dois blocos novos no fim do enum, `TABUA` e `TIJOLO`: os números de antes não mudam. Pedra se coloca do jeito que sai da rocha, sem receita.
- Na mesa de pedreiro: 1 madeira dá 2 blocos de tábua; 4 pedras dão 4 tijolos.
- Quebrado volta inteiro: tábua em 4 golpes na mão, tijolo em 12 na mão e menos com picareta.
- Encostam em peça da casa, como em bloco, e coisa se apoia neles.
- Desenho próprio nas duas pinturas, saído de `referencia/chao_leve.py`; som, lasca e cor no mapa.
Pronto quando: o teste passa e na foto dá pra dizer qual é qual, na Leve e na Alta.
Na mão: faça um degrau na frente da porta e uma mureta.
Não fazer: escada, meio bloco, vidro.

## L25 Montar na visão de cima
Na 1ª e na 3ª pessoa cada peça sai com um aperto. Na visão de cima a câmera fica a 20 m, e a procura da vaga não chega lá.
Ler: CONTRATOS §CameraRig, §Peca.
Pode mexer: `scripts/jogador/jogador.gd`, `scripts/sistemas/encaixe.gd`, `scripts/sistemas/construcao.gd`
Fazer:
- De cima, a mira das peças começa um pouco acima da cabeça do boneco, no mesmo raio do cursor ou do dedo.
- Parede vai na borda mais perto do ponto do chão que se aponta; piso e telhado, em cima das paredes apontadas.
- Montar uma casa grande não engasga: procurar a vaga e refazer o desenho cabem num quadro.
Pronto quando: a simulação `casa` monta um cômodo e uma casa em L com `MODO=2`, sem falha.
Na mão: V até a visão de cima, e monte uma casa de dois cômodos.
Não fazer: girar a câmera sozinha, esconder parede.

## L26 Tocha na parede sem sombra na qualidade Leve
Medido no aparelho do dono em 25/12/2026: a casa de 28 peças não muda nada (38 quadros por segundo com e sem ela), mas três tochas na parede derrubam de 40 pra 17. Sem a sombra delas, 40. Casa pede tocha.
Ler: CONTRATOS §Qualidade.
Teste: `tests/test_sombra_da_tocha.gd`
Pode mexer: `scripts/sistemas/fogo.gd`, `scripts/nucleo/qualidade.gd`, `scripts/nucleo/principal.gd`
Fazer:
- Na Leve, tocha e lampião presos não fazem sombra. Na Média e na Alta continua como era.
- Trocar a qualidade nas opções vale na hora, pras que já estão no mundo e pras novas.
Pronto quando: o teste passa e a foto da casa de noite, na Leve, continua boa.
Na mão: pregue três tochas na casa e troque a qualidade.
Não fazer: limite de tochas, mexer na luz da mão ou na fogueira.

## L27 Rolar com o dedo em qualquer lugar da lista
Queixa do dono em 25/12/2026: "o scroll só pega se eu acertar a barra de scroll e não na lista". Reproduzido com dedo de mentira: o cartão da receita, o botão Fabricar, o cartão da jornada e o botão da página seguram o toque (`mouse_filter` padrão), e o arrasto não chega na lista.
Ler: CONTRATOS §Toque.
Teste: `tests/test_rolar_lista.gd`
Pode mexer: `project.godot`, `scripts/ui/cartao_receita.gd`, `scripts/ui/jornada.gd`, `scripts/ui/mochila.gd`, `scripts/ui/menu.gd`, `scripts/ui/tela_opcoes.gd`
Fazer:
- Arrastar em cima de cartão, botão ou texto rola: oficina, jornada, diário, partidas do menu e opções.
- Começou a rolar, o botão embaixo do dedo não vale. Dedo que só treme ainda é toque.
- Barra de volume: dedo de lado muda o valor, dedo pra cima ou pra baixo rola e o valor fica como estava.
Pronto quando: o teste passa e a simulação `fabricar` não falha.
Na mão: no celular, role a oficina começando em cima de um Fabricar.
Não fazer: mudar tamanho ou lugar de nada.

## L28 Mochila grande no celular
Queixa do dono em 25/12/2026: "tá chato a troca de abas [...] talvez só melhor isso e deixar maior melhore uns 100%". Medido: aba e Fabricar têm uns 4 mm no aparelho dele, e o dedo pede 9.
Ler: CONTRATOS §Toque, §Craft, §Construcao.
Teste: `tests/test_mochila_no_dedo.gd`
Pode mexer: `scripts/ui/tamanhos.gd`, `scripts/ui/tamanhos.gd.uid`, `scripts/ui/botao_dedo.gd`, `scripts/ui/botao_dedo.gd.uid`, `scripts/ui/oficina.gd`, `scripts/ui/oficina.gd.uid`, `scripts/ui/mochila.gd`, `scripts/ui/cartao_receita.gd`, `scripts/ui/jornada.gd`, `scripts/ui/slot.gd`, `scripts/ui/estilo.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/tela_diario.gd`, `scripts/ui/pausa.gd`, `scripts/ui/menu.gd`, `scripts/sistemas/construcao.gd`
Fazer:
- No celular a mochila usa quase a tela toda. As abas viram botões grandes, com desenho, na lateral esquerda; Mapa e Fechar embaixo delas.
- Aba, filtro, Fabricar, Mapa e Fechar com 9 mm ou mais; slot do maior tamanho que couber. Letra uns 30% maior.
- Abre na aba em que ele fechou. Perto de uma mesa, a oficina já vem nas receitas da mais próxima; "Todos" mostra o resto.
- O que dá pra fabricar agora vem primeiro. A ordem não muda enquanto ele fabrica.
- Segurar Fabricar faz vários, e para quando acaba o material ou o lugar.
- Baú e máquina: mochila do lado, com os mesmos tamanhos. A regra da fornalha não muda.
- Com a tela cheia sobra pouco lugar fora: um lugar "Jogar fora" na mochila joga no chão o que está no dedo.
- As medidas ficam num lugar só, pra tela nova da fornalha usar.
Pronto quando: o teste passa, e as fotos mostram celular grande e PC igual a antes.
Na mão: no celular, abra perto da mesa, role, segure Fabricar, troque de aba, mexa no baú.
Não fazer: receita, regra de fornalha, trocar de aba deslizando.

## L29 Mudas pra plantar
Pedido do dono em 25/12/2026: "Sinto que falta sapplings tbm".
Ler: CONTRATOS §ObjetoMundo, §Mundo, §Pessoa e Pedidos, §Mapa, §Persistência.
Teste: `tests/test_mudas.gd`, `tests/test_objetos.gd`, `tests/test_arbusto.gd`
Pode mexer: `scripts/mundo/pomar.gd`, `scripts/mundo/pomar.gd.uid`, `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/sons.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/toque.gd`, `scripts/ui/dicas.gd`, `data/itens.json`, `assets/modelos/muda_arvore.glb`, `assets/modelos/muda_arvore.glb.import`, `assets/modelos/muda_mata.glb`, `assets/modelos/muda_mata.glb.import`, `assets/modelos/muda_pinheiro.glb`, `assets/modelos/muda_pinheiro.glb.import`, `assets/modelos/muda_brejo.glb`, `assets/modelos/muda_brejo.glb.import`, `assets/modelos/muda_arbusto.glb`, `assets/modelos/muda_arbusto.glb.import`, `assets/icones/muda_arvore.png`, `assets/icones/muda_arvore.png.import`, `assets/icones/muda_mata.png`, `assets/icones/muda_mata.png.import`, `assets/icones/muda_pinheiro.png`, `assets/icones/muda_pinheiro.png.import`, `assets/icones/muda_brejo.png`, `assets/icones/muda_brejo.png.import`, `assets/icones/muda_arbusto.png`, `assets/icones/muda_arbusto.png.import`, `referencia/modelos/muda_arvore.json`, `referencia/modelos/muda_mata.json`, `referencia/modelos/muda_pinheiro.json`, `referencia/modelos/muda_brejo.json`, `referencia/modelos/muda_arbusto.json`
Fazer:
- Árvore cortada solta 0, 1 ou 2 mudas do tipo dela, pouco mais de uma em média. Arbusto quebrado solta sempre a dele.
- Planta com o botão de colocar, em terra, grama, lama ou neve, a céu aberto. Um aperto, uma muda. Recusou, diz por quê e a muda fica na mão.
- Muda, árvore nova (metade do tamanho) e árvore de verdade, que dá a mesma madeira e muda. Três dias ao todo, perto ou longe do jogador. As duas primeiras não seguram o corpo.
- Não vira árvore com gente ou bicho encostado, com bloco posto ou telhado em cima, nem a 3 blocos de peça da casa: espera. Perto da casa também não se planta árvore; arbusto pode.
- Entre dois troncos sobra sempre uma passagem. No lugar em que se acorda não se planta.
- Muda pequena se pega de volta com E. A nova, quebrada, devolve a muda.
- Quem foi plantado e cortado não volta sozinho. Árvore da ilha não renasce encostada numa plantada, nem perto de construção (essa regra já existe: o teste passa a cobrar).
- Save próprio (`pomar`), com o lugar contado de `Mundo.MEIO`.
- Árvore plantada aparece no mapa, e some dele quando cai.
- Dica com a muda na mão, até plantar a primeira.
Pronto quando: o teste passa, partida antiga abre igual e partida com pomar vai e volta inteira.
Na mão: corte umas árvores, plante um pomar do lado da casa, espere 3 dias.
Não fazer: adubo, regar, fruta em árvore, receita.

## L30 Botões do mapa do tamanho do dedo
No celular, os botões da tela do mapa e da ficha do marcador ficaram com o tamanho de antes da L28.
Ler: CONTRATOS §Tamanhos, §Mapa.
Teste: `tests/test_mapa_no_dedo.gd`
Pode mexer: `scripts/ui/tela_mapa.gd`, `scripts/ui/ficha_marcador.gd`
Fazer:
- No celular, todo botão do mapa e da ficha com 9 mm ou mais, letra maior, dentro da folga dos lados. A ficha cabe na altura da tela e não tapa o lugar que se marca.
- No PC, igual a antes.
Pronto quando: o teste passa e as fotos mostram antes e depois.
Na mão: no celular, abra o mapa, crie, mude a cor e apague um marcador.
Não fazer: botão novo, mexer no desenho do mapa.

## L31 Fornalha a lenha, e a elétrica
Pedido do dono em 25/12/2026: "a fornalha com energia pede madeira kkkkk oq é estranho, falta um recurso carvão [...] fornalha deveria ter os slots ao invés de interface de craft e uma forma de dar upgrade permanente pra fornalha elétrica". Hoje a madeira está dentro da receita do lingote, então quem funde com energia gasta madeira também. Aqui entra a conta; a tela é a L32 e o melhoramento é a L33.
Ler: CONTRATOS §Maquina, §Fabrica, §Energia, §Craft, §Qualidade.
Teste: `tests/test_fornalha.gd`, `tests/test_automacao_na_jornada.gd`
Pode mexer: `scripts/sistemas/maquina.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/engenho.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/sons.gd`, `scripts/jogador/fiacao.gd`, `scripts/mundo/obras.gd`, `scripts/mundo/lascas.gd`, `scripts/itens/craft.gd`, `data/itens.json`, `data/receitas.json`, `data/constantes.json`, `assets/modelos/fornalha_eletrica.glb`, `assets/modelos/fornalha_eletrica.glb.import`, `assets/modelos/carvao.glb`, `assets/modelos/carvao.glb.import`, `assets/modelos/carvao_pedra.glb`, `assets/modelos/carvao_pedra.glb.import`, `assets/icones/fornalha_eletrica.png`, `assets/icones/fornalha_eletrica.png.import`, `assets/icones/carvao.png`, `assets/icones/carvao.png.import`, `assets/icones/carvao_pedra.png`, `assets/icones/carvao_pedra.png.import`, `referencia/modelos/fornalha_eletrica.json`, `referencia/modelos/carvao.json`, `referencia/modelos/carvao_pedra.json`
Fazer:
- O que queima tem `queima` em `data/itens.json`, contado em madeiras: madeira 1, carvão vegetal (`carvao`) 4, carvão de pedra (`carvao_pedra`) 6. Uma madeira dá 8 s de fogo na fornalha e 20 s no gerador, que passa a aceitar os três.
- Fornalha comum: três lugares (`entra`, `fogo`, `sai`). Funde sozinha, uma coisa a cada 4 s, sem energia. O fogo só gasta enquanto funde: sem minério, o que sobrou espera.
- A madeira sai das receitas de lingote. Duas madeiras em `entra` viram um carvão vegetal.
- `fornalha_eletrica`: construção à parte, com a cara dela. Só pede fio, funde em 2 s, não tem `fogo`. A comum não aceita fio e diz por quê. Quebrada, cai a elétrica inteira, com o que tinha dentro.
- Esteira: na comum, o que queima vai pro `fogo` e o resto pra `entra`. Na elétrica, madeira entra pra virar carvão, e carvão passa direto pro `sai`, pra uma linha antiga não entupir. Só o que está pronto sai.
- O que a fornalha termina conta na jornada como fabricado. `fundiu_sozinha` é só da elétrica.
- Lingote não se fabrica mais à mão: o cartão continua na lista e diz que se faz na fornalha.
- Fogo, fumaça, luz e som só com ela trabalhando. A luz nunca faz sombra.
Pronto quando: os testes passam.
Na mão: ponha cobre e madeira numa fornalha sem fio e espere 4 s.
Não fazer: tela nova, melhoramento, carvão na caverna, partida antiga.

## L32 A tela da fornalha, com os lugares
Do mesmo pedido: "fornalha deveria ter os slots ao invés de interface de craft". A referência dele é o Minecraft.
Ler: CONTRATOS §Maquina, §Tamanhos, §Pessoa e Pedidos, §Toque.
Teste: `tests/test_tela_fornalha.gd`, `tests/test_mochila_no_dedo.gd`
Pode mexer: `scripts/ui/painel_fornalha.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/oficina.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/pedidos.gd`, `scripts/sistemas/maquina.gd`
Fazer:
- Fundir (dois lugares, por causa do bronze), Fogo embaixo e Pronto do lado, com a seta enchendo e a chama baixando. A elétrica não tem Fogo: no lugar, um raio aceso quando tem energia.
- Chegou mais coisa diferente pela esteira do que cabe? Aparece mais um lugar. Nada fica escondido.
- Cada lugar só aceita o que é dele, e o que não serve fica na ponta do mouse. Madeira vale nos dois: em Fundir vira carvão.
- Shift + clique na mochila: na comum, o que queima vai pro Fogo; o resto vai pra Fundir.
- Com a tela de uma máquina aberta o mundo continua parado, mas a fábrica anda: dá pra ver o lingote sair.
- O recado diz o que está fundindo, ou o que falta.
- Sai o botão "Fundir à mão". No celular, os tamanhos da L28.
Pronto quando: os testes passam e as fotos nos dois modos de toque e no PC estão boas.
Na mão: funda três cobres com uma madeira e depois um bronze, no PC e no celular.
Não fazer: melhoramento, carvão na caverna.

## L33 Kit elétrico: a fornalha vira elétrica pra sempre
Do mesmo pedido: "uma forma de dar upgrade permanente pra fornalha elétrica".
Ler: CONTRATOS §Craft, §Fabrica, §Maquina, §ObjetoMundo, §Pessoa e Pedidos.
Teste: `tests/test_kit_eletrico.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `scripts/sistemas/maquina.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/estrutura.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/pedidos.gd`, `scripts/ui/tela_maquina.gd`, `assets/modelos/kit_eletrico.glb`, `assets/modelos/kit_eletrico.glb.import`, `assets/icones/kit_eletrico.png`, `assets/icones/kit_eletrico.png.import`, `referencia/modelos/kit_eletrico.json`, `assets/modelos/fornalha_eletrica.glb`, `referencia/modelos/fornalha_eletrica.json`, `assets/icones/fornalha_eletrica.png`
Fazer:
- `kit_eletrico`, feito na oficina mecânica depois do objetivo 7: 3 fios de cobre, 2 lingotes de ferro e 1 de bronze.
- Com o kit na mão, E na fornalha instala. Na tela dela também há o botão "Virar elétrica", que só aparece quando o kit já se fabrica; sem o kit, diz onde se faz.
- Vira na hora, no mesmo lugar e virada pro mesmo lado, com o que tinha dentro. O que estava no Fogo volta pra mochila; se não couber, cai no chão. O kit é gasto.
- Vai no save, e não volta atrás. Numa elétrica o kit não faz nada.
- É um pedido (`melhorar`), como os outros que mudam o mundo.
Pronto quando: o teste passa.
Na mão: ponha o kit numa fornalha acesa e ligue o fio.
Não fazer: kit pra outra máquina, tirar o kit de volta.

## L34 A fornalha da partida antiga
A fornalha que já andava com energia não pode parar quando ele abrir a versão nova. Combinado em 25/12/2026: ela vira elétrica de graça.
Ler: CONTRATOS §Fabrica, §Energia, §Maquina, §Persistência.
Teste: `tests/test_fornalha_antiga.gd`
Pode mexer: `scripts/sistemas/fabrica.gd`, `scripts/sistemas/energia.gd`, `scripts/sistemas/maquina.gd`
Fazer:
- Save antigo se conhece pela fornalha gravada sem `combustivel`. Save de agora não muda nada ao abrir.
- Vira elétrica a que tem fio preso, e a que recebia energia pela esteira encostada: basta haver roda ou gerador na rede, mesmo apagado na hora. A energia continua atravessando ela de uma esteira pra outra.
- O que estava dentro fica dentro. A madeira que ia junto com o minério vira carvão.
- A que fica a lenha passa a madeira pro Fogo e já anda sozinha.
Pronto quando: o teste passa, e uma fábrica feita na versão que está no celular dele abre, vira elétrica e continua produzindo, sem perder item.
Não fazer: mudar o número da versão do save.

## L35 Carvão na caverna
Do mesmo pedido: "falta um recurso carvão, seja feito atrávez de madeira queimando madeira ou minerado".
Ler: CONTRATOS §Blocos, §Filoes, §Gerador, §MalhaChunk, §Craft.
Teste: `tests/test_carvao.gd`, `tests/test_paridade.gd`, `tests/test_blocos_soltos.gd`, `tests/test_veios.gd`, `tests/test_riqueza.gd`, `tests/test_mapa.gd`, `tests/test_c1_malha.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/filoes.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/lascas.gd`, `scripts/sistemas/sons.gd`, `scripts/jogador/acoes.gd`, `data/receitas.json`, `referencia/chao_leve.py`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `assets/modelos/veio_carvao.glb`, `assets/modelos/veio_carvao.glb.import`, `referencia/modelos/veio_carvao.json`
Fazer:
- Bloco `CARVAO`, em filão de 2 a 4 na parede, e `veio_carvao` no chão. Mais no andar de cima, já perto da boca. A picareta primitiva tira. Cada bloco dá 3, cada veio 4.
- O que já nascia não muda de lugar: o sorteio dele é à parte. Na partida antiga aparece só onde ainda é pedra, e veio não nasce em lugar construído nem cavado.
- Cacos quadrados e pretos com um fio claro, diferentes da pepita, do cristal e da faixa, nas duas pinturas e à luz da tocha. No mapa sai como pedra.
- O número do bloco no desenho passa de 16 pra 64 lugares, pra caber o que vem depois.
- Tocha também se faz com carvão, de qualquer um dos dois: 1 graveto e 1 carvão dão 4.
- A conta da fábrica grande agora soma o fogo.
Pronto quando: os testes passam, a partida antiga abre igual menos o carvão, e na foto com tocha dá pra dizer qual é qual sem ler nada.
Na mão: entre numa caverna só com a picareta primitiva e saia com carvão.
Não fazer: carvão fora da caverna.

## L36 Jornada e dica da fornalha
A jornada e as descrições ainda contam a fornalha de antes: lingote feito na lista, e energia em qualquer uma.
Ler: CONTRATOS §Progressao.
Teste: `tests/test_dica_da_fornalha.gd`
Pode mexer: `data/objetivos.json`, `data/receitas.json`, `scripts/ui/dicas.gd`, `scripts/ui/mochila.gd`
Fazer:
- O objetivo do cobre diz onde vai o minério e onde vai a madeira ou o carvão. O da produção elétrica fala do kit. As condições não mudam: quem já fez continua com feito.
- Dica com fornalha no chão e minério na mochila, até o primeiro lingote.
- Na mochila, madeira e carvão dizem que queimam, e quanto valem.
Pronto quando: o teste passa.
Na mão: comece uma partida e vá até o primeiro lingote só com o que a tela diz.
Não fazer: objetivo novo.

## L37 Bicho que te vê e fica bravo
Do dono, em 25/12/2026: "ainda senti o paia os lobos me caçando ao invés de me ver próximo e ficarem bravos". Hoje a matilha nasce por causa dele e vem de longe atrás dele.
Ler: CONTRATOS §Animal, §Ataque, §Atencao.
Teste: `tests/test_atencao.gd`, `tests/test_matilha.gd`, `tests/test_lobos.gd`, `tests/test_caca.gd`, `tests/test_animais.gd`, `tests/test_clima.gd`, `tests/test_duas_pessoas.gd`
Pode mexer: `scripts/sistemas/atencao.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/lobo.gd`, `scripts/sistemas/fauna.gd`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`
Fazer:
- Uma peça só, `Atencao`, que todo inimigo usa com os seus números: calmo, desconfia, encara, bravo, procura, e volta a ficar calmo.
- Só sabe de gente pelo que viu ou ouviu. Distância, costas, parede, morro, tronco e arbusto decidem se vê. Correr e bater se ouve de mais longe.
- Encara pelo menos 1 s antes de atacar. Ataca quem continua chegando. O lobo ataca também quem corre dali; o javali deixa ir. Quem apanha ataca na hora, e o bando junto.
- Recuar andando acalma. Sumiu de vista: vai aonde viu por último, procura e desiste. Também desiste de quem foi longe, de quem não alcança e, o lobo de dia, de quem saiu da mata.
- De noite o lobo encara de mais longe e não tem paciência com quem fica parado, mas ainda precisa ver.
- A matilha mora na mata e na serra: nasce a 26 m ou mais, fora da vista, e passeia em volta de onde mora. De noite ronda mais longe. Nenhum bicho nasce onde alguém está olhando.
- Olhar custa: quatro vezes por segundo, cada bicho num quadro diferente. O limite de bichos vivos não sobe.
Pronto quando: os testes passam.
Na mão: chegue perto de um lobo na mata, recue quando ele rosnar, e depois insista.
Não fazer: mexer no golpe avisado, bicho novo, andar agachado.

## L38 O jeito do bicho
O dono olha jeito, não número: tem que parecer bicho vivo, não máquina que persegue.
Ler: CONTRATOS §Atencao, §Animal, §Sons.
Teste: `tests/test_rotina.gd`, `tests/test_caca.gd`, `tests/test_atencao.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/lobo.gd`, `scripts/sistemas/atencao.gd`, `scripts/sistemas/pose_de_bicho.gd`, `scripts/sistemas/olhos_no_escuro.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/sons.gd`, `scripts/ui/dicas.gd`, `referencia/sons/gerar.py`, `assets/sons/ameaca_1.wav`, `assets/sons/ameaca_1.wav.import`, `assets/sons/ameaca_2.wav`, `assets/sons/ameaca_2.wav.import`, `assets/sons/ronca_1.wav`, `assets/sons/ronca_1.wav.import`
Fazer:
- Calmo, o lobo anda, fareja o chão, deita e uiva; o bando fica junto. De noite deita menos e anda mais.
- Pose pra cada momento, que se leia de longe numa tela de celular: cabeça erguida quando desconfia; encarando, baixo na frente, pelo em pé e tremendo mais conforme o pavio acaba; procurando, focinho no chão de um lado pro outro.
- Som próprio de ameaça, longo e baixo, diferente do rosnado que avisa o golpe.
- O olho do lobo que te olha brilha, de noite mais. É o que se vê de longe na tela do celular.
- Dica na primeira vez que um bicho encara: recue andando, sem correr.
Pronto quando: o teste passa e o vídeo mostra o lobo quieto, notando, encarando, a pessoa recuando e escapando, e depois insistindo e apanhando.
Na mão: fique de longe olhando uma matilha por um minuto.
Não fazer: marca nova em cima do bicho.

## L39 Quem está parado não provoca
Se é o bicho que passeia até perto de quem corta uma árvore, ele não pode atacar: a pessoa não fez nada.
Ler: CONTRATOS §Atencao.
Teste: `tests/test_atencao.gd`
Pode mexer: `scripts/sistemas/atencao.gd`
Fazer:
- O pavio só queima pra quem andou na direção dele. Quem ficou parado é encarado, e ele sai de perto.
- De noite o lobo continua sem paciência com quem fica parado.
Pronto quando: o teste passa.
Na mão: corte árvore com um javali por perto.
Não fazer: mudar as distâncias.

## L40 O ogro e a luta dele
Do dono, em 25/12/2026: "ogros grandes que tenham padrões de ataques mais complexos".
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Sons.
Teste: `tests/test_ogro.gd`, `tests/test_aviso.gd`
Pode mexer: `scripts/sistemas/ogro.gd`, `scripts/sistemas/pose_de_ogro.gd`, `scripts/sistemas/marca_no_chao.gd`, `scripts/sistemas/marca_no_chao.gdshader`, `scripts/sistemas/marca_de_golpe.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/atencao.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/lascas.gd`, `data/constantes.json`, `data/itens.json`, `assets/modelos/ogro.glb`, `assets/modelos/ogro.glb.import`, `referencia/modelos/ogro.json`, `assets/modelos/couro_ogro.glb`, `assets/modelos/couro_ogro.glb.import`, `referencia/modelos/couro_ogro.json`, `assets/icones/couro_ogro.png`, `assets/icones/couro_ogro.png.import`, `referencia/sons/gerar.py`, `assets/sons/ogro_1.wav`, `assets/sons/ogro_1.wav.import`, `assets/sons/ogro_2.wav`, `assets/sons/ogro_2.wav.import`, `assets/sons/urro_1.wav`, `assets/sons/urro_1.wav.import`, `assets/sons/resmunga_1.wav`, `assets/sons/resmunga_1.wav.import`, `assets/sons/resmunga_2.wav`, `assets/sons/resmunga_2.wav.import`, `assets/sons/ergue_1.wav`, `assets/sons/ergue_1.wav.import`, `assets/sons/gira_1.wav`, `assets/sons/gira_1.wav.import`, `assets/sons/dispara_1.wav`, `assets/sons/dispara_1.wav.import`, `assets/sons/porretada_1.wav`, `assets/sons/porretada_1.wav.import`, `assets/sons/passo_ogro_1.wav`, `assets/sons/passo_ogro_1.wav.import`, `assets/sons/passo_ogro_2.wav`, `assets/sons/passo_ogro_2.wav.import`, `assets/sons/ronco_1.wav`, `assets/sons/ronco_1.wav.import`
Fazer:
- Uns 3 blocos de altura, de verdade: o corpo que bate em parede também é grande. Sobe um degrau, não entra em buraco de gente.
- Três golpes, sempre na mesma ordem: porretada, porretada, varrida. A porretada cai num círculo no chão e o porrete fica preso: é a hora de bater. A varrida pega em volta, mas passa por cima de quem está colado nele. De longe, uma investida em linha.
- A área de cada golpe aparece no chão, onde ela vai cair, e enche até a hora. O desenho e a conta são os mesmos.
- Na metade da vida ele urra e fica mais rápido. Nenhum golpe novo. Nenhum golpe mata quem está inteiro.
- Golpe forte não interrompe nem empurra ele.
- Não sai de perto de casa: passou da coleira, larga a briga, volta e sara depressa.
- Calmo, senta perto do fogo, coça a barriga, passeia; de noite dorme e quase não repara.
- Os números todos numa linha só, em `Animal.ESPECIES`, menos a vida, que mora em `constantes.json` com a dos outros.
Pronto quando: o teste passa.
Na mão: lute só com a espada de cobre, e tente vencer sem rolar.
Não fazer: onde ele mora no mapa, golpe a mais, sangue.

## L41 Onde o ogro mora
Do dono, em 25/12/2026: "ogros grandes". Decidido na noite: mora na serra da ilha que ele já joga, visível de longe, e derrotado demora dias pra voltar.
Ler: CONTRATOS §Persistência, §Terreno, §Animal, §Atencao.
Teste: `tests/test_covil.gd`
Pode mexer: `scripts/sistemas/covil.gd`, `scripts/sistemas/ogro.gd`, `scripts/sistemas/pose_de_ogro.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/frio.gd`, `scripts/mundo/objetos.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/dicas.gd`, `data/receitas.json`
Fazer:
- Um lugar só, no alto da serra, o mesmo sempre na mesma ilha. Longe do começo, de boca de caverna, de ruína e do que ele construiu. Guardado contado do centro da ilha.
- Nunca nasce em cima de coisa construída, nem dentro de árvore, nem à vista. Se ele construir no lugar, o ogro muda de lugar na volta seguinte.
- Vale na partida antiga: ele aparece sem precisar de ilha nova.
- Uma fogueira com ossos do lado, e uma coluna de fumaça que se vê de longe. A fogueira dele esquenta quem está com frio.
- Derrotado, o fogo apaga e ele volta em 5 dias. Isso vai no save. Fechar o jogo no meio da luta não vale: ele volta inteiro.
- Lobo não chega perto de onde ele mora.
- Dica, pra quem já tem uma espada e ainda não viu o ogro: tem fumaça na serra, e pra que lado.
- O couro nunca é inútil: enquanto não houver outro uso, um couro se corta em três peles.
Pronto quando: o teste passa, e `partida_prova.sh` mostra só o covil de novo.
Na mão: abra a partida de sempre e siga a fumaça.
Não fazer: marcador pronto no mapa, mexer no terreno.

## L42 O peso da luta do ogro
O dono olha jeito e encaixe: a luta mais esperada tem que parecer grande do começo ao fim.
Ler: CONTRATOS §Animal, §Ataque.
Teste: `tests/test_barra_de_luta.gd`
Pode mexer: `scripts/sistemas/queda_do_ogro.gd`, `scripts/sistemas/ogro.gd`, `scripts/sistemas/pose_de_ogro.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/marca_no_chao.gdshader`, `scripts/sistemas/covil.gd`, `scripts/jogador/contorno.gd`, `scripts/ui/barra_de_luta.gd`, `scripts/ui/barra.gd`, `scripts/ui/dicas.gd`, `data/constantes.json`
Fazer:
- Barra de vida com o nome dele, no alto da tela, só enquanto a luta dura e pra quem está perto. A parte perdida some devagar. A barrinha comum e o contorno da mira não aparecem nele, e na luta somem o objetivo (no celular) e as dicas de iniciante.
- Derrotado, cambaleia, cai de joelhos e depois de cara, com o chão tremendo. Fica caído um pouco e some na neve.
- Dormindo, ronca, e um "z" sobe da cabeça.
- Vida e tempos acertados por um roteiro que luta de verdade com cada espada.
Pronto quando: o teste passa, e o vídeo mostra a luta inteira, do primeiro olhar até a queda.
Na mão: lute no celular e diga se o aviso dá tempo.
Não fazer: música de luta, golpe novo.

## L43 O covil escolhido sem soluço
Achar o lugar do ogro levava 69 ms no Mac, uma vez por partida: no celular vira um engasgo.
Ler: CONTRATOS §Ogro.
Teste: `tests/test_covil.gd`
Pode mexer: `scripts/sistemas/covil.gd`, `scripts/sistemas/fogo.gd`
Fazer:
- A mesma escolha, lendo a altura do `Terreno` em vez de medir cada coluna, e olhando de perto só os 40 melhores.
- Derrotado, só o fogo apaga: a lenha, os ossos e o tronco ficam.
Pronto quando: o teste passa, e a escolha cai pra menos da metade do tempo.
Não fazer: mudar a regra de onde ele mora.

## L44 O goblin e o jeito dele
Do dono, em 25/12/2026: "goblin" na lista de inimigos. Combinado: em bando na caverna, e não pode ser lobo de outra cor. Sozinho morre de medo; em bando é atrevido, ri, provoca, bate e sai correndo.
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Sons, §Ogro (corpo de duas pernas).
Teste: `tests/test_goblin.gd`, `tests/test_frio.gd`
Pode mexer: `scripts/sistemas/goblin.gd`, `scripts/sistemas/pose_de_goblin.gd`, `scripts/sistemas/trilha.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/atencao.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/olhos_no_escuro.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/lascas.gd`, `data/constantes.json`, `assets/modelos/goblin.glb`, `assets/modelos/goblin.glb.import`, `referencia/modelos/goblin.json`, `referencia/sons/gerar.py`, `assets/sons/risada_1.wav`, `assets/sons/risada_1.wav.import`, `assets/sons/risada_2.wav`, `assets/sons/risada_2.wav.import`, `assets/sons/goblin_1.wav`, `assets/sons/goblin_1.wav.import`, `assets/sons/goblin_2.wav`, `assets/sons/goblin_2.wav.import`, `assets/sons/atica_1.wav`, `assets/sons/atica_1.wav.import`, `assets/sons/atica_2.wav`, `assets/sons/atica_2.wav.import`, `assets/sons/pavor_1.wav`, `assets/sons/pavor_1.wav.import`
Fazer:
- Corpo de duas pernas, pouco mais alto que a cintura de uma pessoa: orelha que mexe, faca de osso ou porrete, e o que manda no bando usa uma panela na cabeça.
- Em bando, bate um por vez. Quem bateu corre pra longe rindo, e outro toma a vez. Os que esperam rodeiam, pulam e mostram o traseiro, e recuam de quem avança neles.
- A faca é um pulo rápido e fraco; o porrete é mais lento e dói mais. Os dois avisam, e rolar escapa.
- Caiu um: os outros levam um susto e param o que faziam. Sobrou um: ele grita, foge pelo caminho que o leva pra longe da vista, se esconde tremendo e depois volta pra espiar. Encurralado, se encolhe com as mãos na cabeça e não bate.
- Fraco: nunca mais vida que o lobo.
- Solta uma coisa só, do que se acha na caverna: carvão de pedra, minério de cobre, tocha ou cipó.
- Dentro da caverna ele não confunde quem está no andar de cima ou de baixo, e anda por baixo do rio sem achar que é água.
Pronto quando: o teste passa, e na foto dá pra dizer de longe quem está bravo, rindo ou com medo.
Na mão: deixe um só vivo e tente chegar perto.
Não fazer: onde ele mora (L45), roubar item, item novo, moeda.

## L45 A toca dos goblins
Eles moram em sala de caverna, no escuro e longe da boca. Quem entra pela primeira vez, só com picareta primitiva e tocha, pega o carvão da entrada em paz. Acender uma tocha na sala é a defesa.
Ler: CONTRATOS §Cavernas, §Animal, §Construcao, §Persistência, §Ogro (o Covil).
Teste: `tests/test_tocas.gd`
Pode mexer: `scripts/sistemas/tocas.gd`, `scripts/sistemas/goblin.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/construcao.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`
Fazer:
- Uma toca é um lugar fechado: centro, raio e quantos moram. As da caverna saem do plano dela, sempre as mesmas na mesma ilha; sala de ruína (M28) entra pela mesma porta, `morar()`.
- Nasce só em chão a que se chega andando do meio da sala, com teto em cima, fora da vista de todo mundo, e só com alguém no mesmo andar por perto.
- Uma tocha, um lampião ou uma fogueira de gente acesa na sala, ou qualquer construção nela, e ninguém nasce ali.
- No andar de cima, só sala a 44 m ou mais de toda boca.
- Até 8 vivos na caverna inteira. Longe, somem; quem caiu continua caído por 3 dias, e isso vai no save, contado do meio da ilha.
- Uma fogueirinha com ossos no meio, sem sombra: dá pra ver o clarão antes de ver o bando.
- Derrubou todos: o jogo diz que uma tocha acesa ali não deixa eles voltarem.
- Vale na partida antiga.
Pronto quando: o teste passa e a partida antiga abre igual.
Na mão: desça além do primeiro andar, ache o clarão, derrube o bando e deixe uma tocha.
Não fazer: a ruína, marcador no mapa, goblin fora da caverna.

## L46 A luta com o bando, acertada jogando
Um boneco que joga de verdade derrubou o bando em 4 segundos, porque eles ficavam presos na parede da sala; e o vídeo mostrou coisa que o teste não vê.
Ler: CONTRATOS §Atencao, §Ataque.
Teste: `tests/test_goblin.gd`, `tests/test_dica_da_caverna.gd`, `tests/test_tocas.gd`
Pode mexer: `scripts/sistemas/goblin.gd`, `scripts/sistemas/pose_de_goblin.gd`, `scripts/sistemas/tocas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/ui/dicas.gd`, `data/constantes.json`
Fazer:
- Quem recua escorrega pela parede em vez de parar nela, e já recua quando está só encarando.
- Covarde: vai bater quem está pelas costas da pessoa, se houver algum. Metade rodeia por um lado, metade pelo outro.
- Quem leva pancada escapa na hora, sem ficar de guarda aberta. A faca pula de mais longe que o alcance da espada.
- Encolhido, dá pra ver a cara dele. O fogo da sala clareia um pouco mais.
- Nascer e fugir sem engasgo: procura lugar só até achar o bastante, e uma tentativa a cada 3 s. Túnel reto comprido não impede a sala de encher.
- A dica da fumaça da serra não aparece embaixo da terra.
Pronto quando: os testes passam, e o boneco leva de 6 a 25 segundos com a espada de cobre.
Na mão: lute de costas pra parede, e depois no meio da sala.
Não fazer: mais vida que o lobo.

## L47 Escudo
Do dono, em 26/12/2026: "escudo, mais algum mob, essas coisas, te dou essa liberdade". Combinado: vai na segunda mão, no lugar da tocha. Na caverna, ou se enxerga, ou se defende.
Ler: CONTRATOS §Inventario, §Ataque, §Rolamento, §Toque, §Teclas.
Teste: `tests/test_escudo.gd`, `tests/test_escudo_no_jogo.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_paridade.gd`, `tests/test_inputmap.gd`
Pode mexer: `scripts/jogador/escudo.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/pessoa.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/goblin.gd`, `scripts/itens/inventario.gd`, `scripts/ui/toque.gd`, `scripts/ui/lugares_toque.gd`, `scripts/ui/desenho_toque.gd`, `project.godot`, `data/itens.json`, `data/receitas.json`, `tools/icones.gd`, `assets/modelos/escudo_madeira.glb`, `assets/modelos/escudo_madeira.glb.import`, `assets/modelos/escudo_ferro.glb`, `assets/modelos/escudo_ferro.glb.import`, `referencia/modelos/escudo_madeira.json`, `referencia/modelos/escudo_ferro.json`, `assets/icones/escudo_madeira.png`, `assets/icones/escudo_madeira.png.import`, `assets/icones/escudo_ferro.png`, `assets/icones/escudo_ferro.png.import`
Fazer:
- Dois: o de madeira, do começo do jogo e barato; o de ferro, com pele, que segura mais e cansa menos. Sem durabilidade.
- Segurando, o golpe de frente quase não tira vida e custa fôlego. De lado e de costas passa inteiro. O escudo aponta pra onde a câmera olha.
- Defendendo anda na metade da velocidade, não corre, não bate, e o fôlego não volta. Fôlego acabou: a guarda abre por um instante, e parte do golpe passa.
- Aparar: levantar no fim do aviso não dói, não cansa, e quem bateu fica tonto de guarda aberta. Só vale num aperto novo.
- A porretada do ogro não se segura nem se apara: é rolar. A varrida e a investida se seguram.
- Botão direito e LT defendem com arma, ferramenta ou mão vazia. Com o que se coloca, comida ou material na mão, tudo como era.
- No celular, um botão que só existe com o escudo no braço, nos dois modos. Segurar e arrastar gira a câmera. Passa pelo editor, não encosta em ninguém, e se a pessoa já arrumou outro botão ali, procura o lugar livre mais perto.
Pronto quando: os testes passam.
Na mão: brigue com um lobo só com o escudo, depois aparando, depois rolando.
Não fazer: pose, som e dica (L48), durabilidade, bater com o escudo.

## L48 O escudo no corpo, no som e nas dicas
O dono olha jeito e encaixe: escudo é pose. Tem que se ler de longe, na tela do celular, se está erguido, se levou, se aparou e se a guarda abriu.
Ler: CONTRATOS §Escudo, §Golpe, §Ataque, §Sons.
Teste: `tests/test_som_de_tudo.gd`
Pode mexer: `scripts/jogador/pose_de_escudo.gd`, `scripts/jogador/escudo.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/tontura.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/lascas.gd`, `scripts/ui/dicas.gd`, `data/receitas.json`, `referencia/sons/gerar.py`, `assets/sons/segura_madeira_1.wav`, `assets/sons/segura_madeira_1.wav.import`, `assets/sons/segura_madeira_2.wav`, `assets/sons/segura_madeira_2.wav.import`, `assets/sons/segura_ferro_1.wav`, `assets/sons/segura_ferro_1.wav.import`, `assets/sons/segura_ferro_2.wav`, `assets/sons/segura_ferro_2.wav.import`, `assets/sons/apara_1.wav`, `assets/sons/apara_1.wav.import`, `assets/sons/abre_guarda_1.wav`, `assets/sons/abre_guarda_1.wav.import`
Fazer:
- 3ª pessoa: no braço esquerdo, virado pra fora. Erguido, na frente do peito, joelhos dobrados, a arma pronta atrás. Cada pancada empurra ele; aparar empurra pra frente; sem fôlego, o braço é jogado pro lado.
- 1ª pessoa: embaixo, à esquerda, com as costas dele viradas pra quem joga. Erguido, sobe, e a mira continua livre.
- Aparece no retrato da mochila.
- Som de pancada na madeira e no ferro, um tinido claro no aparo e um tombo quando a guarda abre. Lasca de madeira, ou faísca. A tela não pisca vermelho quando o escudo segura.
- Quem foi aparado é empurrado, cambaleia e fica com estrelinhas em volta da cabeça enquanto a guarda está aberta.
- Dicas, até aprender: pôr no braço, defender e aparar, com as palavras de cada jeito de jogar.
Pronto quando: a foto diz de longe em que pé está o escudo, nas duas câmeras.
Na mão: olhe o boneco de frente, de lado e na 1ª pessoa, andando e batendo.
Não fazer: mudar número da L47.

## L49 O escudo no dedo, longe da borda
Filmado na tela dele (1600 x 720): no modo touch o botão do escudo ficava a 2 pixels da borda de baixo, que o Android usa pra gesto.
Ler: CONTRATOS §Toque.
Teste: `tests/test_escudo_no_jogo.gd`
Pode mexer: `scripts/ui/lugares_toque.gd`, `scripts/ui/dicas.gd`, `scripts/jogador/escudo.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/pose_de_escudo.gd`, `scripts/jogador/mao_de_perto.gd`
Fazer:
- O botão fica a 14 pixels ou mais da borda, nos dois modos, em qualquer tela, sem encostar nos outros.
- Conferir a visão de cima e as dicas nos quatro jeitos de jogar.
Pronto quando: o teste passa.
Na mão: no modo touch, segure o escudo e arraste até a beirada.
Não fazer: mudar os outros botões de lugar.

## L50 O dano, com conta
Do dono, em 26/12/2026: "rebalanceia o dano das armas e afins". Medido com um boneco que luta: a espada de ferro mata o lobo com os mesmos 2 golpes da de bronze, e o javali com 1; machado e picareta de ferro empatam com a espada de cobre; o bando de goblins cai em 4 s com a de ferro.
Bater e rolar ele já aprovou: ritmo, alcance, arco, empurrão e aviso ficam. Muda só número de dano e de vida.
Ler: CONTRATOS §Golpe, §Animal, §Ataque.
Teste: `tests/test_dano.gd`, `tests/test_espadas.gd`, `tests/test_animais.gd`, `tests/test_golpe.gd`, `tests/test_goblin.gd`
Pode mexer: `data/itens.json`, `data/constantes.json`, `scripts/sistemas/animal.gd`, `scripts/ui/mochila.gd`
Fazer:
- Dano: lança 5; espadas 4, 6 e 9; machados 2,5, 3, 3,25 e 3,5; picaretas 2, 2,5, 2,75 e 3. Mão e enxada ficam. Nada que já se tem bate menos que antes.
- Vida: lobo 15, goblin 15, javali 17, ogro 580. Coelho e cervo ficam.
- A chifrada do javali tira 10 (antes 7): avisa mais que o bote do lobo, então dói mais.
- A mochila diz "Dano em bicho: 4" de arma e ferramenta.
Pronto quando: os testes passam, e no roteiro de luta cada espada encurta a briga com o lobo, o javali, o bando de goblins e o ogro.
Na mão: derrube um lobo com cada espada, e depois com o machado.
Não fazer: arma nova, mudar ritmo, comida, o que cada bicho solta, dano na pedra e na árvore.

## L51 Armas e ferramentas com modelo novo
Do dono, em 26/12/2026: "remodela as armas e ferramentas". Hoje são só dois desenhos de machado e dois de picareta, pintados conforme o metal: o de cobre e o de ferro só mudam de cor.
Low poly, um pouco mais realista, sem virar outro jogo. Tudo feito na Bigorna.
Teste: `tests/test_armas_na_mao.gd`
Pode mexer: `scripts/mundo/modelos.gd`, `tools/icones.gd`, `assets/modelos/machado1.glb`, `assets/modelos/machado1.glb.import`, `referencia/modelos/machado1.json`, `assets/modelos/machado2.glb`, `assets/modelos/machado2.glb.import`, `referencia/modelos/machado2.json`, `assets/modelos/machado3.glb`, `assets/modelos/machado3.glb.import`, `referencia/modelos/machado3.json`, `assets/modelos/machado4.glb`, `assets/modelos/machado4.glb.import`, `referencia/modelos/machado4.json`, `assets/modelos/picareta1.glb`, `assets/modelos/picareta1.glb.import`, `referencia/modelos/picareta1.json`, `assets/modelos/picareta2.glb`, `assets/modelos/picareta2.glb.import`, `referencia/modelos/picareta2.json`, `assets/modelos/picareta3.glb`, `assets/modelos/picareta3.glb.import`, `referencia/modelos/picareta3.json`, `assets/modelos/picareta4.glb`, `assets/modelos/picareta4.glb.import`, `referencia/modelos/picareta4.json`, `assets/modelos/enxada.glb`, `assets/modelos/enxada.glb.import`, `referencia/modelos/enxada.json`, `assets/modelos/lanca.glb`, `assets/modelos/lanca.glb.import`, `referencia/modelos/lanca.json`, `assets/modelos/tocha.glb`, `assets/modelos/tocha.glb.import`, `referencia/modelos/tocha.json`, `assets/modelos/espada_cobre.glb`, `assets/modelos/espada_cobre.glb.import`, `referencia/modelos/espada_cobre.json`, `assets/modelos/espada_bronze.glb`, `assets/modelos/espada_bronze.glb.import`, `referencia/modelos/espada_bronze.json`, `assets/modelos/espada_ferro.glb`, `assets/modelos/espada_ferro.glb.import`, `referencia/modelos/espada_ferro.json`, `assets/modelos/machado_pedra.glb`, `assets/modelos/machado_pedra.glb.import`, `referencia/modelos/machado_pedra.json`, `assets/modelos/machado_metal.glb`, `assets/modelos/machado_metal.glb.import`, `referencia/modelos/machado_metal.json`, `assets/modelos/picareta_pedra.glb`, `assets/modelos/picareta_pedra.glb.import`, `referencia/modelos/picareta_pedra.json`, `assets/modelos/picareta_metal.glb`, `assets/modelos/picareta_metal.glb.import`, `referencia/modelos/picareta_metal.json`, `assets/icones/machado1.png`, `assets/icones/machado2.png`, `assets/icones/machado3.png`, `assets/icones/machado4.png`, `assets/icones/picareta1.png`, `assets/icones/picareta2.png`, `assets/icones/picareta3.png`, `assets/icones/picareta4.png`, `assets/icones/enxada.png`, `assets/icones/lanca.png`, `assets/icones/tocha.png`, `assets/icones/espada_cobre.png`, `assets/icones/espada_bronze.png`, `assets/icones/espada_ferro.png`
Fazer:
- Cada degrau se conhece pela silhueta, sem ver a cor. Primitivo: galho torto, pedra lascada, cipó verde. Pedra: cabo reto, pedra polida, corda em xis. Cobre: chapa martelada que atravessa o cabo, sem martelo atrás. Ferro: olho forjado, martelo, barba no machado e cinzel na picareta.
- Espadas: a de cobre curta e larga, em cunha, com rebites; a de bronze em folha; a de ferro longa, com guarda.
- Enxada, lança e tocha se fazem com graveto, cipó e pedra: é o que tem que aparecer nelas.
- Metal com o corpo mais escuro e o fio claro. O cabo tem volume, e a amarração se vê.
- O comprimento e o lugar da mão continuam os de hoje, porque as poses e o rastro contam com eles.
- Ícone novo de cada uma.
Pronto quando: o teste passa, e cada uma foi olhada na mão nas duas câmeras, no golpe, no chão e no ícone.
Na mão: passe de uma pra outra na barra, na 1ª e na 3ª pessoa, e bata.
Não fazer: mudar pose, alcance, dano ou receita.

## L52 Os escudos na família das armas
Com as armas novas (L51), o de ferro destoa: a borda é bem mais clara que o corpo do metal delas. E o de madeira se faz com cipó, mas a amarração é de corda.
Pode mexer: `assets/modelos/escudo_madeira.glb`, `assets/modelos/escudo_ferro.glb`, `referencia/modelos/escudo_madeira.json`, `referencia/modelos/escudo_ferro.json`, `assets/icones/escudo_madeira.png`, `assets/icones/escudo_ferro.png`
Fazer:
- O de ferro: metal do mesmo tom da espada e do machado de ferro, borda chanfrada e rebites claros. O azul, a bossa e a pedra vermelha ficam.
- O de madeira: amarrado com cipó verde, e a pedra do meio no tom da pedra das primitivas.
- Tamanho, forma e lugar da alça ficam: a pose da L48 conta com eles.
Pronto quando: a foto com a espada de ferro na outra mão parece um conjunto só, na 1ª e na 3ª pessoa, solto e erguido.
Na mão: ponha o escudo de ferro e a espada de ferro, e defenda.
Não fazer: mudar número, pose ou forma.

## L53 Blocos com desenho do que são
Do dono, em 26/12/2026: "textura dos blocos pra ficar um pouco mais realista mas sem perder o vídeo/low poly". Hoje terra e pedra são quadradinhos de cor sorteada: de perto, ruído. E a Alta faz a conta dela à parte, então cada desenho existe duas vezes.
Um pouco: ele gosta da cara do jogo. Continua com 16 pixels por bloco e poucos tons.
Ler: CONTRATOS §Blocos.
Pode mexer: `referencia/chao_leve.py`, `assets/chao_leve.png`, `referencia/chao/.gdignore`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `tools/chao.sh`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/malha_chunk.gd`, `scripts/nucleo/pintura.gd`
Fazer:
- Terra com torrão, pedrinha e raiz; grama em folhinhas, que desce na borda em tufos; pedra em lascas, no tom das pedras soltas; neve lisa penteada pelo vento; lama com poça, musgo e rastro; ruína cortada, com musgo saindo da junta; tábua com veio; tijolo com quina.
- A pedra em volta do minério é a mesma da parede. O desenho dos quatro minérios fica.
- A cor média de cada camada fica perto da de hoje: de longe, e no mapa, a ilha é a mesma.
- O tom sorteado por bloco quase some, porque virava listra na emenda; no lugar entra uma variação larga, de morro pra morro.
- A Alta passa a usar o mesmo desenho, com relevo e brilho por ponto.
- A Leve não ganha leitura de textura nem conta por ponto, e o arquivo continua com o mesmo tamanho.
- Três versões prontas (`lascas`, `placas`, `suave`), mais a `antigo`: `./tools/chao.sh placas` troca.
Pronto quando: a folha de antes e depois foi olhada nas duas qualidades, sem emenda de um bloco pro outro, e os minérios se reconhecem à luz da tocha de perto e a 7 m.
Na mão: ande pelo campo, cave um morro, entre numa caverna com tocha, suba a serra e passe no pântano.
Não fazer: mudar forma de bloco, colisão, save, cor do mapa ou modelo.

## L54 O mundo cresce em volta da ilha
Do dono, em 25/12/2026: "o mundo tem que ser maior tbm", e a partida que ele já joga tem que continuar igual. Hoje o mapa é só a ilha (256 x 256), tudo fica montado na memória, e o tamanho está escrito em sete shaders e no índice do save.
A ilha dele fica onde está, nas mesmas coordenadas (0 a 255) e com o mesmo índice; o mundo cresce em volta, com coordenada negativa também. Assim a partida antiga não precisa de conversão. Aqui em volta é só mar: as terras novas vêm depois.
Ler: CONTRATOS §Mundo, §Terreno, §MalhaChunk, §MalhaAgua.
Teste: `tests/test_mundo_maior.gd`, `tests/test_mundo.gd`, `tests/test_malha.gd`, `tests/test_malha_agua.gd`, `tests/test_sol_na_caverna.gd`, `tests/test_escuro.gd`, `tests/test_salvar.gd`, `tests/test_mapa.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/arredores.gd`, `scripts/mundo/arredores.gd.uid`, `scripts/mundo/trecho.gd`, `scripts/mundo/trecho.gd.uid`, `scripts/mundo/mapa_da_luz.gd`, `scripts/mundo/mapa_da_luz.gd.uid`, `scripts/mundo/mar_liso.gd`, `scripts/mundo/mar_liso.gd.uid`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/perto_primeiro.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/malha_agua.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/bosque.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/grutas.gd`, `scripts/mundo/gerador.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/agua.gdshader`, `scripts/mundo/agua_leve.gdshader`, `scripts/mundo/relva_corpo.gdshaderinc`, `scripts/mundo/luz_do_ceu.gdshaderinc`, `scripts/mundo/luz_leve.gdshaderinc`, `scripts/sistemas/mapa.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/covil.gd`, `scripts/sistemas/agua.gd`, `scripts/ui/tela_mapa.gd`, `scripts/nucleo/principal.gd`
Fazer:
- O mundo vai de -512 a 767 em x e z. Fora da ilha, só tem blocos na memória o pedaço em que alguém mexeu ou que é de outra ilha (`Trecho`); o resto é mar calculado na hora.
- Chão, água, árvores, mato e enfeite de caverna se montam em volta de quem joga, até onde a qualidade deixa ver, e saem da cena quando ficam longe. A conta da malha roda fora da linha principal, pra andar não engasgar.
- O que saiu da cena volta igual: árvore ferida, fruta colhida, buraco. A água não entra na árvore que está longe, e o ogro escolhe o mesmo lugar.
- Os shaders leem texturas de tamanho fixo, que dão a volta: o mundo cresce e elas não.
- O mapa revela e marca o mundo todo.
Pronto quando: os testes passam, a ilha de casa sai idêntica (blocos, objetos e malhas), e na Leve a memória fica menor que a de hoje.
Na mão: ande até o mar, siga por ele uns 200 m e volte.
Não fazer: ilha nova, barco, mudar o gerador da ilha de casa.

## L55 A partida do mapa pequeno, guardada e provada
A partida do dono só existe no celular, na versão `efb95d3`. Com a L54 ela abre sem conversão, porque o lugar de cada coisa no save não mudou. Falta segurar isso com teste e deixar volta.
Ler: CONTRATOS §Persistência.
Teste: `tests/test_partida_do_mapa_pequeno.gd`, `tests/test_copia_da_partida.gd`, `tests/test_partidas.gd`
Pode mexer: `scripts/nucleo/Salvar.gd`
Fazer:
- `tests/dados/partida_efb95d3.json` é uma partida bem cheia feita na versão do celular. Ela tem que abrir com tudo no lugar e gravar igual.
- O save continua na versão 2 enquanto nada sai da ilha de casa, e aí o jogo de antes ainda abre. Quando algo sai (bloco, construção, item, muda ou gente), vira 3, e o de antes recusa em vez de estragar.
- Na primeira vez que o APK novo abre uma partida do mapa pequeno, guarda uma cópia em `<nome>.mapa_pequeno`, que nenhuma versão seguinte troca. A `.antes` continua como é.
- Cópia se faz ao lado e só depois troca de nome, como o save.
Pronto quando: os testes passam, inclusive com o jogo morrendo no meio de gravar e no meio de copiar.
Na mão: abra uma partida, salve, feche e abra de novo.
Não fazer: mudar o formato do que cada sistema grava.

## L56 O mundo montado aos poucos, sem deixar buraco
Achado com os roteiros e a medida, depois da L54: as árvores agora entram uns poucos objetos por quadro, e o mato nascia embaixo da que ainda não tinha aparecido; quem desmaia longe acorda onde nada está montado; e no PC a ilha inteira levava 3,6 s pra aparecer (antes 1,5 s).
Teste: `tests/test_mundo_maior.gd`
Pode mexer: `scripts/mundo/visao_mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/relva.gd`
Fazer:
- O mato não nasce onde tem coisa que ainda não foi montada.
- Quem aparece de repente em outro canto já encontra chão montado em volta no primeiro quadro.
- Até 4 pedaços calculados ao mesmo tempo, com um teto de tempo por quadro: o PC mostra tudo depressa, e o celular faz um passo por vez.
- `terminar()` monta tudo e não solta mais nada, nos quatro (chão, objetos, mato, e o que estava no meio da conta).
Pronto quando: os testes passam, e o pior quadro andando fica igual ao de antes do mundo maior.
Na mão: desmaie longe de casa e veja a ilha ao acordar.
Não fazer: mudar até onde se enxerga.

## L57 Mar fundo e o barco
Do dono, em 25/12/2026, sobre o mundo maior: ilhas do outro lado do mar e uma terra bem maior, "Os dois são boas ideias". Hoje o mar tem 1 bloco de fundo e se atravessa a pé, então nenhuma ilha precisaria de barco.
Nenhum bloco de 0 a 255 muda: é a ilha dele, com a beirada de mar dela.
Ler: CONTRATOS §Mundo, §Trecho, §CorpoVoxel, §Persistência, §Pedidos.
Teste: `tests/test_barco.gd`, `tests/test_mundo_maior.gd`
Pode mexer: `scripts/mundo/ilhas.gd`, `scripts/mundo/ilhas.gd.uid`, `scripts/mundo/arredores.gd`, `scripts/mundo/trecho.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/modelos.gd`, `scripts/sistemas/barco.gd`, `scripts/sistemas/barco.gd.uid`, `scripts/sistemas/barcos.gd`, `scripts/sistemas/barcos.gd.uid`, `scripts/mundo/estaleiro.gd`, `scripts/mundo/estaleiro.gd.uid`, `scripts/jogador/nado.gd`, `scripts/jogador/nado.gd.uid`, `scripts/jogador/pose_de_remar.gd`, `scripts/jogador/pose_de_remar.gd.uid`, `scripts/jogador/corpo_voxel.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/acoes.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `data/itens.json`, `data/receitas.json`, `assets/icones/barco.png`, `assets/icones/barco.png.import`
Fazer:
- Fora da ilha de casa o mar vai ficando fundo, até 6 blocos. Lá se boia: nadar é lento e gasta fôlego, e sem fôlego se afoga. Um aviso diz isso. Perto da praia continua dando pra andar.
- Barco: 10 madeiras e 4 cipós, na mão, desde o começo do jogo. Com ele na mão, colocar põe na água.
- E (ou A, ou o botão Pegar) entra e sai. Remar é o mesmo comando de andar, nos quatro jeitos de jogar. Só se desce onde dá pé; ele fica onde parou.
- O boneco senta e rema. Na 1ª pessoa se vê a proa e os remos.
- Vai no save, com quem está dentro. Barco fora da ilha de casa conta como coisa fora dela.
- No mapa, o mar escurece aos poucos pra longe da terra.
Pronto quando: os testes passam, e dá pra sair da praia, remar, descer numa ilha e voltar.
Na mão: faça o barco, ponha no mar, reme até perder a praia de vista e volte.
Não fazer: ilha nova, vela, baú no barco, bicho de mar.

## L58 A primeira ilha do outro lado do mar
Do dono, em 26/12/2026: "a ideia é deixar exploração tbm". Exploração é ver uma coisa de longe, querer ir, e valer a viagem.
A Ilha do Farol: pequena, com uma torre de pedra antiga no meio e um caminho em caracol até o topo, onde alguém deixou um baú. O cristal lá de cima brilha de noite e se vê da praia de casa. Lá do alto o mapa ganha o mar em volta.
No celular a neblina fecha a 68 m, então a ilha de longe pede um desenho próprio, barato.
Ler: CONTRATOS §Trecho, §O que se monta, §Gerador, §Persistência.
Teste: `tests/test_arquipelago.gd`
Pode mexer: `scripts/mundo/ilhas.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/ilha.gd.uid`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/arquipelago.gd.uid`, `scripts/mundo/horizonte.gd`, `scripts/mundo/horizonte.gd.uid`, `scripts/mundo/horizonte.gdshader`, `scripts/mundo/horizonte.gdshader.uid`, `scripts/mundo/gerador.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/sistemas/mapa.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/covil.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/dicas.gd`
Fazer:
- `Ilhas` diz onde fica cada ilha, por semente, e quem mora nela: inimigo novo é uma linha lá.
- A ilha só é levantada quando alguém chega perto do mar pro lado dela, fora da linha principal. Quem fica em casa não paga nada. Partida com alguma coisa numa ilha levanta ela antes de abrir.
- De longe se vê a silhueta de cada ilha acima da neblina, também no celular; de fora, a de casa também, pra achar o caminho de volta.
- O baú de ilha nova aparece também na partida antiga, uma vez só.
- Quem pisa numa ilha pela primeira vez lê o nome dela. Uma dica na praia conta que tem terra do outro lado e do que o barco é feito.
Pronto quando: os testes passam em várias sementes, e nas fotos se conhece a ilha da praia de casa.
Na mão: olhe o mar da praia, vá até lá, suba e volte.
Não fazer: a ilha grande, ruína com inimigo, receita que só se acha lá.

## L59 A Terra Grande
Do dono, em 25/12/2026: "o mundo tem que ser maior tbm, além das versões de minério no chao"; e das duas ideias, ilhas novas e uma terra bem maior, "Os dois são boas ideias".
Uma ilha umas 3,5 vezes a de casa, num canto do mundo, com os biomas em tamanho grande: uma serra comprida de dois picos nevados no meio, uma mata inteira de um lado, campo e pântano do outro, dois rios. Quanto mais longe, mais perigoso e mais rico.
Ler: CONTRATOS §Terreno, §Cavernas, §Ruinas, §Filoes, §Goblin.
Teste: `tests/test_a_terra_grande.gd`, `tests/test_arquipelago.gd`
Pode mexer: `scripts/mundo/ilhas.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/horizonte.gd`, `scripts/mundo/horizonte.gdshader`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/terreno.gd`, `scripts/mundo/rio.gd`, `scripts/mundo/ruinas.gd`, `scripts/mundo/grutas.gd`, `scripts/mundo/objetos.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/sistemas/tocas.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/clima.gd`, `scripts/sistemas/barco.gd`, `scripts/sistemas/barcos.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/principal.gd`
Fazer:
- As cavernas, os filões, os rios, as ruínas pequenas e os goblins saem das mesmas regras da ilha de casa, e a de casa não muda em nenhum bloco.
- O que só tem lá: duas cavernas inteiras com minério rico (nenhum veio pobre), matilha de até quatro lobos, e cinco ruínas com baú, sem página do diário.
- Dois terreiros planos com pedras em pé, com rocha inteira embaixo: o lugar guardado pras ruínas grandes do M28 (`Ilha.terreiros`).
- Levantar a ilha não pode engasgar o jogo de quem está no barco.
- Baú de ilha nova só aparece quando alguém pisa lá: antes disso a partida não tem nada fora de casa e abre tão rápido quanto antes.
- No mapa, ilha que só se viu de longe já mostra a forma dela.
Pronto quando: os testes passam em várias sementes, e a memória e o tempo de abrir de quem fica em casa são os mesmos.
Na mão: vá de barco até lá, atravesse a mata e a serra, entre numa caverna, durma fora e volte.
Não fazer: ruína grande por dentro, ogro lá, inimigo novo.

## L60 A ilha pronta fica guardada no aparelho
Achado medindo a L59: levantar a Terra Grande leva 1,2 s no Mac, e num celular fraco pode passar de 10. Indo de barco isso acontece fora da linha principal, com folga. Mas quem tem alguma coisa lá espera por ela toda vez que abre a partida.
Ler: CONTRATOS §Ilhas, §Persistência.
Teste: `tests/test_ilha_guardada.gd`, `tests/test_arquipelago.gd`, `tests/test_a_terra_grande.gd`
Pode mexer: `scripts/mundo/ilha.gd`, `scripts/mundo/arquipelago.gd`, `scripts/mundo/grutas.gd`, `scripts/sistemas/tocas.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Salvar.gd`
Fazer:
- A primeira vez que uma ilha é levantada, o resultado vai pra `user://ilhas/`, comprimido. Da segunda em diante ela sai de lá.
- O arquivo só vale pra mesma versão do jogo, a mesma ilha e a mesma semente. Estragado, cortado no meio ou de outra versão: levanta de novo, sem aviso e sem erro. No projeto, sem carimbo de versão, não guarda nada.
- Fica só o das últimas ilhas usadas: pasta com mais de 6 arquivos perde os mais velhos.
- Só levanta ilha quem entrou num barco ou saiu nadando: chegar na praia de casa não gasta os 30 MB dela.
- Quando a partida tem alguma coisa numa ilha, ela começa a ser levantada junto com a de casa, e não depois.
Pronto quando: os testes passam, e abrir uma partida com coisa na Terra Grande custa pouco mais que abrir uma sem.
Na mão: construa algo lá, feche e abra a partida duas vezes.
Não fazer: guardar a ilha de casa, mudar o formato da partida.

## L61 A Ilha Partida
Sobrou tempo na noite, e com a L58 uma ilha nova é uma forma e um motivo. Do dono, em 26/12/2026: "a ideia é deixar exploração tbm".
Um anel de pedra partido ao meio, aberto pro lado da ilha de casa: de longe são dois chifres com um vão no meio. Pelo vão se entra de barco numa baía calma, e no fundo dela tem um barco grande quebrado, com o que sobrou do acampamento de quem veio nele. Fica do outro lado do mar, longe do Farol.
Ler: CONTRATOS §Ilhas.
Teste: `tests/test_arquipelago.gd`, `tests/test_naufragio.gd`
Pode mexer: `scripts/mundo/ilhas.gd`, `scripts/mundo/ilha.gd`, `scripts/mundo/horizonte.gd`
Fazer:
- Dá pra entrar de barco na baía e descer na areia do fundo. Lá dentro não tem lobo.
- O baú do naufrágio tem remédio, cobre e peças; em volta da baía crescem cristal e flor-lanterna.
Pronto quando: os testes passam em várias sementes, e na foto da praia de casa ela não se confunde com o Farol.
Na mão: entre pela passagem de noite.
Não fazer: caverna, página nova no diário, inimigo.

## L62 A trava com folga de novo
Com as ilhas, a trava passou de 90 pra 119 s, e cada parte dos testes encostou no limite de 120: qualquer coisa rodando junto dá vermelho falso.
Teste: `tests/test_arquipelago.gd`
Pode mexer: `scripts/mundo/arquipelago.gd`
Fazer:
- Sem janela ninguém enxerga longe: abrir o jogo nos testes não levanta a ilha mais perto.
- O teste das ilhas levanta a Terra Grande menos vezes, e fora da linha principal.
Pronto quando: a trava leva perto do que levava antes.
Não fazer: tirar o que os testes provam, ou mexer no limite da trava.

## L63 Olhar pro barco é escolher o barco
Achado jogando a viagem à Ilha Partida: com um graveto, um baú ou uma fogueira atrás do barco, o E pegava o que estava atrás, e não entrava.
Teste: `tests/test_barco.gd`
Pode mexer: `scripts/jogador/interacao.gd`, `scripts/sistemas/barcos.gd`
Fazer:
- Do alto do barranco sempre se alcança o barco que se acabou de pôr na água.
- O barco ao alcance que está na mira, na frente do objeto, ganha dele. Sem mirar no barco, o objeto mirado continua ganhando, e sem nada na mira vale o barco mais perto.
Pronto quando: o teste passa e a viagem às três ilhas não falha.
Não fazer: mudar o que se pega sem barco por perto.

## L64 A luz do farol não apaga quando se chega perto
Visto no filme da viagem, de noite: a luz é parte do desenho de longe e some onde a ilha de verdade aparece, e o cristal de verdade só se vê a uns 30 m. No meio do caminho o farol fica apagado.
Pode mexer: `scripts/mundo/horizonte.gdshader`, `scripts/mundo/horizonte.gd`
Fazer:
- A luz se vê desde a praia de casa até uns 34 m dela, onde o cristal assume, nas duas qualidades, e some atrás de morro e de árvore.
Pronto quando: na sequência de fotos de noite, da praia até o pé da torre, ela nunca apaga.
Na mão: vá até lá de noite.
Não fazer: luz que ilumina o chão.

## L65 O que cai no mar fundo boia
Achado na revisão da noite: quem se afoga longe da praia larga metade das coisas, e elas iam pro fundo, 5 blocos embaixo de quem boia. O jogo dizia "ficou onde você caiu", mas não havia como pegar.
Ler: CONTRATOS §Barco.
Teste: `tests/test_cai_no_mar.gd`
Pode mexer: `scripts/itens/drop.gd`, `scripts/jogador/jogador.gd`
Fazer:
- Item solto onde não dá pé fica na tona, e se pega nadando ou do barco. O que já estava no fundo sobe. Na beira da praia, no rio e em terra nada muda.
- Quem entra no barco no meio de uma batida para de bater: o braço ficava no ar e os bichos continuavam ouvindo.
Pronto quando: o teste passa.
Na mão: reme pra longe, largue uma coisa e pegue de volta.
Não fazer: correnteza no mar, item que estraga na água.

## L66 A fornalha acesa volta a esquentar
Achado na revisão da noite: ficar perto da fornalha tirava o frio da serra. Quando ela deixou de ser lista de receita (L32), isso se perdeu sem ninguém pedir.
Teste: `tests/test_forno_esquenta.gd`
Pode mexer: `scripts/sistemas/frio.gd`
Fazer:
- Fornalha trabalhando, a lenha ou elétrica, esquenta quem está a até 4,5 m, como antes. Parada, ela está apagada e não esquenta.
Pronto quando: o teste passa.
Não fazer: mudar a conta do calor, casa que protege do frio.

## L67 O alto da tela na luta, e dicas que servem no celular
Achados na revisão da noite.
Teste: `tests/test_barra_de_luta.gd`, `tests/test_dica_no_dedo.gd`
Pode mexer: `scripts/ui/painel_objetivo.gd`, `scripts/ui/barra.gd`, `scripts/ui/dicas.gd`, `data/receitas.json`
Fazer:
- No celular, na luta com um grandão, o quadro do objetivo some de verdade. Ele só ficava transparente: tocar ali pra virar a câmera abria ele em vez de virar, e concluir um objetivo no meio da luta trazia ele de volta por cima da barra de vida.
- A dica da fumaça do ogro só aparece na ilha dele. Na serra da Terra Grande ela mandava procurar uma fumaça que não se vê.
- O texto da tocha e do fio de cobre não fala em clique: ele também aparece no celular.
- A dica de rolar fala "você", como o resto do jogo.
Pronto quando: os testes passam.
Na mão: lute com o ogro no celular e arraste o dedo no canto de cima, à direita.
Não fazer: mudar lugar de botão ou de quadro.

## L68 Árvore parada não gasta
Achado na revisão da noite: cada árvore, pedra e graveto montado roda código todo quadro, sem ter o que fazer. São uns 3 mil em casa e 9 mil na mata da Terra Grande, e era metade da conta de um quadro. O celular do dono é quem sente.
Teste: `tests/test_objeto_parado.gd`
Pode mexer: `scripts/mundo/objeto_mundo.gd`
Fazer:
- O que nasce com a ilha só anda enquanto treme de um golpe. O arbusto continua olhando a hora da fruta, e construção segue como está.
- O tremor é igual ao de antes, e termina com o objeto no lugar.
Pronto quando: o teste passa e a conta por quadro cai, em casa e na Terra Grande.
Não fazer: mudar quantos objetos aparecem, ou até onde.

## L69 A noite passa de uma vez
Do marco da cama: hoje a noite só passa esperando. Esta parte é a conta; a cama vem na L70.
Ler: CONTRATOS §Autoloads, §Fabrica, §Drop, §Ogro.
Teste: `tests/test_a_noite_passa.gd`
Pode mexer: `scripts/sistemas/sono.gd`, `scripts/sistemas/sono.gd.uid`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/lago.gd`, `scripts/sistemas/agua.gd`, `scripts/itens/drops.gd`, `scripts/sistemas/covil.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/status.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- `Jogo.sono.adiantar(segundos)`: o mundo inteiro anda esse tempo. O que conta por `Jogo.tempo` (planta, muda, árvore que volta, ogro, bando) já vai junto; o que conta por passo (fábrica, lago, água, carne no chão, ogro sarando) entra no grupo `passa_junto` e tem `adiantar(dt)`.
- A fábrica entrega o mesmo que entregaria com alguém acordado olhando, a menos de um ou dois itens.
- Quando amanhece assim, o lobo que só veio pela noite já foi embora.
- Dormindo, a fome cai o que cairia, mas ninguém passa fome por dormir; a vida volta um pouco.
Pronto quando: o teste passa.
Não fazer: a cama, a tela escura.

## L70 A cama
Do dono, em 26/12/2026 ("te dou essa liberdade", D78), e do que faltava no jogo (D79): a noite não se pulava, e quem desmaiava acordava sempre no centro da ilha, longe da casa.
Ler: CONTRATOS §Sono, §Construcao, §Persistência.
Teste: `tests/test_cama.gd`
Pode mexer: `scripts/sistemas/sono.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/fauna.gd`, `scripts/mundo/arquipelago.gd`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/Salvar.gd`, `data/itens.json`, `data/receitas.json`, `assets/modelos/cama.glb`, `assets/modelos/cama.glb.import`, `assets/icones/cama.png`, `assets/icones/cama.png.import`, `referencia/modelos/cama.json`, `docs/CONTRATOS.md`
Fazer:
- Cama de 2 blocos, 8 madeiras, 3 peles e 2 cipós, na mochila, desde o começo do jogo. Coloca, gira e quebra como o baú.
- Usar a cama de noite: dorme, e acorda de manhã, com o jogo salvo. De dia, ou com bicho atrás, não dorme e diz por quê.
- Quem usou uma cama, de dia ou de noite, acorda nela quando desmaia, em qualquer ilha. Cama que sumiu ou que não tem onde pisar do lado: acorda no centro da ilha, com aviso.
- Dormindo, nada fere e nenhum comando vale. A noite só pula quando todo mundo está deitado; quem espera pode levantar.
- Quem acorda na cama depois de desmaiar não encontra bicho já em cima.
Pronto quando: o teste passa, e partida de antes da cama abre igual.
Não fazer: mexer nas peças da casa, no frio dentro de casa.

## L71 Ver dormir
Pode mexer: `scripts/ui/cortina.gd`, `scripts/ui/cortina.gd.uid`, `scripts/ui/dicas.gd`, `scripts/jogador/pose_de_dormir.gd`, `scripts/jogador/pose_de_dormir.gd.uid`, `scripts/jogador/boneco.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- O boneco deita na cama, com as pernas embaixo da coberta; a tela escurece, a lua atravessa o céu, e clareia de manhã. Na 1ª pessoa a câmera deita junto.
- Com a tela escura, toque, tecla e botão não fazem nada, e o dedo que já estava na tela não fica preso.
- Dica de noite, pra quem tem 3 peles e nunca fez uma cama. Só um tempo por partida aberta.
Pronto quando: nas fotos ele deita dentro da cama nas quatro direções, no PC e no celular.
Na mão: durma nas três visões.
Não fazer: sonho, som novo.

## L72 O corpo de quem desmaiou
Do dono, em 26/12/2026: "Que tal um corpo meu onde eu desmaiar que fica meus itens". Até aqui metade de cada pilha se espalhava no chão, onde a correnteza levava, a carne estragava e os itens rolavam barranco abaixo.
Ler: CONTRATOS §Barco, §Interagivel, §Persistência, §Sono.
Teste: `tests/test_caido.gd`, `tests/test_desmaio.gd`, `tests/test_cai_no_mar.gd`, `tests/test_slots_do_corpo.gd`
Pode mexer: `scripts/sistemas/caido.gd`, `scripts/sistemas/caido.gd.uid`, `scripts/sistemas/caidos.gd`, `scripts/sistemas/caidos.gd.uid`, `tests/test_caido.gd.uid`, `scripts/jogador/jogador.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/pose_de_dormir.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/principal.gd`, `scripts/ui/toque_direto.gd`, `scripts/ui/barra.gd`, `docs/CONTRATOS.md`
Fazer:
- Quem desmaia deixa o corpo no lugar: o boneco dele, com o casaco se estava vestido, recostado na mochila, de olho fechado, respirando. Dentro, metade de cada pilha. Arma, ferramenta, escudo e casaco continuam com ele. Sem nada pra deixar, não fica corpo.
- Chegou perto, um toque pega tudo; o que não couber continua nele. Vazio, some numa poeirinha. Cada desmaio deixa o seu.
- Nunca some com o tempo, e se alcança sempre: no ar desce até o chão, na beirada chega pra dentro, na água boia, e quem caiu do barco fica do lado dele e se pega de dentro dele. Bloco posto em cima empurra ele pro lado.
- Não ocupa lugar: não barra ninguém nem construção, e o que está na mira ganha dele.
- Vai no save. Em outra ilha, ela é levantada antes de abrir. Partida antiga abre igual.
- O aviso ao acordar diz a que distância e pra que lado ficou, e fica na tela o tempo de ler.
- O boneco fecha o olho pra dormir.
Pronto quando: os testes passam, e a soma de tudo é a mesma antes e depois.
Na mão: desmaie na serra, no mar e no barco, e vá buscar.
Não fazer: sangue, a marca no mapa (L73).

## L73 A marca do corpo
Do dono, em 26/12/2026: "e um death point no mini mapa".
Ler: CONTRATOS §Mapa.
Teste: `tests/test_marca_do_corpo.gd`
Pode mexer: `scripts/ui/minimapa.gd`, `scripts/ui/tela_mapa.gd`, `scripts/ui/desenho_mapa.gd`, `scripts/sistemas/fachos.gd`, `scripts/sistemas/caidos.gd`, `scripts/sistemas/caido.gd`, `docs/CONTRATOS.md`
Fazer:
- Cada corpo aparece sozinho no minimapa, no mapa grande e como facho no mundo, com o desenho de uma mochila, diferente do losango dos marcadores, e a distância. Fora do minimapa, fica na borda, apontando o lado.
- Some quando o corpo se esvazia. Não entra na lista de marcadores dele, nem se apaga à mão.
- Achado nas fotos: quem desmaia no barco ficava com a cabeça dentro do casco. Agora fica do lado.
Pronto quando: o teste passa.
Na mão: desmaie longe e siga a marca, no PC e no celular.
Não fazer: marcador novo pra bicho ou lugar.

## L74 A mão no lugar
Do dono, em 26/12/2026: "vi que o personagem ta viciado em por a mao nas partes intimas". O golpe torce o braço em volta dele mesmo, e parado ninguém destorcia: depois da primeira espadada a mão ficava na frente da virilha pra sempre.
Teste: `tests/test_mao_no_lugar.gd`
Pode mexer: `scripts/jogador/boneco.gd`, `scripts/jogador/pose_de_descanso.gd`, `scripts/jogador/pose_de_descanso.gd.uid`, `tests/test_mao_no_lugar.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Braço e perna voltam pro lugar depois de bater, defender e rolar.
- Parado com arma ou ferramenta, a mão fica do lado do corpo, com a ponta pra baixo e pra fora. Lança em pé, como cajado. Tocha, lampião e escudo como já eram.
- Andando, correndo, no ar, lutando, defendendo, remando e dormindo, como já era.
Pronto quando: o teste passa com todas as armas e ferramentas.
Na mão: bata com cada arma, pare, e olhe de frente; abra a mochila.
Não fazer: mexer nos golpes ou na 1ª pessoa.

## L75 Todas as teclas num lugar só
Do dono, em 26/12/2026: "onde ta o esquiva do mac? tem que ter uma tela de mapear os controles". Hoje parte das teclas está no InputMap, parte é tecla fixa no código, e o controle finge apertar a tecla.
Ler: CONTRATOS §Teclas.
Teste: `tests/test_teclas.gd`
Pode mexer: `scripts/nucleo/teclas.gd`, `scripts/nucleo/teclas.gd.uid`, `project.godot`, `scripts/nucleo/opcoes.gd`, `scripts/nucleo/controle.gd`, `scripts/nucleo/Eventos.gd`, `scripts/ui/toque.gd`, `scripts/ui/jornada.gd`, `scripts/ui/tela_mapa.gd`, `scripts/ui/mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/construcao.gd`, `docs/CONTRATOS.md`
Fazer:
- `Teclas` diz qual tecla, botão do mouse e botão do controle faz cada coisa, troca, e guarda nas opções só o que saiu do padrão. O padrão continua no `project.godot`.
- Trocar por uma já usada troca as duas e diz isso. Nada fica sem função. Esc e a roda do mouse não se trocam; clique esquerdo e direito não servem pro que também se usa dentro das telas.
- Mapa, jornada, girar a construção e os seis lugares da barra viram ação. Controle e botões do celular pedem a ação, e não a tecla.
- Escrevendo num campo de texto, letra é só letra.
- Opção antiga ou estragada abre no padrão, e o que era das opções continua.
Pronto quando: o teste passa.
Não fazer: tela (L77), texto das dicas (L76).

## L76 O jogo fala a tecla escolhida
Ler: CONTRATOS §Teclas.
Teste: `tests/test_dicas_e_teclas.gd`, `tests/test_escudo_no_jogo.gd`
Pode mexer: `scripts/ui/dicas.gd`, `scripts/ui/barra.gd`, `scripts/ui/mochila.gd`, `scripts/ui/slot.gd`, `scripts/jogador/fiacao.gd`, `scripts/nucleo/teclas.gd`, `docs/CONTRATOS.md`
Fazer:
- Dica, balão de ação, número da barra e ajuda da mochila mostram a tecla ou o botão que está valendo. Nenhum nome de tecla escrito à mão no código.
- A primeira briga no teclado ou no controle mostra como rolar e, com escudo no braço, como defender, as duas de uma vez. Quem aprendeu no celular vê de novo no PC: lá o comando é outro.
Pronto quando: os testes passam.
Na mão: troque a tecla de rolar e provoque um javali.

## L77 A tela de controles
Ler: CONTRATOS §Teclas.
Teste: `tests/test_tela_controles.gd`
Pode mexer: `scripts/ui/tela_controles.gd`, `scripts/ui/tela_controles.gd.uid`, `scripts/ui/tela_opcoes.gd`, `scripts/nucleo/controle.gd`, `scripts/nucleo/teclas.gd`, `docs/CONTRATOS.md`
Fazer:
- Em Opções, na pausa e no menu, no PC: botão Controles. Lista por assunto, com teclado e mouse de um lado e controle do outro.
- Clica na linha, aperta a nova, pronto. Esc cancela. Trocou com outra: diz qual ficou com o quê. Recusou: diz por quê. "Voltar ao padrão" volta o lado que está aberto.
- Fecha com Esc de volta pras opções, e das opções pra pausa.
- No celular não aparece: lá é o editor de botões.
Pronto quando: o teste passa.
Na mão: troque rolar pra um botão do mouse, feche, role, feche o jogo e abra de novo.

## L78 Salvar não dá tranco
Medido no celular em 26/12/2026: com o mapa quase todo visto, salvar levava 135 ms a cada 30 s, e 133 eram o `Mapa.salvar()`, que reagrupava e ordenava todas as quadras vistas toda vez.
Ler: CONTRATOS §Mapa.
Teste: `tests/test_mapa_salva_rapido.gd`
Pode mexer: `scripts/sistemas/mapa.gd`, `tests/test_mapa_salva_rapido.gd.uid`
Fazer:
- Guardar o que cada linha de quadras vira no save, e refazer só as linhas em que apareceu quadra nova.
- O save sai igual ao de antes, número por número.
Pronto quando: o teste passa.
Não fazer: mudar o formato do save, mexer no desenho do mapa.

## L79 A receita aparece com o material
Do dono, em 26/12/2026, perguntado se os objetivos ainda travam receitas: "Não travam nada, só guiam". Até aqui 34 das 63 receitas só abriam ao concluir um objetivo: o baú pedia ferro, a espada de cobre pedia ter plantado.
Ler: CONTRATOS §Craft, §Progressao.
Teste: `tests/test_receitas_que_aparecem.gd`, `tests/test_craft.gd`, `tests/test_paridade.gd`, `tests/test_progressao.gd`, `tests/test_automacao_na_jornada.gd`, `tests/test_kit_eletrico.gd`, `tests/test_ferramentas.gd`, `tests/test_mochila.gd`, `tests/test_mochila_no_dedo.gd`, `tests/test_rolar_lista.gd`, `tests/test_barco.gd`, `tests/test_escudo.gd`, `tests/test_blocos_soltos.gd`, `tests/test_mesa_de_pedreiro.gd`
Pode mexer: `scripts/itens/descobertas.gd`, `scripts/itens/descobertas.gd.uid`, `tests/test_receitas_que_aparecem.gd.uid`, `data/jornada_antiga.json`, `data/receitas.json`, `scripts/itens/craft.gd`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/progressao.gd`, `scripts/ui/dicas.gd`, `scripts/ui/jornada.gd`, `scripts/ui/mochila.gd`, `scripts/ui/oficina.gd`, `scripts/ui/painel_objetivo.gd`, `scripts/ui/tela_maquina.gd`, `docs/CONTRATOS.md`
Fazer:
- Nenhuma receita pede objetivo. Cada uma aparece quando a pessoa já teve na mochila tudo de que a coisa é feita, e a mesa em que se faz, com um aviso curto. Contado: com "um material só" a primeira madeira mostrava 42 receitas; assim são 14.
- Aprendeu, não esquece, nem gastando tudo. Fica no save.
- Com a lista aberta, a nova entra no fim, e nada troca de lugar embaixo do dedo. No pé da lista, quantas ainda vão aparecer.
- Partida antiga: tudo o que ela mostrava continua à vista, em qualquer ponto da fila; e conta como visto o que ele tem, guardou no baú, construiu ou já gastou.
Pronto quando: os testes passam.
Na mão: comece uma ilha e cate graveto, cipó, pedra e madeira, olhando a Oficina a cada um.
Não fazer: mexer em custo, estação ou ordem das receitas.

## L80 O que a jornada passa a ouvir
A árvore de caminhos pede coisa que o jogo não anotava: bicho que cai, golpe segurado, noite dormida, ilha alcançada.
Ler: CONTRATOS §Autoloads.
Teste: `tests/test_acontecimentos.gd`
Pode mexer: `scripts/sistemas/pegadas.gd`, `scripts/sistemas/pegadas.gd.uid`, `tests/test_acontecimentos.gd.uid`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/animal.gd`, `scripts/jogador/escudo.gd`, `scripts/jogador/acoes.gd`, `scripts/sistemas/sono.gd`, `scripts/sistemas/barco.gd`, `scripts/sistemas/mapa.gd`, `scripts/sistemas/estrutura.gd`, `scripts/mundo/pomar.gd`, `docs/CONTRATOS.md`
Fazer:
- `Eventos.fez(condicao, quantos)`, com: `matou:<espécie>` e `venceu` (só bicho que briga), `defendeu`, `aparou`, `dormiu`, `navegou`, `marcou`, `descobriu` (quadras novas do mapa), `colheu`, `plantou_muda`, `cresceu_muda`, `ergueu` (bloco posto), `chegou:<ilha>`, `chegou:baia`, `entrou:caverna`, `vestiu:casaco`.
- `Pegadas` olha de segundo em segundo onde a pessoa está e o que ela veste.
- Abrir uma partida não conta nada de novo. Presa que o lobo comeu não é de quem joga.
Pronto quando: o teste passa.
Não fazer: tela, nó novo.

## L81 A árvore de caminhos: os nós e a regra
Do dono, em 26/12/2026: "o jogo vai ser um rpgzao que vc pode mexer com automacao, exploracao, sem necessariamente precisar seguir a lore, mas se quiser seguir pode seguir", e "eu sou uma pessoa que se nao tiver os objetivos e quest se perde kkkkkk, entao acho legal ter essa arvore pra guiar na progressao". A referência dele são as quests dos modpacks do Minecraft; nada se copia.
Ler: CONTRATOS §Progressao, §Descobertas.
Teste: `tests/test_caminhos.gd`, `tests/test_progressao.gd`, `tests/test_automacao_na_jornada.gd`, `tests/test_paridade.gd`, `tests/test_dica_da_caverna.gd`, `tests/test_dica_da_fornalha.gd`, `tests/test_barra_de_luta.gd`, `tests/test_partida_do_mapa_pequeno.gd`
Pode mexer: `data/objetivos.json`, `scripts/sistemas/caminhos.gd`, `scripts/sistemas/caminhos.gd.uid`, `tests/test_caminhos.gd.uid`, `scripts/sistemas/progressao.gd`, `scripts/ui/jornada.gd`, `scripts/ui/painel_objetivo.gd`, `docs/CONTRATOS.md`
Fazer:
- Um tronco curto (primeiras ferramentas, fogo, pedra, cobre, bronze, ferro) e cinco ramos: luta, exploração, casa, terra e automação. História fica reservada, sem aparecer. Quem começa só vê o tronco; cada passo dele abre um ramo, ou dois.
- Nenhum ramo é preciso pra andar no tronco nem em outro ramo. Nó é uma linha em `data/objetivos.json`, com lugar no desenho, o que fazer, por que vale, como se faz e a recompensa.
- A pessoa segue o nó que quiser, e larga. Terminou, o jogo sugere o próximo do mesmo ramo; se ele estiver esperando o tronco, o do tronco. O último de cada ramo não acaba: conta de novo. Sempre tem um próximo.
- Condição que pede mais de uma vez conta quantas já foram. O que se fechou continua fechado no save, mesmo se o nó mudar de conteúdo.
Pronto quando: os testes passam.
Não fazer: a tela nova (L83), a recompensa (L84). A aba continua em lista até lá.

## L82 A partida antiga na árvore
Ler: CONTRATOS §Caminhos e Progressao.
Teste: `tests/test_partida_antiga_na_arvore.gd`
Pode mexer: `scripts/sistemas/passado.gd`, `scripts/sistemas/passado.gd.uid`, `tests/test_partida_antiga_na_arvore.gd.uid`, `scripts/sistemas/progressao.gd`, `scripts/sistemas/caminhos.gd`, `docs/CONTRATOS.md`
Fazer:
- O que a pessoa já fez aparece feito, pelo que o save anotou e pelo que ela tem, vestiu, construiu, plantou e já viu no mapa. Quem fez uma coisa passou por tudo de que ela é feita. Na dúvida conta como feito: pior é pedir de novo.
- Abrir não comemora nem dá nada. A sugestão é sempre um nó que ela ainda não fez.
- Só vale pra partida de antes da árvore: numa de agora, lingote achado em baú não vira "fundiu".
Pronto quando: o teste passa, e uma cópia da partida de verdade do dono abre com a árvore certa.
Não fazer: tela.

## L83 A tela da árvore
Referência do dono: FTB Quests e as árvores de quest dos modpacks. Nada se copia: o desenho é nosso, com os modelos do jogo.
Ler: CONTRATOS §Caminhos e Progressao, §Tamanhos, §Teclas.
Teste: `tests/test_arvore_na_tela.gd`, `tests/test_rolar_lista.gd`
Pode mexer: `scripts/ui/arvore.gd`, `scripts/ui/arvore.gd.uid`, `scripts/ui/ficha_do_no.gd`, `scripts/ui/ficha_do_no.gd.uid`, `tests/test_arvore_na_tela.gd.uid`, `scripts/ui/jornada.gd`, `scripts/ui/mochila.gd`, `scripts/sistemas/progressao.gd`, `data/objetivos.json`, `tools/icones.gd`, `tools/icones_da_arvore.gd`, `tools/icones_da_arvore.gd.uid`, `tools/icones_da_arvore.tscn`, `assets/icones/ui_lobo.png`, `assets/icones/ui_lobo.png.import`, `assets/icones/ui_goblin.png`, `assets/icones/ui_goblin.png.import`, `assets/icones/ui_ogro.png`, `assets/icones/ui_ogro.png.import`, `assets/icones/ui_ruina.png`, `assets/icones/ui_ruina.png.import`, `assets/icones/ui_farol.png`, `assets/icones/ui_farol.png.import`, `assets/icones/ui_ilha.png`, `assets/icones/ui_ilha.png.import`, `assets/icones/ui_serra.png`, `assets/icones/ui_serra.png.import`, `assets/icones/ui_mapa.png`, `assets/icones/ui_mapa.png.import`, `assets/icones/ui_aparo.png`, `assets/icones/ui_aparo.png.import`, `docs/CONTRATOS.md`
Fazer:
- A aba Jornada vira um mapa de nós ligados, que se arrasta e aproxima como o mapa grande, com mouse, controle e dedo. Abre no nó de agora.
- Feito é cheio, com um visto; aberto tem a borda da cor do ramo, acesa; fechado é só a sombra. O de agora tem um aro dourado. O que não acaba é redondo.
- Tocar num nó abre a ficha: o que fazer, com quanto já se tem de cada material, como se faz, por que vale, o que ganha e o que vem depois. Fechado, diz só depois do que ele abre. Dali se segue e se larga.
- No PC, a mochila fica mais larga nesta aba. De longe, a árvore cabe inteira.
Pronto quando: os testes passam, e as fotos em 1600 × 720 e no PC não têm texto cortado nem linha passando por cima de nó.
Na mão: abra com cada jeito de jogar, arraste, aproxime, escolha um nó e largue.
Não fazer: o quadro da tela do jogo (L84).

## L84 O quadro da tela, e a recompensa
Do dono, em 26/12/2026: "eu sou uma pessoa que se nao tiver os objetivos e quest se perde kkkkkk". O quadro é a parte que não pode falhar.
Ler: CONTRATOS §Caminhos e Progressao, §Descobertas.
Teste: `tests/test_quadro_e_recompensa.gd`, `tests/test_partida_antiga_na_arvore.gd`
Pode mexer: `scripts/ui/painel_objetivo.gd`, `scripts/ui/dicas.gd`, `scripts/ui/barra.gd`, `data/objetivos.json`, `scripts/ui/jornada.gd`, `scripts/ui/arvore.gd`, `scripts/sistemas/progressao.gd`, `scripts/itens/descobertas.gd`, `tests/test_quadro_e_recompensa.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- O quadro mostra o nó de agora. Recolhido, é uma linha: o passo, e o primeiro material que falta, com quanto já tem ("3/6"), ou que já dá pra fazer, e onde. Aberto, todos os passos e materiais. Cumpriu um passo, ele abre um pouco.
- Antes de "colocar", ele manda fabricar. Quem só lê o quadro, sem saber nada, chega do zero ao ferro (roteiro `quadro_ferro`, em três ilhas).
- Terminou um nó: comemora, diz o que ganhou, que caminho abriu e o que vem agora. Nunca diz que acabou tudo.
- Cada nó dá uma recompensa pequena, uma vez, direto na mochila; o que não couber cai no pé. Abrir uma partida não dá nada, nem anuncia receita que ele já via.
- No celular, o quadro não cobre os botões, e a dica chega pro lado em vez de ficar por cima dele.
Pronto quando: os testes passam e o roteiro chega no ferro.
Na mão: comece uma ilha e siga só o quadro.
Não fazer: moeda, ponto, nível.

## L85 Nenhum beco sem saída no quadro
Achado relendo a L84, antes de fechar o marco.
Ler: CONTRATOS §Caminhos e Progressao, §Descobertas.
Teste: `tests/test_quadro_e_recompensa.gd`
Pode mexer: `scripts/sistemas/progressao.gd`, `scripts/itens/descobertas.gd`, `scripts/ui/painel_objetivo.gd`, `scripts/ui/jornada.gd`, `scripts/ui/oficina.gd`, `docs/CONTRATOS.md`
Fazer:
- A ferramenta de antes, que a melhoria gasta, conta como material: sem ela o quadro mostra 0/1 em vez de dizer que já dá.
- Ferramenta, arma ou escudo achado pronto vale como fabricado: a Oficina esconde a que a pessoa já tem, e o quadro ficaria pedindo pra sempre. Material achado não vale. Abrir uma partida não conta nada como achado.
- O texto de quantas receitas faltam não sobra na memória de quem nunca abre a mochila.
- O quadro troca a tecla pelo botão quando a pessoa pega o controle.
Pronto quando: o teste passa.

## L86 A trava reparte os testes pelo peso
Com os testes da árvore, a divisão por ordem alfabética juntou os demorados: uma parte levava 124 s e outra 66, e o limite é 120.
Pode mexer: `tests/rodar_testes.gd`
Fazer:
- Os 32 mais demorados entram primeiro na divisão, indo e voltando pelas partes. Cada arquivo continua rodando uma vez só.
Pronto quando: as oito partes juntas rodam os mesmos testes de antes, e nenhuma passa de uns 110 s.

## L87 Nem save estranho deixa o quadro vazio
Teste: `tests/test_caminhos.gd`
Pode mexer: `scripts/sistemas/caminhos.gd`
Fazer:
- O nó que não acaba nunca conta como feito, nem se o save disser. Assim, se um marco futuro transformar um nó em "sem fim", quem já tinha fechado ele continua tendo um próximo.
Pronto quando: o teste passa.

## L88 A régua da ferramenta
Do dono, em 26/12/2026: "rebalancear as ferramentas, na picareta de ferro eu minero em dois hits praticamente, logo mais quando tiver ferramentas melhores nao vai compensar fazer pq as atuais ja servem e nao 'doem'". Medido antes: o bloco de pedra levava 12 golpes na mão e 8, 5, 3 e 2 com as quatro picaretas; o túnel de 10 m, 17 s com a de ferro.
Ler: CONTRATOS §Régua da ferramenta.
Teste: `tests/test_regua.gd`, `tests/test_acoes.gd`, `tests/test_blocos_soltos.gd`, `tests/test_carvao.gd`, `tests/test_duas_pessoas.gd`, `tests/test_ferramentas.gd`, `tests/test_golpe.gd`, `tests/test_objetos.gd`, `tests/test_paridade.gd`, `tests/test_riqueza.gd`, `tests/test_veios.gd`
Pode mexer: `scripts/sistemas/regua.gd`, `scripts/sistemas/regua.gd.uid`, `tests/test_regua.gd.uid`, `scripts/jogador/acoes.gd`, `scripts/mundo/objeto_mundo.gd`, `docs/CONTRATOS.md`
Fazer:
- Uma tabela só diz quantos golpes cada dureza aguenta, por nível da ferramenta, já com lugar pra três níveis depois do ferro. Bloco, árvore, pedra solta, veio e cristal batem por ela.
- Na pedra: mão 12, primitiva 9, pedra 7, cobre 6, ferro 5, e depois 4, 3 e 2. A primitiva quase não muda. Cada metal tem a sua dureza, e nenhum degrau empata com o de antes.
- Terra, neve e o que a pessoa assentou (tábua, tijolo, móvel, peça) saem como antes.
- Trocar de ferramenta no meio aproveita o que já se bateu.
Pronto quando: o teste passa.
Não fazer: mexer em dano de bicho, no que cada coisa solta, no custo das ferramentas nem no ritmo do golpe.

## L89 O que resiste parece que resiste
Ler: CONTRATOS §Régua da ferramenta, §Sons.
Teste: `tests/test_resistencia.gd`
Pode mexer: `scripts/jogador/rachadura.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/jogador.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/racha_1.wav`, `assets/sons/racha_1.wav.import`, `assets/sons/racha_2.wav`, `assets/sons/racha_2.wav.import`, `assets/sons/resvala_1.wav`, `assets/sons/resvala_1.wav.import`, `assets/sons/resvala_2.wav`, `assets/sons/resvala_2.wav.import`, `docs/CONTRATOS.md`
Fazer:
- O bloco que apanha racha, e a rachadura cresce a cada golpe. Quebrou, ou ficou cinco segundos em paz, some.
- Quanto mais golpes a coisa aguenta, mais grave soa cada um. O que a deixa por um fio também estala.
- Ferramenta que não dá conta tine e solta faísca, em bloco e em veio, não racha nada, e o aviso diz qual serve.
- Malha pronta, sem transparência na frente da câmera: o celular é fraco.
Pronto quando: o teste passa, e as fotos na luz do dia e na tocha leem bem em pedra, carvão, cobre e ferro.
Não fazer: rachar árvore e pedra solta; nelas o que diz é o balanço, a lasca e a barrinha.

## L90 A ficha do item
Do dono, em 26/12/2026: "a gente tem que conseguir ver melhor o dano das armas e defesas, nivel das ferramentas".
Ler: CONTRATOS §Régua da ferramenta, §Régua do dano, §Tamanhos, §Inventario.
Teste: `tests/test_ficha.gd`, `tests/test_dano.gd`, `tests/test_dicas_e_teclas.gd`, `tests/test_dica_da_fornalha.gd`
Pode mexer: `scripts/itens/ficha.gd`, `scripts/ui/ficha_do_item.gd`, `scripts/ui/slot.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/cartao_receita.gd`, `scripts/ui/ficha_do_no.gd`, `scripts/jogador/golpe.gd`, `data/receitas.json`, `data/objetivos.json`, `docs/CONTRATOS.md`
Fazer:
- Arma: dano, ritmo e alcance. Ferramenta: em quantos golpes quebra cada coisa, e o que ela não quebra. Escudo e casaco: quanto seguram. Qualquer item: pra que serve.
- Seta verde ou vermelha do lado de cada número, perto do que a pessoa usa: o da mão ou do braço, ou o melhor do mesmo tipo que ela carrega.
- No PC e no controle, a ficha segue o cursor em cima do slot, na mochila, no baú e na máquina. No dedo, que não passa por cima, tocar pega o item: a ficha fica no lugar do boneco enquanto ele está na mão, e no baú vira uma linha no alto.
- Na Oficina e na jornada os números estão no próprio cartão, sem gesto nenhum.
- Todo número sai de onde o jogo tira. A ficha não tem conta própria.
Pronto quando: o teste passa: ele bate, luta e defende, e compara com o que a ficha diz.
Na mão: abra a mochila, o baú, a Oficina e a jornada com cada jeito de jogar.
Não fazer: marca no ícone (L91), número na luta (L92), mudar dano, ritmo ou alcance.

## L91 A marca do nível no desenho
Ler: CONTRATOS §Ficha.
Teste: `tests/test_marca_de_nivel.gd`
Pode mexer: `scripts/ui/marca_de_nivel.gd`, `scripts/itens/ficha.gd`, `scripts/ui/slot.gd`, `scripts/ui/item_no_mouse.gd`, `scripts/ui/cartao_receita.gd`, `scripts/ui/ficha_do_no.gd`, `scripts/ui/arvore.gd`, `scripts/ui/ficha_do_item.gd`, `docs/CONTRATOS.md`
Fazer:
- Picareta, machado, espada e escudo levam uma plaquinha dourada com o nível no canto do desenho: na barra, na mochila, no baú, na ponta do mouse, na Oficina e na jornada. O nível é o `tier` do item.
- O que não tem degrau (lança, enxada, material) não leva, nem desenho pequeno demais.
- A ficha escreve "Nível 4", pra plaquinha se explicar.
Pronto quando: o teste passa, e nas fotos a plaquinha não tapa a ferramenta.

## L92 O número do golpe e a barra de quem briga
Do dono, em 26/12/2026: "a gente tem que conseguir ver melhor o dano das armas".
Ler: CONTRATOS §Autoloads, §Régua do dano, §Atencao, §Opcoes.
Teste: `tests/test_luta_na_tela.gd`
Pode mexer: `scripts/ui/luta_na_tela.gd`, `scripts/ui/barra.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/opcoes.gd`, `scripts/jogador/acoes.gd`, `docs/CONTRATOS.md`
Fazer:
- Cada golpe que pega em bicho solta, por menos de um segundo, quanto tirou: dourado e maior no golpe forte, apagado quando falta fôlego e ele vale metade. É o número que saiu da vida, não outro.
- Bicho brigando ganha uma barra curta em cima dele; quem só foge, por uns segundos depois de apanhar. O grandão continua com a do alto da tela. Atrás de parede ou longe, nada: a barra não entrega ninguém.
- A barrinha debaixo da mira fica só pra bloco, árvore e pedra.
- "Número do golpe" se desliga nas Opções. A barra fica.
Pronto quando: o teste passa, e as fotos nas três câmeras, no PC e no celular, não tapam o que importa.
Não fazer: número no dano que a pessoa leva, mudar dano.

## L93 A linha do baú só existe no dedo
Achado relendo a L90: no PC, ela era criada, nunca ia pra tela e sobrava na memória.
Teste: `tests/test_ficha.gd`
Pode mexer: `scripts/ui/tela_maquina.gd`
Fazer:
- Criar a linha dos números do baú só no celular.
Pronto quando: o teste passa.

## L94 O minério é um bloco de pedra com cristais saindo dele
Do dono, em 26/12/2026: "os minerios da caverna o carvao ta feio, eu tinha pensado no bloco quadrado do minerio, mas saindo dele uns 'cristais mais 3d' sem ser realista".
Ler: CONTRATOS §MalhaChunk, §Blocos.
Teste: `tests/test_cristais.gd`, `tests/test_carvao.gd`
Pode mexer: `scripts/mundo/cristais.gd`, `scripts/mundo/cristais.gd.uid`, `tests/test_cristais.gd.uid`, `scripts/mundo/malha.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `docs/CONTRATOS.md`
Fazer:
- A face do bloco de minério é a pedra da parede, sem emenda. Dela saem de 3 a 5 peças low poly, tortas, de tamanhos diferentes, a até um quarto de bloco. Uma passa da quina quando do lado está aberto.
- Cada metal pela forma e pela cor: carvão em lascas grossas, preto azulado de quina clara; cobre em prismas laranja; estanho em feixe de pontas finas e claras; ferro em blocos cor de ferrugem de ponta clara.
- Tudo na malha do pedaço, só nas faces à vista, com o mesmo material. O arranjo sai da posição: dois vizinhos nunca iguais, e o mesmo lugar sempre igual.
Pronto quando: o teste passa, e as fotos na parede, na quina, no teto e no chão, de perto e a 7 m, na Leve e na Alta, não têm peça voando nem enfiada no vizinho.
Não fazer: mudar colisão, mira, save, onde o minério nasce ou o que solta. A rachadura (L95) e os veios do chão (L96) vêm depois.

## L95 Os cristais racham com o bloco
Ler: CONTRATOS §Régua da ferramenta, §Cristais.
Teste: `tests/test_cristais.gd`
Pode mexer: `scripts/mundo/cristais.gd`, `scripts/mundo/malha.gd`, `scripts/jogador/rachadura.gd`, `scripts/mundo/lascas.gd`, `docs/CONTRATOS.md`
Fazer:
- A cada golpe, além da pedra, cada cristal ganha um risco torto que vai dando a volta nele.
- A lasca que voa tem as cores do cristal daquele metal.
Pronto quando: o teste passa, e nas fotos o risco acompanha o cristal, sem boiar.
Não fazer: mexer em quantos golpes cada um aguenta, nem no som.

## L96 Veio do chão, cristal que brilha e item com a mesma cara
Dois desenhos pro mesmo metal confundem.
Teste: `tests/test_riqueza.gd`
Pode mexer: `scripts/mundo/modelos.gd`, `assets/modelos/carvao_pedra.glb`, `referencia/modelos/carvao_pedra.json`, `assets/modelos/cristal.glb`, `referencia/modelos/cristal.json`, `assets/modelos/cristal_luz.glb`, `referencia/modelos/cristal_luz.json`, `assets/modelos/minerio.glb`, `referencia/modelos/minerio.json`, `assets/modelos/minerio_cristal.glb`, `referencia/modelos/minerio_cristal.json`, `assets/modelos/minerio_ferro.glb`, `assets/modelos/minerio_ferro.glb.import`, `referencia/modelos/minerio_ferro.json`, `assets/modelos/veio_carvao.glb`, `referencia/modelos/veio_carvao.json`, `assets/modelos/veio_cobre.glb`, `referencia/modelos/veio_cobre.json`, `assets/modelos/veio_cobre_pobre.glb`, `referencia/modelos/veio_cobre_pobre.json`, `assets/modelos/veio_cobre_rico.glb`, `referencia/modelos/veio_cobre_rico.json`, `assets/modelos/veio_estanho.glb`, `referencia/modelos/veio_estanho.json`, `assets/modelos/veio_estanho_pobre.glb`, `referencia/modelos/veio_estanho_pobre.json`, `assets/modelos/veio_estanho_rico.glb`, `referencia/modelos/veio_estanho_rico.json`, `assets/modelos/veio_ferro.glb`, `referencia/modelos/veio_ferro.json`, `assets/modelos/veio_ferro_pobre.glb`, `referencia/modelos/veio_ferro_pobre.json`, `assets/modelos/veio_ferro_rico.glb`, `referencia/modelos/veio_ferro_rico.json`, `assets/icones/cobre.png`, `assets/icones/estanho.png`, `assets/icones/ferro.png`, `assets/icones/carvao_pedra.png`, `assets/icones/cristal.png`
Fazer:
- Os dez veios do chão viram uma pedra baixa com os mesmos cristais da parede. Pobre, normal e rico se leem pelo tamanho e pela quantidade.
- O cristal que brilha e o item de cada minério (na mochila, no chão e o ícone) entram na mesma família. O de ferro deixa de ser o de cobre pintado.
Pronto quando: as fotos com tocha, de perto e de longe, e os ícones lado a lado com os de antes.
Não fazer: mudar a caixa de colisão, o que cada um solta, nem onde nasce.

## L97 Cada caminho é uma aba, e as quests dela se arrumam sozinhas
Do dono, em 26/12/2026: "A árvore eu pensei como "abas" tipo exploração e as quests, tecnologia...".
Ler: CONTRATOS §Caminhos.
Teste: `tests/test_arrumacao.gd`, `tests/test_caminhos.gd`
Pode mexer: `scripts/sistemas/arrumacao.gd`, `scripts/sistemas/arrumacao.gd.uid`, `tests/test_arrumacao.gd.uid`, `scripts/sistemas/caminhos.gd`, `docs/CONTRATOS.md`
Fazer:
- O tronco se chama Principal, e a Automação, Tecnologia. O id de cada um, que vai no save, não muda.
- `Caminhos` diz quais são as abas, com que nó do tronco cada uma abre e quanto dela já foi feito, sem contar o que não acaba.
- `Arrumacao` dá a coluna e a fileira de cada nó a partir do que ele pede: a corrente mais comprida vai reta, e os desvios nas fileiras do lado, sem linha em cima de nó nem encostada em outra.
Pronto quando: os testes passam, com as abas de hoje em até 6 colunas e 3 fileiras.
Não fazer: a tela (L98), quest nova, regra, recompensa ou save.

## L98 A Jornada em abas
Ler: CONTRATOS §Caminhos, §Tamanhos, §Teclas.
Teste: `tests/test_arvore_na_tela.gd`, `tests/test_caminhos.gd`
Pode mexer: `scripts/ui/abas_da_jornada.gd`, `scripts/ui/abas_da_jornada.gd.uid`, `scripts/ui/jornada.gd`, `scripts/ui/arvore.gd`, `scripts/ui/ficha_do_no.gd`, `scripts/ui/mochila.gd`, `scripts/sistemas/caminhos.gd`, `scripts/nucleo/controle.gd`, `scripts/nucleo/teclas.gd`, `project.godot`, `data/objetivos.json`, `docs/CONTRATOS.md`
Fazer:
- Uma aba por caminho em cima do mapa, com cor, desenho e "4 de 9"; a que não abriu fica apagada e diz com que abre. A bandeira diz de qual é a quest de agora. A marca de novidade, ou de prêmio, some quando se olha.
- Dentro da aba só as quests dela, inteiras na tela sem aproximar, no PC e a 1600 x 720. Aba que crescer demais se arrasta. O lugar dos nós sai da `Arrumacao`, e o `onde` some dos dados.
- A Jornada abre sempre na quest de agora. A quest que depende de outra aba diz qual é, no mapa e na ficha, e tocar leva até lá. Na Principal, embaixo de cada nó, as abas que ele abre.
- A ficha fica sempre aberta do lado, com "Ir pro de agora" quando mostra outra.
- Troca-se de aba com o clique, o dedo, 1 a 6 no teclado, e LB e RB no controle.
Pronto quando: os testes passam, e as fotos de cada aba nos quatro jeitos de jogar não têm texto cortado nem linha que pareça ligar o nó errado.
Não fazer: mudar regra, recompensa, receita ou save. O quadro da tela do jogo é a L99.

## L99 O quadro diz de que aba é a quest
Teste: `tests/test_quadro_e_recompensa.gd`
Pode mexer: `scripts/ui/painel_objetivo.gd`, `docs/CONTRATOS.md`
Fazer:
- No quadro da tela do jogo, a beirada fica da cor da aba da quest, e a linha de baixo diz o nome dela: "Aba Luta · J mostra como se faz". Recolhido, só a cor.
Pronto quando: o teste passa, e o quadro continua do mesmo tamanho.

## L100 A Jornada aberta não refaz a lista de quests a cada quadro
Medido na L98: achar as abas que cada nó abre custava 0,5 ms por quadro no Mac, quase tudo refazendo `do_ramo`.
Pode mexer: `scripts/sistemas/caminhos.gd`
Fazer:
- `Caminhos.do_ramo` guarda a lista de cada ramo: os nós não mudam com o jogo aberto.
Pronto quando: a mesma medida cai pra menos de um quinto, e os testes da jornada passam.

## L101 O lampião vai na cintura
Do dono, em 26/12/2026: "coloca um slot pra lanterna tipo como se ficasse na cintura", e "é ele mesmo que vai na cintura, iluminação sem precisar ficar pondo tocha é muito bom, e deixar mais fácil é entregar ouro".
Ler: CONTRATOS §Inventario, §Teclas, §Toque, §Caido.
Teste: `tests/test_lampiao.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_teclas.gd`, `tests/test_escudo_no_jogo.gd`
Pode mexer: `scripts/jogador/cinto.gd`, `scripts/jogador/cinto.gd.uid`, `scripts/jogador/lampiao.gd`, `scripts/jogador/lampiao.gd.uid`, `scripts/nucleo/comandos.gd`, `scripts/nucleo/comandos.gd.uid`, `tests/test_lampiao.gd.uid`, `scripts/itens/inventario.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/pose_de_dormir.gd`, `scripts/nucleo/teclas.gd`, `project.godot`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/caido.gd`, `scripts/sistemas/caidos.gd`, `scripts/ui/retrato.gd`, `scripts/ui/mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/toque.gd`, `scripts/ui/desenho_toque.gd`, `scripts/ui/lugares_toque.gd`, `docs/CONTRATOS.md`
Fazer:
- Um lugar novo no corpo, a cintura, do lado do casaco e da 2ª mão. Só entra um lampião. A receita dele não muda. Partida antiga abre com o lugar vazio, e desmaiar não tira ele de lá.
- Ele aparece pendurado no cinto, por cima do casaco, no retrato, remando, rolando e no corpo de quem desmaiou. Na cama, fica em pé em cima da coberta. Não entra na perna, no casaco nem no chão.
- A luz é uma só: a da mão ganha; a da cintura vale com as mãos ocupadas ou vazias, vai um pouco menos longe que a da tocha, e não faz sombra.
- Acende e apaga com L, com o direcional → do controle, e com um botão nos dois modos de toque, que só aparece com ele na cintura.
- As tabelas do `Teclas` vão pra um arquivo delas, que ele já passava do tamanho.
Pronto quando: os testes passam, e nas fotos de cada pose, com e sem casaco e escudo, ele não atravessa nada; na caverna, com escudo no braço, se enxerga, e os quatro minérios se distinguem.
Não fazer: armadura, tocha na cintura, mudar a luz da tocha, a receita ou o que os goblins acham da luz.

## L102 O lampião na ficha e na jornada
Ler: CONTRATOS §Ficha, §Caminhos.
Teste: `tests/test_ficha.gd`, `tests/test_acontecimentos.gd`, `tests/test_arrumacao.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `scripts/itens/ficha.gd`, `scripts/ui/ficha_do_item.gd`, `scripts/sistemas/pegadas.gd`, `data/objetivos.json`, `data/receitas.json`, `tools/icones_da_arvore.gd`, `assets/icones/ui_cintura.png`, `assets/icones/ui_cintura.png.import`, `docs/CONTRATOS.md`
Fazer:
- A ficha da tocha e do lampião diz até onde vai a luz, na mão e na cintura, tirado do `Fogo`.
- Uma quest na aba Exploração, depois da "Luz que vai longe": "Mãos livres", com desenho próprio.
Pronto quando: os testes passam, e a aba continua cabendo inteira na tela.
Não fazer: número no cartão da Oficina, que já diz numa frase.

## L103 A armadura tem lugar no corpo, e segura parte do golpe
Do dono, em 26/12/2026: "logo mais quando tiver armadura, quero uns design diferentes", e "a gente tem que conseguir ver melhor o dano das armas e defesas".
Ler: CONTRATOS §Inventario, §Régua do dano, §Escudo.
Teste: `tests/test_armadura.gd`, `tests/test_dano.gd`, `tests/test_slots_do_corpo.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/craft.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `data/itens.json`, `data/receitas.json`, `tests/test_armadura.gd.uid`, `tools/icones.gd`, `assets/modelos/armadura_couro.glb`, `assets/modelos/armadura_couro.glb.import`, `referencia/modelos/armadura_couro.json`, `assets/icones/armadura_couro.png`, `assets/icones/armadura_couro.png.import`, `assets/modelos/armadura_ferro.glb`, `assets/modelos/armadura_ferro.glb.import`, `referencia/modelos/armadura_ferro.json`, `assets/icones/armadura_ferro.png`, `assets/icones/armadura_ferro.png.import`, `assets/modelos/armadura_ogro.glb`, `assets/modelos/armadura_ogro.glb.import`, `referencia/modelos/armadura_ogro.json`, `assets/icones/armadura_ogro.png`, `assets/icones/armadura_ogro.png.import`, `docs/CONTRATOS.md`
Fazer:
- Três armaduras, cada uma uma peça só: couro (6 peles e 4 cipós), ferro (8 lingotes e 2 peles) e ogro (4 couros de ogro, 2 peles e 4 cipós). Não gastam com o uso.
- Um lugar novo no corpo, por cima do casaco. Shift + clique veste. Partida antiga abre com ele vazio e grava igual. Desmaiar não tira.
- Do que o escudo deixou passar, a de couro segura 20%, a de ferro 35% e a de ogro 50%. Fome, frio e afogamento não passam por ela.
- Ter uma melhor não tira da Oficina a receita da outra: cada uma tem a sua cara.
Pronto quando: os testes passam, e o ogro ainda derruba quem está com a melhor delas em 6 porretadas.
Não fazer: o desenho no boneco (L104), a mochila (L105), a 1ª pessoa (L106) e as quests (L107).

## L104 As três armaduras no boneco, cada uma com a sua cara
Ler: CONTRATOS §Inventario, §Lampiao, §Caido.
Teste: `tests/test_vestuario.gd`
Pode mexer: `scripts/jogador/vestuario.gd`, `scripts/jogador/vestuario.gd.uid`, `tests/test_vestuario.gd.uid`, `scripts/jogador/boneco.gd`, `scripts/jogador/cinto.gd`, `scripts/jogador/pose_de_dormir.gd`, `scripts/jogador/pose_de_rolar.gd`, `scripts/sistemas/caido.gd`, `assets/modelos/veste_couro.glb`, `assets/modelos/veste_couro.glb.import`, `referencia/modelos/veste_couro.json`, `assets/modelos/veste_ferro.glb`, `assets/modelos/veste_ferro.glb.import`, `referencia/modelos/veste_ferro.json`, `assets/modelos/veste_ogro.glb`, `assets/modelos/veste_ogro.glb.import`, `referencia/modelos/veste_ogro.json`, `docs/CONTRATOS.md`
Fazer:
- Couro: capuz com a cabeça do lobo, ombro de pelo e gibão cosido em xis. Ferro: elmo fechado de crista azul, chapa e rebite. Ogro: coque, chifre, ombreira com presa, musgo e caveira no cinto. De costas, com a mochila, cada uma se reconhece pela cabeça e pelos ombros.
- O elmo fecha atrás e dos lados: nem cabelo nem pele. A mochila recua pra caber a chapa. Por cima do casaco, dele sobram a manga e a gola.
- A aba da saia vai na coxa, e a ombreira segue o braço pela metade: nada fura nada andando, lutando, defendendo, remando ou caído. O lampião da cintura vai mais pra frente.
- Na cama ela sai do corpo, como o casaco. No retrato e no corpo de quem desmaiou, aparece.
- Uma malha por junta, com o corpo dentro: só as ombreiras são desenho a mais.
Pronto quando: o teste passa, e nas fotos de toda pose, com e sem casaco, nada atravessa.
Não fazer: a mochila (L105), a 1ª pessoa (L106), a do dragão.

## L105 A armadura na mochila e na ficha
Ler: CONTRATOS §Ficha, §Tamanhos, §Inventario.
Teste: `tests/test_ficha.gd`, `tests/test_marca_de_nivel.gd`, `tests/test_slots_do_corpo.gd`, `tests/test_mochila_no_dedo.gd`
Pode mexer: `scripts/ui/mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/retrato.gd`, `scripts/ui/tamanhos.gd`, `scripts/itens/ficha.gd`, `assets/modelos/armadura_couro.glb`, `referencia/modelos/armadura_couro.json`, `assets/icones/armadura_couro.png`, `assets/modelos/armadura_ferro.glb`, `referencia/modelos/armadura_ferro.json`, `assets/icones/armadura_ferro.png`, `assets/modelos/armadura_ogro.glb`, `referencia/modelos/armadura_ogro.json`, `assets/icones/armadura_ogro.png`, `docs/CONTRATOS.md`
Fazer:
- O lugar da armadura do lado do boneco. No PC, os quatro do corpo um embaixo do outro; no celular, em duas colunas, sem encolher os slots no aparelho dele.
- Embaixo do boneco, "Defesa 35%" enquanto ele veste uma.
- A ficha diz quanto ela segura, quantas mordidas de lobo e quantas porretadas do ogro se aguenta com ela, e compara com a que ele veste. O nível está no ícone.
- O item e o ícone acompanham o desenho final da L104.
Pronto quando: os testes passam, e nas fotos dos quatro jeitos de jogar nada fica cortado nem em cima de nada.
Não fazer: quest (L107).

## L106 A armadura na 1ª pessoa
Teste: `tests/test_vestuario.gd`
Pode mexer: `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `assets/modelos/veste_couro.glb`, `referencia/modelos/veste_couro.json`, `assets/modelos/armadura_couro.glb`, `referencia/modelos/armadura_couro.json`, `assets/icones/armadura_couro.png`, `docs/CONTRATOS.md`
Fazer:
- Nas duas mãos aparece a braçadeira da armadura vestida, com a manga da camisa ou do casaco atrás dela. A gola da manga do casaco some embaixo.
- A de couro, vista por quem joga de longe e de costas: orelha de lobo maior, e a nuca sem o desenho que parecia um rosto.
Pronto quando: o teste passa, e nas fotos, parado, batendo e com escudo, com e sem casaco, a braçadeira não entra na mão nem na manga.

## L107 As três armaduras na jornada
Ler: CONTRATOS §Caminhos.
Teste: `tests/test_acontecimentos.gd`, `tests/test_arrumacao.gd`, `tests/test_caminhos.gd`, `tests/test_arvore_na_tela.gd`, `tests/test_progressao.gd`
Pode mexer: `data/objetivos.json`, `scripts/sistemas/pegadas.gd`, `docs/CONTRATOS.md`
Fazer:
- Três quests na aba Luta: "Pele de lobo" depois da lança, "Vestido de ferro" depois dela e do Ferro, "Na pele do ogro" depois do ogro. Cada uma pede fazer e vestir, e quem já tem uma melhor passa nas de baixo.
- As que já existem não mudam de lugar na corrente nem de condição.
Pronto quando: os testes passam, com a aba inteira na tela, sem arrastar, no PC e no celular.

## L108 A flecha voa, finca e volta
Do dono, em 26/12/2026: "Pode criar arco também". Este pedaço é só a flecha no mundo; puxar o arco é a L109.
Ler: CONTRATOS §Mira, §Animal, §Régua do dano, §Pessoa.
Teste: `tests/test_flecha.gd`
Pode mexer: `scripts/sistemas/flechas.gd`, `scripts/sistemas/flechas.gd.uid`, `scripts/sistemas/flecha.gd`, `scripts/sistemas/flecha.gd.uid`, `tests/test_flecha.gd.uid`, `scripts/itens/drop.gd`, `scripts/itens/drops.gd`, `scripts/jogador/acoes.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `data/itens.json`, `tools/icones.gd`, `docs/CONTRATOS.md`, `assets/modelos/arco.glb`, `assets/modelos/arco.glb.import`, `referencia/modelos/arco.json`, `assets/icones/arco.png`, `assets/icones/arco.png.import`, `assets/modelos/arco_puxado.glb`, `assets/modelos/arco_puxado.glb.import`, `referencia/modelos/arco_puxado.json`, `assets/modelos/flecha.glb`, `assets/modelos/flecha.glb.import`, `referencia/modelos/flecha.json`, `assets/icones/flecha.png`, `assets/icones/flecha.png.import`, `assets/modelos/flecha_cobre.glb`, `assets/modelos/flecha_cobre.glb.import`, `referencia/modelos/flecha_cobre.json`, `assets/icones/flecha_cobre.png`, `assets/icones/flecha_cobre.png.import`
Fazer:
- `Flechas` solta a flecha com uma força de 0 a 1: ela manda na velocidade e no dano. A de pedra tira 5 com a força toda, como a lança; a de cobre, 8.
- Ela faz curva, aponta pra onde vai, e para na primeira coisa: bloco, objeto, peça ou bicho. No bicho, a dor vai pelo mesmo caminho do golpe, com o número na tela.
- Fincada, fica de pé no lugar e do jeito em que bateu, e se pega chegando perto. Tiraram o bloco, ou passou um tempo no alto, ela cai no chão como qualquer item. No save, é um item no chão.
- A que pegou num bicho vai com ele, e cai quando ele cai. Uma em dez quebra. No mar e no rio, se perde.
- No máximo 12 fincadas na cena: a mais velha vai pro montinho da vizinha, sem sumir nenhuma.
Pronto quando: o teste passa, e nas fotos ela está fincada em madeira, pedra e bicho, sem boiar nem sumir dentro.
Não fazer: puxar o arco, pose, som novo, receita, ficha, quest, nem mudar o que o bicho faz ao levar uma.

## L109 Puxar e soltar, nos quatro jeitos de jogar
A referência é o Minecraft: segura pra puxar, solta pra atirar.
Ler: CONTRATOS §Flechas, §CameraRig, §Escudo, §Rolamento, §Pessoa, §Teclas.
Teste: `tests/test_arco.gd`
Pode mexer: `scripts/jogador/arco.gd`, `scripts/jogador/arco.gd.uid`, `tests/test_arco.gd.uid`, `scripts/jogador/jogador.gd`, `scripts/jogador/escudo.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/comandos.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/ui/mira_do_arco.gd`, `scripts/ui/mira_do_arco.gd.uid`, `scripts/ui/barra.gd`, `docs/CONTRATOS.md`
Fazer:
- Com o arco na mão, segurar o botão de bater puxa, e soltar atira. Leva 0,9 s até a força toda. Soltou cedo demais, a flecha fica. Puxando se anda devagar e não se corre.
- Vai a primeira flecha da mochila, na ordem dos lugares. Sem nenhuma, um aviso diz.
- Colocar, defender, rolar, trocar de item e abrir uma tela largam a puxada, sem gastar flecha. O escudo continua no braço: puxando ele não protege, e levantar larga a puxada.
- No mouse, a flecha sai pra onde a cruz aponta, sem ajuda nenhuma. No dedo e no controle, se tem bicho perto da mira, ou pra contar a queda, ela entorta uns poucos graus, e só. De cima, ela vai onde está o cursor.
- No split, o botão de ação puxa, e arrastar mira. No touch, segurar o dedo em cima do alvo puxa, arrastar leva só a mira, e na beirada da tela a câmera gira.
- Um anel em volta da mira, ou do dedo, enche com a puxada e fica dourado quando chega na força toda.
Pronto quando: o teste passa, e um roteiro acerta e erra um alvo nos quatro jeitos.
Não fazer: pose, modelo na mão, som novo, receita, ficha, quest, nem mudar o que o bicho faz ao levar uma.

## L110 O corpo puxando o arco, nas duas câmeras, e o som
Ler: CONTRATOS §Arco, §Vestuario, §Modelo de arma e ferramenta, §Escudo.
Teste: `tests/test_pose_de_arco.gd`, `tests/test_vestuario.gd`, `tests/test_armas_na_mao.gd`, `tests/test_mao_no_lugar.gd`
Pode mexer: `scripts/jogador/pose_de_arco.gd`, `scripts/jogador/pose_de_arco.gd.uid`, `scripts/jogador/corda.gd`, `scripts/jogador/corda.gd.uid`, `tests/test_pose_de_arco.gd.uid`, `scripts/jogador/boneco.gd`, `scripts/jogador/pose_de_descanso.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/arco.gd`, `scripts/sistemas/flechas.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `assets/sons/estica_1.wav`, `assets/sons/estica_1.wav.import`, `assets/sons/solta_corda_1.wav`, `assets/sons/solta_corda_1.wav.import`, `assets/sons/solta_corda_2.wav`, `assets/sons/solta_corda_2.wav.import`, `assets/sons/crava_1.wav`, `assets/sons/crava_1.wav.import`, `assets/sons/crava_2.wav`, `assets/sons/crava_2.wav.import`, `assets/modelos/arco_puxado.glb`, `referencia/modelos/arco_puxado.json`, `docs/CONTRATOS.md`
Fazer:
- De lado, a direita segura o arco na frente e a esquerda puxa a corda até o queixo. A vara verga, a corda faz o V até a mão, e a flecha passa do lado do rosto. Mirando pro alto e pro chão, o corpo acompanha.
- Depois do tiro a mão da corda abre pra trás, e os dois braços voltam pro lugar. Parado, o arco pende do lado do corpo, pego pelo meio.
- O escudo continua no braço da corda, por fora dele. A tocha some da mão enquanto se puxa, e a luz fica.
- Na 1ª pessoa aparecem as duas mãos, com a flecha à vista, sem tapar a cruz nem o alvo. A lente fecha um décimo na força toda, menos no modo touch.
- Três sons: a madeira rangendo, a corda soltando e a ponta entrando.
Pronto quando: os testes passam, e nas fotos de frente, de lado e de costas, com cada armadura, com e sem escudo, nada atravessa nada.
Não fazer: receita, ficha, quest, nem mudar o que o bicho faz ao levar uma.

## L111 O que cada bicho faz ao levar uma flecha
O arco não pode virar a arma que resolve tudo: quem leva flechada vem, e ninguém fica parado servindo de alvo.
Ler: CONTRATOS §Animal, §Atencao, §Ogro, §Goblin, §Flechas, §Régua do dano.
Teste: `tests/test_flechado.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/atencao.gd`, `scripts/sistemas/lobo.gd`, `scripts/sistemas/goblin.gd`, `scripts/sistemas/ogro.gd`, `scripts/sistemas/flechas.gd`, `scripts/jogador/acoes.gd`, `tests/test_flechado.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Lobo e javali flechados vêm sozinhos: dá pra puxar um só da matilha. O goblin grita, e o bando vem junto.
- Cervo e coelho disparam ao levar uma, ou quando uma bate do lado. O bicho calmo só vira pra olhar.
- Quem leva flecha de um lugar em que não chega (em cima de um pilar, do outro lado da parede ou do fogo) tenta 2 segundos e vai embora; se levar outra de lá, nem tenta.
- O ogro, nesse caso, dá as costas, volta pra casa e sara, e um aviso diz. Fora da coleira continua como era.
Pronto quando: o teste passa, com quem atira sem errar nenhuma, e `$S/dano_luta` e `$S/ogro_luta` de arco dão a conta contra cada bicho.
Não fazer: mudar vida, golpe, vista ou como eles brigam com quem está de espada.

## L112 O arco na mochila, na ficha e na jornada
Ler: CONTRATOS §Ficha, §Caminhos, §Craft, §Arco.
Teste: `tests/test_ficha.gd`, `tests/test_acontecimentos.gd`, `tests/test_arco.gd`, `tests/test_dicas_e_teclas.gd`, `tests/test_arrumacao.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `data/receitas.json`, `data/objetivos.json`, `scripts/itens/ficha.gd`, `scripts/sistemas/flechas.gd`, `scripts/ui/slot.gd`, `scripts/ui/barra.gd`, `scripts/ui/dicas.gd`, `docs/CONTRATOS.md`
Fazer:
- Três receitas, sem mesa: arco (3 madeiras e 3 cipós), seis flechas de pedra (2 gravetos e 1 pedra) e seis de cobre (1 lingote e 2 gravetos).
- A ficha do arco diz quantos tiros por segundo e até onde a flecha vai reta, inteiro e meio puxado; a da flecha, o dano e quantas voltam. Uma flecha se compara com a outra.
- Na barra, o arco mostra quantas flechas sobraram.
- Uma dica por jeito de jogar, com o arco na mão, até acertar a primeira.
- Uma quest, "De longe", na aba Terra, depois da "Carne no fogo": fazer o arco e derrubar um cervo com flecha. A aba Luta está cheia, e caçar é o que ele abre primeiro.
Pronto quando: os testes passam, com a aba inteira na tela, e as fotos da mochila, da ficha e da barra não têm nada cortado.
Não fazer: mudar as quests que já existem, nem nível no arco.

## L113 De perto e de cima de um pilar, o arco não resolve
Medido depois da L112: contra o bando de goblins o arco era melhor que a espada de cobre (14 s contra 33, quase sem apanhar), e de cima de um pilar eles caíam sem risco nenhum.
Ler: CONTRATOS §Arco, §Goblin, §Ataque, §Flechado.
Teste: `tests/test_flechado.gd`, `tests/test_arco.gd`, `tests/test_ficha.gd`
Pode mexer: `scripts/jogador/arco.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/goblin.gd`, `scripts/sistemas/ogro.gd`, `docs/CONTRATOS.md`
Fazer:
- Pancada que passa larga a puxada, sem gastar a flecha: começa de novo.
- Puxar leva 1 s, e entre um tiro e outro são 0,4 s.
- Vendo o arco esticado, o bando avança junto, até três de uma vez. De espada na mão, continua um por vez.
- Ogro flechado vem correndo, e investe com o dobro da pressa.
- Goblin que leva flecha de quem ele não alcança joga pedra: avisa, 5 de dano, sai da frente quem anda pro lado, e o escudo segura.
Pronto quando: os testes passam, e na medida o arco perde da espada de cobre contra três lobos e contra o bando, e de cima do pilar se apanha.
Não fazer: mudar nada de quem briga de espada, lança ou escudo.

## L114 No modo touch, o dedo em cima do bicho já puxa
O roteiro não conseguia caçar no touch: quem encosta num cervo correndo já arrasta o dedo atrás dele, e isso valia como olhar em volta.
Ler: CONTRATOS §Arco.
Teste: `tests/test_arco.gd`
Pode mexer: `scripts/ui/toque_direto.gd`, `scripts/jogador/arco.gd`, `docs/CONTRATOS.md`
Fazer:
- Com o arco na mão, encostar em cima de um bicho, ou bem perto, puxa na hora, e arrastar leva a mira. Longe de bicho continua como era: parado, puxa; arrastando, olha.
Pronto quando: o teste passa, e `$S/roda_arco.sh touch` caça o cervo que foge.
Não fazer: mudar o toque com qualquer outra coisa na mão.

## L115 A flecha dentro da dungeon
Ler: CONTRATOS §Flechado, §Flechas, e o ponto fraco do chefe.
Teste: `tests/test_flecha_na_dungeon.gd`, `tests/test_ponto_fraco.gd`, `tests/test_flechado.gd`
Pode mexer: `scripts/jogador/acoes.gd`, `scripts/jogador/mira.gd`, `scripts/sistemas/flechas.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ogro.gd`, `tests/test_flecha_na_dungeon.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Chefe de olho fechado: a flecha resvala, sem número e sem tirar vida, e cai no chão, inteira. De olho aberto, machuca como qualquer golpe.
- A flecha não muda o jeito do chefe: ele não corre mais por causa dela, não larga a briga e não sara.
- Quem não sai da sala dele conta quem está fora dela como fora do alcance: o goblin joga pedra, os outros saem da frente.
- De cima, com o teto da sala escondido, a flecha bate nele do mesmo jeito.
Pronto quando: os testes passam.
Não fazer: mudar o chefe, as salas ou o golpe de quem está de espada.

## L116 A aranha da mata: mora na copa, avisa, cai e dá bote
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Flechado, §Régua do dano.
Teste: `tests/test_aranha.gd`, `tests/test_dano.gd`
Pode mexer: `scripts/sistemas/aranha.gd`, `scripts/sistemas/aranha.gd.uid`, `scripts/sistemas/pose_de_aranha.gd`, `scripts/sistemas/pose_de_aranha.gd.uid`, `tests/test_aranha.gd.uid`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/marca_no_chao.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/status.gd`, `scripts/mundo/lascas.gd`, `data/constantes.json`, `data/itens.json`, `data/receitas.json`, `referencia/sons/gerar.py`, `referencia/modelos/aranha.json`, `referencia/modelos/casulo.json`, `referencia/modelos/teia.json`, `referencia/modelos/curativo.json`, `assets/modelos/aranha.glb`, `assets/modelos/aranha.glb.import`, `assets/modelos/casulo.glb`, `assets/modelos/casulo.glb.import`, `assets/modelos/teia.glb`, `assets/modelos/teia.glb.import`, `assets/modelos/curativo.glb`, `assets/modelos/curativo.glb.import`, `assets/icones/teia.png`, `assets/icones/teia.png.import`, `assets/icones/curativo.png`, `assets/icones/curativo.png.import`, `assets/sons/aranha_1.wav`, `assets/sons/aranha_1.wav.import`, `assets/sons/aranha_2.wav`, `assets/sons/aranha_2.wav.import`, `assets/sons/chia_1.wav`, `assets/sons/chia_1.wav.import`, `assets/sons/chia_2.wav`, `assets/sons/chia_2.wav.import`, `assets/sons/farfalha_1.wav`, `assets/sons/farfalha_1.wav.import`, `assets/sons/farfalha_2.wav`, `assets/sons/farfalha_2.wav.import`, `docs/CONTRATOS.md`
Fazer:
- Bonitinha, e não realista. Fica escondida na copa; a árvore dela tem um casulo branco pendurado, que se vê de longe.
- Chegou a 9 m, as folhas farfalham e o casulo balança. Chegou a 5 m, ela desce no fio, guincha, e a mancha no chão mostra onde vai cair. Só então cai. Quem saiu da mancha escapou.
- No chão dá botes curtos e pula pra trás. Quem larga a briga faz ela voltar pra árvore, subir no fio e sarar.
- Golpe nela pendurada, flecha na copa ou a árvore derrubada: ela cai na hora, sem golpe.
- Funciona sem árvore nenhuma: pendurada num teto, ou só no chão.
- Solta 2 fios de teia. Duas teias e um cipó dão um curativo, que cura 30 e não precisa de fogo.
Pronto quando: os testes passam, com quem reage em 0,4 s escapando sempre e quem não reage levando.
Não fazer: decidir onde ela nasce (L117), quest.

## L117 Onde a aranha mora: sempre nas mesmas árvores da mata
Ler: CONTRATOS §Ilhas, §Animal, §Aranha.
Teste: `tests/test_tocaias.gd`
Pode mexer: `scripts/sistemas/tocaias.gd`, `scripts/sistemas/tocaias.gd.uid`, `tests/test_tocaias.gd.uid`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/aranha.gd`, `scripts/mundo/ilhas.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- Em toda ilha que tem mata, umas poucas árvores têm aranha, sempre as mesmas naquela ilha, espalhadas: dá pra aprender quais são, e desviar.
- Ela já está lá quando se chega, fora da vista. Até 2 vivas ao mesmo tempo na ilha de casa e na Terra Grande, 1 nas pequenas.
- Vencida, a árvore fica vazia por 2 dias. Perto de construção ou de fogo não mora nenhuma, nem em árvore cortada.
- Não conta no limite dos outros bichos: a caça continua a mesma. E ela não desce em quem já está brigando com lobo ou com outra.
Pronto quando: os testes passam, e andando na mata as brigas por minuto não passam do que se aguenta (medido com roteiro).
Não fazer: guardar no save quem caiu, quest.

## L118 O sapo gigante do pântano: a língua que puxa
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Escudo, §Pessoa, §Régua do dano, §Aranha (Tocaias).
Teste: `tests/test_sapo.gd`, `tests/test_dano.gd`, `tests/test_tocaias.gd`
Pode mexer: `scripts/sistemas/sapo.gd`, `scripts/sistemas/sapo.gd.uid`, `scripts/sistemas/pose_de_sapo.gd`, `scripts/sistemas/pose_de_sapo.gd.uid`, `tests/test_sapo.gd.uid`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/tocaias.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/marca_no_chao.gd`, `scripts/sistemas/sons.gd`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/mundo/ilhas.gd`, `scripts/mundo/lascas.gd`, `data/constantes.json`, `data/itens.json`, `data/receitas.json`, `referencia/sons/gerar.py`, `referencia/modelos/sapo.json`, `referencia/modelos/gosma.json`, `assets/modelos/sapo.glb`, `assets/modelos/sapo.glb.import`, `assets/modelos/gosma.glb`, `assets/modelos/gosma.glb.import`, `assets/icones/gosma.png`, `assets/icones/gosma.png.import`, `assets/sons/sapo_1.wav`, `assets/sons/sapo_1.wav.import`, `assets/sons/sapo_2.wav`, `assets/sons/sapo_2.wav.import`, `assets/sons/coaxa_1.wav`, `assets/sons/coaxa_1.wav.import`, `assets/sons/coaxa_2.wav`, `assets/sons/coaxa_2.wav.import`, `assets/sons/incha_1.wav`, `assets/sons/incha_1.wav.import`, `assets/sons/estala_1.wav`, `assets/sons/estala_1.wav.import`, `docs/CONTRATOS.md`
Fazer:
- Boia no brejo só com os olhos e a vitória-régia de fora, e coaxa: se ouve de longe.
- De longe, enche o papo, abre a boca, e a faixa no chão mostra por onde a língua vai. Ela sai em linha reta e puxa até perto dele. Quem deu um passo pro lado escapou.
- De perto, agacha e cai de barriga: a mancha no chão mostra onde.
- Escudo erguido segura a língua, e ninguém é puxado. Aparada na hora certa, quem vem é o sapo, tonto. Bater nele solta quem ele está puxando.
- Na água é bem mais rápido que em terra, onde anda aos pulos. Alcança quem subiu até 6 blocos; parede no meio segura.
- Mora sempre nas mesmas poças, até 2 vivos ao mesmo tempo, com as regras da aranha.
- Solta carne e uma gosma. Com a gosma: remédio com uma flor-lanterna só, e sem fogueira; ou quatro tochas com um graveto.
Pronto quando: os testes passam, com quem reage em 0,4 s andando pro lado escapando sempre.
Não fazer: quest.

## L119 A medida da luta e as quests dos dois
Medido depois da L118: de cima de um pilar, com arco, os dois morriam sem poder fazer nada, e a aranha no chão demorava entre um bote e outro.
Ler: CONTRATOS §Aranha, §Sapo, §Flechado, §Caminhos.
Teste: `tests/test_aranha.gd`, `tests/test_sapo.gd`, `tests/test_dano.gd`, `tests/test_arrumacao.gd`, `tests/test_arvore_na_tela.gd`, `tests/test_acontecimentos.gd`
Pode mexer: `scripts/sistemas/aranha.gd`, `scripts/sistemas/sapo.gd`, `scripts/sistemas/animal.gd`, `data/objetivos.json`, `docs/CONTRATOS.md`
Fazer:
- Aranha flechada por quem ela não alcança corre pra árvore na hora, sobe e sara. O bote dela volta mais depressa.
- O sapo que puxou alguém não se afasta: cai de barriga em cima, com o aviso inteiro.
- Duas quests na aba Terra: "De olho na copa", depois do arco (derrubar uma aranha e fazer um curativo), e "Língua comprida", depois do remédio (derrubar um sapo gigante). A Exploração vai receber as da mina.
Pronto quando: os testes passam, com a aba inteira na tela, e na medida quem fica parado cai em menos de 60 s com cada um, e quem luta com a arma da hora termina com 80 ou mais.
Não fazer: mudar outra quest.

## L120 A aranha que cai em cima quica pra fora
Ler: CONTRATOS §Aranha.
Teste: `tests/test_aranha.gd`
Pode mexer: `scripts/sistemas/aranha.gd`
Fazer:
- Caiu em cima de quem não saiu: ela é jogada pro lado de onde veio, e não fica dentro das pernas da pessoa.
Pronto quando: o teste passa, e a foto do golpe de perto não mostra uma dentro da outra.
Não fazer: mudar dano, aviso ou tempo.

## L121 Partida antiga não conhece o que veio depois dela
Partida de quando objetivo travava receita abria sabendo o remédio e a tocha de gosma, sem ele nunca ter visto um sapo: o custo de toda receita de uma coisa já feita contava como visto, até o das que nasceram depois.
Ler: CONTRATOS §Descobertas.
Teste: `tests/test_receitas_que_aparecem.gd`
Pode mexer: `scripts/itens/descobertas.gd`, `scripts/sistemas/passado.gd`, `docs/CONTRATOS.md`
Fazer:
- Só as receitas daquela época, as de `data/jornada_antiga.json`, dizem o que ele já teve na mão.
Pronto quando: o teste passa, e a partida dele abre com a mesma lista da versão que está no celular.
Não fazer: mexer em `data/jornada_antiga.json`.

## L122 O morcego da caverna: dorme no teto, vem pela luz e mergulha
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Escudo, §Régua do dano, §Lampiao, §Goblin (Trilha).
Teste: `tests/test_morcego.gd`, `tests/test_dano.gd`, `tests/test_plantacao.gd`
Pode mexer: `scripts/sistemas/morcego.gd`, `scripts/sistemas/morcego.gd.uid`, `scripts/sistemas/pose_de_morcego.gd`, `scripts/sistemas/pose_de_morcego.gd.uid`, `tests/test_morcego.gd.uid`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/tocaias.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/interacao.gd`, `scripts/itens/ficha.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `data/constantes.json`, `data/itens.json`, `referencia/sons/gerar.py`, `referencia/modelos/morcego.json`, `assets/modelos/morcego.glb`, `assets/modelos/morcego.glb.import`, `referencia/modelos/adubo.json`, `assets/modelos/adubo.glb`, `assets/modelos/adubo.glb.import`, `assets/icones/adubo.png`, `assets/icones/adubo.png.import`, `assets/sons/morcego_1.wav`, `assets/sons/morcego_1.wav.import`, `assets/sons/morcego_2.wav`, `assets/sons/morcego_2.wav.import`, `assets/sons/guincha_1.wav`, `assets/sons/guincha_1.wav.import`, `assets/sons/guincha_2.wav`, `assets/sons/guincha_2.wav.import`, `assets/sons/asas_1.wav`, `assets/sons/asas_1.wav.import`, `assets/sons/asas_2.wav`, `assets/sons/asas_2.wav.import`, `docs/CONTRATOS.md`
Fazer:
- Bonitinho: orelhudo, olho amarelo, asa vermelha. Dorme pendurado no teto, embrulhado nas asas.
- Barulho faz ele abrir o olho. Quem chama é a luz, a da mão ou a da cintura: ele guincha, abre as asas ainda pendurado, e voa. No escuro não vê ninguém, e quem apaga a luz no meio da briga fica em paz.
- Voa de verdade: não atravessa pedra, não trava em túnel com curva, alcança quem subiu num pilar, e volta pro teto dele. Não sai da caverna.
- Na vez dele, para no ar na frente da pessoa, empina, abre as asas e mergulha reto. Quem dá um passo pro lado escapa. Depois do mergulho fica zonzo na altura da espada. Em trio, mergulha um por vez. Aparado, cai no chão.
- Com outro bicho já brigando com a pessoa, ele espera.
- Mora em qualquer lugar com teto, e na sala de uma dungeon não sai da `cerca`, onde a luz é da sala. Lá ele não cansa nem volta pro teto: sala trancada só abre quando todos caem.
- Fraco: 3, 2 e 1 golpes de espada. Solta adubo, que espalhado num canteiro plantado tira metade da espera.
Pronto quando: os testes passam, e em centenas de cavernas de sementes variadas nenhum entra na pedra nem trava.
Não fazer: decidir onde ele nasce (L124), quest.

## L123 O golem: pedra com minério que se levanta, e a picareta que vira arma
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Flechado, §Cristais, §Régua do dano, §Ogro (MarcaNoChao).
Teste: `tests/test_golem.gd`, `tests/test_dano.gd`
Pode mexer: `scripts/sistemas/golem.gd`, `scripts/sistemas/golem.gd.uid`, `scripts/sistemas/pose_de_golem.gd`, `scripts/sistemas/pose_de_golem.gd.uid`, `scripts/sistemas/queda_do_golem.gd`, `scripts/sistemas/queda_do_golem.gd.uid`, `tests/test_golem.gd.uid`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/tocaias.gd`, `scripts/sistemas/flechas.gd`, `scripts/sistemas/sons.gd`, `scripts/jogador/acoes.gd`, `scripts/ui/toque.gd`, `scripts/mundo/lascas.gd`, `data/constantes.json`, `data/itens.json`, `referencia/sons/gerar.py`, `referencia/modelos/golem.json`, `assets/modelos/golem.glb`, `assets/modelos/golem.glb.import`, `referencia/modelos/coracao_golem.json`, `assets/modelos/coracao_golem.glb`, `assets/modelos/coracao_golem.glb.import`, `assets/icones/coracao_golem.png`, `assets/icones/coracao_golem.png.import`, `assets/sons/golem_1.wav`, `assets/sons/golem_1.wav.import`, `assets/sons/golem_2.wav`, `assets/sons/golem_2.wav.import`, `assets/sons/raspa_1.wav`, `assets/sons/raspa_1.wav.import`, `assets/sons/raspa_2.wav`, `assets/sons/raspa_2.wav.import`, `assets/sons/ressona_1.wav`, `assets/sons/ressona_1.wav.import`, `assets/sons/ressona_2.wav`, `assets/sons/ressona_2.wav.import`, `assets/sons/pedra_acorda_1.wav`, `assets/sons/pedra_acorda_1.wav.import`, `docs/CONTRATOS.md`
Fazer:
- Encolhido, parece uma pedra com minério: carvão, cobre, estanho ou ferro, com os mesmos cristais da parede. Quem repara desconfia: o canto é torto, tem musgo, de tempos em tempos ele suspira e solta pó, e de perto abre dois olhos que seguem a pessoa.
- Só acorda com quem encosta e fica, ou bate. Passar por perto não acorda. Rocha de verdade nunca se mexe.
- De pé é lento. O soco avisa muito, com a mancha no chão, e deixa as mãos dele presas: é a hora de bater. De longe, ou em quem subiu, joga pedra. Quem reage em 0,4 s escapa dos dois.
- Picareta machuca, cada uma mais que a anterior. Espada, machado e flecha quase não arranham: faísca, som de resvalar, e um aviso que diz pra ir de picareta.
- Largou a briga, volta pro lugar e vira pedra de novo. Vencido, se desmonta e solta o minério de que se fingia, pedra e um coração, que queima por 40 madeiras.
- Mora em qualquer lugar. Na sala de uma dungeon não sai da `cerca`, e se levanta sozinho.
Pronto quando: os testes passam.
Não fazer: decidir onde ele nasce (L124), quest.

## L124 Onde moram: as salas que os goblins deixaram
Ler: CONTRATOS §Goblin (Tocas), §Morcego, §Golem, §Cavernas.
Teste: `tests/test_breu.gd`, `tests/test_tocas.gd`
Pode mexer: `scripts/sistemas/breu.gd`, `scripts/sistemas/breu.gd.uid`, `tests/test_breu.gd.uid`, `scripts/sistemas/tocas.gd`, `docs/CONTRATOS.md`
Fazer:
- Nas salas de caverna em que não mora goblin: golem nas de baixo, de costas pra uma parede e com o minério daquele andar; trio de morcegos no teto das outras. Sempre nas mesmas, em cada ilha, e toda ilha com caverna tem ao menos um de cada.
- As regras são as das tocas: longe da entrada, nascem fora da vista, luz acesa ou construção na sala impede, em lugar selado de dungeon ninguém nasce, quem caiu volta em 3 dias, e o save lembra.
- Contando goblin, morcego e golem, nunca mais de 8 vivos; no máximo 3 morcegos e 1 golem.
- Goblin nenhum muda de sala, e partida em que ninguém caiu grava igual à de antes.
Pronto quando: os testes passam, e minerando com tocha o tempo em paz e o dano por minuto ficam perto do que eram (medido com roteiro, antes e agora).
Não fazer: quest.

## L125 As quests dos dois, e o malho contra o golem
Ler: CONTRATOS §Caminhos, §Descobertas.
Teste: `tests/test_golem.gd`, `tests/test_arrumacao.gd`, `tests/test_arvore_na_tela.gd`, `tests/test_acontecimentos.gd`
Pode mexer: `scripts/sistemas/golem.gd`, `scripts/sistemas/animal.gd`, `scripts/ui/dicas.gd`, `data/objetivos.json`, `tools/icones_da_arvore.gd`, `assets/icones/ui_morcego.png`, `assets/icones/ui_morcego.png.import`, `assets/icones/ui_golem.png`, `assets/icones/ui_golem.png.import`
Fazer:
- Na aba Luta, depois da espada de bronze: "Asas no escuro" (três morcegos), e dela "Pedra que anda" (o golem). O texto diz onde moram, como se escapa e o que rendem.
- O Malho da mina também quebra pedra: no golem ele vale inteiro, sem faísca. As outras armas continuam só arranhando.
- As dicas do barco e da cama ficam curtas: no celular entravam por baixo do minimapa.
Pronto quando: a aba cabe inteira na tela, no PC e no celular, e cada uma fecha com o bicho caído.
Não fazer: mudar outra quest.

## L126 O dragão da geleira: o corpo, a luta inteira, e o teto que racha a escama dele
Ler: CONTRATOS §Animal, §Atencao, §Ataque, §Selo e PontoFraco, §ReiDaMina, §SalasVivas, §Esqueleto.
Teste: `tests/test_dragao.gd` (no salão de `tests/salao_do_dragao.gd`), `tests/test_frio.gd`, `tests/test_dano.gd`
Pode mexer: `scripts/sistemas/dragao.gd`, `scripts/sistemas/dragao.gd.uid`, `scripts/sistemas/corpo_de_dragao.gd`, `scripts/sistemas/corpo_de_dragao.gd.uid`, `scripts/sistemas/pose_de_dragao.gd`, `scripts/sistemas/pose_de_dragao.gd.uid`, `scripts/sistemas/queda_do_dragao.gd`, `scripts/sistemas/queda_do_dragao.gd.uid`, `scripts/sistemas/sopro_de_fogo.gd`, `scripts/sistemas/sopro_de_fogo.gd.uid`, `scripts/sistemas/coluna_de_gelo.gd`, `scripts/sistemas/coluna_de_gelo.gd.uid`, `scripts/sistemas/ponto_de_escama.gd`, `scripts/sistemas/ponto_de_escama.gd.uid`, `scripts/sistemas/ponto_fraco.gd`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/marca_no_chao.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/sons.gd`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/lascas.gd`, `tests/test_dragao.gd.uid`, `tests/salao_do_dragao.gd.uid`, `referencia/sons/gerar.py`, `referencia/modelos/dragao.py`, `assets/modelos/dragao.glb`, `assets/modelos/dragao.glb.import`, `assets/sons/dragao_1.wav`, `assets/sons/dragao_1.wav.import`, `assets/sons/dragao_2.wav`, `assets/sons/dragao_2.wav.import`, `assets/sons/dragao_rosna_1.wav`, `assets/sons/dragao_rosna_1.wav.import`, `assets/sons/dragao_puxa_1.wav`, `assets/sons/dragao_puxa_1.wav.import`, `assets/sons/dragao_fogo_1.wav`, `assets/sons/dragao_fogo_1.wav.import`, `assets/sons/dragao_ruge_1.wav`, `assets/sons/dragao_ruge_1.wav.import`, `assets/sons/dragao_asas_1.wav`, `assets/sons/dragao_asas_1.wav.import`, `assets/sons/gelo_racha_1.wav`, `assets/sons/gelo_racha_1.wav.import`, `assets/sons/gelo_cai_1.wav`, `assets/sons/gelo_cai_1.wav.import`, `docs/CONTRATOS.md`
Fazer:
- Um dragão de quatro patas e duas asas, vermelho-vinho, de barriga cor de brasa e com cristais de gelo nas costas. A pata planta no chão e não escorrega; a espinha acompanha o passo; rabo e pescoço atrasam; respira, pisca e olha em volta; antes do fogo o peito enche, e a brasa sobe pela garganta.
- Morde, dá a rabada em volta toda e cospe fogo numa faixa no chão. Todo golpe avisa com pose, som e marca.
- Nenhum golpe da pessoa tira vida dele, a não ser quando ele está soterrado: aí a escama do peito se abre, com a brasa à vista, por uns 5 segundos.
- As colunas de gelo do salão seguram o fogo dele e derretem; aí o gelo do teto cai. Com ele perto da coluna, cai nele. Quem está atrás dela não se queima. Outra coluna cresce no lugar depois de um tempo, nunca em cima de alguém.
- Da metade da vida em diante, ele também voa: dá a volta por cima, cospe três vezes onde a pessoa está, num círculo marcado, e pousa de baque. Se o fogo de cima pega numa coluna, o teto o derruba do céu, e a escama fica aberta por mais tempo.
- Ele ainda não existe no jogo: só no salão dos testes.
Pronto quando: os testes passam.
Não fazer: as salas da dungeon, o prêmio.

## L127 O esqueleto: bicho de pele inteira, desenhado de uma vez
Ler: CONTRATOS §Malha, §Qualidade.
Teste: `tests/test_esqueleto.gd`
Pode mexer: `scripts/mundo/esqueleto.gd`, `scripts/mundo/esqueleto.gd.uid`, `scripts/mundo/ossos.gdshaderinc`, `scripts/mundo/ossos.gdshaderinc.uid`, `scripts/mundo/modelo_vivo.gdshader`, `scripts/mundo/modelo_vivo.gdshader.uid`, `scripts/mundo/modelo_vivo_leve.gdshader`, `scripts/mundo/modelo_vivo_leve.gdshader.uid`, `scripts/mundo/malha.gd`, `scripts/mundo/mapa_da_luz.gd`, `scripts/nucleo/pintura.gd`, `referencia/modelos/dragao.py`, `assets/modelos/dragao.glb`, `assets/modelos/dragao.glb.import`, `tests/test_esqueleto.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Um GLB com esqueleto comum vira uma malha só, que os ossos dobram no próprio shader: um desenho por bicho, seja qual for o número de juntas, nas duas pinturas.
- O que serve pra qualquer bicho: girar um osso, pôr um pé num lugar, a corrente que atrasa e balança, e prender alguma coisa num osso.
- O modelo do dragão, com o gerador dele, que é quem prova isso. Ele ainda não aparece no jogo.
Pronto quando: os testes passam, e a pele sai igual no PC, no OpenGL e no OpenGL ES.
Não fazer: a luta dele (L126), mudar outro bicho.

## L128 O fogo do dragão, a placa do peito e a coluna que se vê derreter
Ler: CONTRATOS §Dragao.
Teste: `tests/test_dragao.gd`
Pode mexer: `scripts/sistemas/sopro_de_fogo.gd`, `scripts/sistemas/sopro_de_fogo.gdshader`, `scripts/sistemas/sopro_de_fogo.gdshader.uid`, `scripts/sistemas/coluna_de_gelo.gd`, `scripts/sistemas/gelo_da_coluna.gd`, `scripts/sistemas/gelo_da_coluna.gd.uid`, `scripts/sistemas/ponto_de_escama.gd`, `scripts/sistemas/corpo_de_dragao.gd`, `scripts/sistemas/pose_de_dragao.gd`, `scripts/sistemas/dragao.gd`, `docs/CONTRATOS.md`
Fazer:
- O jato nasce na garganta, sai da boca, desce e corre a faixa em línguas finas, quase brancas no miolo e vermelhas na ponta, com brasa voando. O pescoço varre junto. O chão da faixa fica aceso por um instante. De cima, abre em roda onde bate.
- Na coluna, o fogo se espalha pela face dela e não passa pro lado de quem está atrás.
- A coluna escorre, afina, racha e se parte antes de o teto cair.
- A placa do peito acende junto com a garganta, em vez de virar mancha escura.
- Um desenho só, sem transparência e sem luz com sombra.
Pronto quando: os testes passam, e sai igual no PC, no OpenGL e no OpenGL ES.
Não fazer: mudar tempo, dano ou alcance de golpe; mexer no corpo do dragão.

## L129 A geleira nos dados: a planta do mapa aprovado, e a ponte com parapeito
Ler: CONTRATOS §Planta, §PlantaDesenhada, §Alvenaria.
Teste: `tests/test_geleira.gd`, `tests/test_planta_desenhada.gd`, `tests/test_pecas_de_bloco.gd` (e `tests/dungeon_de_teste.gd`)
Pode mexer: `data/plantas.json`, `data/salas.json`, `data/masmorras.json`, `scripts/mundo/alvenaria.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/parapeito.gd`, `scripts/mundo/parapeito.gd.uid`, `scripts/jogador/acoes.gd`, `tests/test_geleira.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- As doze salas do mapa aprovado (D110), em plantas e salas de dados, com o tema `gelada`: por enquanto neve e pedra. Fora do jogo, até ter enigma, prêmio e entrada.
- As chaves na ordem do mapa: do 1 ao 5 sai a primeira; com ela, 6 e 7, e a segunda; com essa, o 8 e o 9, e a mestra. Nenhuma chave pula um pedaço.
- A ponte passa por cima do poço, à vista dele, com grade de pontas de gelo nas duas beiradas: ninguém cai nem pula, e da ponte se vê a chave mestra lá embaixo.
- A grade é uma letra do desenho (`^`), e serve pra qualquer dungeon. Depois do chefe ela se quebra e não deixa nada.
Pronto quando: os testes passam, com um robô que se joga da ponte pros dezesseis lados.
Não fazer: os blocos de gelo e de brasa, enigma, prêmio, entrada, onde ela nasce.

## L130 Gelo por fora, brasa por dentro: os blocos da geleira
Ler: CONTRATOS §Mundo, §Malha, §Alvenaria, §PlantaDesenhada.
Teste: `tests/test_geleira.gd`, `tests/test_c1_blocos.gd`
Pode mexer: `referencia/chao_leve.py`, `referencia/chao/lascas.png`, `referencia/chao/placas.png`, `referencia/chao/suave.png`, `referencia/chao/antigo.png`, `assets/chao_leve.png`, `assets/chao_leve.png.import`, `data/salas.json`, `scripts/jogador/acoes.gd`, `scripts/mundo/alvenaria.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `scripts/mundo/chao_da_sala.gd`, `scripts/mundo/folhas_do_mapa.gd`, `scripts/mundo/formas.gd`, `scripts/mundo/lascas.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/parapeito.gd`, `scripts/sistemas/sons.gd`, `docs/CONTRATOS.md`
Fazer:
- Três blocos: o gelo, em placas grandes com reflexo e trinca; a rocha queimada; e a brasa, que é a mesma rocha com fogo no fundo da rachadura, e brilha no escuro sem gastar luz nenhuma. Uma emenda na outra sem costura.
- Na geleira, as salas de cima são de gelo e neve; as de baixo (descida, poço, antessala, ninho e a pata delas) são de rocha queimada, com a brasa em manchas no chão e aqui e ali na parede. A ponte é de gelo, por cima do poço de brasa.
- No meio do ninho não há brasa: ela se confundiria com a marca do golpe.
- Depois do chefe tudo isso se quebra: o gelo derrete na mão, a rocha vira pedra.
- O desenho dos outros blocos fica igual, ponto por ponto.
Pronto quando: os testes passam, e sai igual no PC e no modo do celular.
Não fazer: enigma, frio, dano de pisar na brasa.

## L131 O fogo do dragão que se carrega, e a parede fina de gelo
Ler: CONTRATOS §PlantaDesenhada (`tapa`), §SalasVivas, §Lampiao, §A árvore oca por dentro (TeiaDoVao).
Teste: `tests/test_fogo_de_dragao.gd` (com o robô de `tests/robo_de_dungeon.gd`)
Pode mexer: `scripts/jogador/chama_viva.gd`, `scripts/jogador/chama_viva.gd.uid`, `scripts/jogador/jogador.gd`, `scripts/jogador/lampiao.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/sistemas/gelo_do_vao.gd`, `scripts/sistemas/gelo_do_vao.gd.uid`, `scripts/sistemas/recheio_da_geleira.gd`, `scripts/sistemas/recheio_da_geleira.gd.uid`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/fogo.gd`, `scripts/ui/barra.gd`, `scripts/itens/inventario.gd`, `scripts/mundo/chao.gdshader`, `scripts/mundo/chao_leve.gdshader`, `data/itens.json`, `data/plantas.json`, `referencia/modelos/fogo_de_dragao.json`, `assets/modelos/fogo_de_dragao.glb`, `assets/modelos/fogo_de_dragao.glb.import`, `assets/icones/fogo_de_dragao.png`, `assets/icones/fogo_de_dragao.png.import`, `tests/test_fogo_de_dragao.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Num braseiro da geleira: "Pegar fogo". A pessoa leva a chama na mão esquerda por 25 segundos, em qualquer visão, e sem o escudo enquanto isso. No fim ela fraqueja. A água apaga, e fora da geleira ela não vive. Não é item de mochila nem vai pro save.
- Três vãos têm parede fina de gelo: entrada, fim do corredor e a pata do salão. Chegar perto com o fogo derrete, e ela não volta. A da entrada é a que ensina: braseiro do lado, sem texto.
- Tocha comum não derrete, e nem golpe: a fala diz que fogo resolve.
- De algum braseiro se chega em cada parede com folga pra errar.
- O bloco de gelo e a parede guardam um azul próprio: na luz laranja do fogo ficavam verdes.
Pronto quando: os testes passam, e se vê bem a chama e a parede na 1ª pessoa e na 3ª.
Não fazer: o vento, os outros enigmas.

## L132 O corredor do vento
Ler: CONTRATOS §A geleira por dentro, §SalasVivas, §Trilha.
Teste: `tests/test_ventania.gd`
Pode mexer: `scripts/sistemas/ventania.gd`, `scripts/sistemas/ventania.gd.uid`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/sons.gd`, `data/salas.json`, `referencia/sons/gerar.py`, `assets/sons/vento_chega_1.wav`, `assets/sons/vento_chega_1.wav.import`, `tests/test_ventania.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Na ponta estreita do corredor há uma fresta. De 7 em 7 segundos ela assobia, junta risco branco, e solta uma onda que desce o corredor fazendo a curva com ele, à vista.
- Quem a onda pega com o fogo do dragão na mão fica sem ele, e volta ao braseiro. Não tira vida. Encostado atrás de um pilar, contra o vento, não pega.
- Seis pilares de gelo, de um lado e do outro. O último braseiro fica longe o bastante pra não dar pra ir de uma corrida só.
- Sem ninguém no corredor não sopra, e a onda não entra na sala do lado.
Pronto quando: os testes passam: em qualquer hora do vento, quem vai de abrigo em abrigo chega com o fogo aceso, e quem só anda quase nunca.
Não fazer: mexer na tocha comum.

## L133 O lago que congela
Ler: CONTRATOS §A geleira por dentro, §PlantaDesenhada, §Alvenaria, §SalasVivas.
Teste: `tests/test_lago_que_congela.gd`
Pode mexer: `scripts/sistemas/lago_que_congela.gd`, `scripts/sistemas/lago_que_congela.gd.uid`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/mundo/alvenaria.gd`, `data/plantas.json`, `data/salas.json`, `tests/test_lago_que_congela.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- A sala do lago tem a margem da porta, a água três blocos abaixo dela, e uma ilha com a chave. A rampa pra sair da água fica só do lado da porta.
- A alavanca de cá solta o frio: pilares de gelo sobem da água, um atrás do outro, num S até a ilha, e se desfazem por trás de quem corre, tremendo antes de cada um sumir.
- Na ilha, outra alavanca congela o caminho de vez, e a chave aparece.
- Nem nadando nem correndo e pulando se chega à ilha sem o gelo. Cair não machuca: custa tempo.
Pronto quando: os testes passam, com um corpo que tenta a nado e no pulo: quem sai andando logo que puxa chega, quem demora cai.
Não fazer: mexer na água do mundo.

## L134 A sala dos espelhos
Ler: CONTRATOS §A geleira por dentro, §PlantaDesenhada, §SalasVivas.
Teste: `tests/test_espelhos.gd`
Pode mexer: `scripts/sistemas/espelho_de_gelo.gd`, `scripts/sistemas/espelho_de_gelo.gd.uid`, `scripts/sistemas/farol_da_geleira.gd`, `scripts/sistemas/farol_da_geleira.gd.uid`, `scripts/sistemas/gelo_da_chave.gd`, `scripts/sistemas/gelo_da_chave.gd.uid`, `scripts/sistemas/recheio.gd`, `scripts/sistemas/recheio_da_geleira.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `data/plantas.json`, `data/salas.json`, `tests/test_espelhos.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Um farol manda um fio de luz reto. Cada toque num espelho gira ele um quarto de volta: a face lisa dobra a luz, as costas seguram.
- A chave está presa num punhado de pontas de gelo. Três segundos de luz em cima derretem; sem luz, ele fecha de novo. Bater não adianta, e a fala diz do que ele precisa.
- Dois traçados, um por ilha, e cada espelho nasce virado de um jeito. Nunca nasce resolvido, e sempre tem jeito.
Pronto quando: os testes passam, em 16 ilhas, virada pra todo lado.
Não fazer: luz de verdade no fio.

## L135 A faixa do sopro acaba na coluna
Ler: CONTRATOS §Dragao.
Teste: `tests/test_dragao.gd`
Pode mexer: `scripts/sistemas/dragao.gd`, `scripts/sistemas/marca_no_chao.gd`, `docs/CONTRATOS.md`
Fazer:
- Com uma coluna de gelo no caminho do sopro, a faixa vermelha acaba no pé dela, já no aviso: atrás é seguro, e o chão tem que dizer isso. Sem coluna, vai até o fim.
- A pintura usa a mesma conta do golpe.
Pronto quando: os testes passam.
Não fazer: mudar tempo, dano ou alcance.

## L136 A geleira do começo ao fim
Ler: CONTRATOS §A geleira por dentro, §SalasVivas, §Golem, §Morcego.
Teste: `tests/test_jogar_a_geleira.gd`, `tests/test_geleira.gd` (com `tests/robo_de_dungeon.gd` e `tests/dungeon_de_teste.gd`)
Pode mexer: `scripts/sistemas/salas_vivas.gd`, `data/masmorras.json`, `data/plantas.json`, `data/salas.json`, `tests/test_jogar_a_geleira.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Um robô joga a geleira inteira, da rua ao ninho: derrete, congela, gira espelho, briga trancado, acha as três chaves. Salvar no meio e abrir não muda nada.
- A chave mestra está no fundo do poço desde a primeira vez que se passa na ponte.
- No salão, três morcegos, e ele tranca na briga. Nas costelas, goblins, às vezes com morcegos. Na descida quente, um golem, que não tranca: ele só sente picareta.
Pronto quando: os testes passam, em oito ilhas, virada pros quatro lados e espelhada.
Não fazer: prêmio, entrada.

## L137 A aba Dungeons na Jornada
Ler: CONTRATOS §Caminhos.
Teste: `tests/test_aba_dungeons.gd`, `tests/test_caminhos.gd`, `tests/test_arvore_na_tela.gd`
Pode mexer: `data/objetivos.json`, `scripts/sistemas/caminhos.gd`, `scripts/sistemas/pegadas.gd`, `scripts/sistemas/salas_vivas.gd`, `scripts/ui/abas_da_jornada.gd`, `scripts/ui/jornada.gd`, `tests/test_aba_dungeons.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Uma aba nova, a sétima, com as quatro quests da mina. As de 1 a 6 ficam no mesmo lugar e na mesma tecla; a nova é a tecla 7. LB e RB passam por ela.
- Ela fica fechada até a pessoa chegar perto da boca de uma dungeon. Quem abre é uma quest nova da Exploração, "Um buraco no chão", que diz pra que lado fica a mais perto.
- Quest feita continua feita, e partida antiga em que já se entrou na mina abre com a aba aberta. Nenhum prêmio cai de novo.
- A última da aba não acaba: vencer chefes chamados pelo altar.
- O nome das abas cabe inteiro com oito, no PC e a 1600 x 720: a História ainda vem.
Pronto quando: os testes passam, e nas fotos no teclado e no dedo nenhum nome sai cortado.
Não fazer: quest da mata ou da geleira.

## L138 A armadura de escama
Do dono, em 26/12/2026: armadura com desenhos bem diferentes, "armadura de dragrao como no mod ice and fire do minecraft". O dragão é o nosso.
Ler: CONTRATOS §Vestuario, §Régua do dano, §Ficha.
Teste: `tests/test_vestuario.gd`, `tests/test_armadura.gd`, `tests/test_dano.gd`, `tests/test_ficha.gd`, `tests/test_pose_de_arco.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `data/objetivos.json`, `assets/modelos/armadura_escama.glb`, `assets/modelos/armadura_escama.glb.import`, `referencia/modelos/armadura_escama.json`, `assets/icones/armadura_escama.png`, `assets/icones/armadura_escama.png.import`, `assets/modelos/escama_dragao.glb`, `assets/modelos/escama_dragao.glb.import`, `referencia/modelos/escama_dragao.json`, `assets/icones/escama_dragao.png`, `assets/icones/escama_dragao.png.import`, `assets/modelos/veste_escama.glb`, `assets/modelos/veste_escama.glb.import`, `referencia/modelos/veste_escama.json`, `docs/CONTRATOS.md`
Fazer:
- A quarta armadura, a melhor: segura 62% de todo golpe de bicho. O elmo é a cabeça do dragão da geleira, com chifre e crista de gelo; escama em fiadas no peito, no ombro e na saia, e o ventre claro dele na frente.
- Receita: 5 escamas de dragão, 4 lingotes de ferro e 2 peles. Quem já teve na mão uma escama vê a receita.
- As quests das outras três valem pra quem já fez esta.
Pronto quando: os testes passam em toda pose, e nas fotos, de todo lado e na 1ª pessoa, nada atravessa.
Não fazer: de onde a escama vem (L140), a quest dela (L141).

## L139 A presa que esquenta
Ler: CONTRATOS §Golpe, §Régua do dano, §Lampiao, §Ficha.
Teste: `tests/test_brasa.gd`
Pode mexer: `scripts/jogador/brasa.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/lampiao.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/rastro.gd`, `scripts/itens/ficha.gd`, `scripts/jogador/brasa.gd.uid`, `scripts/sistemas/fogo.gd`, `data/itens.json`, `assets/modelos/presa_em_brasa.glb`, `assets/modelos/presa_em_brasa.glb.import`, `referencia/modelos/presa_em_brasa.json`, `assets/icones/presa_em_brasa.png`, `assets/icones/presa_em_brasa.png.import`, `assets/modelos/presa_quente.glb`, `assets/modelos/presa_quente.glb.import`, `referencia/modelos/presa_quente.json`, `tests/test_brasa.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- A arma única da geleira: uma presa do dragão, de empunhar como espada. Cada golpe que pega em bicho esquenta; no quarto seguido ela fica em brasa, bate uma vez e meia e clareia em volta. Parou de acertar por dois segundos e meio, começa a esfriar.
- Fria, é um pouco mais fraca que a espada de ferro. Vale pra quem não para de bater.
- Em brasa muda de cor na mão, na 1ª pessoa e na 3ª, risca o ar de laranja e solta faísca. Água e trocar de arma apagam. Casca fechada de chefe não esquenta.
- A ficha diz o dano das duas.
Pronto quando: os testes passam, e nas fotos se vê de longe se ela está em brasa.
Não fazer: de onde ela vem (L140), dano com o tempo, magia.

## L140 O que a geleira dá
Ler: CONTRATOS §AltarDoChefe, §SalasVivas (`Saque`).
Teste: `tests/test_premio_da_geleira.gd`, `tests/test_saque.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `data/saque.json`, `data/masmorras.json`, `assets/modelos/gelo_antigo.glb`, `assets/modelos/gelo_antigo.glb.import`, `referencia/modelos/gelo_antigo.json`, `assets/icones/gelo_antigo.png`, `assets/icones/gelo_antigo.png.import`, `assets/modelos/trompa_do_dragao.glb`, `assets/modelos/trompa_do_dragao.glb.import`, `referencia/modelos/trompa_do_dragao.json`, `assets/icones/trompa_do_dragao.png`, `assets/icones/trompa_do_dragao.png.import`, `tests/test_premio_da_geleira.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Os baús do caminho saem no sorteio, com chance de coisa rara; o do dragão tem sempre a presa em brasa.
- O dragão deixa 3 gelos antigos toda vez. Com eles e 2 lingotes de ferro se faz a trompa do dragão, que no altar chama ele de novo, depois de 3 dias.
- De vez em quando, uma vez em cinco e mais a cada vitória, ele deixa 5 escamas: a conta de uma armadura.
- Quem mora nas salas de briga volta em 3 dias e deixa um gelo antigo.
Pronto quando: os testes passam: a presa nunca sai fora do baú dele, e o que ele deixa paga a próxima chamada.
Não fazer: quest (L141).

## L141 A geleira no jogo
Ler: CONTRATOS §Alvenaria (`Berco`, nascer em outra ilha), §Caminhos.
Teste: `tests/test_entrada_da_geleira.gd`
Pode mexer: `scripts/sistemas/entrada_da_geleira.gd`, `scripts/sistemas/recheio_da_geleira.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/frio.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/berco.gd`, `tools/icones_da_arvore.gd`, `data/masmorras.json`, `data/objetivos.json`, `scripts/sistemas/entrada_da_geleira.gd.uid`, `assets/modelos/boca_da_geleira.glb`, `assets/modelos/boca_da_geleira.glb.import`, `referencia/modelos/boca_da_geleira.json`, `assets/icones/ui_dragao.png`, `assets/icones/ui_dragao.png.import`, `assets/icones/ui_gelada.png`, `assets/icones/ui_gelada.png.import`, `tests/test_entrada_da_geleira.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Ela nasce sozinha na serra da Terra Grande, uma vez por partida, também em partida antiga, sem encostar no que é de alguém.
- Em cima da escada, uma boca de gelo: garras que se fecham em arco, brasa no fundo e uma coluna de vapor que se vê de longe. Não se quebra, e o meio fica livre pra passar.
- Nas salas de gelo faz frio como na neve: casaco segura, e braseiro e o fogo na mão esquentam. Nas de brasa, não.
- Três quests na aba Dungeons: descer nela, vencer o dragão, e a armadura de escama. O texto diz pra que lado ela fica.
Pronto quando: os testes passam, e nas fotos em mais de uma ilha a boca assenta no chão e se vê de longe.
Não fazer: mexer na planta, no dragão ou nos enigmas.

## L142 O dragão mais leve no APK
Medido na M18: com esqueleto, o dragão ia com 239 KB no jogo exportado, e um terço era a normal de cada ponto, que se conta da própria face.
Ler: CONTRATOS §Esqueleto.
Teste: `tests/test_esqueleto.gd`
Pode mexer: `scripts/mundo/esqueleto.gd`, `referencia/modelos/dragao.py`, `assets/modelos/dragao.glb`, `assets/modelos/dragao.glb.import`, `docs/CONTRATOS.md`
Fazer:
- `Esqueleto` aceita GLB sem normal: conta a de cada face quando lê o modelo, uma vez.
- O dragão sai sem ela, e o importador não gera versão de longe, malha de sombra nem tangente, que ninguém usa.
Pronto quando: os testes passam, a foto dele no modo do celular sai igual, e o modelo importado fica abaixo de 170 KB.
Não fazer: mudar um ponto sequer do corpo dele.

## L143 A serra de cima não se desenha pra quem está no fundo da geleira
Medido na Leve: a geleira em si pesa menos de 15 mil triângulos, e a pior vista dela dava 202 mil. O resto é a serra lá em cima, com rocha no meio. A W43 já resolveu isso na árvore oca.
Ler: CONTRATOS §SalasVivas, §Alvenaria, Masmorras.
Teste: `tests/test_entrada_da_geleira.gd`
Pode mexer: `scripts/sistemas/masmorras.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer:
- `Masmorras.no_fundo()` vale também pra geleira: com todo mundo nas salas de baixo, árvore, pedra, mato e horizonte não se desenham, nem a neve que cai lá fora. Na entrada e na rua, sim.
- O chão de cima fica sempre: o teto das salas é do mesmo desenho, e é ele que não deixa o sol entrar.
- Depois da vitória, com um buraco na casca, volta tudo.
Pronto quando: o teste passa, a foto de cada sala é a mesma de antes, e a pior vista cai.
Não fazer: mexer na mina, na forma das salas ou no desenho de coisa nenhuma.

## L144 A grade não desce em cima do ombro de ninguém
Achado jogando a geleira na ilha 777: quem entrava no salão no instante em que a grade descia ia parar na neve, 16 m acima, por dentro da rocha. A grade olhava só o centro da pessoa; o ombro ficava no vão, e o corpo, preso numa coisa sólida, sobe até achar ar. Na mina o recuo do vão protege; na geleira a sala começa colada na porta.
Ler: CONTRATOS §SalasVivas.
Teste: `tests/test_salas_vivas.gd`
Pode mexer: `scripts/sistemas/porta_de_masmorra.gd`, `scripts/jogador/corpo_voxel.gd`, `scripts/jogador/pessoa.gd`, `docs/CONTRATOS.md`
Fazer:
- A grade só desce se o corpo inteiro de cada pessoa e de cada bicho está fora das células dela. Senão, espera, como já espera hoje.
Pronto quando: o teste passa nas três dungeons, e a visita inteira na ilha 777 vai até o fim.
Não fazer: mudar a planta, a hora de trancar, ou como um corpo se solta de um bloco.

## L145 Fogo, lentidão e veneno: a regra
Pedido dele (D252, D282, D283): golpe que deixa marca. Três efeitos, só no jogador, e nenhum é sangue.
Ler: CONTRATOS §Ataque, §Régua do dano.
Teste: `tests/test_males.gd`
Pode mexer: `scripts/jogador/males.gd`, `scripts/jogador/males.gd.uid`, `scripts/sistemas/status.gd`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/rolamento.gd`, `scripts/jogador/teia_no_pe.gd`, `scripts/sistemas/frio.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/itens/ficha.gd`, `tests/test_males.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Fogo: 3 de vida por segundo, 4 s. Só entrar na água apaga; rolar não.
- Lentidão: anda 40% mais devagar por 3 s, e rolar cansa metade a mais. A do gelo passa perto do fogo; a da teia, batendo nela; a da lama, saindo dela.
- Veneno: 1 de vida por segundo, 10 s, e a vida não volta sozinha. Nunca mata: para em 5. O curativo tira na hora, também de quem está com a vida cheia, e a ficha dele diz.
- Pegar de novo só recomeça o tempo. Escudo que segura ou apara livra do efeito.
- Quem dá: a dinamite do rei e o fogo do dragão (fogo); a rabada do dragão no gelo, o cuspe da rainha e a lama mole, na beira das poças do pântano (lentidão); a aranha e a língua do sapo (veneno).
- Desmaiar e dormir limpam. Vai no save sem dobrar nem travar, e a versão de antes abre a partida.
Pronto quando: os testes passam.
Não fazer: ícone e desenho no corpo (L146, L147), o chão em chamas, resistência de armadura (M40).

## L146 O ícone de cada efeito, do lado da vida
Ler: CONTRATOS §Males.
Teste: `tests/test_males_na_tela.gd`
Pode mexer: `scripts/ui/males_na_tela.gd`, `scripts/ui/males_na_tela.gd.uid`, `scripts/ui/barra.gd`, `tests/test_males_na_tela.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Do lado direito da barra da vida (no dedo, um embaixo do outro, porque ali do lado já é a dica), um redondo por efeito que está valendo: chama, cristal ou bolha, cada um da sua cor. Em cima dele, o relógio da espera da poção: o que ainda está colorido é o que falta.
- Na primeira vez de cada um em cada partida aberta, um aviso diz como sair dele.
Pronto quando: os testes passam: some junto com o efeito, cabe na tela e não cobre barra nem botão, no PC e no dedo.
Na mão: dá pra saber qual é no celular, sem ler nada.
Não fazer: o desenho no corpo (L147).

## L147 Chefe que não se decora: golpe sorteado, golpe que segura e combo
Pedido dele (D252, D284): os chefes estavam fáceis de desviar porque batiam sempre na mesma ordem e sempre no mesmo tempo. O dano não muda aqui. O ogro só ganha a ordem sorteada.
Ler: CONTRATOS §Ataque, §Ogro, §ReiDaMina, §Dragao, §Rainha.
Teste: `tests/test_ritmo.gd`, `tests/test_ogro.gd`, `tests/test_rei_da_mina.gd`, `tests/test_dragao.gd`
Pode mexer: `scripts/sistemas/ritmo.gd`, `scripts/sistemas/ritmo.gd.uid`, `scripts/sistemas/ataque.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ogro.gd`, `scripts/sistemas/rei_da_mina.gd`, `scripts/sistemas/dragao.gd`, `scripts/sistemas/rainha.gd`, `scripts/sistemas/ponto_fraco.gd`, `scripts/sistemas/marca_de_golpe.gd`, `scripts/sistemas/marca_no_chao.gd`, `scripts/sistemas/marca_no_chao.gdshader`, `tests/test_ritmo.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- A ordem de cada chefe sai de um saco embaralhado: as mesmas porções de cada golpe, sem repetir o mesmo três vezes. A volta no trilho e o voo nunca saem dois seguidos.
- Rei, dragão e rainha, uma vez em cada três, seguram o golpe no alto de 0,4 a 0,75 s a mais. Vê-se de longe: o corpo se encolhe e balança, e a mancha no chão, que para de encher, pisca em amarelo junto com o "!". Depois de segurar ainda sobra aviso: a mancha acaba de encher e o "!" clareia, como sempre.
- Da metade da vida em diante, eles emendam dois ou três golpes, cada um com o aviso inteiro, e só descansam no fim, por mais tempo. A lanterna do rei só abre no fim do combo, ou se ele bater na pedra.
Pronto quando: os testes passam.
Não fazer: dano, chão em chamas (L148).

## L148 O chão em chamas
Ler: CONTRATOS §Males, §Ritmo, §ReiDaMina, §Dragao, §Aquecimento.
Teste: `tests/test_chao_em_chamas.gd`
Pode mexer: `scripts/sistemas/chao_em_chamas.gd`, `scripts/sistemas/chao_em_chamas.gd.uid`, `scripts/sistemas/dinamite.gd`, `scripts/sistemas/dragao.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/ataque.gd`, `scripts/nucleo/aquecimento.gd`, `tests/test_chao_em_chamas.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Onde a dinamite estoura, e onde bate o fogo do dragão, o chão fica em chamas por 3,5 s. Entrar pega fogo; passar rolando, não.
- Acende em meio segundo, já com a borda clara inteira à vista: só depois disso queima. Quem está do lado de fora da borda nunca se queima.
- No máximo três de uma vez: o quarto apaga o mais velho. E nunca fecha a saída: de onde a pessoa está, sempre sobra um corredor livre; se não sobra, apaga o mais velho, ou não acende.
- Sem luz nenhuma: dois desenhos por fogo, no máximo seis.
Pronto quando: os testes passam.
Na mão: no celular, na Leve, dá pra ver onde acaba.
Não fazer: fogo que se espalha, que queima bloco, planta ou bicho.

## L149 O efeito no corpo
Desenho escolhido por ele entre duas versões: `serra-brava-rpg.files/M39-males-duas-versoes.jpg`, no plano.
Ler: CONTRATOS §Males.
Teste: `tests/test_males_no_corpo.gd`
Pode mexer: `scripts/jogador/males_no_corpo.gd`, `scripts/jogador/males_no_corpo.gd.uid`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/dragao.gd`, `tests/test_males_no_corpo.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Fogo: labaredas presas no corpo. Gelo: cristais cravados nas botas, que andam com a perna. Veneno: bolhas verdes subindo. Lama: barro grudado na bota. A teia já tem o desenho dela.
- Com a mochila de viajante, a labareda das costas sai por fora dela.
- Na 1ª pessoa, o mesmo no antebraço e na beira de baixo da tela, porque no celular os botões tapam o braço: dá pra saber qual é sem olhar o ícone, e o meio da tela fica livre.
- No fim do tempo ele encolhe, e some junto com o ícone.
- A rabada do dragão levanta lasca de gelo: é de lá que vem a lentidão.
- Um desenho por efeito na 3ª pessoa e dois na 1ª; sem luz, sem sombra e sem transparência.
Pronto quando: os testes passam, e na foto do celular dá pra dizer qual é sem olhar o ícone.

## L150 O dragão não dá sossego
Medido depois da L147 e da L148: rei e rainha acertam 7 e 10 vezes quem luta mais ou menos; o dragão, 2. Subir o dano 20% não mudou nada: ele bate pouco, uma vez a cada 5 s, e a coluna que derruba o teto é também o esconderijo.
Ler: CONTRATOS §Dragao, §ChaoEmChamas, §Ritmo.
Teste: `tests/test_dragao.gd`
Pode mexer: `scripts/sistemas/animal.gd`, `scripts/sistemas/dragao.gd`, `docs/CONTRATOS.md`
Fazer:
- Da primeira metade da vida em diante, os tempos são quase os da fúria de hoje: avisa um pouco menos e descansa bem menos. A fúria não fica mais rápida do que já era: o que ela traz é o voo e o combo.
- A coluna continua segurando o sopro, mas ninguém mora atrás dela: o fogo dá a volta e pega no chão ali, com a borda à vista meio segundo antes de queimar.
Pronto quando: os testes passam, e na medida ele acerta mais vezes sem ficar impossível.
Não fazer: dano.

## L151 O dragão se levanta varrendo
Medido na L150: ele foi de 2 pra 4 pancadas em quem luta mais ou menos, e o alvo é de 8 a 12. O que faltava era preço em ficar no peito dele até o último segundo: com a rabada na hora de levantar, são 8, sem mudar dano.
Ler: CONTRATOS §Dragao, §Ritmo.
Teste: `tests/test_dragao.gd`
Pode mexer: `scripts/sistemas/dragao.gd`, `data/objetivos.json`, `data/masmorras.json`, `docs/CONTRATOS.md`
Fazer:
- Derrubado pelo teto, o primeiro golpe dele de pé é a rabada, quase na hora em que a escama fecha, com um aviso mais comprido que o de sempre (1,45 s) e a mancha no chão: mesmo colado no peito, quem sai no primeiro sinal escapa andando.
- O que o jogo diz não mente: a lanterna do rei abre quando ele descansa, e não no fim de todo golpe; e atrás da coluna do dragão não se fica.
Pronto quando: os testes passam.
Não fazer: dano, nem mais tempo ou menos tempo de escama aberta.

## L152 As doze peças
A armadura inteira vira capacete, colete e calça com bota (D253). Defesa, preço e bônus aprovados por ele em 28/12: `serra-brava-rpg.files/M40-proposta.md`, no plano.
Ler: CONTRATOS §Régua do dano, §Inventario.
Teste: `tests/test_armadura_em_pecas.gd`
Pode mexer: `scripts/itens/armadura.gd`, `scripts/itens/armadura.gd.uid`, `data/itens.json`, `data/receitas.json`, `scripts/itens/inventario.gd`, `scripts/itens/lugares_do_inventario.gd`, `scripts/itens/craft.gd`, `docs/CONTRATOS.md`
Fazer:
- Doze itens, cada um com a sua receita e o seu custo. Cada peça custa menos que a armadura inteira custava, e as três juntas mais. As cinco escamas que o dragão solta de uma vez ainda fecham o conjunto; um ogro dá pra duas peças.
- Cada uma vai no lugar dela no corpo, e em mais nenhum. Shift com o lugar ocupado troca as duas.
- A defesa das três se soma: o conjunto segura o mesmo que a inteira segurava, e mistura nenhuma passa da de escama.
- A inteira sai das receitas, e continua valendo pra quem tem uma (L155).
Pronto quando: o teste passa.
Não fazer: peça que gasta, nem peça que se faz com outra peça.

## L153 As peças no corpo
Desenho aprovado por ele (D314): `serra-brava-rpg.files/M40-1-repartidas.jpg` e `M40-2-misturas.jpg`, no plano. As de sempre, repartidas, sem refazer nada.
Ler: CONTRATOS §Vestuario.
Teste: `tests/test_vestuario.gd`, `tests/test_pecas_no_corpo.gd`
Pode mexer: `scripts/jogador/vestuario.gd`, `scripts/jogador/boneco.gd`, `scripts/mundo/modelos.gd`, `assets/icones/*`, `tests/test_pecas_no_corpo.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Capacete é a cabeça; colete é tronco, ombreiras e braçadeiras; calça é coxa e canela. Cada junta veste a peça dela, qualquer que seja a outra.
- Calça sem colete traz o cinto dela, senão a calça de pano aparece entre o cinto e a saia. De elmo sem colete, o rolo da mochilinha sai da nuca.
- O item no chão e o ícone são feitos do mesmo desenho que se veste.
- No boneco, no retrato, no corpo de quem desmaiou, na 1ª pessoa e no amigo da rede.
Pronto quando: os testes passam, e nenhuma das 64 misturas tem furo, com casaco e sem.

## L154 O que cada peça segura, e o jeito de lutar do conjunto
Escolhido por ele (D316): com jeito de lutar.
Ler: CONTRATOS §Males, §Escudo.
Teste: `tests/test_conjunto.gd`
Pode mexer: `scripts/itens/armadura.gd`, `scripts/jogador/males.gd`, `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/rolamento.gd`, `scripts/jogador/escudo.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/teia_no_pe.gd`, `scripts/sistemas/chao_em_chamas.gd`, `tests/test_conjunto.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Cada peça tira um terço: couro da lentidão, ogro do veneno, escama do fogo. As três: não pega. No ferro, cada peça tira um sexto do que o escudo cansa.
- As três de couro: rolar cansa um terço menos (quatro seguidas). As três de ferro: o golpe que esmaga não abre a guarda, passa a metade e gasta o fôlego todo. As três de ogro: bate 15% mais forte em bicho. As três de escama: só o fogo, porque já é a que mais segura.
- A teia da rainha continua prendendo o pé: isso não é lentidão.
Pronto quando: o teste passa.
Não fazer: bônus que soma com ele mesmo, nem bônus de peça repetida.

## L155 Quem já tem a inteira ganha as três
Ler: CONTRATOS §Inventario.
Teste: `tests/test_armadura_antiga.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/lugares_do_inventario.gd`, `scripts/itens/drops.gd`, `scripts/sistemas/caidos.gd`, `tests/test_armadura_antiga.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Ao abrir a partida, a inteira vira as três peças dela onde estiver: no corpo, na mochila, na das costas, em baú, no chão, no corpo de quem desmaiou, e na mochila de quem já visitou a ilha.
- Com o chapéu na cabeça, o capacete vai pra mochila. Sem espaço pra todas, ela fica inteira, valendo o que valia, e se reparte quando houver lugar: ao fechar a mochila, ou na próxima vez que a partida abrir.
Pronto quando: o teste passa, e nas duas ilhas dele nada some.
Não fazer: jogar no chão o que não coube.

## L156 As peças na tela
Ler: CONTRATOS §Inventario.
Teste: `tests/test_corpo_na_mochila.gd`, `tests/test_ficha.gd`
Pode mexer: `scripts/ui/corpo_na_mochila.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/mochila.gd`, `scripts/ui/retrato.gd`, `scripts/itens/ficha.gd`, `docs/CONTRATOS.md`
Fazer:
- Capacete, Colete e Calça são três lugares de verdade: some o elmo que se acendia sozinho.
- A ficha diz quanto a peça segura, quanto dá o conjunto, contra o que ela é boa e o que as três dão. Compara com a peça do mesmo lugar.
- Embaixo do boneco, a defesa somada, e o conjunto quando está completo.
Pronto quando: os testes passam, nos quatro jeitos de jogar.

## L157 A árvore pede o conjunto
Ler: CONTRATOS §Objetivos.
Teste: `tests/test_caminhos.gd`, `tests/test_acontecimentos.gd`
Pode mexer: `data/objetivos.json`, `scripts/sistemas/pegadas.gd`, `docs/CONTRATOS.md`
Fazer:
- A de couro se cumpre com a primeira peça vestida, qualquer uma: é a primeira proteção dele. As de ferro, ogro e escama pedem o conjunto, uma peça por passo.
- Quem já cumpriu continua com ela cumprida, e quem fez a inteira de antes não faz de novo.
Pronto quando: os testes passam.

## L158 O barco na Oficina
Teste: `tests/test_receitas_que_aparecem.gd`
Pode mexer: `scripts/ui/mochila.gd`
Fazer: a tela não esconde receita que a pessoa conhece. O barco se põe na água, e a regra que some com o que ainda não se constrói sumia com ele.
Pronto quando: os testes passam.
