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
