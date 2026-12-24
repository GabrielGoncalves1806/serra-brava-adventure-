# Roadmap dos burrinhos

Micro tarefas, uma por vez e nesta ordem. Os detalhes estão em `docs/tarefas/B.md`.

- [x] B1 Dia na tela
- [x] B2 Luz da fogueira tremendo
- [x] B3 Botão "Mundo novo"
- [x] B4 Dia e noite
- [x] B5 Conta de vida e fome
- [x] B6 Barras de vida e fome (precisa da B5)
- [x] B7 Comer (precisa da B6)
- [x] B8 Desmaiar e acordar
- [x] B9 Barriga vazia anda devagar
- [x] B10 Barra de fôlego
- [x] B11 Canteiro existe
- [x] B12 Enxada faz canteiro (precisa da B11)
- [x] B13 Planta que cresce e fica salva (precisa da B11)
- [x] B14 Semear (precisa da B12 e da B13)
- [x] B15 Colher (precisa da B14)

B8 a B15 foram marcadas com a trava verde e o jogo simulado; **falta o teste na mão do dono**.

## Como rodar cada uma
1. `git status` tem que estar limpo.
2. Sessão nova no opencode, e cole (troque o número):

       Faça a tarefa B8 de docs/tarefas/B.md. Siga o CLAUDE.md. Não faça commit.

3. Confira: `./tools/checar.sh B8`
4. **Verde:** jogue e faça o "Na mão" da tarefa. Deu certo, marque `[x]` aqui e rode:
   `git add -A && git commit -m "B8: desmaiar e acordar"`
5. **Vermelho:** cole a saída inteira pra ele. Falhou 2 vezes: `git stash -u` e chame um modelo mais forte.

**Commite antes de começar a próxima**, senão a trava acusa os arquivos da anterior.
Uma tarefa = uma sessão = um commit. Nunca mande duas juntas.
