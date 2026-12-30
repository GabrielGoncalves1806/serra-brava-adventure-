# R – Co-op

Amigos na mesma ilha, com um hospedando. Sem servidor dedicado, sem plugin: o Godot já traz ENet, RPC e UPnP.

**Como funciona**
- **O mundo é de quem hospeda.** Bloco, árvore, bicho, item no chão e máquina: o amigo pede, quem hospeda confere, faz e avisa todos.
- **O corpo é de cada um; a mochila, quem hospeda guarda.** Cada máquina move o próprio boneco. É jogo entre amigos: sem trava contra trapaça.
- **Sozinho é o mesmo caminho**, com o pedido atendido na hora. Não existem dois jogos pra manter.

Etapa 1 deixa o jogo **igual** pra quem joga sozinho, e a prova é essa: trava verde e `rodar.sh` sem falha. Etapa 2 liga a rede.

# Etapa 1: preparo (antes do M7)

## R1 Pessoa
Pode mexer: `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`
Fazer: separar de `Jogador` o que todo boneco tem (corpo, boneco, nome, `ocupa()`, `ferir()`) numa classe `Pessoa`. `Jogador` herda e fica com câmera, tecla, mira e mochila.
Pronto quando: `jogador.gd` diminui e nada muda no jogo.
Não fazer: boneco do amigo, rede.

## R2 Bicho enxerga todo mundo
Pode mexer: `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `scripts/sistemas/fauna.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/lobo.gd`
Fazer: `Jogo.pessoas` (lista) e `Jogo.mais_perto(p)`. `Jogo.jogador` continua sendo o desta máquina. Lobo e javali atacam a pessoa mais perto, coelho e cervo fogem de qualquer uma, e bicho só some longe de todas.
Prova: teste com duas pessoas; o lobo escolhe a mais perto e troca quando ela se afasta.
Não fazer: mais lobo por ter mais gente.

## R3 Chão e construção enxergam todo mundo
Pode mexer: `scripts/itens/drop.gd`, `scripts/sistemas/construcao.gd`, `scripts/mundo/objetos.gd`, `scripts/jogador/acoes.gd`
Fazer: item no chão vai pra pessoa mais perto; ninguém constrói em cima de ninguém; árvore não renasce em cima de ninguém.
Prova: teste com duas pessoas disputando um item: só uma fica com ele.
Não fazer: dividir a pilha.

## R4 Quem fez
Ler: CONTRATOS §Interagivel, §ObjetoMundo.
Pode mexer: `scripts/jogador/acoes.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/jogador.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/sistemas/estrutura.gd`
Fazer:
- `Acoes.golpear(alvo, quem)`, `Acoes.colocar(alvo, quem)`, `ObjetoMundo.golpear(item, quem)` e `interagir(quem)` usam a mochila, o fôlego e a posição de `quem`. `Jogador` passa `self`.
- `quem` é opcional: `null` = o jogador desta máquina, lendo `Jogo.jogador` e `Jogo.inventario` como hoje. Os testes e `Construcao.quebrar` chamam sem ele e continuam valendo sem mudança.
- Aviso, som de pegar e tela de estação só aparecem se quem fez é o jogador desta máquina.
Prova: a segunda pessoa pega um graveto e ele entra na mochila dela, sem aviso na minha tela.
Não fazer: pedido.

## R5 Pedido de quebrar e colocar
Teste: `tests/test_pedidos.gd`, `tests/test_acoes.gd`
Pode mexer: `scripts/nucleo/pedidos.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/jogador.gd`
Fazer: o clique vira um dicionário simples (`{tipo, celula, face, item, quem}`) entregue a `Pedidos`, que confere o alcance e aplica. Sozinho, aplica na hora. O material só sai da mochila se o pedido deu certo.
Prova: pedido longe demais, com item errado ou de ninguém é recusado e não gasta nada. Tudo que a mira aceita hoje continua aceito: o alcance é medido só até o bloco mirado.
Não fazer: rede, os outros pedidos.

## R6 Pedido do resto
Teste: `tests/test_pedidos_resto.gd`
Pode mexer: `scripts/nucleo/pedidos.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/jogador.gd`
Fazer: bater em objeto e em bicho, pegar, colher, arar, semear e largar passam por `Pedidos`. Depois desta, nada fora dele muda o mundo por causa de um clique.
- Cada ação mantém o alcance que tem hoje. Bloco e objeto: `Jogador.ALCANCE` até a **célula mirada** (`alvo["bloco"]`), não até o pé do objeto. Arar e semear também. Bicho: a conta de `Jogador._mirar_bicho`. Só pegar, colher e usar (tecla E) ficam em `Interacao.ALCANCE`.
- `face` só é exigida em quebrar, colocar e arar.
- Ficam os nomes `golpear(alvo, quem)`, `interagir(quem)`, `arar()`, `semear()` e `largar()`: os testes usam.
- Comer não entra: não muda o mundo.
Prova: um teste por tipo de pedido.
Não fazer: rede; mudar alcance, dano ou mensagem.

## R7 Menu aberto não é jogo parado
Ler: CONTRATOS §Autoloads.
Teste: `tests/test_menu_aberto.gd`
Pode mexer: `scripts/nucleo/Jogo.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/camera_rig.gd`, `scripts/sistemas/construcao.gd`
Fazer:
- `Jogo.em_rede` (começa falso) é a chave. `Jogo.pausado` passa a significar "estou num menu": quem já lê `pausado` (mochila, pausa, jornada, dicas, controle) continua certo e **não muda**.
- Sozinho (`em_rede` falso): igual a hoje, menu aberto para tudo.
- Com `em_rede`: menu aberto não para a árvore nem `Jogo.tempo`. O corpo continua no mundo (cai, recupera fôlego, sente fome, apanha), mas não obedece: não anda, não corre, não age.
- Com menu aberto, tecla e mouse não chegam no jogo: 1 a 6, scroll, V, R e girar a câmera.
Prova: com a chave ligada, mochila aberta e o relógio andando.
Não fazer: ligar a chave em algum lugar (é da R8); mudar texto da tela de pausa.

## R7b Vida de cada um
Teste: `tests/test_vida_do_amigo.gd`
Pode mexer: `scripts/jogador/pessoa.gd`, `scripts/jogador/jogador.gd`, `scripts/sistemas/status.gd`
Fazer: hoje todo `Status` se grava sozinho com o mesmo nome, e a vida do amigo iria pro save no lugar da minha.
- Só o `Status` do jogador desta máquina entra no grupo `persistente`. O nome no save continua `status`: partida antiga abre igual.
- Fome e recuperação só correm no jogador desta máquina. As do amigo, quem conta é a máquina dele. Use uma marca no `Status`: `set_process(false)` antes de entrar na cena não vale, o Godot religa.
- `Eventos.ferido` (tela vermelha e som) só quando quem apanhou é o jogador desta máquina. A vida do amigo cai do mesmo jeito.
Não fazer: guardar a vida do amigo (é da R17).

# Etapa 2: rede

Refeita em 28/12/2026 (M42), pro jogo de hoje: ilhas, dungeons, chefes, barco, energia, portal, mochila de viajante, males e fogo no chão. A de 24/12 falava em R8 a R19; os números ficaram, e o que era grande demais virou letra.

## Como funciona

**Uma regra só: quem hospeda manda no mundo, cada um manda no próprio corpo.** `Jogo.mando` é verdadeiro sozinho e hospedando, e falso visitando. Todo sistema que decide, sorteia ou faz nascer começa por ele. Sozinho não há rede ligada, nem nó a mais, nem conta a mais por quadro.

**Quatro peças:**
- `Junto` (autoload, `nucleo/Junto.gd`): conexão, quem está na ilha, mandar e receber. Não se chama `Rede` porque `class_name Rede` já é a rede elétrica.
- **O pedido**, que já existe (`Pedidos`, 25 tipos): visitando, o dicionário viaja em vez de ser atendido. Nó não viaja: objeto e construção vão pela célula, bicho e item no chão por um número. Quem pediu sai da conexão, nunca do que veio escrito.
- **O retrato**: o `salvar()` de cada sistema, que já existe. Serve pra entrar na ilha, pra manhã depois do sono e pra acertar quem se perdeu. As duas ilhas do dono têm 24 e 20 KB, 8 e 7 KB comprimidas.
- `Amigo extends Jogador`: o boneco de quem está em outro aparelho, sem câmera, sem tecla e sem mão de 1ª pessoa. É `Jogador` porque `Pedidos`, `receber`, escudo e mochila pedem isso.

**Quem é dono de quê, e por onde passa:**

| O quê | Quem manda | Por onde passa |
|---|---|---|
| Bloco, água, árvore, horta, pomar, construção | quem hospeda | pedido vai, mudança volta pra todos |
| Posição, giro, pose, mira, fôlego | cada um, no seu | 15 vezes por segundo, sem garantia de chegada |
| Vida, fome, calor, males, prato | cada um, no seu; o golpe vem de quem hospeda | golpe vai, "levei / segurei / aparei" volta |
| Mochila, corpo vestido e bolso das costas | **quem hospeda guarda a verdadeira**; o dono vê a dele mexer na hora | todo mexer vira pedido; a resposta confirma ou devolve |
| Item no chão | quem hospeda, com número | "o 12 foi pro Fulano" |
| Bicho e chefe: nascer, pensar, sortear, soltar coisa | quem hospeda | posição e pose 10 vezes por segundo; golpe e morte com garantia |
| Baú | quem hospeda | pedido; o conteúdo só vai pra quem está com ele aberto |
| Máquina, esteira, fio, energia, moinho | quem hospeda faz a conta | só o que mudou, e só o que está perto de cada um |
| Hora, clima, sono | quem hospeda | hora a cada 2 s; fases do sono com garantia |
| Pausa | ninguém: junto, menu aberto não para nada (R7) | – |
| Portal e travessia | quem hospeda autoriza; o redemoinho é de quem atravessa | pedido, depois a posição nova |
| Ilha que ainda não foi levantada | quem hospeda levanta por qualquer pessoa, e diz o que pôs nela | retrato das dungeons e baús dela |
| Dungeon: portas, chaves, alavancas, altar, vitórias | quem hospeda | o `EstadoDaMasmorra` inteiro (é pequeno) a cada mudança |
| Desmaio | cada um cai no seu; o corpo caído é do mundo | pedido `desmaiei`, com metade das pilhas |
| Jornada, receitas, mapa | da ilha (pergunta 1) | quem hospeda conta e avisa |
| Save | **só quem hospeda grava** | – |

**Três mudanças em cima do plano de 24/12:**
- **A mochila passa a ser guardada por quem hospeda.** Com ela no aparelho do amigo, cair a conexão entre "larguei no chão" e "minha mochila diminuiu" dobra o item, e a R17 não teria o que gravar.
- **O amigo se reconhece por um número sorteado no aparelho dele, não pelo nome.** Dois com o mesmo nome não trocam de mochila, e mudar de nome não perde a sua.
- **"Monta igual pela semente" não se supõe, se confere.** Mac e Android podem arredondar conta diferente. Quem hospeda manda a soma de cada pedaço de 16 × 16, e o amigo pede inteiro só o que não bateu.

**Quem hospeda pode não ter jogador.** `Jogo.jogador` nulo já é aceito em quase todo lugar; o que é novo aqui nunca supõe que ele existe. Assim a porta fica aberta pra um dia rodar sem tela. Não é pra fazer agora.

## O que hoje quebra com duas pessoas (contado em 28/12/2026)

**119 linhas com `Jogo.jogador`, em 62 arquivos:**

| Grupo | Linhas | O que acontece junto | Resolve em |
|---|---|---|---|
| Tela, som e desenho desta máquina | 48 | certo assim | nada a fazer |
| Já olham também as outras pessoas | 14 | certo assim | nada a fazer |
| "Fui eu que fiz?" (aviso, som, tela que abre) | 39 | quem hospeda executa pelo amigo, e o amigo não ouve nem lê nada | R12c |
| O mundo decide olhando só uma pessoa | 18 | sorte do pé de coelho de quem não matou, cama e barco só do dono, quest que o amigo não conta | ver abaixo |

As 18: `raros` (R15a), `sono` (R16a), `barcos` 3 (R23a), `progressao` 2, `pegadas`, `cogumelo_gigante`, `ponte_de_corda` e `dourado` (R16b), `salas_vivas` (R22a), `berco` 4 (texto de direção: cada um calcula no seu, R16b), `principal` 2 (R10b).

**Pausa: 10 lugares param o jogo, 11 soltam, 28 perguntam se está parado, 3 perguntam à árvore.** Quase tudo já está certo desde a R7. O que quebra:
- **Travessia:** supõe o mundo parado. Junto, ele anda, e quem está no redemoinho cairia antes de ter chão. Resolve em R23b.
- **Abrir a partida:** para a árvore pra montar em passos, e com `em_rede` ligado não pararia. Visitando, a chave só liga com a ilha montada. R10b.
- **Mochila e baú abertos:** o corpo apanha enquanto isso, pode desmaiar com item preso no mouse, e o outro pode esvaziar ou quebrar o baú que está na tela. R14a e R19a.
- **Tela de pausa:** diz "Pausado" e "Salvar e ir pro menu", e as duas coisas seriam mentira. R9.
- **Sono:** já espera todo mundo deitar. Falta o escuro e a manhã na tela do amigo. R16a.

**295 chamadas de sorteio:**

| Grupo | Chamadas | Junto |
|---|---|---|
| Semente da ilha ou desenho fixo | 104 | sai igual nos dois; a R10c confere |
| Enfeite: pose, som, partícula | 88 | cada um sorteia o seu, e pode ser diferente |
| Bicho e o que ele solta (inclui o `Ritmo` do chefe) | 82 | só quem hospeda. R15a a R15g |
| Queda, colheita, máquina, pesca | 21 | só quem hospeda. Colheita R13a, pesca e flecha R15c, triturador R19b |

**E o que não aparece contando `Jogo.jogador`:**
- 5 lugares mexem na mochila sem pedido: clicar no lugar (`grade_itens`), arrastar (`slot`), Shift + clique e fechar (`mochila`), fechar a máquina (`tela_maquina`) e comer (`jogador`). R14a.
- 53 avisos à jornada não dizem quem fez. Com a jornada da ilha, não precisa. Se for de cada um, os 53 mudam.
- **Peso em quem hospeda:** chão, mato e caverna se montam em volta de todas as pessoas, e desenhar em volta de quem está longe é jogar fora. Com duas pessoas os bichos também deixam de cochilar (`Animal._pode_cochilar`) e o fundo da dungeon volta a desenhar a mata (`Masmorras.no_fundo`). R10d.

## A ordem, e o que ele testa com a mão

| Entrega | Tarefas | O que dá pra testar |
|---|---|---|
| **1. Conectar e se ver andando** | R10a, R8, R8b, R8c, R9, R10b, R11a, R11b, R11c, R18a, R10c; logo depois, antes da entrega 2, R10d | Mac e celular na mesma ilha, um vendo o outro andar, correr e bater. Só passeio |
| **2. Construir junto** | R12a, R14a, R17, R12b, R14b, R13a, R13b, R13c, R12c | cavar, erguer casa, plantar, trocar item largando no chão, sair e voltar com a mochila |
| **3. Viver junto** | R16a, R16b, R16c, R18b | dia e noite, dormir, missões, mapa, desmaiar e buscar as coisas |
| **4. Lutar junto** | R15a, R15b, R15c, R15d | lobo, goblin, ogro; escudo, arco, pesca |
| **5. Viajar e explorar junto** | R23a, R23b, R22a, R22b, R15e, R15f, R15g | barco, portal, dungeon e os três chefes a dois |
| **6. Fábrica junto** | R19a, R19b | montar e usar a mesma linha de produção |
| **7. Fechar** | R24 | uma tarde inteira a dois |

Cada entrega é jogável: o que ainda não vale recusa com uma frase, num lugar só (`Pedidos.aplicar`).

## Como se prova

**Dois jogos sem janela no mesmo Mac.** `tests/dois_jogos.gd` abre o segundo jogo como outro processo, em `127.0.0.1` e numa porta sorteada, com pasta de save própria. Um roteiro por lado; no fim os dois escrevem o retrato do que sabem, e o teste compara. É a base de todas as provas daqui. O relógio é o de verdade: `--fixed-fps` não vale, porque a conexão conta segundos reais.

| O que pode dar errado | Como se prova |
|---|---|
| Save do anfitrião estragado | o arquivo antes e depois da visita, byte a byte (sem ele salvar), e o visitante nunca cria nem renomeia arquivo em `partidas/` |
| Ilhas diferentes nos dois | soma de cada pedaço, objetos, construções e dungeons; de propósito, um bloco trocado tem que ser achado e corrigido. Mac contra Android: a mesma soma no emulador |
| Amigo cai no meio | matar o processo dele em cada momento: carregando, com item no mouse, com o baú aberto, no barco, dormindo, na travessia, lutando com chefe |
| Quem hospeda some | matar o processo dele: o amigo volta pro menu com o motivo, em até 10 s |
| **Tela do celular apaga ou ele troca de app** | congelar o processo (`SIGSTOP`) 3, 20 e 60 s e soltar: até 30 s volta de onde estava, com "Esperando Fulano..." na tela; daí em diante conta como queda. A tela já não apaga sozinha jogando, só no botão |
| Versões diferentes | dois carimbos: recusa antes de mandar a ilha, com o motivo. O carimbo é o do commit, e não diz qual é o mais velho |
| Item que some ou dobra | soma de tudo (mochilas, chão, baús, máquinas) antes e depois de uns minutos de disputa, com quedas no meio |
| Wi-Fi ruim | atraso, perda e pacote fora de ordem de propósito, dentro do `Junto`. De leve em todas; a pesada é a R21 |
| Pacote torto ou de estranho | tipo e tamanho conferidos, nunca objeto; só recebe a ilha quem se apresentou com a mesma versão |
| Mudança que chega enquanto o amigo carrega | fila: o que veio depois do retrato só se aplica com a ilha montada |
| Jogo sozinho mais pesado | `peso_logica` antes e depois: igual. E nenhuma porta aberta |
| Roteador que isola os aparelhos | não tem conserto: a tela diz isso depois de uns segundos sem achar ninguém, e oferece o endereço |

## Entrega 1: conectar e se ver andando

## R10a A partida de quem visita não existe no disco
Primeiro de tudo, porque é a que protege.
Teste: `tests/test_visita_nao_grava.gd`
Pode mexer: `scripts/nucleo/Salvar.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`, `tests/test_visita_nao_grava.gd.uid`
Fazer:
- `Jogo.mando` (começa verdadeiro). Falso: `Salvar` não escreve, não copia, não renomeia e não apaga nada, nem no autosave, nem ao fechar, nem no app indo pro fundo. A trava fica dentro do `Salvar`, não em quem chama.
- `Salvar.receber(retrato)`: a partida que se abre vem da memória. A visita só acaba com a ilha já fora da cena: se a conexão cai com ela aberta, a trava continua, senão o autosave gravaria a ilha do amigo por cima da minha. Aí volta o caminho de antes.
- Junto, `ui_load` não faz nada, nem pra quem hospeda. Visitando, `ui_save` diz que quem salva é o dono da ilha.
Pronto quando: visitando, por todos os caminhos que salvam, a pasta fica igual byte a byte; sozinho, nada muda.

## R8 Conexão
Ler: CONTRATOS §Autoloads.
Teste: `tests/test_junto.gd`, `tests/test_junto_cai.gd`, com `tests/dois_jogos.gd` e `tests/segundo_jogo.gd`
Pode mexer: `scripts/nucleo/Junto.gd`, `scripts/nucleo/Junto.gd.uid`, `scripts/nucleo/opcoes.gd`, `project.godot`, `docs/CONTRATOS.md`, `tests/test_junto.gd.uid`, `tests/dois_jogos.gd.uid`, `tests/segundo_jogo.gd.uid`
Fazer:
- `hospedar()`, `entrar(endereco)`, `sair()`, até 4 pessoas, com sinais de entrou, saiu e acabou (com o motivo). ENet, três canais: mudança do mundo, posição, retrato.
- Primeiro se apresenta: versão do jogo, nome e número sorteado do aparelho (guardado nas opções). Versão diferente, ilha cheia ou tirado: recusa com motivo, antes de mandar qualquer coisa.
- Mesma rede e mesma versão: entra direto (D299). Quem hospeda pode tirar alguém, que fica sabendo e não volta enquanto a ilha estiver aberta (D300).
- `Jogo.em_rede` só liga com mais alguém na ilha: ilha aberta e vazia ainda para no menu, como hoje.
- Sumiu por 3 s: "esperando"; por 30 s: caiu.
Pronto quando: dois processos se acham, conversam e se soltam; matar qualquer um avisa o outro.
Não fazer: tela, mundo, porta no roteador.

## R8b Achar a ilha sozinho
Teste: `tests/test_anuncio.gd`
Pode mexer: `scripts/nucleo/anuncio.gd`, `scripts/nucleo/anuncio.gd.uid`, `scripts/nucleo/Junto.gd`, `docs/CONTRATOS.md`, `tests/test_anuncio.gd.uid`
Fazer: quem hospeda se anuncia a cada segundo na rede local (nome da ilha, nome de quem hospeda, quantos, versão); quem procura monta a lista, e quem parou de anunciar some em 3,5 s. O jeito é o do `lan_discovery.gd` do Hesper, já provado entre o Mac e o Redmi. No Android, escutar também liga o broadcast, senão alguns aparelhos jogam o anúncio fora.
Não fazer: anunciar endereço, nome do aparelho ou da rede. O endereço quem recebe já sabe.

## R8c Permissão de rede no APK
Pode mexer: `export_presets.cfg`
Fazer: `permissions/internet` (sem ela o Android não deixa abrir conexão nenhuma) e `permissions/change_wifi_multicast_state` (sem ela pode não ouvir o anúncio). São comuns: o Android não pergunta nada à pessoa. `access_network_state` e `access_wifi_state`, que o Hesper tem, só se o emulador ou o aparelho pedir.
Anotado: o APK mira o Android 16 (alvo 36). Quando o Godot passar pro 37, entra a `ACCESS_LOCAL_NETWORK`, e essa abre uma janela perguntando.

## R9 Tela de jogar junto
Escolhida por ele entre duas versões: a B, num quadro no meio (D301). As fotos estão em `serra-brava-rpg.files/M42/concept/fotos/`, no plano.
Teste: `tests/test_tela_junto.gd`
Pode mexer: `scripts/ui/menu.gd`, `scripts/ui/tela_junto.gd`, `scripts/ui/ilha_aberta.gd`, `scripts/ui/pausa.gd`, `scripts/nucleo/Junto.gd`, `scripts/nucleo/opcoes.gd`, `docs/CONTRATOS.md`
Fazer:
- Menu: "Jogar com um amigo", com as ilhas achadas na rede, "Entrar por endereço" (guarda o último) e o nome que aparece em cima da cabeça. O nome começa vazio: nunca o do aparelho.
- Hospedar é de dentro da partida, na pausa: "Abrir pra um amigo", com o endereço pra passar, quem está na ilha, um botão de tirar cada um e "Fechar". Ela fecha também ao sair da partida. Assim serve pra qualquer partida, e pra sozinha nada muda.
- Junto, a pausa não diz "Pausado", e quem visita lê "Sair da ilha".
- A lista de ilhas diz qual aparelho aguenta melhor hospedar: o computador na frente do celular, com a borda dourada.
- Ilha de outra versão ou cheia aparece, com o motivo no botão, e não deixa entrar.
- No celular, o teclado não tapa o campo em que se escreve: a placa sobe.
- Nada fica esperando pra sempre: sem resposta, volta pra lista com o motivo.
- O lugar da chave do fogo amigo é na linha de "Fechar a ilha", do lado dela: com três amigos no celular não cabe outra linha. Ela só aparece quando valer (R15b).

## R10b Receber a ilha
Ler: CONTRATOS §Persistência, §Autoloads.
Teste: `tests/test_receber_a_ilha.gd`
Pode mexer: `scripts/nucleo/visita.gd`, `scripts/nucleo/ilha_na_rede.gd`, `scripts/nucleo/Junto.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`, e uma linha (`Jogo.mando`) em `berco`, `ravinas`, `arquipelago`, `objetos`, `drop`, `salas_vivas`, `progressao`, `descobertas` e `jogador`
Fazer: quem entra recebe a semente e o retrato, e monta com a tela de carregar de sempre. Visitando, não anda nada que decide: fauna, tocas, redutos, covil, dungeons, máquinas, água, renascer, crescer, item no chão, ilha nova. A hora vem de quem hospeda. A mochila, a vida e a cama de quem hospeda não viajam: quem chega aparece do lado dele, com a mochila de passeio. Caiu a conexão: volta pro menu, com o motivo.
Pronto quando: blocos, objetos, construções e dungeons iguais nos dois; dez minutos depois, o visitante não mudou nada sozinho.

## R10c Conferir a ilha
Medido em 28/12/2026, três sementes, Mac contra Android (emulador): a ilha de casa, quatro das outras cinco e todos os objetos saem idênticos. Na Terra Grande, em duas das três, uma viga de madeira nasce um bloco mais alta: 6 blocos em 16 milhões. "Igual pela semente" não vale entre os dois aparelhos.
Teste: `tests/test_conferir_a_ilha.gd`
Pode mexer: `scripts/nucleo/conferencia.gd`, `scripts/nucleo/Junto.gd`, `docs/CONTRATOS.md`
Fazer: com a ilha de pé, quem chega manda a soma de cada pedaço de 16 x 16, aos poucos; quem hospeda devolve inteiro o que não bate, e só os blocos que diferem são trocados. Ilha que se levanta depois também entra. Só blocos: os objetos saíram iguais.

## R10d O que hospedar custa
Teste: `tests/test_desenha_so_aqui.gd`
Pode mexer: `scripts/mundo/perto_primeiro.gd`, `scripts/mundo/visao_mundo.gd`, `scripts/mundo/relva.gd`, `scripts/mundo/grutas.gd`, `scripts/mundo/objetos.gd`, `scripts/sistemas/masmorras.gd`, `scripts/sistemas/entrada_da_arvore.gd`, `scripts/sistemas/salas_vivas.gd`, `docs/CONTRATOS.md`
Fazer: medir no Mac, na Leve: sozinho, hospedando com o amigo perto, e com ele longe. Desenhar só em volta de quem joga nesta máquina; o que o mundo precisa pra decidir continua em volta de todos.
Pronto quando: sozinho dá o mesmo de hoje, e o custo do amigo longe está escrito aqui, em ms por quadro.
Medido em 28/12/2026, no Mac, na Leve, com um segundo jogo andando de verdade na ilha (mediana do quadro; de uma volta pra outra varia uns 0,2 ms):

| | Quadro |
|---|---|
| Sozinho | 5,0 a 5,2 ms |
| Ilha aberta, sem ninguém | 5,0 a 5,3 ms |
| Com o amigo só passeando (entrega 1), perto ou longe | 5,3 a 6,4 ms; a R10d não muda isto |
| Amigo perto, contando pro mundo (como na entrega 2) | 5,8 ms antes da R10d, 5,9 ms depois |
| Amigo longe, contando pro mundo | 6,3 a 6,6 ms antes, 5,9 a 6,3 ms depois; 3 MB e uns 450 nós a menos |

Amigo longe custa perto de 1 ms por quadro no Mac, e a R10d tira uns 0,3. Na mesma medida os bichos vivos passaram de uns 7 pra 13, e com duas pessoas eles não cochilam: deve ser boa parte do resto. Quem joga sozinho: o mesmo tempo por quadro de antes do co-op (caverna 0,29 ms, com 4 goblins 0,73, casa com tochas 0,24). No celular, ainda não medido.

## R11a O amigo na ilha
Teste: `tests/test_amigo.gd`
Pode mexer: `scripts/jogador/amigo.gd`, `scripts/jogador/jogador.gd`, `scripts/nucleo/corpos_na_rede.gd`, `scripts/nucleo/Junto.gd`, `scripts/nucleo/principal.gd`, `docs/CONTRATOS.md`
Fazer: posição, giro, olhar e o que está fazendo, 15 vezes por segundo; o outro desenha uns 150 ms atrás, entre dois pontos conhecidos. Faltou pacote: segura, não adivinha. Pulou longe: aparece lá, sem deslizar. Nesta entrega ele fica fora de `Jogo.pessoas`: bicho não vê, cama não espera, nada na ilha muda por causa dele.
Pronto quando: com atraso e perda de propósito, nenhum passo maior que o de quem corre.

## R11b Roupa, mão, golpe e nome
O nome, escolhido por ele entre duas versões: a B, uma plaquinha com o nome e a vida (D302).
Teste: `tests/test_amigo.gd`
Pode mexer: `scripts/jogador/amigo.gd`, `scripts/ui/nome_do_amigo.gd`, `scripts/ui/gente_na_ilha.gd`, `scripts/nucleo/Junto.gd`, `scripts/sistemas/sons.gd`
Fazer: o que ele veste, segura nas duas mãos e leva nas costas, mandado só quando muda; golpe, rolar, escudo, arco puxado, pular, nadar, sentar no barco, deitar e males, com a pose que o `Boneco` já tem. Passo e golpe fazem som onde ele está.

## R11c Por enquanto, só passeio
Teste: `tests/test_so_passeio.gd`
Pode mexer: `scripts/nucleo/pedidos.gd`, `scripts/ui/gente_na_ilha.gd`, `scripts/nucleo/principal.gd`
Fazer: visitando, todo pedido volta com "Na ilha do amigo, por enquanto, só dá pra passear", e não gasta nada. Quem entra ganha uma mochila de passeio (espada, tocha, casaco), que não vai pra lugar nenhum quando ele sai. O que quem hospeda mudar depois só aparece pro amigo quando ele entrar de novo, e a tela diz isso ao entrar.

## R18a Sair e cair
Teste: `tests/test_queda.gd`
Pode mexer: `scripts/nucleo/Junto.gd`, `scripts/ui/tela_junto.gd`
Fazer: os dois jeitos de sair e os três de sumir (matou, congelou, perdeu a rede), dos dois lados. O amigo some da ilha com aviso; quem visita volta pro menu com o motivo; quem hospeda segue jogando sem engasgo.
Anotado, e pode ficar: com quem hospeda travado mais da metade do tempo, o aviso de quem caiu diz "saiu da ilha", e não "a conexão caiu". O ENet desiste pelo relógio, e o `Junto` só conta o tempo em que estava acordado.

## Entrega 2: construir junto

## R12a O pedido viaja
Teste: `tests/test_pedido_viaja.gd`
Pode mexer: `scripts/nucleo/pedidos.gd`, `scripts/nucleo/traducao.gd`, `scripts/nucleo/pedidos_na_rede.gd`, `scripts/nucleo/corpos_na_rede.gd`, `scripts/nucleo/Junto.gd`, `scripts/nucleo/Jogo.gd`, `scripts/jogador/amigo.gd`, `docs/CONTRATOS.md`, e uma linha (`Jogo.sem_amigos()`) em `drop`, `sono`, `fauna`, `animal`, `ataque`, `mapa`, `salas_vivas` e `cogumelo_da_ordem`
Fazer: os 25 tipos vão pela rede, com célula e número no lugar de nó, e a resposta ("" ou o motivo) volta pra quem pediu. O alcance ganha 1 m de folga, porque quem hospeda vê o amigo com atraso. Pedido com o tipo errado ou repetido não faz nada. A partir daqui o amigo entra em `Jogo.pessoas`. O cadeado da R11c abre tipo por tipo (`Pedidos.viaja`). Até a tarefa de cada um, a noite (R16a), os itens no chão (R14b), os bichos (R15a), o mapa (R16c) e as salas das dungeons (R22a) passam sem o amigo: senão a noite não passaria, o item sumiria numa mochila de mentira, e o lobo correria atrás de quem não sente. Bicho e item no chão ainda não têm número: o pedido que fala deles é recusado.
Não fazer: os 25 valendo; cada um abre na sua tarefa.

## R14a A mochila verdadeira
Teste: `tests/test_mochila_verdadeira.gd`
Pode mexer: `scripts/itens/inventario.gd`, `scripts/itens/lugares_do_inventario.gd`, `scripts/ui/grade_itens.gd`, `scripts/ui/slot.gd`, `scripts/ui/mochila.gd`, `scripts/ui/tela_maquina.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/interacao.gd`, `scripts/jogador/amigo.gd`, `scripts/sistemas/status.gd`, `scripts/sistemas/carreto.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `mochilas_na_rede`, `pedidos`, `pedidos_na_rede`, `traducao`, `corpos_na_rede`, `ilha_na_rede`, `visita`, `Junto`
Fazer: os 5 lugares que mexem sem pedido passam a pedir (`arrumar`, `comer`). Na tela do amigo a mudança aparece na hora; se quem hospeda negar, volta ao que ele tem. Item no mouse conta como dele se cair ou desmaiar.
- Depois de cada pedido, e quando muda por outro motivo, a verdadeira vai inteira, com o número do último pedido atendido. Com outro no ar, quem visita a ignora: a que vem atrás é que vale.
- Fechar a tela com a mochila cheia: o que não coube cai no pé dele, e quem o põe no chão é quem hospeda (desde a R14b).
- Comer: a fome só muda quando chega o "sim", e até lá não se morde de novo.
- A mochila de quem chega nasce vazia, uma vez por pessoa (pelo número dela): ele começa como quem começa a partida (D323).
Prova: mil mexidas ao acaso nos dois, com quedas: as duas mochilas iguais, e a soma não muda.

## R17 A mochila fica guardada
Teste: `tests/test_visitantes.gd`
Pode mexer: `scripts/nucleo/visitantes.gd`, `scripts/nucleo/principal.gd`, `scripts/nucleo/Salvar.gd`, `scripts/nucleo/Jogo.gd`, `scripts/nucleo/Junto.gd`, `scripts/nucleo/mochilas_na_rede.gd`, `scripts/nucleo/ilha_na_rede.gd`, `scripts/nucleo/visita.gd`, `scripts/mundo/arquipelago.gd`, `scripts/jogador/amigo.gd`, `docs/CONTRATOS.md`
Fazer: um sistema `visitantes` no save de quem hospeda: mochila, corpo, bolso, vida, lugar e cama de cada um, pelo número dele. Sem visitante nenhum ele não entra no save: partida de quem joga sozinho grava igual a hoje, e a versão de antes abre. Lugar fora de casa entra em `fora_de_casa`, como quem está de passagem: não segura ilha nova.
- Fome, frio, males, fôlego e cama só o aparelho dele sabe: ele conta a cada 3 s, e o que não for número no tamanho certo não entra na partida.
- O número de cada um não sai de quem hospeda: com ele se pega a mochila. O retrato que vai pra quem chega não leva a lista.
- Volta onde estava, se ainda dá pra ficar em pé lá; senão, do lado de quem hospeda. Voltou com a conexão velha ainda aberta: fica a nova.
Prova: sai, fecha, abre, volta: igual. As partidas do dono abrem e gravam sem uma letra diferente.

## R12b Bloco e água
Teste: `tests/test_blocos_na_rede.gd`
Pode mexer: `scripts/mundo/mundo.gd`, `scripts/mundo/arquipelago.gd`, `scripts/jogador/acoes.gd`, `scripts/jogador/amigo.gd`, `scripts/sistemas/agua.gd`, `scripts/sistemas/construcao.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `mudancas_na_rede`, `conferencia`, `pedidos`, `pedidos_na_rede`, `traducao`, `ilha_na_rede`, `Junto`
Fazer: quebrar, colocar, fila e rachadura de cada um (hoje `Acoes` guarda uma só, e cada `Amigo` tem a sua). A água só anda em quem hospeda, e vai em pacotes.
- Vai o que há na célula agora, e não o que aconteceu: chegar duas vezes não estraga. O que muda enquanto o amigo carrega, ou numa ilha que no aparelho dele ainda não nasceu, espera.
- Colocar aparece na hora na tela dele, e a célula volta ao que é se quem hospeda recusar. O bloco que quebra só some quando quem hospeda tirar.
- O pedido leva de onde foi feito e pra onde se olhava: as posições podem chegar depois dele.
Prova: os dois no mesmo bloco, e uma vala que enche: mundos iguais.

## R14b Item no chão
Teste: `tests/test_itens_na_rede.gd`
Pode mexer: `scripts/itens/drop.gd`, `scripts/itens/drops.gd`, `scripts/jogador/interacao.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `itens_na_rede`, `ilha_na_rede`, `visita`, `pedidos`, `Jogo`, `Junto`
Fazer: número em cada item; a queda e o balanço cada um desenha o seu; quem pegou é quem hospeda que diz. Flecha fincada e brilho de raro também.
Prova: 50 itens disputados: a soma dá 50.

## R13a Árvore, pedra, graveto, arbusto e página
Teste: `tests/test_coisas_na_rede.gd` (o mesmo da R13b e da R13c: é uma peça só, `CoisasNaRede`)
Pode mexer: `scripts/mundo/objetos.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/itens/drops.gd`, `scripts/jogador/acoes.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `coisas_na_rede`, `Eventos`, `Jogo`, `principal`, `visita`, `ilha_na_rede`, `itens_na_rede`, `pedidos`, `Junto`
Fazer: golpe, queda da árvore, fruta que volta e o que renasce, mesmo quando o objeto não está montado num dos lados, por estar longe.

## R13b Construção
Pode mexer: `scripts/sistemas/construcao.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/peca.gd`, `scripts/sistemas/porta.gd`, `scripts/sistemas/escada_de_corda.gd`
Fazer: colocar, quebrar, recolher, abrir porta, enrolar escada, luz, quadro e troféu.

## R13c Horta e pomar
Pode mexer: `scripts/mundo/pomar.gd`, `scripts/sistemas/estrutura.gd`, `scripts/sistemas/composteira.gd`
Fazer: arar, semear, adubar, colher, muda e composteira. O crescer sai da hora, que é a mesma.
Prova: um planta, o outro colhe.

## R12c O que aconteceu, contado a quem deve
Teste: `tests/test_conta_na_rede.gd`
Pode mexer: `scripts/nucleo/conta_na_rede.gd`, `scripts/sistemas/sons.gd`, `scripts/mundo/lascas.gd`, `scripts/nucleo/Junto.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/pedidos_na_rede.gd`, `scripts/jogador/interacao.gd`, `scripts/sistemas/despensa.gd`, `scripts/sistemas/estrutura.gd`, `scripts/mundo/objeto_mundo.gd`, `scripts/ui/gente_na_ilha.gd`, `docs/CONTRATOS.md`. As outras linhas do grupo "fui eu que fiz?" (bicho, barco, dungeon, portal, cama) viram `Junto.conta` na tarefa de cada um
Fazer: aviso, som de pegar e tela que abre vão pra quem fez, seja quem for. Som e lasca com lugar no mundo vão pra quem está a até 40 m.
- Fabricar já vale: sem isso o amigo não ergue casa. A mesa abre no aparelho dele, e quem gasta o material é quem hospeda. Os baús de perto contam como estão na ilha; o que a tela dele mostra deles pode estar velho até a R19a, e aí a resposta diz o que falta.
- A página conta pra ilha, e quem lê é quem pegou.

## Entrega 3: viver junto

## R16a Hora, sono e clima
Teste: `tests/test_noite_na_rede.gd`
Pode mexer: `scripts/sistemas/sono.gd`, `scripts/sistemas/estrutura.gd`, `scripts/jogador/jogador.gd`, `scripts/jogador/amigo.gd`, `scripts/ui/gente_na_ilha.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `noite_na_rede`, `Jogo`, `Junto`, `ilha_na_rede`, `pedidos`, `visitantes`
Fazer: a noite passa quando todos deitam; o escuro e o clarear aparecem nos dois; de manhã o amigo recebe o retrato do que andou. Cada um tem a sua cama. Alguém cai dormindo: os outros não ficam presos.
- Quem decide é o `Sono` de quem hospeda: ele manda deitar e diz a fase da noite, e o de quem visita acompanha. A vida e a fome de cada um são contadas no aparelho dele.
- Deitou e falta alguém: os outros leem quem deitou. Uma cama é de uma pessoa só por vez.
- Quem parou de responder não segura a noite. Quem cai deitado volta em pé, do lado da cama.
- O clima não precisa de nada: neve, névoa e luz saem do lugar e da hora, que já são os mesmos.

## R16b Jornada e receitas
Teste: `tests/test_jornada_na_rede.gd`
Pode mexer: `scripts/sistemas/progressao.gd`, `scripts/itens/descobertas.gd`, `scripts/sistemas/pegadas.gd`, `scripts/sistemas/estrutura.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `jornada_na_rede`, `visitantes`, `visita`, `mochilas_na_rede`, `ilha_na_rede`, `principal`, `Jogo`, `Junto`
Fazer: a conta é uma, em quem hospeda: a missão que um cumpre vale pros dois, e a receita que um aprende o outro também aprende (D315). O que cada um segue na tela é de cada um. Ver, pisar e vestir contam de qualquer pessoa.
- O que quem visita vê, pisa, veste, come e atravessa só o aparelho dele sabe: ele conta, e quem hospeda só aceita o que está nessa lista e alguma missão pede. O resto quem hospeda vê acontecer.
- O que está na mochila dele ensina receita, como o que está na de quem hospeda.
- A missão que ele segue e as dicas que já leu ficam guardadas com as coisas dele.
- O que conta só de quem joga aqui (barco, portal, bumerangue, pesca, vaga-lume, escudo) passa a contar de qualquer um na tarefa de cada um.

## R16d O prêmio se resgata
Teste: `tests/test_premio.gd`
Pode mexer: `scripts/sistemas/progressao.gd`, `scripts/nucleo/pedidos.gd`, `scripts/nucleo/traducao.gd`, `scripts/nucleo/visitantes.gd`, `scripts/nucleo/jornada_na_rede.gd`, `scripts/jogador/interacao.gd`, as telas da Jornada, `scripts/ui/mochila.gd`, `scripts/ui/painel_objetivo.gd`, `docs/CONTRATOS.md`
Fazer: (D317, D318; vale também pra quem joga sozinho) cumprida a missão, o prêmio espera na Jornada; não vai mais sozinho pra mochila.
- É por pessoa: cada um que estava na ilha na hora resgata o seu, inteiro. Quem hospeda guarda o que cada um tem a resgatar, o do visitante em `Visitantes`. Resgatar é um pedido que viaja, e duas vezes não dá dois.
- Não coube na mochila: segue esperando, e diz por quê. A sobra que caía no pé (`Progressao._premiar`) acaba.
- Partida antiga: missão já cumprida já deu o prêmio, e não dá de novo. Prova com as duas ilhas do dono.
- Prêmio esperando se vê: aviso na hora e sinal na aba, no dedo, no mouse e no controle.
- A tela é a A (D324): o prêmio na ficha da missão, com "Pegar o prêmio", e um "Pegar todos" pequeno na ponta das abas, só com mais de um esperando.

## R16c Mapa e marcadores
Teste: `tests/test_mapa_na_rede.gd`
Pode mexer: `scripts/sistemas/mapa.gd`, `scripts/ui/desenho_mapa.gd`, `scripts/ui/minimapa.gd`, `scripts/ui/tela_mapa.gd`, `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `mapa_na_rede`, `pedidos`, `ilha_na_rede`, `Jogo`, `Junto`
Fazer: o que um viu, os dois veem; marcador é da ilha; o amigo aparece no mapa e no minimapa.
- Quem revela é quem hospeda, olhando onde cada um anda; o aparelho dele revela na hora, e recebe o resto.
- O amigo é a mesma seta de quem joga, azul, com o nome no mapa grande. De longe, fica na beirada do minimapa, do lado em que está.

## R18b Desmaio
Teste: `tests/test_desmaio_na_rede.gd`
Pode mexer: `scripts/jogador/jogador.gd`, `scripts/sistemas/caidos.gd`, `scripts/sistemas/caido.gd`, `scripts/sistemas/fachos.gd`, `scripts/ui/minimapa.gd`, as cinco telas que se abrem no meio do jogo (uma linha), `docs/CONTRATOS.md`, e em `scripts/nucleo/`: `caidos_na_rede`, `pedidos`, `traducao`, `visita`, `ilha_na_rede`, `Junto`
Fazer: desmaiar não para o outro; o corpo diz de quem é, e o outro pode levar as coisas pra ele. Com a mochila aberta ou no barco, também.
- Desmaiar é um pedido: quem visita acorda na hora, e quem hospeda tira a metade da mochila de verdade e põe o corpo onde ele caiu.
- Com amigo o menu não para o mundo: desmaiou com uma tela aberta, ela fecha, e o que estava no mouse volta pra mochila antes de a metade sair.
- No mapa grande os corpos de todos aparecem, com o nome; o facho e a marca do minimapa, só o de cada um. Os outros ficam sabendo quem desmaiou, e o dono, quem pegou.

## Entrega 4: lutar junto

## R15a O bicho na tela do amigo
Pode mexer: `scripts/sistemas/fauna.gd`, `scripts/sistemas/animal.gd`, `scripts/sistemas/bicho_de_longe.gd`, `scripts/sistemas/raros.gd`
Fazer: número, espécie, lugar, giro, vida, jeito, e a fase e o tempo do golpe; a pose sai da mesma classe, que visitando não pensa. Só vai o que está a até 70 m de cada um. Coelho, cervo, javali e lobo, inclusive dourado. O raro usa a sorte de quem matou. O bicho volta a cochilar com amigo, porque agora se sabe pra onde ele olha.

## R15b Bater e apanhar
Pode mexer: `scripts/sistemas/ataque.gd`, `scripts/jogador/amigo.gd`, `scripts/jogador/pessoa.gd`, `scripts/sistemas/chao_em_chamas.gd`, e pro fogo amigo `scripts/ui/ilha_aberta.gd`, `scripts/ui/tela_junto.gd`, `scripts/nucleo/anuncio.gd`, `scripts/nucleo/Junto.gd`. Se passar do tamanho, o fogo amigo vira a R15h
Fazer: quem hospeda diz que o golpe pegou, o aparelho de quem levou olha rolamento, escudo e armadura, e responde. O golpe chega junto com o desenho dele, que está 150 ms atrás: ninguém apanha de golpe que ainda não viu. Aparar cambaleia o bicho nos dois. Males e chamas também.
**Fogo amigo (D303, D305):**
- Uma chave na placa da ilha aberta. Só quem hospeda mexe, começa desligada, e vale pra todos na mesma hora.
- Quem procura vê "Fogo amigo ligado" no cartão da ilha, e quem entra lê ao chegar. Ligou ou desligou com gente dentro: todos ficam sabendo.
- Desligado, o golpe num amigo bate e faz som, sem tirar vida nem deixar mal.
- Ligado, passa pela régua do dano de sempre, com escudo, rolamento, armadura e males. Flecha, bumerangue e dinamite também. O aviso diz quem derrubou quem.
Prova: a mesma pancada, com a chave nos dois lados; trocar a chave no meio de um golpe não deixa os dois aparelhos com vidas diferentes.

## R15c Flecha, bumerangue, pesca e dinamite
Pode mexer: `scripts/sistemas/flechas.gd`, `scripts/jogador/bumerangue.gd`, `scripts/jogador/pesca.gd`, `scripts/sistemas/dinamite.gd`

## R15d Os bichos com jeito próprio
Pode mexer: um arquivo de bicho por vez, mais `scripts/sistemas/tocas.gd`, `redutos.gd`, `covil.gd`, `visitas.gd`
Fazer: goblin, aranha, sapo, morcego, golem, slime, mímico, cavaleiro, raposa, cabra, Slime-rei e ogro. São 12 espécies com passo ou golpe só delas: dividir em três ao preparar. No ogro, no Slime-rei e no cavaleiro, a vida cresce com os jogadores: ver R15e.

## Entrega 5: viajar e explorar junto

## R23a Barco e ilha que chega
Pode mexer: `scripts/sistemas/barco.gd`, `scripts/sistemas/barcos.gd`, `scripts/mundo/arquipelago.gd`, `scripts/sistemas/berco.gd`
Fazer: quem rema manda no barco enquanto está nele. A ilha se levanta nos dois; dungeon, ravina e baú de lá são os que quem hospeda pôs.
Prova: o amigo vai sozinho a cada ilha, com quem hospeda em casa.

## R23b Portal e travessia
Pode mexer: `scripts/sistemas/travessia.gd`, `scripts/sistemas/portais.gd`
Fazer: atravessa um, e o jogo do outro nem pisca. Quem está no redemoinho não cai, não apanha e não é visto. Se a ilha de lá não está levantada em quem hospeda, levanta antes, aos poucos, com o amigo esperando no redemoinho.

## R22a Dungeon: salas, portas, chaves, baú e altar
Pode mexer: `scripts/sistemas/salas_vivas.gd`, `scripts/sistemas/estado_da_masmorra.gd`, `scripts/sistemas/porta_de_masmorra.gd`, `scripts/sistemas/movel_de_masmorra.gd`, `scripts/sistemas/altar_do_chefe.gd`, `scripts/sistemas/saque.gd`, `scripts/sistemas/trofeus.gd`. Se passar do tamanho, o baú de cada um vira a R22c
Fazer: o estado inteiro a cada mudança. A grade desce com quem está dentro; quem ficou de fora vê a luta pela grade; um desmaiou, a briga segue enquanto houver alguém.
**O baú do chefe é um pra cada (D307).** Palavras dele: "eu abro o baú e pego o meu, não aparece pro meu amigo, e pra ele o baú ainda está fechado".
- Tem direito quem estava na dungeon quando o chefe caiu, pelo número dele. O mesmo baú guarda o de cada um, com sorteio próprio.
- Aberto ou fechado é o que cada tela mostra. Quem não estava lá vê o baú fechado, e ele diz por que não abre.
- Quem sorteia e guarda é quem hospeda, no save dele: quem caiu da conexão, ou saiu, acha o seu quando voltar.
- O que sai vai direto pra mochila de quem abriu, e não pro chão, como hoje: no chão o outro veria e pegaria. O que não couber espera no baú.
- O troféu também é um por pessoa.
- Decidir antes: o raro que cai na revanche e os baús de sala (perguntas 7 e 8).
- Sozinho não muda: o sorteio de quem hospeda é o mesmo de hoje, e a partida sem visitante grava igual.
Prova: dois vencem, os dois abrem, e cada um só vê o seu; um cai antes de abrir, a ilha fecha e abre de novo, e o dele está lá; abrir duas vezes não dá dois.

## R22b O que se mexe lá dentro
Pode mexer: um por vez, em `scripts/sistemas/`: `vagonete`, `dinamite`, `teia_do_vao`, `cogumelo_da_ordem`, `ponte_de_casulo`, `gelo_do_vao`, `ventania`, `lago_que_congela`, `espelho_de_gelo`, `farol_da_geleira`, `coluna_de_gelo`
Fazer: cada mecanismo com o robô de `tests/robo_de_dungeon.gd`, um em cada jogo. Dividir por dungeon ao preparar: mina, árvore, geleira.

## R15e Rei da Mina · R15f Aranha-rainha · R15g Dragão
Uma tarefa por chefe.
Pode mexer: o arquivo do chefe e os dele (carrinho; teia, ovos e cuspe; colunas, sopro e voo)
Fazer: `golpe_atual`, fúria, `Ritmo` e o que é só de cada um. O `Ritmo` sorteia só em quem hospeda.
**A vida cresce com a quantidade de jogadores (D304).** Vale pros três e pro ogro, o Slime-rei e o cavaleiro. O número sai de medida, com um, dois e três robôs em cada um: a luta a dois dura mais ou menos o mesmo que sozinho, e não o dobro. Sozinho, a vida é a de hoje, sem mudar nada.
Quem conta (D306): nas dungeons, quem está **dentro da dungeon**, e não quem está na ilha. Nos de fora (ogro, Slime-rei e cavaleiro), quem está na luta quando ela começa.
A conta se faz quando o chefe acorda, e não muda no meio (D309). Quem chega ou sai depois não muda a vida dele no meio da luta: senão, entrar e sair viraria um jeito de curar ou de enfraquecer o chefe.
Prova: dois robôs vencem, e um vence depois de o outro cair.

## Entrega 6: fábrica junto

## R19a Baú, fio e energia
Pode mexer: `scripts/sistemas/fabrica.gd`, `scripts/sistemas/energia.gd`, `scripts/ui/tela_maquina.gd`, `scripts/sistemas/despensa.gd`
Fazer: o conteúdo vai pra quem está com a tela aberta; dois no mesmo baú se veem mexer. A oficina que olha os baús de perto conta com quem hospeda. O kit, a chave do quadro e o quadro de força também.

## R19b Máquina, esteira e braço
Pode mexer: `scripts/sistemas/maquina.gd`, `scripts/sistemas/transporte.gd`, `scripts/sistemas/braco.gd`, `scripts/sistemas/moinho.gd`, `scripts/sistemas/triturador.gd`
Fazer: o amigo desenha andando, com o que entrou e o que saiu; quem hospeda corrige a cada segundo o que está perto dele.
Prova: a farm de `tests/campo_da_farm.gd` cinco minutos: o que saiu é igual.

## Fechar

## R24 Uma tarde a dois
Dois robôs meia hora misturando tudo, com quedas e congelamentos ao acaso, e a conta dos itens no fim. Quem hospeda sem jogador nenhum, pra saber o que falta. Mede no aparelho do dono, com o ok dele, hospedando e visitando.

## As perguntas do dono
A coordenadora pergunta, uma por vez. Faltam a 7 e a 8, antes da entrega 5.

1. **Missão.** Respondida em 28/12: a missão que um cumpre conta pros dois, e a receita que um aprende o outro também aprende (D315). É a conta única em quem hospeda. Ver R16b.
2. **Prêmio.** Respondida em 28/12: inteiro pra cada um, e cada um resgata o seu na Jornada (D317, D318). Ver R16b.
3. **Golpe.** Respondida em 28/12: é opção de quem hospeda, e começa desligada (D303, D305). Ver R15b.
4. **Mochila.** Respondida em 28/12: as coisas do amigo ficam na ilha de quem hospeda (D308). O personagem é de cada ilha, e nada passa de uma pra outra: ninguém fica forte num mundo só seu pra depois amassar o outro. Ver R17.
5. **Tesouro.** Respondida em 28/12: o baú do chefe é um pra cada, com a sorte de cada um (D307). Ver R22a.
6. **Porta.** Respondida em 28/12: quem está na mesma Wi-Fi, com a mesma versão, entra direto (D299).
7. **Raro da revanche.** "Quando vocês vencem o chefe de novo e ele solta aquele item raro, é um só no chão, ou cada um tem a sua chance de ganhar o seu?" Sugestão: cada um a sua, igual ao baú do chefe. Antes da entrega 5.
8. **Baús de sala.** "Os outros baús da dungeon, sem ser o do chefe: um só, e quem abrir primeiro pega, ou um pra cada?" Sugestão: um só, como todo baú do jogo; o do chefe é que é o prêmio. Antes da entrega 5.

## Jeito pvp de bases, a conversar
Uso que o dono quer (28/12/2026): cada um com a sua base num canto da ilha, farmando chefe sozinho ou fazendo acordo pra ir junto. **Não é tarefa ainda**: está aqui pra nenhuma decisão das entregas fechar essa porta sem querer.

**O que já serviria, com as entregas como estão:**
- O fogo amigo ligado (R15b), com escudo, armadura, arco e males valendo entre pessoas.
- Cada um com a sua mochila, a sua cama e o seu lugar guardados (R17, R16a), e quem desmaia deixa metade das pilhas no corpo, que qualquer um pega.
- A ilha é grande, tem outras em volta, e chefe se chama de novo pelo altar. Um só dentro da dungeon enfrenta o chefe no tamanho de um (D306).

**O que faltaria, ou atrapalharia:**
- **Dono.** Não existe tranca nem dono de nada: qualquer um abre o baú, colhe a horta, desliga a fábrica e usa o portal do outro.
- **Casa.** Tudo que se constrói se quebra, com qualquer um batendo. O único lugar protegido é a dungeon, pelo `Selo`; o jeito dela (`Mundo.selado`) é um começo pra proteger uma base.
- **Portal.** Os de todos aparecem na lista de todos: dá pra sair dentro da base do outro, trocar o nome do portal dele ou desligá-lo.
- **Esconder-se.** O mapa que um viu, os dois veem, o amigo aparece no mapa (R16c), e a plaquinha com o nome se vê através de parede.
- **Jornada e receitas.** Contadas pra ilha, um rival avança e aprende receita com o que o outro faz. Contar por pessoa mexe nos 53 avisos que hoje não dizem quem fez. Convém decidir isto **antes da R16b**, junto com a pergunta 1.
- **Dungeon.** Chave, porta aberta e vitória são da ilha: quem chega depois encontra tudo feito. O baú do chefe já é um pra cada (D307), mas só de quem estava lá.
- **Noite.** Só passa quando todos deitam: um rival segura a noite do outro.
- **Quem não está.** Com quem hospeda sozinho na ilha, a base do outro fica sem defesa. E o outro não joga quando a ilha está fechada.
- **Ficar forte sozinho.** Quem hospeda pode abrir a própria ilha sem ninguém e se armar enquanto o outro não está. Um jeito seria uma opção de "só abre com os dois".
- **Quem hospeda.** O jogo confia nele e em cada aparelho sobre o próprio corpo: serve entre amigos, e não contra quem quer trapacear.

# Etapa 3: internet (fora do M42)

## R20 Pela internet
Fazer: tentar abrir a porta do roteador sozinho (UPnP) e dizer se conseguiu. Não deu: explicar em português como abrir na mão ou usar uma rede virtual.
Na mão: jogar com um amigo na casa dele.
Não fazer: Steam ou WebRTC, que pedem GDExtension (fora da regra do projeto).

## R21 Internet ruim
Fazer: rodar tudo com atraso de 150 ms e perda de 3% e consertar o que aparecer.
Prova: dois jogos por 5 minutos assim, e o mundo termina igual.
