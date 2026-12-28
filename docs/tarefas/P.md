# P – M6 (Progredir)

## P1 Objetivos contam de verdade
Teste: `tests/test_progressao.gd`, `tests/test_paridade.gd`
Pode mexer: `scripts/sistemas/progressao.gd`, `scripts/sistemas/construcao.gd`, `scripts/nucleo/Eventos.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/interacao.gd`
Fazer:
- Cada passo de `data/objetivos.json` tem uma condição em `condicoes`: `fabricou:x`, `construiu:x`, `extraiu:x` ou `plantou`; `|` separa alternativas. Feito uma vez, continua feito, em qualquer ordem.
- `Jogo.concluidos` começa vazio e segue a progressão: a receita aparece quando o objetivo dela é concluído.
- Objetivo com `em_breve` (máquinas, M7) nunca é o atual.
- Save sem progressão (de antes do M6): deduz pelo que o jogador tem na mochila e construiu. Ninguém perde receita que já usava.
Pronto quando: a paridade prova que dá pra chegar do zero ao fim da Era Mecânica disponível sem travar.
Na mão: mundo novo; a picareta de pedra só aparece depois de plantar.
Não fazer: tela, mudar custo de receita.

## P2 Objetivo na tela e jornada
Pode mexer: `scripts/ui/painel_objetivo.gd`, `scripts/ui/jornada.gd`, `scripts/ui/mochila.gd`, `scripts/ui/barra.gd`
Fazer: no canto de cima à direita, o objetivo atual com os passos. Concluiu: comemora por uns segundos e mostra o que liberou. Aba "Jornada" na mochila, que a tecla J abre direto: eras, passos, o atual em destaque, o que cada um libera e o que é "Em breve".
Na mão: conclua um objetivo e veja o aviso; abra a jornada nas três visões.
Não fazer: som, recompensa em item.

## P3 Primeiros passos
Pode mexer: `scripts/ui/dicas.gd`, `scripts/ui/barra.gd`, `scripts/ui/jornada.gd`
Fazer: uma dica por vez, que some quando a pessoa faz: andar, catar, fabricar o machado, cortar árvore, fazer fogueira, trocar de visão, abrir a jornada. Na primeira noite longe do fogo, avisa dos lobos. Fica no save. Quem já passou por aquilo não vê.
Na mão: mundo novo, siga só as dicas até a fogueira acesa.
Não fazer: tela que trava o jogo, seta no chão.

## P4 Comida não cura
Comer enche a fome; a vida só volta sozinha de barriga cheia (80 ou mais). Curar na hora é do remédio e do curativo. Carne e peixe crus seguem fazendo mal; dormir segue curando; o espetinho segue sarando aos poucos.
Teste: `tests/test_status.gd`, `tests/test_comida_nao_cura.gd`
Pode mexer: `scripts/sistemas/status.gd`, `scripts/ui/medidor.gd`, `scripts/ui/barra.gd`, `scripts/ui/mochila.gd`, `scripts/itens/ficha.gd`, `data/objetivos.json`
Fazer: `Status.COMIDA` sem `vida` nas comidas e pratos; `Status.FOME_CHEIA = 80.0`; `comer` recusa o que não faria nada ("Tá de bucho cheio", ou "Tá com a vida inteira" no remédio e no curativo); a barra de fome (tela e mochila) ganha a marca em 80; a ficha do item e as quests dizem a verdade nova.
Pronto quando: os testes passam, e a vizinhança (status, pratos, dano, ficha, paridade) segue verde.
Na mão: coma uma carne assada com a vida baixa: só a fome sobe. Com a barra de fome passando da marca, a vida volta.
Não fazer: mudar dano de bicho ou de chefe, nem quanto cada comida enche.

## P5 Dicas fora do meio da tela
No celular a dica ficava a um terço da tela, em cima do que se quer ver. Ela sobe pro alto, encurta, some sozinha (de 5 a 9 s), a mesma só volta 2 min depois, e tem chave nas Opções (aba Jogo). O "Agora!" da pesca não espera. Aviso de perigo (congelando, afogando) não é dica: segue onde está, mesmo com a chave desligada.
Teste: `tests/test_dicas_no_alto.gd`
Pode mexer: `scripts/ui/dicas.gd`, `scripts/nucleo/opcoes.gd`, `scripts/ui/tela_opcoes.gd`, `scripts/ui/barra.gd`
Pronto quando: os testes passam, e os das dicas que já existiam também.
Na mão: mundo novo, nos quatro jeitos: a dica aparece no alto, some, e não tapa mira, bicho nem botão. Desligue nas Opções.
Não fazer: mudar quando cada dica aparece, nem a faixa dos avisos.

## P6 A oficina puxa dos baús
Fabricar conta e gasta o que está nos baús a até 8 m: primeiro a mochila, depois o baú mais perto. O cartão diz quanto há, e quanto disso está no baú, numa linha só: "9/3 Graveto (9 no baú)". Vale pra mesa, fogueira (panela) e oficina, que são o mesmo caminho; a fornalha não fabrica receita e fica de fora. Nunca puxa de máquina, de dungeon, nem de baú do mundo (ruína, ilha, ravina) que ninguém abriu. O pedido passa por `Pedidos`. Item nunca some nem dobra.
Ler: CONTRATOS §Craft e §Bau.
Teste: `tests/test_oficina_puxa_do_bau.gd`
Pode mexer: `scripts/sistemas/despensa.gd`, `scripts/itens/craft.gd`, `scripts/sistemas/bau.gd`, `scripts/nucleo/pedidos.gd`, `scripts/jogador/interacao.gd`, `scripts/ui/oficina.gd`, `scripts/ui/cartao_receita.gd`, `scripts/ui/tela_maquina.gd`, `scripts/sistemas/ravinas.gd`
Pronto quando: os testes passam, e craft, mochila no dedo e paridade seguem verdes.
Na mão: guarde madeira num baú do lado da mesa e fabrique sem pegar. Perto de um baú de ruína fechado, ele não conta; abra uma vez, e conta.
Não fazer: mudar preço, puxar de máquina, ensinar o quadro do objetivo a contar baú.

## P7 Espera entre poções
Remédio e curativo têm uma espera só pros dois: 20 s depois do remédio, 10 s depois do curativo. Tentar antes não gasta e diz quanto falta. O ícone escurece e vai clareando em volta (barra, mochila e botão de comer no toque). Conta com o jogo andando, vai no save, e dormir ou desmaiar zera. Comida e prato não têm espera.
Teste: `tests/test_espera_da_pocao.gd`
Pode mexer: `scripts/sistemas/status.gd`, `scripts/jogador/jogador.gd`, `scripts/ui/slot.gd`, `scripts/ui/relogio_de_espera.gd`, `scripts/ui/barra.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/desenho_toque.gd`, `scripts/ui/toque.gd`, `scripts/itens/ficha.gd`
Pronto quando: os testes passam, e status, comida, mochila e toque seguem verdes.
Na mão: beba um remédio e tente o curativo: não gasta, avisa o tempo, e o desenho dos dois vai clareando.
Não fazer: espera em comida ou prato, mudar quanto cada um cura.
