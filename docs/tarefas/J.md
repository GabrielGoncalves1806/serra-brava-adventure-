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
