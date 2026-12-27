# X. Pesca, pratos, troféu e bumerangue (M28)

Quatro brinquedos novos, um por vez, cada um inteiro antes do seguinte. Nenhum muda o mundo: valem na partida que já existe.

## X1 A pesca: joga, espera, belisca, afunda, puxa
Pedido do dono, em 27/12/2026: itens novos pra se divertir. Uma vara que se faz no primeiro dia, e um aperto só pra tudo.
Ler: CONTRATOS §Pesca, §Mundo (água), §Mira e §Raros.
Teste: `tests/test_pesca.gd`, `tests/test_peixes.gd`
Pode mexer: `scripts/jogador/pesca.gd`, `scripts/sistemas/peixes.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/pedidos.gd`, `scripts/sistemas/status.gd`, `scripts/sistemas/sons.gd`, `referencia/sons/gerar.py`, `data/itens.json`, `data/receitas.json`, `assets/`, `referencia/modelos/`, `docs/CONTRATOS.md`
Fazer:
- Vara de pesca, feita na mão com 3 gravetos e 3 cipós.
- Com ela na mão, o botão de bater joga a boia na água que se mira, até 14 m. Longe demais, ela cai no mais longe que dá. Passa um tempo, belisca uma a três vezes, e afunda: aí um aperto puxa. Não puxou, ele escapa e a boia continua lá. Apertar antes recolhe.
- Peixes por lugar (mar, rio, pântano, lago da caverna) e por hora, um raro em cada lugar com a chance escrita, e lixo engraçado. O peixe comum vira `peixe` na mochila, mais ou menos conforme o tamanho; o raro é um item só dele. Mochila cheia: cai no pé.
- Peixe assado na fogueira.
- Sons: a linha saindo, a boia caindo, a beliscada, a afundada e o peixe saindo da água.
- Água de bomba, corrente, poça pequena e dungeon não têm peixe, e o jogo diz por quê.
- Trocar de item, levar pancada, rolar, erguer o escudo, embarcar, dormir ou se afastar demais recolhe a linha. O que já vinha voando não se perde.
Pronto quando: os testes passam, e na praia da ilha de casa de 40 sementes se pesca de pé na areia.
Não fazer: barrinha de força, isca, gasto da vara, pescar do barco.

## X2 A pesca que se vê
Ler: CONTRATOS §Pesca; `Corda` e `PoseDeArco`, que são do mesmo tipo.
Teste: `tests/test_linha_de_pesca.gd`
Pode mexer: `scripts/jogador/linha_de_pesca.gd`, `scripts/jogador/pose_de_pesca.gd`, `scripts/jogador/pose_de_descanso.gd`, `scripts/jogador/pesca.gd`, `scripts/jogador/boneco.gd`, `scripts/jogador/mao_de_perto.gd`, `scripts/jogador/jogador.gd`, `docs/CONTRATOS.md`
Fazer:
- Em 3ª pessoa a câmera chega um passo pro lado com a linha fora, pro boneco não tapar a boia.
- A boia que balança, a linha da ponta da vara até ela, frouxa na espera e esticada na hora de puxar, a vara que verga, a sombra do peixe que chega nadando, o anel na água a cada beliscada, o respingo, e o peixe que vem voando até a mão.
- Em 1ª e em 3ª pessoa, no modo do PC e no do celular. Sem ninguém pescando, custo zero.
Pronto quando: o teste passa, a linha sai da ponta da vara nas duas visões, e a afundada se vê a 14 m na tela do celular.
Não fazer: água nova, peixe nadando no mundo.

## X3 A pesca no Diário, na Jornada e no dedo
Ler: CONTRATOS §Pesca, §Caminhos; `CadernoDeBichos`, `Dicas`, `Toque` e `ToqueDireto`.
Teste: `tests/test_caderno_de_pesca.gd`, `tests/test_pesca_no_dedo.gd`
Pode mexer: `scripts/ui/caderno_de_pesca.gd`, `scripts/ui/mochila.gd`, `scripts/ui/dicas.gd`, `scripts/ui/toque.gd`, `scripts/ui/toque_direto.gd`, `scripts/itens/ficha.gd`, `data/objetivos.json`, `tests/test_caminhos.gd`, `docs/CONTRATOS.md`
Fazer:
- No Diário, embaixo dos bichos, um cartão por lugar: cada peixe em sombra até o primeiro, com a hora em que ele aparece, e o raro com a porcentagem.
- Uma quest na aba da terra: fazer a vara, pescar o primeiro e assar um.
- Dica na praia pra quem ainda não tem vara, e a do gesto com ela na mão, até o primeiro peixe.
- No dedo: o botão diz Jogar, Recolher ou Puxar!; no modo touch, tocar na água joga, e na hora certa encostar já puxa.
Pronto quando: os testes passam, e um robô faz a vara, pesca e assa nos quatro jeitos.
Não fazer: aba nova no Diário.
