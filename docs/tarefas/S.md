# S – O que o dono sentiu jogando (24/12/2026)

## S1 Pular e nadar
Ler: CONTRATOS §CorpoVoxel, §Teclas.
Teste: `tests/test_pular.gd`, `tests/test_c1_teclas.gd`, `tests/test_inputmap.gd`
Pode mexer: `project.godot`, `scripts/jogador/corpo_voxel.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/boneco.gd`, `scripts/nucleo/controle.gd`, `scripts/ui/dicas.gd`, `scripts/sistemas/sons.gd`
Fazer:
- Espaço pula um bloco e pouco; segurar continua pulando. No controle, A pula quando não tem nada pra interagir.
- Na água, Espaço nada pra cima, e encostado no barranco sai dela. Antes, quem caía no mar ficava preso: a margem tem 2 blocos.
- O boneco tem pose de pulo e faz barulho ao cair.
Não fazer: dano de queda, fôlego debaixo d'água, pulo mais alto que uma cerca.

## S2 Item preso no mouse
Ler: CONTRATOS §Inventario, §Pedidos.
Teste: `tests/test_item_no_mouse.gd`, `tests/test_mochila.gd`, `tests/test_maquina.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/jogador/interacao.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/controle.gd`, `scripts/ui/slot.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/item_no_mouse.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`
Fazer, como no Minecraft, na mochila, no baú e na máquina:
- Clique pega a pilha, que fica presa no mouse; clique larga, junta ou troca. Direito pega metade ou larga um. Arrastar também vale.
- Shift + clique manda pro outro lado (barra ↔ mochila, mochila ↔ máquina). 1 a 6 com o mouse em cima troca com a barra.
- Clicar fora do painel joga no chão. Fechar a tela devolve pra mochila. Nada some, nem salvando com item preso.
Não fazer: juntar tudo com clique duplo.

## S3 Visual das telas
Pode mexer: `project.godot`, `scripts/ui/estilo.gd`, `scripts/ui/retrato.gd`, `scripts/ui/slot.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/item_no_mouse.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/ui/barra.gd`, `scripts/ui/medidor.gd`, `scripts/ui/cartao_receita.gd`, `scripts/ui/jornada.gd`, `scripts/ui/painel_objetivo.gd`, `scripts/ui/pausa.gd`, `scripts/ui/menu.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/dicas.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/controle.gd`, `scripts/sistemas/maquina.gd`
Fazer:
- A interface cresce com a janela, e o jogo abre com a janela cheia.
- Um estilo só, de madeira e ouro, pra todas as telas. Mochila com o boneco, vida, fome e fôlego, e a barra rápida separada e numerada.
- Na tela do jogo, a barra ganha moldura, números e o nome do item que foi pra mão.
Na mão: abra a mochila com a janela pequena e com ela cheia.
Não fazer: trocar a fonte, tamanho da interface nas opções.

## S4 Mão e ferramenta na primeira pessoa
Pode mexer: `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`
Fazer:
- Na 1ª pessoa aparecem o braço direito e o que está na mão: ferramenta, tocha, lampião, bloco, comida ou nada. Com casaco, a manga é de pele.
- Cada tipo tem seu golpe: machado corta de lado, picareta e enxada descem de cima, lança estoca, mão vazia dá soco.
- Colocar, comer e trocar de item também têm movimento. A mão balança ao andar e atrasa um pouco quando a câmera vira.
- Nunca entra na parede, e fica igual em qualquer campo de visão.
- A luz da tocha sai de onde ela aparece.
Na mão: bata, coloque, coma e troque de item na 1ª pessoa, no campo e na caverna.
Não fazer: mão esquerda, pernas, mudar tempo ou dano do golpe.

## S5 Cópia da partida antes da versão nova
Pedido em 25/12/2026: a partida do celular só existe no aparelho, e versão nova do jogo abre e grava por cima dela.
Ler: CONTRATOS §Autoloads.
Teste: `tests/test_copia_da_partida.gd`
Pode mexer: `scripts/nucleo/Salvar.gd`
Fazer:
- O save guarda em `jogo` a versão que o gravou, que é `application/config/version`. No projeto ela fica vazia; quem faz o APK carimba com o commit.
- Ao carregar uma partida gravada por outra versão, copia o arquivo como estava pra `<nome>.antes`, ao lado, antes de qualquer gravação. Uma cópia por partida, a da última troca de versão.
- A cópia não aparece na lista de partidas. Sem versão (editor e testes), não copia nada.
- Não deu pra copiar: avisa, e o jogo abre assim mesmo.
Pronto quando: o teste passa.
Não fazer: tela pra voltar pra cópia, mais de uma cópia, mudar `VERSAO`.

## S6 O ogro no ícone
Pedido em 26/12/2026: "escolhe um ícone legal". No celular o app usa o ícone padrão do Godot.
Pode mexer: `project.godot`, `export_presets.cfg`, `assets/icone/frente.png`, `assets/icone/fundo.png`, `assets/icone/antigo.png`, `assets/icone/icone.png`, `assets/icone/frente.png.import`, `assets/icone/fundo.png.import`, `assets/icone/antigo.png.import`, `assets/icone/icone.png.import`
Fazer: o retrato do ogro no pôr do sol, feito com o modelo do jogo, no ícone do Android (frente e fundo separados, pro corte de cada celular) e na janela do PC.
Na mão: olhar o ícone na tela inicial do celular.
