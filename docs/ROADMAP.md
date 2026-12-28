# Roadmap

Revisto em 24/12/2026, com o levantamento da POC, dos documentos e do código. O visual (`ROADMAP-VISUAL.md`) e os burrinhos (`ROADMAP-BURRINHOS.md`) estão completos.
**(novo)** = não estava em roadmap nenhum. Os números da POC estão em `referencia/poc.json` e `data/constantes.json`.

| Marco | Entrega jogável | Depende |
|---|---|---|
| M0 a M6b | base, mundo, jogador, mexer, fabricar, viver, progredir, cara de jogo | feito |
| **Co-op, etapa 1** (novo) | nada muda na tela; o código deixa de achar que só tem um jogador | feito |
| **M7 Automatizar** | água vira energia, energia vira produção | feito |
| **M7b Biomas** (novo) | ilha 4× maior, com campo, mata, serra e pântano | feito |
| **M8 Cavar** | caverna, escuro, veio rico | feito |
| **Combate e inimigos** (novo) | inimigo que dá medo, espada e armadura | feito |
| **M9 Ruínas** | dungeons | Combate e inimigos |
| **Co-op, etapa 2** (novo) | amigos na mesma ilha, pela mesma Wi-Fi | etapa 1 e os chefes novos |
| **M10 Final** | boss ou outro final, exportar | co-op |

## M5 Viver (feito em 24/12/2026, tarefas em `tarefas/N.md`)
- [x] (N2) Relógio: `e_noite()`, "Dia 3 · Entardecer" na tela, aviso de amanhecer. O sinal `dia_mudou` existe e ninguém emite.
- [x] (N3) Combate com bicho (novo): a lança hoje não serve pra nada. POC: lança 4 de dano a 3,1 m, ferramenta `1 + tier × 0,5` a 2,3 m, mão 1, metade se cansado.
- [x] (N3) Coelho, cervo e javali, em grupo, low poly. Soltam carne (novo): sem isso a carne assada é impossível.
- [x] (N4) Lobos: só de noite, caçam presa e jogador, fogem de fogueira.
- [x] (N5) Desmaio com consequência (ver Decisões).
- [x] (N6) Tocha na mão (novo): a POC tinha uma luz que seguia o jogador de noite. Adianta a T8.3.

## M6 Progredir (feito em 24/12/2026, tarefas em `tarefas/P.md`)
- [x] (P1) Objetivos contam ação de verdade. Faltam os sinais de extrair e plantar.
- [x] (P1) Receita liberada por objetivo (até a L79: desde então objetivo só guia, não trava).
- [x] (P2) Objetivo atual na tela e tela de jornada.
- [x] (P3) Primeiros passos (novo): dicas que somem quando a pessoa aprende.
- [x] (P1) Teste de paridade com a POC, menos as máquinas.

## M6b Cara de jogo (feito em 24/12/2026, tarefas em `tarefas/Q.md`)
- [x] (Q2, Q3) Som: passos, golpe por material, fogo, água, noite, bicho. Depois, música.
- [x] (Q4, Q5) Menu inicial com várias partidas salvas.
- [x] (Q1) Opções: volume, sensibilidade, inverter Y, campo de visão.
- [x] (Q6) Árvore tomba ao ser cortada.
- [x] (Q7, Q8) Grama e flores no chão; árvore fica transparente quando esconde o jogador.
- [x] (Q9) Controle (gamepad).

## Co-op (novo; tarefas em `tarefas/R.md`)
Etapa 1, preparo, antes do M7:
- [x] (R1) Pessoa: o que todo boneco tem, separado do jogador desta máquina.
- [x] (R2, R3) Bicho, item no chão e construção enxergam todo mundo.
- [x] (R4) Toda ação sabe quem fez.
- [x] (R5, R6) O clique vira pedido, e um lugar só muda o mundo.
- [x] (R7) Menu aberto não é jogo parado.
- [x] (R7b) A vida do amigo não entra no meu save.

Etapa 2, rede, depois do M9 e antes do boss (decidido em 24/12/2026):
- [x] (R8, R9) Conectar, e a tela de jogar junto. **Falta o teste do dono em Wi-Fi de verdade.**
- [x] (R10, R11) Receber a ilha e ver o amigo andando. Por enquanto ele só passeia.
- [ ] (R12, R13, R14) Bloco, árvore, construção, horta e item no chão.
- [ ] (R15, R16) Bicho, tempo e jornada.
- [ ] (R17, R18) Mochila guardada, desmaio e queda de conexão.
- [ ] (R19) Máquinas.
- [ ] (R20, R21) Pela internet, inclusive a ruim.

## M7 Automatizar (feito em 24/12/2026, menos o último item; tarefas em `tarefas/A.md`)
**Falta o teste na mão do dono.**
Por causa do co-op: a conta de energia, máquina e esteira fica num lugar só, separada do desenho.
- [x] (A1) Rio (novo): a roda d'água pede água corrente, e a ilha não tinha.
- [x] (A2) Construção que ocupa mais de uma célula (novo).
- [x] (A3, A4) Energia: roda d'água, poste e fio esticado de poste em poste.
- [x] (A5, A6) Serraria, depois fornalha automática.
- [x] (A7) Baú e esteira.
- [x] (A8) Bomba e calha: planta irrigada cresce 1,8×.
- [x] (A9) Gerador: energia longe do rio.
- [x] (A10, A11) Jornada e som.
- [ ] Algo que só a automação dá conta (novo): `JOGO.md` promete e não tem mecanismo.

## Ajustes do dono (tarefas em `tarefas/S.md`)
- [x] (S1) Pular, e sair da água nadando.
- [x] (S2) Item preso no mouse, como no Minecraft.
- [x] (S3) Inventário bonito, barra rápida que se vê, interface que cresce com a janela.
- [x] (S4) Mão e ferramenta na primeira pessoa, com animação. **Falta o teste na mão do dono.**
- [x] (S5) Cópia da partida antes da versão nova.

## Celular (pedido em 25/12/2026; tarefas em `tarefas/D.md`)
- [x] (D1) Dedo na tela: direcional, botão que muda com o item, vários dedos.
- [x] (D2) Objetivo recolhido numa linha.
- [x] (D3) APK de teste pro Android. **Falta o teste num aparelho de verdade.**
- [x] (D4) Qualidade de vídeo: Leve no celular, e medição no aparelho (15 quadros/s no do dono).
- [x] (D5) Pintura barata no Leve: de 18,8 pra 24,4 quadros por segundo no aparelho do dono.
- [x] (D6) Menos detalhe longe, no Leve: 38,4 no campo, 40,8 na mata, 48,8 na caverna.
- [x] (D7) Bater e olhar com o mesmo dedo, e dois modos de toque nas opções: split (botões e cruz) e touch (direto na tela). **Falta o dono testar no aparelho.**
- [x] (D8) O sol não entra na caverna. **Falta o dono ver no aparelho.**
- [x] (D9) Slot do casaco (só vestido esquenta) e segunda mão pra tocha ou lampião. **Falta o dono testar no aparelho.**
- [ ] Dividir pilha com o dedo; iPhone.

## Água (pedido em 25/12/2026; tarefas em `tarefas/G.md`)
- [x] (G1) A água escorre, cai e seca, como no Minecraft. **Instalado no aparelho do dono em 25/12/2026: 33,6 a 36 quadros por segundo no rio. Falta ele jogar.**
- [x] (G2) A corrente e a queda desenhadas, no PC e no celular.
- [x] (G3) O que a água faz: empurra, carrega item e leva tocha.
- [x] (G4) Som da corrente; junco e nenúfar no lugar certo.
- [x] (G5) Roda d'água gira na vala cavada, e para se ela seca.
- [x] (G7) Bica animada na ponta da calha.
- [x] (G6) Lago: a calha da bomba enche um buraco fechado até a borda.

## M7b Biomas (feito em 24/12/2026, **falta o teste na mão do dono**; tarefas em `tarefas/I.md`; decidido em 24/12/2026: vem antes de caverna e ruína, que dependem do tamanho e do bioma)
Regra: cada bioma tem algo que só existe nele, senão é troca de cor.
- [x] (I1) Ilha de 256 × 256 (eram 128 × 128, e do centro ao mar dá 15 s andando). O save guarda bloco pela posição no mapa: partida de ilha pequena não pode abrir quebrada.
- [x] Campo (o de hoje): começo seguro, horta. O jogador sempre nasce nele.
- [x] (I2, I3) Mata fechada: muita madeira, mais lobo, escura até de dia.
- [x] (I4) Serra com neve: ferro, e frio que pede fogueira ou casaco.
- [x] (I2, I3) Pântano: planta rara, que faz remédio e depois pode virar ingrediente da magia).
- [x] O rio continua passando perto do começo, e o minério continua dando pra uma fábrica (`test_paridade.gd`).

## M8 Cavar (feito em 25/12/2026, **falta o teste na mão do dono**; tarefas em `tarefas/K.md`)
- [x] (K1) Cavernas em três andares, com bocas pela ilha.
- [x] (K2) Escuro de verdade.
- [x] (K3) Minério por profundidade; veio pobre, normal e rico, que se reconhece pelo modelo (ideia do dono).
- [x] (K4) Tocha na parede, cristal e lampião (novo).
- [x] (K5) Estalactite, cogumelo que brilha e arco de pedra na boca.

## Combate e inimigos (pedido em 25/12/2026, vem antes das dungeons; tarefas em `tarefas/L.md`)
O que está decidido está na tabela "Decisões do dono". O que vem com "sugestão" foi dito a ele e ainda não tem o ok item por item.
- [x] (L1) Pedra mais dura, pra cada picareta nova valer a pena: 8, 5, 3 e 2 golpes (antes 3, 2, 1 e 1), e 12 na mão. Ruína: 10, 7, 4 e 3.
- [x] (L1) Receita da ferramenta anterior some da lista enquanto tu tem ela ou uma melhor, e volta se tu perder.
- [x] (L2, L3, L4) Espada de cobre, bronze e ferro; golpe em sequência, com o dano na hora em que a lâmina passa, arco na espada e o corpo inteiro animado nas duas câmeras. **Falta o teste na mão do dono.**
- [x] (L5, L6) Rolar pra desviar (pedido dele em 25/12/2026): pra onde se anda, custa fôlego, e no começo nada acerta. No teclado, no controle e nos dois modos de toque. **Falta o teste na mão do dono.**
- [x] (L7) Caça sem bagunça: presa do lobo não solta carne, lobo de bucho cheio descansa, bicho não entra em bicho, carne no chão estraga.
- [x] (L8) Editor dos botões do celular, em Opções.
- [x] (L9, L11) Todo inimigo avisa antes de bater, pra dar tempo de rolar: agacha, rosna e ganha um "!" em cima. Quem saiu do lugar escapou, golpe forte interrompe o lobo, e em bando bate um por vez. **Falta o teste na mão do dono.**
- [x] (L10, L12) Lobo agressivo também de dia: uiva e chega em matilha de 2 ou 3 na mata e na serra, cansa e vai embora. O campo continua calmo de dia. **Falta o teste na mão do dono.**
- [x] (L13) Arbusto que se quebra, com qualquer coisa: dá graveto e a fruta que tinha. Colher continua valendo mais. **Falta o teste na mão do dono.**
- [x] (L14, L15, L16, L17) Minimapa, tela do mapa e marcadores com facho de luz no mundo (pedido dele em 25/12/2026, como no JourneyMap). Revela onde se anda, minério não aparece, e da caverna só mostra a superfície escurecida. **Falta o teste na mão do dono.**
- [x] (L37, L38, L39) Bicho que te vê e fica bravo (queixa dele em 25/12/2026): lobo e javali cuidam da vida, notam quem chega perto, encaram e rosnam, e só atacam quem insiste, bate ou, no caso do lobo, corre. Recuar andando escapa; sumir de vista faz procurar e desistir. A matilha mora na mata e na serra em vez de vir atrás dele. É a base dos próximos inimigos. **Falta o teste na mão do dono.**
- [x] (L44, L45, L46) Goblin, em bando de 3 ou 4 no fundo da caverna: ri, provoca, bate um por vez, de preferência pelas costas, e corre. O último foge, se esconde e volta pra espiar; encurralado, se encolhe. Mora em sala com fogueirinha, longe da boca, então o carvão da entrada se pega em paz. Tocha acesa na sala não deixa nascer; derrotado, o bando volta em 3 dias. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L18, L19, L20) Minério só em caverna, no chão e dentro da rocha, em todas as ilhas: filão de 2 a 5 blocos na parede ou escondido atrás dela, mais fundo mais rico, cada metal com a sua forma. A jornada e uma dica dizem isso. A serra perdeu o ferro: quem dá motivo pra subir lá é o ogro. **Falta o teste na mão do dono.**
- [x] (L21, L22, L23, L25) Casa de peças prontas, de madeira (pedido dele em 25/12/2026): fundação, parede, porta, janela, piso, escada e telhado, feitas na mesa de pedreiro. Encaixam de 4 em 4, um aperto por peça, em qualquer visão; o pilar, a cumeeira e o encontro dos telhados se acertam sozinhos, e a fundação enche o morro. **Falta o teste na mão do dono.**
- [x] (L24) Blocos soltos pra detalhe: tábua, pedra e tijolo de pedra. **Falta o teste na mão do dono.**
- [x] (L27, L28) Fabricar no celular sem raiva (pedido dele em 25/12/2026): a lista rola com o dedo em qualquer lugar, a mochila usa quase a tela toda, as abas viraram botões grandes na lateral, e segurar Fabricar faz vários. Perto de uma mesa já vem nas receitas dela. **Falta o teste na mão do dono.**
- [x] (L29) Mudas pra plantar (pedido dele em 25/12/2026): cada árvore solta a do seu tipo, pouco mais de uma em média, e o arbusto quebrado também. Planta em terra a céu aberto, cresce em 3 dias passando por meio tamanho, não prende ninguém nem encosta na casa, e dá a mesma madeira. **Falta o teste na mão do dono.**
- [x] (L30) No celular, os botões do mapa e da ficha do marcador no tamanho do dedo. **Falta o teste na mão do dono.**
- [x] (L31, L32, L33, L34, L36) Fornalha com lugares (pedido dele em 25/12/2026): Fundir, Fogo e Pronto, funde sozinha com madeira ou carvão, e um kit elétrico faz dela elétrica pra sempre. A que já estava ligada na partida dele abre elétrica. **Falta o teste na mão do dono.**
- [x] (L31, L35) Carvão: vegetal, de duas madeiras na fornalha, e de pedra, na caverna, perto da boca e com qualquer picareta. Serve pra fornalha, gerador e tocha. **Falta o teste na mão do dono.**
- [x] (L40, L41, L42) Ogro grande com padrão de ataque: três blocos de altura, mora num lugar só no alto da serra, do lado de uma fogueira com fumaça que se vê de longe. Duas porretadas, uma varrida, e investida em quem se afasta; a área de cada golpe aparece no chão, e o porrete preso é a hora de bater. Na metade da vida urra e fica mais rápido. Solta couro de ogro, volta em 5 dias, e já aparece na partida antiga. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L47, L48, L49) Escudo de madeira e de ferro, na segunda mão, no lugar da tocha (liberdade dada por ele em 26/12/2026). Segura o que vem de frente e gasta fôlego; levantar na hora do bote apara, não cansa e deixa o bicho tonto; de lado e de costas passa, e a porretada de cima do ogro só se rola. Botão direito, LT e um botão novo no celular, que segura e vira a câmera com o mesmo dedo. **Falta o teste na mão do dono.**
- [x] (L50) Dano com conta (pedido dele em 26/12/2026): cada espada nova encurta a luta que já existia, ferramenta não empata mais com espada, bicho comum aguenta de 3 a 6 golpes da arma da hora, e a mochila diz o dano. A régua está em `CONTRATOS.md`. **Falta o teste na mão do dono.**
- [x] (L51, L52) Armas e ferramentas com modelo novo (pedido dele em 26/12/2026): cada degrau tem forma própria, do galho torto com cipó ao ferro forjado, e as três espadas também; ícone novo de todas, e os escudos no mesmo tom. Tamanho, pose, dano e receita não mudaram. **Falta o dono olhar no celular.**
- [x] (L53) Blocos com textura um pouco mais realista (pedido dele em 26/12/2026): terra com pedrinha e raiz, grama em tufos, pedra em lascas, neve lisa, lama com poça, ruína com musgo na junta. O mesmo desenho na Leve e na Alta, com três versões pra escolher (`./tools/chao.sh`). **Falta o dono olhar no celular.**
- [x] (L54 a L56) O mundo cresce em volta da ilha (pedido dele em 25/12/2026): de 256 pra 1280 de lado, com a ilha de casa no mesmo lugar e a partida antiga abrindo sem conversão. O que está longe sai da memória. Por enquanto em volta é só mar. **Falta medir no celular.**
- [x] (L57 a L64) Terra nova do outro lado do mar (pedido dele em 25 e 26/12/2026): o mar ficou fundo, tem um barco a remo feito cedo no jogo, a Ilha do Farol (uma torre com luz de noite e um baú no alto), a Ilha Partida (uma baía escondida com um naufrágio) e a Terra Grande (umas 3,5 vezes a de casa, com serra, mata, pântano, dois rios, duas cavernas ricas e cinco baús). As ilhas se veem da praia. Guardados lá, dois lugares pra ruína grande. **Falta o teste na mão do dono e medir no aparelho.**
- [x] (L65 a L68) Revisão da noite, com tudo junto: o que cai no mar fundo boia e se pega de volta, a fornalha acesa volta a esquentar, na luta com o ogro o quadro do objetivo some de verdade no celular, as descrições não falam em clique pra quem joga no dedo, e o que está parado no mundo não gasta mais conta (metade do quadro em casa, mais da metade na Terra Grande). **Falta medir no celular.**
- [x] (L69 a L71) Cama (D79 do plano): 8 madeiras, 3 peles e 2 cipós, desde o começo do jogo. Dormir pula a noite, e o mundo inteiro anda junto: fábrica, horta, muda, lago, carne no chão, ogro e bando. Quem usou uma cama acorda nela quando desmaia, em qualquer ilha; de dia, com bicho atrás ou sem espaço do lado, ela diz por quê. **Falta o teste na mão do dono.**
- [x] (L72, L73) O corpo de quem desmaiou (pedido dele em 26/12/2026): fica no lugar, dormindo encostado na mochila, com metade de cada pilha dentro, e um toque pega tudo. Nunca some, vai no save, boia no mar, fica do lado do barco e se alcança em qualquer lugar. Aparece no minimapa, no mapa e como facho, com a mochila e a distância, até se pegar tudo. Dormindo, o boneco fecha o olho. **Falta o teste na mão do dono.**
- [x] (L74) A mão no lugar (pedido dele em 26/12/2026): o golpe deixava o braço torcido pra sempre, com a mão na frente da virilha. Agora ele volta, e parado a arma descansa do lado do corpo, com a ponta pra baixo. **Falta o teste na mão do dono.**
- [x] (L75 a L77) Mapear os controles (pedido dele em 26/12/2026): em Opções, no PC, cada ação com a sua tecla, botão do mouse ou botão do controle. Já usada em outra coisa, troca as duas e avisa. Dica, balão, barra e mochila mostram a tecla escolhida, e a primeira briga em cada jeito de jogar ensina a rolar e a defender. **Falta o teste na mão do dono.**
- [x] (L78 a L87) A árvore de caminhos (pedido dele em 26/12/2026): no lugar da fila de 11 objetivos, um tronco curto, da primeira ferramenta ao ferro, e cinco caminhos que se segue se quiser: luta, exploração, casa, terra e automação. São 49 nós numa tela que se arrasta e aproxima, com ficha, recompensa pequena e um quadro que sempre diz o que fazer agora. Objetivo não trava mais receita: ela aparece quando já se teve o material. A partida antiga abre com o que já foi feito marcado. Nó novo é uma linha em `data/objetivos.json`. **Falta o teste na mão do dono.**
- [x] (L88 a L93) Ferramenta que dói, e número que se vê (pedido dele em 26/12/2026): a picareta de ferro quebrava pedra em 2 golpes, e uma melhor nunca ia compensar. Agora são 5, com 6 na de cobre, 7 na de pedra e 9 na primitiva, e sobram 4, 3 e 2 pra três metais novos; cada minério e cada árvore tem a sua dureza, numa tabela só (`Regua`). O bloco racha a cada golpe e soa mais pesado, e a ferramenta que não dá conta tine. Todo item tem ficha, com seta pro que melhora ou piora perto do que ele usa, na mochila, no baú, na Oficina e na jornada; o nível está no ícone. Na luta, cada golpe diz quanto tirou (desliga nas Opções) e quem briga mostra a vida. **Falta o teste na mão do dono.**
- [x] (L94 a L96) Minério em bloco, com cristais saindo dele (pedido dele em 26/12/2026: "o carvao ta feio"): a face do minério é a pedra da parede, e dela saem peças low poly tortas, a até um quarto de bloco, uma delas passando da quina. Carvão em lascas de quina clara, cobre em prismas, estanho em feixe de pontas, ferro em blocos de ponta clara. Entram na malha do pedaço, sem nó nem material novo (`Cristais`). Racham junto com o bloco, a lasca tem a cor deles, e os veios do chão, o cristal que brilha, os itens e os ícones ganharam a mesma cara. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L97 a L100) A jornada em abas (pedido dele em 26/12/2026: "A árvore eu pensei como "abas" tipo exploração e as quests, tecnologia..."): Principal, Luta, Exploração, Casa, Terra e Tecnologia, cada uma com a sua cor, quanto já foi e só as quests dela, inteiras na tela sem aproximar. Abre sempre na quest de agora; a que depende de outra aba diz qual é e leva até lá; aba fechada diz com que abre, e novidade ganha uma marca. Clique, dedo, 1 a 6 no teclado e LB/RB no controle. O lugar de cada quest no mapa sai sozinho do que ela pede (`Arrumacao`). **Falta o teste na mão do dono.**
- [x] (L101 e L102) O lampião na cintura (pedido dele em 26/12/2026: "coloca um slot pra lanterna tipo como se ficasse na cintura"): um lugar novo no corpo, só pra ele, e a receita não muda. Pendurado no cinto, ilumina 10 m com espada e escudo nas mãos; tocha ou lampião na mão ganham dele, pra nunca haver duas luzes. Balança com o passo, aparece no retrato, no barco, rolando, na cama e no corpo de quem desmaiou, e desmaiar não tira. Acende e apaga com L, com o direcional → do controle e com um botão no celular. Quest nova: "Mãos livres". **Falta o teste na mão do dono e a medida no celular.**
- [x] (W1 a W9) Construir com blocos (pedido dele em 26/12/2026: "construcao acho que vamos pelo caminho dos blocos ta, melhor, faz aquele esquema que a gente viu de pilares, e o player usa a criatividade"): a parede de bloco ganha sozinha o pilar na quina, a viga no alto e no pé e a moldura no vão, e o telhado inclina, dobra e fecha a cumeeira conforme se põe a telha. Na mesa de pedreiro saem tábua, tora, tijolo de pedra e de barro, telha, meio bloco, escada, pilar, viga, arco, janela e porta. Segurar o botão põe em fila, nos quatro jeitos de jogar, e a sombra mostra o bloco já emendado. De cima, a casa se abre no andar em que se está. As peças prontas saíram da lista; as que ele pôs continuam de pé e devolvem o material. Ele viu as fotos e aprovou o jeito. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L103 a L107) Armadura, com desenho próprio de cada uma (pedido dele em 26/12/2026: "quero uns design diferentes, tipo armadura de dragão como no mod Ice and Fire, armadura de pele de ogro"): couro com capuz de lobo, ferro de crista azul e pele de ogro, cada uma uma peça só, por cima do casaco. Seguram 20%, 35% e 50% do golpe de bicho, depois do escudo, e não gastam; fome, frio e água não passam por elas. O elmo esconde o cabelo, a aba da saia vai na coxa e a ombreira segue o braço pela metade: nada fura nada, provado em teste em toda pose. Aparecem no retrato, na 1ª pessoa, no barco e no corpo de quem desmaiou; na cama, saem do corpo. "Defesa 35%" embaixo do boneco, ficha com quantas mordidas e porretadas se aguenta, e três quests na aba Luta. A de escama fica guardada pro dragão. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L108 a L115) Arco e flecha (pedido dele em 26/12/2026: "Pode criar arco também"): segura pra puxar, solta pra atirar, nos quatro jeitos de jogar, com um anel que enche em volta da mira ou do dedo. A flecha faz curva, finca na madeira, na pedra e no bicho, e nove em cada dez voltam. De pedra tira 5, como a lança; de cobre, 8. No dedo e no controle ela entorta uns graus pra ajudar; no mouse, não. O boneco puxa de lado, com a corda esticando até o queixo, nas duas câmeras, com qualquer armadura e com o escudo no braço. Não resolve tudo: quem leva flechada vem, pancada larga a puxada, o bando de goblins avança junto e joga pedra em quem sobe num pilar, e o ogro que não alcança volta pra casa e sara. Dá pra puxar um lobo só da matilha. Quest nova: "De longe", na aba Terra. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L116 a L119) A aranha da mata e o sapo gigante do pântano (sugestão antiga, que ele deixou escolher em 26/12/2026). A aranha mora na copa, sempre nas mesmas árvores, marcadas por um casulo branco: quem chega perto ouve as folhas, quem fica embaixo ganha uma mancha no chão, e ela cai ali. O sapo boia só com os olhos de fora; a língua sai em linha reta, puxa, e ele cai de barriga em cima. Escudo segura a língua, e aparada quem vem é o sapo. Quem reage em 0,4 s escapa andando, sempre. A teia vira curativo; a gosma, remédio e tocha. Quests "De olho na copa" e "Língua comprida", na aba Terra. **Falta o teste na mão do dono e a medida no celular.**
- [x] (L122 a L125) O morcego e o golem da caverna (sugestão antiga, que ele deixou escolher em 26/12/2026). O morcego dorme no teto, em trio, e vem pela luz que a pessoa carrega: avisa na frente dela, mergulha e fica zonzo na altura da espada; apagou a luz, ele desiste. Solta adubo, que tira metade da espera de um canteiro. O golem finge ser pedra com minério: suspira, solta pó, e de perto abre os olhos. É lento, soca com aviso comprido e joga pedra em quem fica longe ou sobe; só picareta machuca. Solta o minério de que se fingia e um coração, que queima por 40 madeiras. Moram nas salas que os goblins deixaram, nunca perto da entrada, e a conta de 8 vivos vale pros três. Quests "Asas no escuro" e "Pedra que anda", na aba Luta. **Falta o teste na mão do dono e a medida no celular.**
- [ ] Medir no aparelho do dono com muitos inimigos juntos, a cada monstro novo.

## M9 Ruínas (primeira parte em `tarefas/E.md`)
- [x] (E1) Cinco ruínas pela ilha, com baú e página do diário. **Falta o teste na mão do dono.**
- [x] (E2) Diário: leitura e aba na mochila. Texto aprovado pelo dono em 25/12/2026.
- [ ] Fábrica abandonada, Laboratório do futuro. A mina antiga (W19 a W27) e a geleira do dragão (L126 a L141) estão feitas, abaixo.
- [x] (W10 a W18) O alicerce das dungeons (pedido dele em 26/12/2026: "ruinas quero dungeons, com salas que o player vai explorando, um boss no final, tipo zelda"): salas que mudam a cada ilha, porta com chave, sala que tranca na briga, porta grande com chave mestra, atalho, pedra que não quebra até o chefe cair, chefe que só apanha com o olho aberto, e altar que chama ele de novo atrás do drop raro. De cima, a sala se abre. A primeira que se joga é a mina antiga. **Falta a medida no celular.**
- [x] (W19 a W27) A mina antiga, a primeira dungeon que se joga. Nasce sozinha na ilha de casa, também em partida antiga, uma vez, longe do que alguém construiu, com uma torre de madeira que se vê de longe. De 9 a 12 salas de mina, com escora, trilho, lanterna e cristal: vagonete que se empurra até a placa, desvio de trilho, lanternas pra acender antes que apaguem, e goblins. Quem manda é o Rei da mina, num carrinho blindado: só apanha quando a lanterna da frente abre, no fim de cada golpe, e ela fica mais tempo aberta se ele bater na pedra; na metade da vida, vai pro trilho e joga dinamite. Baú com sorteio por raridade, duas armas únicas (o malho, que bate em volta, e o ferrão de cristal, que pune quem acabou de atacar), a sineta que chama ele de volta, e a lanterna dele, rara, que mostra o minério através da pedra. Os goblins voltam depois de três dias, e quem vence pode minerar a parede. Quatro quests na aba Exploração. O clima foi aprovado pelo dono em 26/12/2026. **Falta o teste na mão do dono e a medida no celular.**
- [x] (T1 a T4) A ravina ("mais coisas nas cavernas, tipo as ravinas do minecraft", 27/12/2026): um rasgo de 78 m na Terra Grande, também em partida antiga, e um menor na ilha de casa de mundo novo. Trilha, duas pontes de pedra, minério nas paredes, escada de corda que desenrola até 40 m, acampamento, geodo, lago com peixe que brilha e uma parede que sopra, com sala atrás. Duas quests na aba Ilhas.
- [x] (L126 a L141) A geleira do dragão, na serra da Terra Grande (o dragão ele pediu junto com a armadura, em 26/12/2026: "armadura de dragrao como no mod ice and fire do minecraft"; o mapa ele aprovou antes de construir). Nasce sozinha, também em partida antiga, embaixo de uma boca de gelo com uma coluna de vapor. Tem a forma de um bicho enrolado, sempre a mesma, virada pra um lado em cada ilha: fria e azul em cima, de rocha queimada e brasa embaixo, com uma ponte por cima do poço de onde se vê a chave mestra. O fogo de um braseiro se leva na mão e derrete a parede fina; o vento do corredor apaga ele de quem não se encosta atrás de um pilar; no lago, um caminho de gelo se desfaz atrás de quem corre; nos espelhos, a luz derrete o gelo da chave. O dragão só apanha quando o fogo dele mesmo derrete uma coluna perto dele e o teto cai em cima; na metade da vida ele voa. No baú, a presa em brasa, que esquenta golpe atrás de golpe; de vez em quando, 5 escamas, que dão a armadura que mais segura (62%); e a trompa que chama ele de novo. A Jornada ganhou a aba Dungeons. **Falta o teste na mão do dono e a medida no celular.**
- [x] (W31 a W45) A árvore oca, a dungeon da mata, na Terra Grande, também em partida antiga: raiz que cresce por dentro da terra, teia que se queima, aranha que espera no teto, e a Aranha-rainha no fundo, que só apanha de costas. Dá o arco que enrola em teia e o fio que puxa.
- [ ] Uma máquina nova em cada dungeon (**adiado pelo dono**; as peças do portal estão suspensas). Sugestão: na mina, broca que minera sozinha. Fábrica: máquina que monta peças. Laboratório: máquina que acelera o tempo em volta.
- [ ] Virada do tempo.

## A noite das novidades (27/12/2026, **falta o teste na mão do dono**; tarefas em `tarefas/H.md`, `J.md`, `O.md`, `T.md`, `W.md`, `X.md` e `Y.md`)
Pedido dele antes de dormir: "gostaria de chegar amanha e ter um jogo muito massa pra jogar e me divertir, coloca mais mobs, mini boss, biomas novos, mais coisas nas cavernas". O que entrou saiu de uma votação.
- [x] (H1 a H12, H19 a H21) Bicho de corpo inteiro: joelho, rabo que atrasa, pé que planta e não escorrega. Todos: lobo, javali, cervo, coelho, goblin, ogro, golem, Rei da mina, aranha, sapo gigante e morcego. A luta de cada um não mudou.
- [x] (H13 a H18) Bicho novo: slime que se divide, borboleta e vagalume que vão em pote, raposa que pega carne do chão, cabra-montesa que empurra, e mímico que finge de baú. Dois mini chefes soltos na ilha de casa: o slime rei, que deixa o trampolim, e o cavaleiro esquecido, que vencido dá o escudo.
- [x] (J2, J4 a J6) O lobo não caça mais ninguém. Cada bicho tem um drop raro, com a porcentagem no Diário depois de vencido, e de vez em quando nasce um dourado, que solta o raro na certa.
- [x] (J1, J3) A flecha da 1ª pessoa sai reta do arco. Terra, barro e pedra são bloco também na mão e na mochila.
- [x] (J7 a J9, J17) Bloco de construir com borda fina que se liga de um pro outro ("olha como alguns blocos a borda fina se conecta, hoje tá bem grosso"), e o pilar grosso só na quina.
- [x] (O1 a O4) Acessórios, em três lugares livres ("tipo o baubles do minecraft e os acessorios do terraria"): dez, do chapéu de pena do primeiro dia à capa que plana e à garra que sobe parede.
- [x] (X1 a X6) Pesca com 12 peixes, cinco pratos de fogueira com efeito leve, 22 troféus de parede e o bumerangue.
- [x] (Y1 a Y5) A ilha do cânion: terra vermelha em faixas, ponte de corda, aldeia no paredão, turquesa que vira azulejo, e o mar entrando nela.
- [x] (Y6, Y7) O bosque de outono: ilha de sossego, com um cogumelo gigante em que se sobe quicando, e as mudas pra levar o outono pra casa.
- [x] (W46 a W48) Sai a visão de cima ("Vamos remover a visão de cima"): ficam a 1ª e a 3ª pessoa. Encostado na parede, o boneco não tapa mais a tela.
- [x] (J10 a J16, J18, O5 a O13, T5 a T10) Beleza: serra sem tabuleiro, água, nuvem, mata clara com um furo em volta do boneco, mão com dedos, item que cai aos tombos, minério que sai de uma fenda.
- [ ] Verme da ravina e lobo alfa: ficaram de fora, melhor nenhum do que pela metade.
- [x] Medido no celular dele: acima de 30 quadros por segundo nos 12 lugares medidos (a ravina é a mais justa, com 31), e sem as travadas da primeira luta. "Ficou bom e rápido".
- [ ] Ouvir com ele os sons novos.

## O dia depois da noite (27/12/2026, tarefas em `tarefas/J.md`, `K2.md`, `O.md` e `Z.md`)
- [x] (J19 a J27) O celular sem tranco: a ilha grande chega aos poucos, os efeitos se preparam antes, o chão novo não segura o quadro, o número do golpe não enche a memória, e o mar não some quando a ilha aparece.
- [x] (K2-1 a K2-10) A tela de carregar, com barra e frases que mudam ("Prepara antes e salva em cache, põe aqueles loadings genéricos").
- [x] (Z1 a Z4) As opções em abas, com fogo e partículas reduzidos, resolução, sombra e distância separadas.
- [x] (O14 a O17) A serra de casa à vista também no celular, sombra de tocha só do que existe e com três modos, e a água rasa sem corte reto em volta do barco.
- [ ] Ele jogar com calma e dizer o que ficou chato, difícil ou fácil demais.

## A noite das máquinas (27/12/2026, **falta o teste na mão do dono**; tarefas em `tarefas/A.md`, `J.md`, `O.md` e `X.md`)
Começou de uma frase dele: "um block placer, breaker já me dá acesso a automatizar farm de árvores".
- [x] (A12 a A21) A farm que anda sozinha: o quebrador, com a ferramenta que se põe dentro dele; a gruazinha, que planta; o funil, que cata do chão; e o filtro, que separa. O quebrador nunca toca em casa, baú, muda ou dungeon.
- [x] (A22 a A24) Energia que tem conta: cada fonte dá um tanto, cada máquina usa um tanto, e quando falta tudo anda mais devagar em vez de parar. O moinho de vento, com oito pás de couro que se prendem uma a uma, e o quadro de força, que mostra a conta e desliga por tipo.
- [x] (A25) De onde vem isto? A ficha, a receita e a quest dizem de quem vem o que se ganha lutando: uma pista antes de vencer, o nome e a chance depois.
- [x] (A26) O triturador, que às vezes dobra o minério: quanto mais energia sobra na rede, maior a fatia "x2" da roleta.
- [x] (A27 a A32) O portal, de viagem: uma engrenagem gigante que leva de uma ilha a outra, com nome, lista e lugar no mapa. **Não é o final do jogo.**
- [x] (X7, X8) O adubo também na árvore e na gruazinha, e a composteira, que faz composto da planta que sobra.
- [x] (J28, J29) A farm mais leve no celular: 712 desenhos viraram 528 com 20 máquinas. Medido no aparelho dele: 31 quadros por segundo com 10 máquinas, 28 com 20, e ele deu o desempenho por encerrado.
- [x] (O18 a O24) Consertos: o chão certo pra quem acorda longe, a linha de pesca na boca do peixe, a flecha que crava na madeira e aponta pro dedo, o troféu dos chefes de dungeon, e bicho que cai inteiro.
- [ ] Ouvir com ele os sons do triturador e do portal.

## A primeira lista dele jogando (28/12/2026, tarefas em `tarefas/P.md` e `Q.md`)
- [x] (P4, P7) Comida enche a fome e não cura: a vida volta sozinha de barriga cheia, e curar na hora é do remédio e do curativo, que ganharam uma espera ("se não perde um pouco o sentido da poção").
- [x] (P5) As dicas saíram do meio da tela: ficam no alto, somem sozinhas e se desligam nas Opções.
- [x] (P6) A oficina gasta também o que está nos baús a até 8 m.
- [x] (Q10 a Q12) A mochila no dedo: tocar marca e diz pra que o item serve, sem nada flutuando; tocar em outro troca; segurar divide; dois toques mandam pro outro lado. A barra rápida tem oito lugares. Todo item tem etiquetas, o baú se organiza num botão, e outro guarda nos baús de perto o que eles já têm. **Falta o dedo dele no aparelho.**
- [x] (O25 a O29) Lugares com nome no corpo, em volta do boneco: a armadura de um lado, a mão do outro, pescoço, casaco e costas em cima, e o cinto com três. A mochila de viajante, nas costas, dá seis lugares a mais.
- [x] (L145 a L151) Fogo, lentidão e veneno, no corpo e na beira da tela da 1ª pessoa; só a água apaga o fogo, e o curativo tira o veneno. Os chefes sorteiam o golpe, às vezes seguram, emendam da metade da vida em diante e deixam o chão em chamas. O dano não subiu: medido, já pesa. **Falta ele dizer se ficou na medida.**
- [ ] Jogar junto na mesma Wi-Fi, com um dos dois hospedando (a etapa 2 do co-op). **Em obra:** conectar e se ver andando já funciona; agora, construir junto.
- [ ] Armadura em três peças, com bônus de conjunto e de peça solta.

## M10 Final
**Em aberto (24/12/2026):** vai ter um final, mas ainda não se sabe se é o portal, um boss ou outra coisa. O dono planeja depois, junto com magia. O portal que existe (A28) é de viagem, e nada nele sugere o final.
- [ ] Portal e escolha.
- [ ] Desempenho em PC fraco (novo): só foi medido num M4.
- [x] (W29, W30) A capa do menu e o nome desenhado (pedido dele em 26/12/2026: "deixa essa capa mais interessante, mais legal o nome mais estilizado"). Três lutas com o ogro, manhã, fim de tarde e noite, que ele escolheu ver alternando, e o Valbrava feito do próprio lugar: vale com o sol, picos com neve, barrancos com janela acesa. Ao abrir o jogo aparece o logo, não mais o do Godot; os créditos do motor estão em `CREDITOS.md`. **Falta ver no celular dele.**
- [ ] Exportar pra Windows, Linux e macOS.

## Decisões do dono
| Quando | Pergunta | Sugestão |
|---|---|---|
| decidido em 24/12/2026 | O que se perde ao desmaiar? | **metade de cada pilha fica onde você desmaiou e dá pra buscar; ferramenta nunca** (desde a L72, dentro do corpo) |
| decidido em 24/12/2026 | Multiplayer? | **co-op, mais pra frente** (marco Co-op) |
| decidido em 24/12/2026 | Como a energia chega na máquina? | **fio esticado de poste em poste, como no Immersive Engineering** |
| decidido em 24/12/2026 | Como funciona o frio? | **barra de calor só na neve; tocha, fogueira e casaco de pele** |
| adiado em 25/12/2026 | O que cada dungeon dá de prêmio? | uma máquina nova em cada (magia só junto com o final) |
| quando o final for planejado | O que só a automação dá conta? | não amarrar no portal |
| antes da R16 | Jornada e receitas são da ilha ou de cada um? | da ilha |
| decidido em 28/12/2026 | Amigo machuca amigo? | **é opção de quem hospeda, e começa desligada** |
| decidido em 24/12/2026 | Veio minerado volta? | **não volta: a caverna repõe** |
| adiado em 25/12/2026 | Peso do combate nas dungeons | ver depois do combate novo |
| decidido em 25/12/2026 | O que vem antes das dungeons? | **melhorar combate e inimigos, com um pouco de RPG: lobo agressivo também de dia, goblin, e ogro grande com padrão de ataque** |
| decidido em 25/12/2026 | Onde nasce minério? | **só em caverna** (hoje também nasce na superfície, e o ferro é o que a serra tem de só dela) |
| decidido em 25/12/2026 | Como o boneco fica mais forte? | **pelo equipamento: espada e armadura** |
| decidido em 25/12/2026 | Receita de ferramenta que tu já tem | **a versão anterior só aparece se tu não tiver** (hoje aparece sempre) |
| decidido em 25/12/2026 | Quanto cada ferramenta tira do bloco | **rever: a picareta de cobre quebra pedra num golpe só** |
| decidido em 25/12/2026 | Que mobs entram além de lobo, goblin e ogro? | **um monstro diferente por lugar** |
| decidido em 28/12/2026 | Comida cura? | **não: enche a fome, e a vida só volta de barriga cheia** |
| decidido em 28/12/2026 | Quem hospeda o jogar junto? | **um dos dois, na mesma Wi-Fi, sem ilha na nuvem** |
| antes do M10 | "Voltar" é pra qual época? | – |

## Funções dos agentes e frases prontas
Ver `docs/FLUXO.md`. Rode **um agente de cada vez**. Seguir do M8.

## Teu papel
Testar na mão o item "Na mão" de cada tarefa, decidir o que está em aberto e criar a tag do marco (`git tag m1`). `git init` e `git tag m0` ao fechar o M0.

## Pra gastar menos
- Sessão nova a cada tarefa (ou `/clear`).
- Cole o erro exato, não "não funcionou".
- Não peça "melhore o jogo". Peça a tarefa pelo número.
- Ideia nova vai pra `docs/IDEIAS.md`, não pro meio da tarefa.
