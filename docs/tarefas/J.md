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
