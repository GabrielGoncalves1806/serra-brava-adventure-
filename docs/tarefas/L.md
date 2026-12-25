# L – Combate e inimigos

Pedido do dono em 25/12/2026: combate com espada, golpe animado, rolamento e inimigos que avisam antes de bater. O plano está em `docs/ROADMAP.md`, seção "Combate e inimigos".

## L1 Pedra mais dura e receita velha que some
Hoje o bloco de pedra quebra em 3, 2, 1 e 1 golpes (picaretas 1 a 4): a de ferro não ganha nada da de cobre. E a lista continua oferecendo o machado primitivo pra quem já tem o de pedra.
Ler: CONTRATOS §Craft, §Inventario.
Teste: `tests/test_ferramentas.gd`
Pode mexer: `scripts/jogador/acoes.gd`, `scripts/itens/craft.gd`, `scripts/ui/mochila.gd`
Fazer:
- Bloco de pedra: 8, 5, 3 e 2 golpes com as picaretas 1 a 4, e 12 sem picareta. Bloco de ruína: 10, 7, 4 e 3.
- Só a pedra e a ruína mudam. `ObjetoMundo.DANO` (árvore, pedra solta, veio) e os outros blocos ficam como estão.
- A receita de uma ferramenta some da lista enquanto a pessoa tem ela, ou uma melhor do mesmo tipo (`tool` e `tier` de `data/itens.json`). Volta se perder. Na ponta do mouse conta como ter; no baú não conta.
- Fabricou, a receita some na hora, sem fechar a mochila e sem a rolagem pular. Lista sem nenhuma receita diz "Nenhuma receita aqui.".
- `Craft.superada(receita, inventario)` é a regra; a tela só obedece.
Pronto quando: o teste passa.
Na mão: quebre pedra com cada picareta; fabrique o machado primitivo e veja a receita sumir; jogue ele no chão e veja voltar.
Não fazer: espada, golpe, animação, mexer em árvore ou veio.
