# O jogo (ler só quando a tarefa mandar)

## Premissa
A Serra Brava é um lugar fora do tempo, onde vão parar pedaços de épocas diferentes. O jogador acorda lá sem nada. As ruínas são de gente que caiu antes e tentou voltar. Numa delas há um acampamento igual ao seu, com um diário na **sua letra**: ele já tentou isso antes.

## Objetivo e final
Construir a passagem de volta. Ao ligar, o jogador escolhe **voltar** ou **ficar**. Ficando, o jogo continua.

## Ciclo
Explorar → coletar → construir a base → automatizar → entrar na dungeon → trazer a peça → nova era.

- **Dungeon** dá o que não se fabrica (peça do portal + projeto da próxima era).
- **Base** dá a quantidade; automatizar precisa virar necessidade.

| Era | Aprende | Dungeon (bolha de tempo) | Traz |
|---|---|---|---|
| Primitiva | coleta, fogueira, plantio | Ruína rasa | primeiras páginas do diário |
| Metalurgia | fornalha, cobre, bronze, ferro | Mina antiga (≈1800) | peça 1: Moldura |
| Mecânica | roda d'água, fio e poste, serraria, esteiras | Fábrica abandonada | peça 2: Regulador |
| Industrial | gerador, linhas automáticas | Laboratório do futuro | peça 3: Núcleo |

## Regras de design
- Progressão por ação real no mundo, não por botão de desbloqueio.
- Máquina sem função não entra.
- Animais não são todos inimigos. **Fome de animal fica fora.**
- Dungeons: exploração e quebra-cabeça de máquina, com perigo leve (proposta, ver abaixo).
- "Virada do tempo": algumas noites trazem criaturas de outra época (só a partir do M9).

## Decisões em aberto (não implemente o que depende delas)
- "Voltar" é pra qual época? (trava T10.2)
- Peso do combate nas dungeons (trava M9)

## Propostas minhas que você pode vetar
- Árvore e arbusto renascem depois de 3 dias (T3.3).
- Item largado só volta a ser puxado após 2 s (Drop).
- Fornalha a lenha funde sozinha com madeira ou carvão; com o kit elétrico ela vira elétrica pra sempre, pede fio e funde na metade do tempo (L31 a L33).
