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
