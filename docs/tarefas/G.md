# G – Água que escorre

Pedido do dono em 25/12/2026: "água tem que escorrer como a do Minecraft, fiz um teste colocando bloco no rio e quebrando vi que ela não espalha e que é só uma textura no bloco de cima". Desenho aprovado por ele no mesmo dia.

## G1 A regra
Provado no jogo: a vala que já estava aberta fica seca, e o buraco cavado embaixo do rio fica vazio com a água parada em cima.
Ler: CONTRATOS §Mundo, §Agua, §Persistência.
Teste: `tests/test_agua.gd`
Pode mexer: `scripts/sistemas/agua.gd`, `scripts/mundo/mundo.gd`, `scripts/jogador/acoes.gd`, `scripts/nucleo/principal.gd`
Fazer:
- Um passo a cada 0,25 s. A água cai primeiro; só espalha pros lados onde embaixo é firme. No plano vai até 7 blocos, perdendo 1 de força por bloco. O que cai volta a ter força pra mais 7.
- Com um buraco a até 5 blocos, vai só pro lado do mais perto.
- Rio, mar e poço são fonte e não acabam. Lugar com duas fontes do lado e chão ou fonte embaixo vira fonte.
- Fechou a entrada, a corrente seca sozinha, aos poucos.
- Só anda onde um bloco vizinho mudou: partida antiga abre igual. Salvar no meio e abrir continua de onde estava.
- O que está fincado no chão segura a água.
- Trocar ar por água não passa por `bloco_mudou`: nenhuma face do chão muda.
Na mão: abra uma vala do rio, faça um buraco no meio dela, tampe a entrada.
Não fazer: desenhar a corrente (G2), roda d'água, empurrar, levar tocha (G3), balde.

## G2 A corrente na tela
Hoje só é desenhado o espelho de cima, na altura do rio: corrente mais rasa, queda e água embaixo da terra não aparecem.
Ler: CONTRATOS §Mundo, §MalhaAgua, §MalhaChunk.
Teste: `tests/test_malha_agua.gd`
Pode mexer: `scripts/mundo/malha_agua.gd`, `scripts/mundo/malha_chunk.gd`, `scripts/mundo/malha.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/agua.gdshader`, `scripts/mundo/agua_leve.gdshader`, `scripts/sistemas/agua.gd`
Fazer:
- A corrente fica mais baixa a cada bloco, com o topo inclinado e sem fresta entre uma célula e outra. O que cai é uma coluna cheia.
- Onde a água encosta em vazio aparece o lado dela, inclusive o do rio.
- O desenho corre no sentido da água, e nos lados corre pra baixo.
- Dentro da caverna ela escurece como a rocha, e o sol não toca nela.
- Água que anda refaz só a malha da água, nunca a do chão, um pedaço da ilha por quadro, e a regra cuida de no máximo 24 células por quadro. O mapa da espuma é refeito no máximo uma vez por quadro.
- Rio, mar e poço continuam iguais, em Leve, Média e Alta.
Na mão: vala, degrau e cachoeira dentro da caverna, em Leve e em Alta.
Não fazer: respingo, névoa, som.

## G3 O que a corrente faz
Como no Minecraft, com uma diferença combinada no desenho: horta, esteira, calha, lampião e página do diário seguram a água, pra ninguém perder nada.
Ler: CONTRATOS §Mundo, §Agua, §CorpoVoxel, §Drop.
Teste: `tests/test_corrente.gd`
Pode mexer: `scripts/sistemas/agua.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/malha_agua.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/mundo/objetos.gd`, `scripts/jogador/corpo_voxel.gd`, `scripts/itens/drop.gd`
Fazer:
- A corrente leva a tocha (do chão ou da parede) e o que se pega com a mão: graveto, pedrinha, cipó, cogumelo e flor. Vira item no chão. O resto segura a água.
- Tirou o que segurava, ela passa.
- Empurra devagar quem está nela, gente ou bicho, no sentido em que corre. O rio de nascença não empurra.
- Item no chão vai junto e para onde ela acaba, sem entrar na parede.
- Só nada quem está em água funda: corrente rasa não conta. Dentro da queda dá pra subir nadando.
- Nada renasce em lugar alagado.
Na mão: ponha uma tocha na vala e abra a água; jogue um item na corrente; suba uma cachoeira nadando.
Não fazer: roda d'água e horta (G5), afogar.

## G4 Som, junco e nenúfar
Ler: CONTRATOS §Mundo.
Teste: `tests/test_enfeite_da_agua.gd`
Pode mexer: `scripts/sistemas/sons.gd`, `scripts/mundo/relva.gd`
Fazer:
- O barulho de água sai também da corrente e da queda mais perto, em qualquer altura, inclusive dentro da caverna.
- Nenúfar e junco só nascem na água que a ilha já tinha: vala cavada não ganha mato sozinha.
- O capim sai de onde a corrente passa e volta quando ela seca.
Na mão: chegue perto da cachoeira da caverna e afaste.
Não fazer: som novo.

## G5 A roda na vala
Pedido do dono em 25/12/2026: a roda gira também na vala cavada, com a corrente do Minecraft (cheia na fonte, baixando a cada bloco).
Ler: CONTRATOS §Mundo, §Construcao, §Fabrica.
Teste: `tests/test_roda_na_vala.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/sistemas/agua.gd`, `scripts/sistemas/construcao.gd`, `scripts/sistemas/fabrica.gd`, `scripts/sistemas/energia.gd`
Fazer:
- `correnteza` vale na corrente também, em qualquer altura. A roda se vira pro lado que a água corre.
- A água passa pela roda: ela não segura a corrente nem é levada.
- Secou embaixo dela, a roda para e a energia acaba; voltou a água, volta a girar. A bomba também só puxa com água do lado.
- Água parada continua não girando nada.
Na mão: leve a água do rio até a base, ponha a roda, ligue uma serraria, tampe a vala e abra de novo.
Não fazer: roda de queda, mais energia com mais água.

## G6 Lago com a bomba
Pedido do dono em 25/12/2026: levar água pra longe só com bomba, e poder fazer um lago, sem complicar pro jogador. Aprovado: cava o buraco, a calha da bomba termina na beira dele, e ele enche sozinho até a borda. Sem peça nova.
Ler: CONTRATOS §Mundo, §Agua, §Lago, §Energia, §MalhaAgua.
Teste: `tests/test_lago.gd`
Pode mexer: `scripts/sistemas/lago.gd`, `scripts/sistemas/agua.gd`, `scripts/mundo/mundo.gd`, `scripts/mundo/malha_agua.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/fauna.gd`, `data/receitas.json`
Fazer:
- Calha com água que termina na beira de um buraco fechado despeja nele. O lago sobe uma camada por vez, em uns 6 segundos cada, até a borda, que é o nível do chão da calha. Com um lado mais baixo, para nele.
- Sem buraco fechado, ou maior que 400 blocos numa camada, a calha não despeja: horta antiga num barranco não alaga ao abrir.
- Cheio, fica pra sempre, mesmo sem a bomba, e em qualquer altura. Bomba parada no meio: o que encheu fica.
- Um aviso quando enche, e outro quando para num lado mais baixo.
- O lago é água parada. Aberto do lado, escorre pela regra da G1. Nada que veio de bomba gira roda.
- Bicho desvia do lago e não nasce dentro dele.
- A descrição da calha conta que dá pra fazer lago.
Na mão: um lago perto da base, com a bomba no rio; tire a bomba; abra um lado.
Não fazer: peça nova, balde, esvaziar o lago com a bomba.

## G7 A bica da calha
Pedido do dono em 25/12/2026, vendo o vídeo do lago: "só põe animação no final da calha". Até aqui o jorro era um bloco de água, e atravessava a tampa de madeira.
Ler: CONTRATOS §Lago, §Agua.
Teste: `tests/test_bica.gd`
Pode mexer: `scripts/sistemas/jorro.gd`, `scripts/sistemas/lago.gd`, `scripts/sistemas/agua.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/emendas.gd`, `scripts/nucleo/principal.gd`
Fazer:
- Enquanto despeja, a ponta da calha fica aberta daquele lado, e dela sai um filete em curva que cai até a água ou o fundo, com respingo onde bate.
- Começa descendo e termina soltando da calha, sem aparecer nem sumir de repente. Sobe junto com o lago.
- Encheu ou parou a bomba: o filete acaba e a tampa volta.
- É só desenho: não põe mais bloco de água na ponta.
Na mão: veja o lago encher de perto, em Leve e em Alta.
Não fazer: som novo, bica em calha que não despeja.
