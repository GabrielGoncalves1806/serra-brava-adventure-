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

## Funções dos agentes
Rode **um de cada vez**. Agente em paralelo duplica leitura e gera conflito.

| Função | Quando | Lê | Faz | Não faz |
|---|---|---|---|---|
| Executor | toda tarefa | tarefa + contratos citados | código + teste | mudar contrato, escopo extra |
| Revisor | fim de cada marco, sessão nova | diff do marco + "Pronto quando" | lista até 5 bugs reais | reescrever, opinar sobre estilo |
| Arquiteto | só quando um contrato trava | o pedido do Executor + CONTRATOS | propõe a mudança mínima, espera teu ok | escrever código |

## Frases prontas
- Executor: `Faça a tarefa T1.2 de docs/tarefas/M1.md. Siga o CLAUDE.md.`
- Revisor: `Revise o marco M1: git diff m0..HEAD contra os "Pronto quando" de M1.md. Só bugs reais, máx. 5. Não edite.`
- Arquiteto: `O contrato X não serve porque Y. Proponha a menor mudança. Não implemente.`

## Teu papel
Testar na mão o item "Na mão" de cada tarefa, decidir o que está em aberto e criar a tag do marco (`git tag m1`). `git init` e `git tag m0` ao fechar o M0.

## Pra gastar menos
- Sessão nova a cada tarefa (ou `/clear`).
- Cole o erro exato, não "não funcionou".
- Não peça "melhore o jogo". Peça a tarefa pelo número.
- Ideia nova vai pra `docs/IDEIAS.md`, não pro meio da tarefa.
