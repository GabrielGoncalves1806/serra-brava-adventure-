# Fluxo de trabalho

Quem faz a tarefa **não escreve a prova nem dá a nota**.

| Quem | Faz | Não faz |
|---|---|---|
| Modelo forte (preparador) | teste + tarefa preparada, commit na `main` | implementar junto |
| Modelo barato (executor) | o código da tarefa, numa branch | mexer em teste, docs, `tools/` ou arquivo fora da lista |
| Você | roda a trava, testa na mão, faz o merge, marca `[x]` | aceitar "terminei" sem a trava verde |

## Passo a passo
1. **Preparar** (modelo forte, na `main`). O teste nasce falhando, e a `main` fica vermelha só por ele.
2. **Abrir a branch:** `git checkout -b tarefa/T3.1`
3. **Executar** (modelo barato, sessão nova).
4. **Checar:** `./tools/checar.sh T3.1`
5. **Vermelho:** cole a saída inteira pro executor. Falhou 2 vezes: jogue a branch fora e suba de modelo.
6. **Verde:** teste na mão o que a tarefa pede.
7. **Fechar:** faça o merge na `main` e marque `[x]` em `docs/PROGRESSO.md`.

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

No máximo 2 arquivos em `Pode mexer:`. Precisa de mais? São duas tarefas.

## Frases prontas
- Preparador: `Prepare a tarefa T3.1 seguindo docs/FLUXO.md. Escreva o teste e complete a tarefa. Não implemente.`
- Executor: `Faça a tarefa T3.1 de docs/tarefas/M3.md. Siga o CLAUDE.md.`
- Correção: `A trava reprovou. Corrija só isto:` + a saída
- Revisor (fim de marco, modelo forte): `Revise o marco contra os "Pronto quando". Só bugs reais, máx. 5. Não edite.`

## O que a trava não pega
Teste fraco, câmera ruim de usar, jogo chato. Por isso o passo 6 existe.
