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
