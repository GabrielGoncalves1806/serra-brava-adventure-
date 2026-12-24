# R – Co-op

Amigos na mesma ilha, com um hospedando. Sem servidor dedicado, sem plugin: o Godot já traz ENet, RPC e UPnP.

**Como funciona**
- **O mundo é de quem hospeda.** Bloco, árvore, bicho, item no chão e máquina: o amigo pede, quem hospeda confere, faz e avisa todos.
- **O corpo e a mochila são de cada um.** Cada máquina move o próprio boneco e cuida da própria mochila. É jogo entre amigos: sem trava contra trapaça.
- **Sozinho é o mesmo caminho**, com o pedido atendido na hora. Não existem dois jogos pra manter.

Etapa 1 deixa o jogo **igual** pra quem joga sozinho, e a prova é essa: trava verde e `rodar.sh` sem falha. Etapa 2 liga a rede.
Na Etapa 2 falta pôr `Pode mexer:` ao preparar, porque o M7 ainda vai mudar os arquivos.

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

# Etapa 2: rede (depois do M7)

## R8 Conexão
Fazer: `nucleo/Rede.gd`, quinto autoload (mudar CONTRATOS): `hospedar()`, `entrar(endereco)`, `sair()`. Versão diferente do jogo é recusada com motivo. Até 4 pessoas.
Prova: um roteiro que abre **dois jogos** sem janela e faz um achar o outro. Ele é a base da prova de todas as próximas.
Não fazer: tela, mundo.

## R9 Tela de jogar junto
Fazer: "Hospedar" na lista de partidas e "Entrar na ilha de um amigo" no menu, com endereço e nome. Mostra o endereço pra passar pro amigo e guarda o último usado.
Na mão: dois jogos abertos no mesmo Mac se conectam.

## R10 Receber a ilha
Fazer: quem entra recebe a semente e o estado de cada sistema do mundo, o mesmo que vai pro save, e monta igual. O amigo nunca grava save.
Prova: os blocos, objetos e construções dos dois jogos são idênticos.

## R11 Ver o amigo
Fazer: posição, giro, passo, golpe e item na mão umas 15 vezes por segundo, com movimento suave. Nome em cima da cabeça. Passo e golpe dele fazem som no lugar certo.
Na mão: um anda, corre e bate; o outro vê sem tremida.

## R12 Bloco na rede
Fazer: os pedidos da R5 vão pra quem hospeda, e o resultado volta pra todos.
Prova: os dois cavam e constroem ao mesmo tempo, até no mesmo bloco, e terminam com o mundo igual.

## R13 Árvore, construção e horta na rede
Fazer: o mesmo pra objetos, estruturas e canteiros. A célula já serve de identidade.
Prova: um planta, o outro colhe.

## R14 Item no chão na rede
Fazer: cada item ganha um número, e quem hospeda decide quem pegou.
Prova: 50 itens disputados por dois; a soma das mochilas dá 50.

## R15 Bicho na rede
Fazer: só quem hospeda pensa e sorteia. O amigo vê, bate e apanha.
Prova: o lobo morde o amigo e a vida dele cai na tela dele.

## R16 Tempo e jornada na rede
Fazer: hora do dia, avisos, objetivos e receitas liberadas iguais pra todos.
Decidir antes: jornada da ilha ou de cada um?

## R17 Mochila que fica guardada
Fazer: o save de quem hospeda guarda a mochila, a vida e o lugar de cada amigo, pelo nome. Ele volta outro dia e está tudo lá.
Prova: sai, a ilha fecha, abre de novo e a mochila é a mesma. Save de quem sempre jogou sozinho continua abrindo.

## R18 Desmaio e queda de conexão
Fazer: amigo desmaia e volta ao centro sem parar o jogo dos outros. Caiu a conexão: some da ilha e a mochila fica. Quem hospeda saiu: o amigo volta pro menu com o motivo.
Prova: matar um dos dois jogos no meio e conferir o outro.

## R19 Máquina na rede
Fazer: energia, máquina, esteira e baú do M7. Quem hospeda faz a conta e o amigo recebe só o que mudou.
Prova: uma linha de produção rodando 5 minutos dá o mesmo resultado nos dois.

## R20 Pela internet
Fazer: tentar abrir a porta do roteador sozinho (UPnP) e dizer se conseguiu. Não deu: explicar em português como abrir na mão ou usar uma rede virtual.
Na mão: jogar com um amigo na casa dele.
Não fazer: Steam ou WebRTC, que pedem GDExtension (fora da regra do projeto).

## R21 Internet ruim
Fazer: rodar tudo com atraso de 150 ms e perda de 3% e consertar o que aparecer.
Prova: dois jogos por 5 minutos assim, e o mundo termina igual.
