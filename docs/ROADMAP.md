# Roadmap

| Marco | Entrega jogável | Tarefas | Depende |
|---|---|---|---|
| M0 Base | projeto abre, testes rodam | 3 | – |
| M1 Mundo | terreno voxel 3D na tela | 4 | M0 |
| M2 Jogador | andar, câmera, personagem animado | 4 | M1 |
| M3 Mexer no mundo | quebrar, colocar, E, largar item, salvar | 5 | M2 |
| M4 Fabricar | inventário, receitas, estações | 4 | M3 |
| M5 Viver | fome, noite, plantio, animais | 5 | M4 |
| M6 Progredir | objetivos; **paridade com a POC** (máquinas vêm no M7) | 3 | M5 |
| M7 Automatizar | energia, máquinas, esteiras | 5 | M6 |
| M8 Cavar | cavernas, minério em profundidade, luz | 3 | M6 |
| M9 Ruínas | dungeons e bolhas de tempo | 4 | M8 + decisão de combate |
| M10 Final | portal, escolha, exportar | 3 | M7, M9 |

## Funções dos agentes e frases prontas
Ver `docs/FLUXO.md`. Rode **um agente de cada vez**. A correção (`docs/CORRECAO.md`) acabou; seguir do M5.

## Teu papel
Testar na mão o item "Na mão" de cada tarefa, decidir o que está em aberto e criar a tag do marco (`git tag m1`). `git init` e `git tag m0` ao fechar o M0.

## Pra gastar menos
- Sessão nova a cada tarefa (ou `/clear`).
- Cole o erro exato, não "não funcionou".
- Não peça "melhore o jogo". Peça a tarefa pelo número.
- Ideia nova vai pra `docs/IDEIAS.md`, não pro meio da tarefa.
