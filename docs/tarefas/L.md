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

## L2 Espadas
Hoje a melhor arma é a lança primitiva, e o bronze quase não tem uso. Dano e alcance estão escritos no código, então arma nova pede código.
Ler: CONTRATOS §Craft, §Inventario.
Teste: `tests/test_espadas.gd`
Pode mexer: `data/itens.json`, `data/receitas.json`, `scripts/jogador/acoes.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/ui/toque.gd`, `assets/modelos/espada_cobre.glb`, `assets/modelos/espada_cobre.glb.import`, `assets/modelos/espada_bronze.glb`, `assets/modelos/espada_bronze.glb.import`, `assets/modelos/espada_ferro.glb`, `assets/modelos/espada_ferro.glb.import`, `referencia/modelos/espada_cobre.json`, `referencia/modelos/espada_bronze.json`, `referencia/modelos/espada_ferro.json`, `assets/icones/espada_cobre.png`, `assets/icones/espada_cobre.png.import`, `assets/icones/espada_bronze.png`, `assets/icones/espada_bronze.png.import`, `assets/icones/espada_ferro.png`, `assets/icones/espada_ferro.png.import`
Fazer:
- `espada_cobre`, `espada_bronze` e `espada_ferro` (`tool` = `sword`, `tier` 1 a 3), cada uma com a sua silhueta. Cada uma gasta a anterior, e a receita segue a regra da L1 sem código novo. Cobre sai com a fundição (`obj_03`); bronze e ferro com o cobre dominado (`obj_04`).
- Dano e alcance em bicho saem de `dano` e `alcance` em `data/itens.json`; sem eles, 1 e 2,3 m. Machado, picareta, enxada e lança ficam com os números de hoje.
- Espada só serve pra bicho: em árvore, pedra, veio, bloco e construção faz barulho e não tira nada. Coisa de pegar do chão ainda se pega.
- Golpes pra matar, com o fôlego em dia:

| arma | dano | coelho (2) | cervo (3) | javali (7) | lobo (8) |
|---|---|---|---|---|---|
| mão | 1 | 2 | 3 | 7 | 8 |
| machado, picareta e enxada, tier 1 a 4 | 1,5 / 2 / 2,5 / 3 | 2 / 1 / 1 / 1 | 2 / 2 / 2 / 1 | 5 / 4 / 3 / 3 | 6 / 4 / 4 / 3 |
| lança | 4 | 1 | 1 | 2 | 2 |
| espada de cobre | 3 | 1 | 1 | 3 | 3 |
| espada de bronze | 5 | 1 | 1 | 2 | 2 |
| espada de ferro | 7 | 1 | 1 | 1 | 2 |

A lança mata o lobo em menos golpes que a de cobre, mas na L3 ela fica mais lenta e a espada pega vários de uma vez. A folga do bronze pro ferro é pros inimigos grandes que vêm depois.
Pronto quando: o teste passa.
Na mão: fabrique as três em ordem; olhe cada uma na mão, nas duas câmeras, e o ícone na mochila.
Não fazer: golpe novo, som novo, animação.
