# Z – Opções em abas, e fogo e partículas reduzidos

Pedido do dono em 27/12/2026: "Vale melhorar o menu de configurações, por abas, e ter uma opção de reduzir as animações (fogo, partículas...) pro celular, e pra versão de Pc tbm, vai que rodo em um Pc mais fraco".

## Z1 A tela de opções em quatro abas
Ler: CONTRATOS §Opcoes, o parágrafo da tela de controles.
Teste: `tests/test_abas_das_opcoes.gd`, `tests/test_rolar_lista.gd`, `tests/test_arbusto.gd`, `tests/test_minimapa.gd`, `tests/test_editor_toque.gd`, `tests/test_tela_controles.gd`
Pode mexer: `scripts/ui/tela_opcoes.gd`, `scripts/ui/abas_das_opcoes.gd`, `scripts/ui/abas_das_opcoes.gd.uid`, `scripts/ui/barra_que_rola.gd`, `scripts/ui/barra_que_rola.gd.uid`, `tests/test_abas_das_opcoes.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Quatro abas com o jeito das da Jornada (pasta, a escolhida mais alta e presa na página, cor e desenho de cada uma): **Som** (geral, efeitos, música), **Vídeo** (qualidade, campo de visão, quadros por segundo, medir desempenho), **Jogo** (minimapa, número do golpe, câmera inclina ao rolar), **Controles** (sensibilidade, inverter Y, ver e trocar; no celular, o jeito de tocar e arrumar os botões).
- Troca com clique ou dedo; no controle, LB e RB, com os dois nomes aparecendo dos lados; no teclado, os números 1 a 4, como na Jornada. Com a tela de controles aberta, nada disso troca.
- Abre na última aba que a pessoa usou naquela vez de jogo, na Pausa e no menu.
- No celular nenhuma aba rola, e o painel não muda de tamanho de uma aba pra outra.
- "Medir desempenho" fica embaixo, ao lado de "Voltar", e só aparece na aba Vídeo, dentro da partida.
Pronto quando: os testes passam, e as quatro abas ficam bonitas no PC e no celular, na Pausa e no menu.
Não fazer: a chave de fogo e partículas (é a Z2), opção nova, mudar o que alguma opção faz.

## Z2 Fogo e partículas: completos ou reduzidos
Ler: CONTRATOS §Opcoes.
Teste: `tests/test_fogo_reduzido.gd`, `tests/test_abas_das_opcoes.gd`
Pode mexer: `scripts/nucleo/particulas.gd`, `scripts/nucleo/particulas.gd.uid`, `scripts/nucleo/opcoes.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/sistemas/fogo.gd`, `scripts/sistemas/fogo.gdshader`, `scripts/sistemas/clima.gd`, `scripts/sistemas/moitas.gd`, `scripts/sistemas/folhas_caindo.gd`, `scripts/mundo/lascas.gd`, `scripts/jogador/linha_de_pesca.gd`, `scripts/sistemas/bica_da_ravina.gd`, `scripts/sistemas/jorro.gd`, `scripts/sistemas/engenho.gd`, `tests/test_fogo_reduzido.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Na aba Vídeo, "Fogo e partículas": Completos ou Reduzidos. Vale na hora, sem reabrir. Vem Completos, em todo aparelho.
- Reduzidos: cerca de um terço da fumaça e da faísca da fogueira, da lasca, da poeira, do floco de neve, da folha de outono, da areia do cânion, do vagalume de enfeite, do respingo e da serragem; uma moita rolando em vez de duas; e a chama balança menos.
- O que nunca some nem diminui: o que avisa ou machuca (marca no chão, "!", o sopro do dragão, o ponto fraco, o rastro do golpe), a poeira da parede que sopra (é a pista do segredo), a coluna de fumaça que se vê de longe e a luz da fogueira e da tocha.
- Nada reduz a zero: a neve continua neve, e a lasca continua dizendo que o golpe pegou.
Pronto quando: os testes passam, o acampamento de noite continua bonito com o fogo reduzido, nas duas pinturas, e o quanto a chave rende está medido no Mac, na Leve e na Alta.
Não fazer: controle de resolução, sombra ou distância; mexer em `scripts/nucleo/aquecimento.gd`; tirar a luz que treme.

## Z3 A chavinha desligada se vê
Ler: CONTRATOS §Opcoes.
Teste: `tests/test_chavinha.gd`
Pode mexer: `scripts/ui/estilo.gd`, `tests/test_chavinha.gd.uid`
Fazer:
- No tema do jogo (`Estilo`), a chavinha ganha desenho próprio: desligada, trilho escuro com borda clara e o pino claro à esquerda; ligada, trilho dourado e o pino claro, com contorno, à direita. As apagadas são as mesmas, mais fracas.
- No celular ela é maior. Vale pra toda chavinha do jogo.
Pronto quando: os testes passam, e nas fotos das opções dá pra dizer de longe qual está ligada.
Não fazer: mexer na tela de opções, em outro botão ou em cor de outra coisa.

## Z4 Resolução, sombra e distância, cada uma separada
Ler: CONTRATOS §Opcoes.
Teste: `tests/test_video_avancado.gd`, `tests/test_abas_das_opcoes.gd`, `tests/test_qualidade.gd`
Pode mexer: `scripts/nucleo/qualidade.gd`, `scripts/nucleo/opcoes.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/tela_video.gd`, `scripts/ui/tela_video.gd.uid`, `tests/test_video_avancado.gd.uid`, `docs/CONTRATOS.md`
Fazer:
- Na aba Vídeo, ao lado da Qualidade, "Avançado" abre à parte: **Resolução** (50% a 100%), **Sombra do sol** (ligada ou não), **Sombra das tochas** (Nenhuma, Só a mais perto, Todas) e **Distância** (Perto, Média, Longe: até onde se enxerga, o mato e as miudezas). Voltar, Esc e B voltam pra aba.
- A Qualidade continua o jeito fácil: escolher um nível põe as quatro no lugar; mexer numa delas faz ela mostrar "Personalizada", e apertar de novo volta ao nível. Deixar uma igual ao nível não conta como mexida.
- A pintura do celular segue o nível. Fica guardado, vale na hora, e opção guardada de antes continua valendo.
- Tochas no padrão: todas na Alta, só a mais perto na Média, nenhuma na Leve.
- Sombra do sol desligada some a céu aberto; com rocha em cima ela volta sozinha, pra caverna não acender.
Pronto quando: os testes passam, a parte avançada cabe no celular, e está medido no Mac quanto cada uma das quatro rende, na Alta e na Leve.
Não fazer: como a sombra da tocha se desenha (é a O16), mexer em `scripts/nucleo/aquecimento.gd`.
