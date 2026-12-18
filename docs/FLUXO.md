# Fluxo de trabalho

Quem faz a tarefa **não escreve a prova nem dá a nota**.

| Quem | Faz | Não faz |
|---|---|---|
| Modelo forte (preparador) | teste + tarefa preparada, commit | implementar junto |
| Modelo barato (executor) | o código da tarefa | commitar, mexer em teste, docs, `tools/` ou arquivo fora da lista |
| Você | roda a trava, testa na mão, marca `[x]`, commita | aceitar "terminei" sem a trava verde |

## Passo a passo
Tudo na `main`, uma tarefa por vez.

1. **Preparar** (modelo forte) e commitar. O teste nasce falhando; a trava só cobra ele na vez da tarefa ou depois do `[x]`.
2. **Conferir que está limpo:** `git status` sem nada pendente.
3. **Executar** (modelo barato, sessão nova). Ele não commita.
4. **Checar:** `./tools/checar.sh T3.1`
5. **Vermelho:** cole a saída inteira pro executor. Falhou 2 vezes: guarde a tentativa com `git stash -u` e suba de modelo.
6. **Verde:** teste na mão o que a tarefa pede.
7. **Fechar:** marque `[x]` em `docs/PROGRESSO.md` e `git add -A && git commit -m "T3.1: mira"`.

`./tools/checar.sh` sem tarefa só compila, testa e abre o jogo.

## Tarefa preparada
A trava recusa tarefa sem `Teste:` e `Pode mexer:`. Os caminhos vão entre crases, numa linha só:

    ## T3.1 Mira
    Ler: CONTRATOS §Mira.
    Teste: `tests/test_mira.gd`
    Pode mexer: `scripts/jogador/mira.gd`
    Pronto quando: acerta bloco e normal certos em 6 direções.
    Na mão: o contorno aparece no bloco que está no centro da tela.
    Não fazer: quebrar bloco.

Cada tarefa tem seu próprio arquivo de teste e uma linha em `docs/PROGRESSO.md`. No máximo 2 arquivos em `Pode mexer:`. Precisa de mais? São duas tarefas.

## Frases prontas
- Preparador: `Prepare a tarefa T3.1 seguindo docs/FLUXO.md. Escreva o teste e complete a tarefa. Não implemente.`
- Executor: `Faça a tarefa T3.1 de docs/tarefas/M3.md. Siga o CLAUDE.md.`
- Correção: `A trava reprovou. Corrija só isto:` + a saída
- Revisor (fim de marco, modelo forte): `Revise o marco contra os "Pronto quando". Só bugs reais, máx. 5. Não edite.`

## O que a trava não pega
Teste fraco, câmera ruim de usar, jogo chato. Por isso o passo 6 existe.
