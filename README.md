# Valbrava

![Fim de tarde em Valbrava: de armadura e espada, um salto na frente do sol contra o ogro que desce o porrete](assets/capa/tarde.jpg)

Um RPG de sobrevivência em blocos, low poly e em português. Você acorda sem nada numa ilha fora do tempo, e decide o que fazer dela: lutar, explorar, construir, plantar ou automatizar. Nada obriga.

Feito em [Godot](https://godotengine.org) 4.7, com GDScript tipado e sem plugins. Pensado pro PC e pro celular: até aqui, testado no macOS e no Android.

> Em desenvolvimento. O que está aqui embaixo já dá pra jogar.

## O que tem na ilha

| | |
|---|---|
| ![O ogro da serra levantando o porrete](docs/fotos/ogro.jpg) | ![Goblins em volta da fogueira, no fundo da caverna](docs/fotos/goblins.jpg) |
| **Luta que se lê.** Todo inimigo avisa antes de bater. Dá pra rolar, defender e aparar. O ogro mora na serra. | **Cavernas com dono.** Os goblins vivem em bando no fundo delas, em volta do fogo. |
| ![As quatro armaduras: couro com capuz de lobo, ferro de crista azul, pele de ogro e escama com a cabeça do dragão](docs/fotos/armaduras.jpg) | ![De armadura de couro, puxando o arco no campo, com um cervo atrás](docs/fotos/arco.jpg) |
| **Armadura com cara própria.** Couro, ferro, pele de ogro e escama de dragão, cada uma com o seu desenho e o quanto segura. | **Arco e flecha.** Segure pra puxar, solte pra atirar. A flecha faz curva, finca onde bate e volta pra mochila. |
| ![A torre de madeira que marca a entrada da mina antiga, com a lanterna acesa](docs/fotos/mina.jpg) | ![O Rei da mina no carrinho, com a lanterna da frente escancarada](docs/fotos/rei.jpg) |
| **Uma mina pra desbravar.** Salas que mudam a cada ilha, vagonete, enigma, chave e porta grande. A torre se vê de longe. | **Chefe com ponto fraco.** O Rei da mina só apanha quando a lanterna do carrinho abre. O baú dele tem sempre uma arma única, e um altar chama ele de volta. |
| ![Garras de gelo fechadas em arco em cima de uma escada na neve, com brasa no fundo e uma coluna de vapor](docs/fotos/geleira.jpg) | ![O dragão cospe fogo num corredor vermelho no chão, entre colunas de gelo](docs/fotos/dragao.jpg) |
| **Uma geleira com alguma coisa quente dentro.** Leve fogo na mão, fuja do vento, corra no gelo que se desfaz e gire os espelhos. Na serra da maior das ilhas. | **O dragão.** Golpe nenhum passa da escama. Faça o fogo dele derreter a coluna certa, e o teto cai em cima. |
| ![Um rasgo comprido e fundo no campo, visto da ponte de pedra que passa por cima, com mato no fundo e minério nas paredes](docs/fotos/ravina.jpg) | ![Uma bola oca na rocha, forrada de cristais roxos e azuis, com a saída pra ravina no fundo](docs/fotos/geodo.jpg) |
| **O chão rasgado.** Uma ravina de quase 30 metros. Ponha a escada de corda na beirada, ou desça pela trilha. | **O que ela esconde.** Um geodo, um lago com peixe que brilha, o acampamento de alguém, e uma parede que assobia. |
| ![Cristais de cobre e de carvão na parede, à luz da tocha](docs/fotos/cristais.jpg) | ![Linha de produção com gerador, esteiras e serraria](docs/fotos/fabrica.jpg) |
| **Minério de verdade.** Carvão, cobre, estanho e ferro saem da rocha em cristais. Ferramenta melhor se sente no primeiro bloco. | **Automação.** Roda d'água, gerador, fios, esteiras, serraria e fornalha elétrica trabalhando sozinhos. |
| ![Moinho de vento com oito pás de couro e pé de pedra, ligado por um fio a uma serraria no campo](docs/fotos/moinho.jpg) | ![Uma engrenagem gigante de latão em volta de um redemoinho verde e amarelo, com alavanca, ponteiro e chaminé](docs/fotos/portal.jpg) |
| **Farm que anda sozinha.** Máquinas que derrubam, plantam, catam e separam, com energia que tem conta: cada pá do moinho é força a mais. | **Portal.** Construa dois, dê nome a eles e leve energia: de uma ilha a outra num passo. |
| ![De capa de asa de morcego aberta, planando por cima do campo, com o rio, a torre da mina e a serra na frente](docs/fotos/acessorios.jpg) | ![Na beira do mar, com a vara erguida e um baiacu saindo da água na ponta da linha](docs/fotos/pesca.jpg) |
| **Cada coisa no seu lugar do corpo.** Capa que plana, bota de mola, garra que sobe parede, mochila que leva mais. Eles se somam: monte o seu. | **Pescaria.** Doze peixes entre mar, rio, pântano e lago de caverna, com um raro em cada água. Só puxe quando a boia afundar de vez. |
| ![Casa de dois andares, de pedra embaixo e tábua em cima, com as janelas acesas de noite](docs/fotos/casa.jpg) | ![Barco a remo no mar, com a ilha ao fundo](docs/fotos/barco.jpg) |
| **Sua casa, do seu jeito.** Bloco por bloco: o pilar, a viga e o telhado inclinado nascem sozinhos, em qualquer planta. | **Mar aberto.** Outras ilhas pra alcançar remando. |
| ![Uma ponte de corda de uma mesa vermelha à outra, com o boneco no meio dela e, lá embaixo, palmeiras em volta da água](docs/fotos/canion.jpg) | ![Três casas cor de areia encostadas num paredão vermelho, com vasos na porta e uma fogueira apagada](docs/fotos/aldeia.jpg) |
| **A ilha do cânion.** O mar entra no meio dela, e o barco também. Lá no alto, uma ponte de corda balança de um lado ao outro. | **Uma aldeia vazia no paredão.** Vaso na porta, fogo apagado e ninguém. A turquesa só brota nesta ilha, e dela sai azulejo. |
| ![Uma aranha roxa de meias laranja descendo da copa por um fio, com a mancha vermelha no chão onde vai cair](docs/fotos/aranha.jpg) | ![O sapo gigante no brejo, com a língua esticada pra cima do boneco](docs/fotos/sapo.jpg) |
| **A mata tem dona.** A aranha mora na copa. O casulo branco diz em que árvore, e a mancha no chão, onde ela vai cair. | **O pântano também.** O sapo gigante puxa com a língua. Um passo pro lado, ou o escudo na hora certa. |
| ![Um morcego azul de asas vermelhas e olhos amarelos, de asas abertas na caverna escura, com o ponto de exclamação do aviso](docs/fotos/morcego.jpg) | ![Uma pedra com cobre que abre dois olhos no escuro, e o golem de pé ao lado, com as duas mãos erguidas](docs/fotos/golem.jpg) |
| **Quem mora no teto.** O morcego vem pela luz que você carrega. Um passo pro lado no mergulho, ou apague o lampião. | **Nem toda pedra é pedra.** O golem finge ser minério. Espada só arranha: aqui a picareta é a arma. |
| ![O slime rei, roxo e de coroa, encara o boneco de escudo dentro do círculo laranja no chão, com dois slimes azuis em volta](docs/fotos/slime_rei.jpg) | ![Um baú de dentes e olhos amarelos pula de boca aberta em quem chegou com a tocha, na caverna](docs/fotos/mimico.jpg) |
| **O slime rei.** O círculo no chão diz onde ele vai cair. Apanhando, encolhe e solta filhotes. | **Nem todo baú é baú.** O mímico fica quieto num canto de caverna ou de ruína. Quem repara vê a tampa respirar. |
| ![A mata fechada](docs/fotos/mata.jpg) | ![A serra coberta de neve](docs/fotos/serra.jpg) |
| **Mata, pântano e campo,** em ilhas geradas por semente, com lobo, javali, cervo, coelho, slime que vira dois e raposa que rouba a carne largada. | **A serra,** onde o frio cobra um casaco, e a cabra, distância. |

![Numa sala de madeira à luz de tochas, o boneco olha a parede: em cima as cabeças do ogro, do Rei da mina, do dragão, do slime rei e da Aranha-rainha, embaixo quatro bichos de ouro e um peixe-lua](docs/fotos/trofeus.jpg)

**Parede de respeito.** Chefe vencido deixa um troféu. Bicho dourado e peixe raro também vão pra parede.

![A jornada aberta na aba Luta, com as quests ligadas](docs/fotos/jornada.jpg)

**Jornada.** Oito caminhos de quests que mostram o próximo passo sem trancar nada.

E mais: horta e pomar, bichos que notam você antes de atacar, mapa com marcador, e ruínas com páginas de um diário.

## Como rodar

Precisa do [Godot 4.7](https://godotengine.org/download).

```bash
godot --headless --path . --import   # só na primeira vez
godot --path .
```

Pra ver no PC os controles do celular, com o mouse no lugar do dedo:

```bash
godot --path . -- --toque
```

## Controles no teclado

| Tecla | O que faz |
|---|---|
| W A S D | anda |
| Espaço / Shift | pula e nada / corre |
| Clique esquerdo | bate, quebra e usa; segurado, puxa o arco |
| Clique direito | coloca, ou defende com o escudo |
| C | rola |
| E | pega e mexe |
| Tab / M / J | mochila / mapa / jornada |
| V | troca a visão (1ª ou 3ª pessoa) |

Tudo se troca em Opções > Controles. Também joga com controle e no toque.

## Pra onde vai

Mais dungeons, cada uma com o seu chefe, e bichos novos. O plano está em [docs/ROADMAP.md](docs/ROADMAP.md).

## Licença

© 2026 Gabriel Oliveira Gonçalves. Todos os direitos reservados: ver o repositório não dá direito de copiar, usar ou distribuir o jogo. O texto completo está em [LICENSE](LICENSE). Os avisos da Godot Engine e do que vem dentro dela estão em [CREDITOS.md](CREDITOS.md).
