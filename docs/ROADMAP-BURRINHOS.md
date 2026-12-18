# Roadmap dos burrinhos

Micro tarefas, uma por vez e nesta ordem. Os detalhes estão em `docs/tarefas/B.md`.

- [ ] B1 Dia na tela
- [ ] B2 Luz da fogueira tremendo
- [ ] B3 Botão "Mundo novo"

## Como rodar cada uma
1. `git status` tem que estar limpo.
2. Sessão nova no opencode, e cole (troque o número):

       Faça a tarefa B1 de docs/tarefas/B.md. Siga o CLAUDE.md. Não faça commit.

3. Confira: `./tools/checar.sh B1`
4. **Verde:** jogue e faça o "Na mão" da tarefa. Deu certo, marque `[x]` aqui e rode:
   `git add -A && git commit -m "B1: dia na tela"`
5. **Vermelho:** cole a saída inteira pra ele. Falhou 2 vezes: `git stash -u` e chame um modelo mais forte.

Uma tarefa = uma sessão = um commit. Nunca mande duas juntas.
