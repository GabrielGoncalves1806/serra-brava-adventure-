# Roadmap

Revisto em 24/12/2026, com o levantamento da POC, dos documentos e do código. O visual (`ROADMAP-VISUAL.md`) e os burrinhos (`ROADMAP-BURRINHOS.md`) estão completos.
**(novo)** = não estava em roadmap nenhum. Os números da POC estão em `referencia/poc.json` e `data/constantes.json`.

| Marco | Entrega jogável | Depende |
|---|---|---|
| M0 a M6b | base, mundo, jogador, mexer, fabricar, viver, progredir, cara de jogo | feito |
| **M7 Automatizar** | água vira energia, energia vira produção | M6 |
| **M8 Cavar** | caverna, escuro, veio rico | M6 |
| **M9 Ruínas** | dungeons e bolhas de tempo | M7, M8 e decisão de combate |
| **M10 Final** | portal, escolha, exportar | M7, M9 |

## M5 Viver (feito em 24/12/2026, tarefas em `tarefas/N.md`)
- [x] (N2) Relógio: `e_noite()`, "Dia 3 · Entardecer" na tela, aviso de amanhecer. O sinal `dia_mudou` existe e ninguém emite.
- [x] (N3) Combate com bicho (novo): a lança hoje não serve pra nada. POC: lança 4 de dano a 3,1 m, ferramenta `1 + tier × 0,5` a 2,3 m, mão 1, metade se cansado.
- [x] (N3) Coelho, cervo e javali, em grupo, low poly. Soltam carne (novo): sem isso a carne assada é impossível.
- [x] (N4) Lobos: só de noite, caçam presa e jogador, fogem de fogueira.
- [x] (N5) Desmaio com consequência (ver Decisões).
- [x] (N6) Tocha na mão (novo): a POC tinha uma luz que seguia o jogador de noite. Adianta a T8.3.

## M6 Progredir (feito em 24/12/2026, tarefas em `tarefas/P.md`)
- [x] (P1) Objetivos contam ação de verdade. Faltam os sinais de extrair e plantar.
- [x] (P1) Receita liberada por objetivo: o código existe, mas `Jogo.concluidos` nasce com tudo feito.
- [x] (P2) Objetivo atual na tela e tela de jornada.
- [x] (P3) Primeiros passos (novo): dicas que somem quando a pessoa aprende.
- [x] (P1) Teste de paridade com a POC, menos as máquinas.

## M6b Cara de jogo (feito em 24/12/2026, tarefas em `tarefas/Q.md`)
- [x] Visão de cima como terceiro modo do V, sem tirar a 1ª nem a 3ª (N1, `docs/tarefas/N.md`).
- [x] (Q2, Q3) Som: passos, golpe por material, fogo, água, noite, bicho. Depois, música.
- [x] (Q4, Q5) Menu inicial com várias partidas salvas.
- [x] (Q1) Opções: volume, sensibilidade, inverter Y, campo de visão.
- [x] (Q6) Árvore tomba ao ser cortada.
- [x] (Q7, Q8) Grama e flores no chão; árvore fica transparente quando esconde o jogador.
- [x] (Q9) Controle (gamepad).

## M7 Automatizar (os modelos 3D já existem)
- [ ] Rio (novo como tarefa própria): a roda d'água pede água corrente, e a ilha não tem.
- [ ] Construção que ocupa mais de uma célula (novo): na POC as máquinas são 2×2.
- [ ] Energia: roda d'água, eixo, máquina ligada por contato.
- [ ] Serraria, depois fornalha automática.
- [ ] Esteira e baú.
- [ ] Bomba e calha: planta irrigada cresce 1,8×.
- [ ] Gerador, fio e motor.
- [ ] Algo que só a automação dá conta (novo): `JOGO.md` promete e não tem mecanismo.

## M8 Cavar
- [ ] Cavernas.
- [ ] Minério por profundidade, com a textura da V3.
- [ ] Veio pobre, normal e rico, que se reconhece pelo modelo (novo, ideia do dono).
- [ ] Escuro de verdade.

## M9 Ruínas
- [ ] Ruína rasa da era primitiva (sem tarefa hoje).
- [ ] Diário.
- [ ] Mina antiga, Fábrica abandonada, Laboratório do futuro.
- [ ] Peças do portal: Moldura, Regulador e Núcleo (não existem em `itens.json`).
- [ ] Virada do tempo.

## M10 Final
- [ ] Portal e escolha.
- [ ] Desempenho em PC fraco (novo): só foi medido num M4.
- [ ] Exportar pra Windows, Linux e macOS.

## Decisões do dono
| Quando | Pergunta | Sugestão |
|---|---|---|
| decidido em 24/12/2026 | O que se perde ao desmaiar? | **metade de cada pilha cai onde você desmaiou e dá pra buscar; ferramenta nunca** |
| decidido em 24/12/2026 | Multiplayer? | **co-op, mais pra frente**; o cuidado que o M7 precisa ter está em `IDEIAS.md` |
| antes do M7 | Máquina ligada por contato ou por raio, como na POC? | por contato |
| antes do M8 | Veio minerado volta? | não volta: a caverna repõe |
| antes do M9 | Peso do combate nas dungeons | – |
| antes do M10 | "Voltar" é pra qual época? | – |

## Funções dos agentes e frases prontas
Ver `docs/FLUXO.md`. Rode **um agente de cada vez**. Seguir do M7.

## Teu papel
Testar na mão o item "Na mão" de cada tarefa, decidir o que está em aberto e criar a tag do marco (`git tag m1`). `git init` e `git tag m0` ao fechar o M0.

## Pra gastar menos
- Sessão nova a cada tarefa (ou `/clear`).
- Cole o erro exato, não "não funcionou".
- Não peça "melhore o jogo". Peça a tarefa pelo número.
- Ideia nova vai pra `docs/IDEIAS.md`, não pro meio da tarefa.
