# Fluxo de trabalho

Quem faz a tarefa **não escreve a prova nem dá a nota**.

| Quem | Faz | Não faz |
|---|---|---|
| Modelo forte (preparador) | tarefa preparada (com teste, se for regra importante), commit | implementar junto |
| Modelo barato (executor) | o código da tarefa | commitar, mexer em teste, docs, `tools/` ou arquivo fora da lista |
| Você | roda a trava, testa na mão, marca `[x]`, commita | aceitar "terminei" sem a trava verde |

## Passo a passo
Tudo na `main`, uma tarefa por vez.

1. **Preparar** (modelo forte) e commitar. Se tiver teste, ele nasce falhando; a trava só cobra ele na vez da tarefa ou depois do `[x]`.
2. **Conferir que está limpo:** `git status` sem nada pendente.
3. **Executar** (modelo barato, sessão nova). Ele não commita.
4. **Checar:** `./tools/checar.sh T3.1`
5. **Vermelho:** cole a saída inteira pro executor. Falhou 2 vezes: guarde a tentativa com `git stash -u` e suba de modelo.
6. **Verde:** teste na mão o que a tarefa pede.
7. **Fechar:** marque `[x]` em `docs/PROGRESSO.md` e `git add -A && git commit -m "T3.1: mira"`.

`./tools/checar.sh` sem tarefa só compila, testa e abre o jogo.

## Tarefa preparada
**Teste só pra regra de negócio importante**, que estraga o jogo sem ninguém perceber: save, craft, dano, exigência de ferramenta. Visual, tela e texto se conferem na mão. Sem teste, é só não pôr a linha `Teste:`.

A trava recusa tarefa sem `Pode mexer:`. Os caminhos vão entre crases, numa linha só:

    ## T3.1 Mira
    Ler: CONTRATOS §Mira.
    Teste: `tests/test_mira.gd`
    Pode mexer: `scripts/jogador/mira.gd`
    Pronto quando: acerta bloco e normal certos em 6 direções.
    Na mão: o contorno aparece no bloco que está no centro da tela.
    Não fazer: quebrar bloco.

Cada tarefa tem uma linha em `docs/PROGRESSO.md`. No máximo 2 arquivos em `Pode mexer:`. Precisa de mais? São duas tarefas.

## Frases prontas
- Preparador: `Prepare a tarefa T3.1 seguindo docs/FLUXO.md. Complete a tarefa; teste só se for regra importante. Não implemente.`
- Executor: `Faça a tarefa T3.1 de docs/tarefas/M3.md. Siga o CLAUDE.md.`
- Correção: `A trava reprovou. Corrija só isto:` + a saída
- Revisor (fim de marco, modelo forte): `Revise o marco contra os "Pronto quando". Só bugs reais, máx. 5. Não edite.`

## O que a trava não pega
Teste fraco, câmera ruim de usar, jogo chato. Por isso o passo 6 existe.
