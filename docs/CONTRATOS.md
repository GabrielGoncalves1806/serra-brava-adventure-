# Contratos

Leia só as seções que a tarefa citar. 1 bloco = 1 unidade = 1 m. Y é pra cima.

## Pastas
    scripts/nucleo/  mundo/  jogador/  itens/  sistemas/  ui/
    data/  assets/icones/  tests/  tools/

## Autoloads (só estes cinco)
No `project.godot` o caminho leva `*` na frente; sem ele o nome não vira global.
- `Eventos` – só sinais:
  `bloco_mudou(p: Vector3i)`, `inventario_mudou()`, `aviso(texto: String)`, `item_fabricado(id: StringName)`, `construido(id: StringName, p: Vector3i)`, `dia_mudou(dia: int)`, `estacao_aberta(estacao: StringName)`, `ferido(dano: float)`, `extraiu(id: StringName)`, `plantou(cultura: String)`, `objetivo_concluido(id: String)`, `jornada_mudou()`, `receitas_novas(ids: Array)`, `peca_aberta(e: Estrutura)`, `automatizou(condicao: String)`, `fez(condicao: String, quantos: int)`, `pagina_lida(n: int)`, `qualidade_mudou()`
- `Dados` – `item(id: StringName) -> Dictionary`, `receitas() -> Array`, `objetivos() -> Array`, `const_(chave: String) -> Variant`, `nome(id) -> String`, `icone(id) -> Texture2D`, `tags(id) -> Array[String]` (do geral pro específico), `tem_tag(id, tag) -> bool`, `com_tag(tag) -> Array[StringName]`, `ordem(id) -> int` (a da arrumação por tipo)
  Todo item de `data/itens.json` tem `tags`, só com as de `data/etiquetas.json`, que está na ordem em que o baú se organiza. A primeira diz o tipo dele. `"minerio/ferro"` vale também `"minerio"`, e só a específica se escreve. `tests/test_etiquetas.gd` segura.
- `Jogo` – `semente: int`, `mundo: Mundo`, `jogador: Jogador` (o desta máquina), `pessoas: Array[Pessoa]` (todas na ilha), `mais_perto(p: Vector3) -> Pessoa` (no plano, sem altura), `inventario: Inventario`, `drops: Drops`, `construcao: Construcao`, `fauna: Fauna`, `flechas: Flechas`, `tempo: float` (segundos jogados), `concluidos: Array` (ids de objetivo; quem escreve é a `Progressao`), `receitas: Dictionary` (as conhecidas; quem escreve é a `Descobertas`), `progressao: Progressao`, `mapa: Mapa`, `pomar: Pomar`, `sono: Sono`, `pausado: bool` (estou num menu), `em_rede: bool` (tem mais alguém na ilha: menu aberto não para o mundo), `mando: bool` (o mundo é decidido nesta máquina; visitando é falso, e o `Salvar` não escreve nada no disco), `pausar(valor: bool)`
- `Salvar` – `salvar() -> Error`, `carregar() -> bool`, `partidas() -> Array[Dictionary]`, `comecar(nome: String, semente: int) -> void`, `abrir(qual: String) -> bool`, `apagar(qual: String) -> void`, `retrato() -> Dictionary` (o que vai pro arquivo), `receber(d: Dictionary) -> void` (a próxima ilha é a de um amigo) e `acabar_visita() -> void`, `do_jogo: String` (versão do jogo, carimbada no APK; partida gravada por outra vira `<nome>.antes` ao carregar)

- `Junto` (`tests/test_junto.gd` segura, com dois jogos em dois processos) – `hospedar(porta) -> Error`, `entrar(endereco: String, porta) -> Error`, `sair()`, `ligado() -> bool`, `visitando() -> bool`, `eu() -> int`, `gente: Dictionary` (id -> `{nome, numero}`; 1 é quem hospeda, e o `numero` só ele tem), `tirar(id)` (põe pra fora, e não volta enquanto a ilha estiver aberta), `ouvi(id)` (chegou algo desta pessoa)
  Achar sozinho: `procurar(sim: bool)` e `achadas() -> Dictionary` (endereço -> `{ilha, quem, n, cabem, versao, porta, forte}`), pelo `Anuncio` (`nucleo/anuncio.gd`; `tests/test_anuncio.gd` segura). `Anuncio.meus()`: os endereços pra passar pro amigo. Sem janela, ele só fala com a própria máquina.
  Sinais: `conectou()`, `entrou(id)`, `saiu(id, motivo)`, `calou(id, sim)` (parou de responder, ou voltou), `acabou(motivo)`. Desligado, não abre porta nem roda por quadro. Quem visita fala só com quem hospeda. O que vem de fora se confere pelo tipo, e nunca traz objeto.
  **`create_server` só leva a porta e quantos cabem, sem o número de canais.** Até o Godot 4.7.2 ele põe os canais no lugar da banda de entrada, e quem visita passa a jogar fora as posições pra não passar dela (`test_quem_engasga_nao_perde_posicao` segura).
  `Junto.ilha` (`IlhaNaRede`, `nucleo/ilha_na_rede.gd`): `pedir()`, sinais `veio(quanto)` e `chegou(deu)`; com `deu`, a ilha está em `Salvar` e é só abrir a `principal.tscn`. Ela manda a hora a cada 2 s. `Junto.recado` = por que a última visita acabou. `Visita` (`nucleo/visita.gd`, estático): o que se manda, e `so_mostrar`, que desliga quem faz o mundo andar. `tests/test_receber_a_ilha.gd` segura: **sistema novo que decide, sorteia ou faz nascer entra em `Visita.so_mostrar` ou olha `Jogo.mando`.**
  `Junto.conferencia` (`Conferencia`, `nucleo/conferencia.gd`; `tests/test_conferir_a_ilha.gd` segura): a mesma semente não dá os mesmos blocos no Mac e no Android. Quem chega manda a soma de cada pedaço, e quem hospeda devolve o que não bate. **Nada do que passa pela rede pode supor que os dois montaram igual.**
  `Junto.corpos` (`CorposNaRede`, `nucleo/corpos_na_rede.gd`): `amigos: Dictionary` (id -> `Amigo`). `Amigo extends Jogador` (`jogador/amigo.gd`; `tests/test_amigo.gd` segura) é quem joga em outro aparelho: `retratar(j)` e `vestido_de(j)` são o que vai, `chegou(d)` e `vestir_como(d)` o que vem. Pose nova do `Boneco` que depende do que se faz entra nos dois. O que só existe pra quem joga aqui fica em `Jogador._montar_tela`.
  `Junto.pedidos` (`PedidosNaRede`, `nucleo/pedidos_na_rede.gd`; `tests/test_pedido_viaja.gd` segura): visitando, `Pedidos.aplicar` manda o pedido e devolve ""; o motivo, se houver, vem depois, em `respondeu(n, motivo)` e num aviso. Só viajam os tipos em `Pedidos.viaja`, e quem executa em quem hospeda é `Pedidos.quem_faz(tipo, amigo)`. `Traducao` (`nucleo/traducao.gd`) troca nó por célula ou número e confere o tipo de cada campo: **pedido novo, ou campo novo num pedido, entra em `Traducao.PRECISA` ou `PODE`.**
  `Junto.mochilas` (`MochilasNaRede`, `nucleo/mochilas_na_rede.gd`; `tests/test_mochila_verdadeira.gd` segura): `de(id) -> Inventario` é a mochila de verdade de quem visita, em quem hospeda, e é ela que o `Amigo` de lá usa (`verdadeira`). Quem visita faz a mesma conta na hora (`Pedidos.NA_HORA`) e recebe a verdadeira de volta. **Ninguém mexe na mochila de quem joga fora de um pedido:** arrumar é `Interacao.arrumar(como, slot, pra)`, comer é `Interacao.comer()`. Depois de mexer num `Inventario`, `avisar()`, e não o sinal direto: a de um amigo é `calada`, e não refaz as telas daqui.
  `Jogo.visitantes` (`Visitantes`, `nucleo/visitantes.gd`; `tests/test_visitantes.gd` segura): o que é de cada um que já veio, pelo número dele, no save `visitantes`. Vazio, não entra na partida (grupo `so_se_tem`). O que vem da rede passa por `anotar`, que confere: **nada de fora vai pro arquivo sem ser conferido.**
  `Junto.mudancas` (`MudancasNaRede`, `nucleo/mudancas_na_rede.gd`; `tests/test_blocos_na_rede.gd` segura): bloco e água que mudam em quem hospeda chegam sozinhos a quem visita, por `Mundo.por_de_fora`. **Sistema novo que muda bloco não faz nada de rede: chama `definir_bloco` ou `por_agua` e só com `Jogo.mando`.** O índice de fora de casa não cabe em 32 bits.
  `Junto.itens` (`ItensNaRede`, `nucleo/itens_na_rede.gd`; `tests/test_itens_na_rede.gd` segura): cada `Drop` tem um `numero`, dado por `Drops.soltar`. Visitando, `soltar` não solta nada: o que cai vem de quem hospeda, por `por`.
  `Junto.coisas` (`CoisasNaRede`, `nucleo/coisas_na_rede.gd`; `tests/test_coisas_na_rede.gd` segura): objeto do mundo, construção e muda, pela célula: vai como a coisa está agora. **O que muda numa coisa sem ela nascer nem sumir emite `Eventos.coisa_mudou(ela)`, e o estado novo entra em `Objetos.estado`, `Construcao._linha` ou `Pomar.linha`, e no `por_de_fora` de cada um.** Visitando, `golpear` treme e lasca, mas nada cai: fica por um fio até quem hospeda dizer.
  `Junto.conta` (`ContaNaRede`, `nucleo/conta_na_rede.gd`; `tests/test_conta_na_rede.gd` segura): aviso, som sem lugar e página de quem fez são `Junto.conta.aviso(quem, texto)`, `som_pra(quem, nome)` e `pagina(quem, n)`, e nunca `if quem == Jogo.jogador`. Som novo com lugar, que outro deva ouvir, entra em `SONS`.
  `Junto.caidos` (`CaidosNaRede`, `nucleo/caidos_na_rede.gd`; `tests/test_desmaio_na_rede.gd` segura): os corpos de quem desmaiou. `Caido.de` é o nome do dono ("" = de quem joga aqui), e `dono` o número dele, que só quem hospeda sabe. **Tela que se abre no meio do jogo entra no grupo `fecha_ao_desmaiar`.**
  `Junto.mapa` (`MapaNaRede`, `nucleo/mapa_na_rede.gd`; `tests/test_mapa_na_rede.gd` segura): o que cada um descobre e os marcadores são da ilha. Quem revela é o `Mapa`, pra cada uma das `Jogo.pessoas`.
  `Junto.jornada` (`JornadaNaRede`, `nucleo/jornada_na_rede.gd`; `tests/test_jornada_na_rede.gd` segura): a jornada e as receitas são da ilha, e quem conta é quem hospeda; a missão que se segue e as dicas (`dica:`) são de cada um. **Condição nova que só o aparelho da pessoa sabe entra em `SO_ELE_SABE`; a que quem hospeda vê acontecer se emite lá, seja quem for que fez.**
  O prêmio da missão não vai pra mochila: espera em `Progressao.esperam()`, e quem joga o pega por um pedido, `Interacao.resgatar(missao)` ("" = todos), inteiro ou nada. O de quem visita fica em `Visitantes`. `Embrulho` é o sinal dele, em toda tela.
  O amigo está em `Jogo.pessoas`, e ocupa lugar. O que ainda não é pra senti-lo usa `Jogo.sem_amigos()`: bicho e salas de dungeon, cada um até a sua tarefa em `docs/tarefas/R.md`. A `camera_rig` dele nunca entra na cena: só o `_yaw`, o `_pitch` e a `direcao` valem.
  Telas (`tests/test_tela_junto.gd` segura): `TelaJunto` (`ui/tela_junto.gd`, no menu: `abrir(dizer)`, sinais `voltou` e `pronta`), `IlhaAberta` (`ui/ilha_aberta.gd`, na `Pausa`) e `GenteNaIlha` (`ui/gente_na_ilha.gd`, os avisos). Campo de texto que pode ficar embaixo do teclado do celular usa `TelaJunto.fugir_do_teclado`.

## Persistência
Todo sistema com estado entra no grupo `persistente` e tem:
`id_save() -> StringName`, `salvar() -> Dictionary`, `carregar(d: Dictionary) -> void`.
Um arquivo por partida em `user://partidas/`: `{"versao":2,"mapa":1280,"nome":s,"semente":n,"sistemas":{id_save: dados}}`. O `user://save.json` de antes das partidas vale como mais uma.
`partidas()`: `{caminho, nome, dia, quando, serve}`, da última jogada pra mais velha; `serve = false` = quebrada ou de outra versão. Listar nunca mexe em arquivo.
Quem monta a partida é `nucleo/principal.gd`. Teste usa arquivo próprio, nunca o save de verdade.
Grava em `save.tmp` e renomeia. Versão desconhecida: não sobrescreve.
`versao` é 2 enquanto tudo está na ilha de casa, e aí o jogo de antes do mundo maior ainda abre; vira 3 quando algo sai dela (bloco, construção, item, muda, gente). Os dois abrem igual aqui. Sistema novo que guarda lugar no mundo entra em `Salvar.fora_de_casa`: é dali que sai a versão e que ilhas levantar antes de abrir.
Cópias, só no APK (que tem carimbo de versão): `<nome>.antes`, trocada a cada versão nova, e `<nome>.mapa_pequeno`, a partida de antes do mundo maior, que ninguém mais troca.

## Opcoes (`nucleo/opcoes.gd`, tudo estático)
    static func pegar(chave: String) -> Variant   # geral, efeitos, musica (0..1), sensibilidade, inverter_y, campo_visao, modo_toque, inclina_camera, botoes, minimapa, numero_do_golpe, dicas
    static func mudar(chave: String, valor: Variant) -> void   # vale na hora
    static func guardar() -> void                 # user://opcoes.cfg, fora do save
Canais de áudio: `Efeitos` e `Musica`, em `default_bus_layout.tres`.
Vídeo: `qualidade` é o nível, e `resolucao`, `sombra_do_sol`, `sombra_das_tochas` e `distancia` mexem uma coisa por fora dele (-1 = a do nível). Quem desenha lê `Qualidade.agora()`, nunca `NIVEIS[nivel()]`; muda com `Qualidade.mexer(chave, valor)` e `Qualidade.escolher(nivel)`, e avisa com `Eventos.qualidade_mudou`. Sombra do sol desligada não zera `sombra`: vem `sombra_so_embaixo`, e a `Principal` a liga só enquanto há rocha em cima de quem joga, porque caverna rasa só é escura por causa dela. A tela é `ui/tela_video.gd`, dentro da `TelaOpcoes`.
`fogo_reduzido` é a chave de "Fogo e partículas" (`nucleo/particulas.gd`, `Particulas`, tudo estático). Efeito novo que só enfeita passa por ela: gerador que fica chama `Particulas.cuidar(p)` depois de pronto, o de uma vez só pede `Particulas.quantos(n)`, e o que não é partícula entra no grupo `Particulas.GRUPO` e responde a `enfeitar()`. O que avisa ou machuca não passa. `tests/test_fogo_reduzido.gd` reprova gerador que esquecer.

## Sons (`sistemas/sons.gd`)
    static func tocar(nome: String, onde := Vector3.INF) -> void   # INF = sem lugar; sem cena montada, não faz nada
    static func golpe(tipo: String, onde: Vector3, quebrou: bool) -> void   # tipo de objeto, bicho ou material
    static func laco(nome: String, volume: float, alcance: float) -> AudioStreamPlayer3D   # som contínuo pra pendurar num nó
Som novo = uma linha em `LISTA` e `assets/sons/<nome>_1.wav` (até `_n`, sorteado).

## Blocos
`enum Bloco { AR, GRAMA, TERRA, PEDRA, AGUA, COBRE, ESTANHO, FERRO, RUINA, NEVE, LAMA, TABUA, TIJOLO, CARVAO, TRONCO, BARRO, LISA, GELO = 18, BRASA, QUEIMADA, AREIA, TERRA_VERMELHA, AZULEJO }`
O número vai no save e no desenho: bloco novo entra no fim, e cabem até 63. Os que não enchem a célula vão de 64 em diante: ver §Formas. De `TABUA` em diante o número é também o da camada em `assets/chao_leve.png` (`referencia/chao_leve.py`). Esse desenho serve às duas pinturas: 23 camadas de 128 × 128, 16 pixels por bloco, que se repetem a cada 8 blocos sem emenda. O alfa diz onde é grama, poça ou floco que brilha. As camadas de minério são a pele dos cristais: quase lisas, com a cor vindo do vértice. A média de cada camada é a cor que se vê de longe e combina com `FolhasDoMapa.CHAO`: não mude uma sem a outra. `./tools/chao.sh lascas|placas|suave|antigo` troca o desenho do jogo. O que a pessoa coloca solto está em `Acoes.SOLTOS` (item -> bloco): item novo ali já ganha fila, sombra e botão no celular.

De 14 em diante as camadas são: 14 lisa (viga e cantaria), 15 tijolo de barro, 16 telha, 17 tábua em pé, que é o lado do bloco de tábua, 18 gelo, 19 brasa. `QUEIMADA` (20) usa a 19 sem o fogo: o alfa da brasa é o quanto ela brilha sozinha, sem luz de verdade. O 17 não é bloco nenhum. Daí em diante a camada é o número menos um: 20 a areia (21), 21 a terra vermelha (22), 22 o azulejo (23), que traz as cores no desenho. A cor da `TERRA_VERMELHA` não vem do vértice nem do desenho: é a de `Canion.FAIXAS` na altura em que ela está, e vale pra parede de quem constrói também. `Formas.pele(id, de_lado)` diz a camada de cada bloco que a pessoa põe; `Formas.de_obra(id)`, se ele só existe porque alguém pôs. `LISA` é a tábua sem viga: a do naufrágio.

## Formas (`mundo/formas.gd`, tudo estático): os blocos que não enchem a célula, de `DE` (64) em diante
    static func molde(v: PackedByteArray) -> Molde               # o desenho, a partir do canto da célula; roda em outra linha
    static func caixas(mundo: Mundo, p: Vector3i) -> Array[AABB]  # onde ela é cheia, a partir do canto, de meio em meio metro
    static func volta(blocos, i) -> PackedByteArray; static func volta_no_mundo(mundo, p)   # os 27 em volta: x + z * 3 + y * 9, com ela no 13
    static func material(id: int) -> int                         # o bloco de que ela é feita: dureza, lasca, som, mapa
    static func base(id: int) -> int                             # sem o jeito em que foi posto: o que está em `Acoes.SOLTOS`
    static func escolher(de: int, alvo, raio) -> int             # em que jeito o bloco `de` entra, pela face e pela altura da mira
Quem desenha e diz as caixas de cada número é `Formas._quem(id)`: uma classe estática com `molde(v)` e `caixas(v)`. São `Telhas`, `Vidraca` (`VIDRO`; `JANELA` mais o lado da rua; a folha de madeira só do lado em que tem parede), `Esteios` (`PILAR`, `COLUNA`; `VIGA` no x, mais 1 no z), `Arcos` (`ARCO` de pedra, mais 1 de barro) e `Cortes`. O bloco de tronco enche a célula, e o lado dele quem desenha é `Toras`.
`Porta` (`sistemas/porta.gd`, extends Estrutura) é a de bloco, 1 × 2: `aberta` vai no save, e `Emendas` faz o par de duas folhas.
`Cortes` (`mundo/cortes.gd`; `tests/test_cortes.gd` segura): meio bloco e escada, 16 números por material a partir de `CORTE`; material novo = uma linha em `DE_QUE`, a cor da borda em `QUINA` e o item em `Acoes.SOLTOS`. `Acoes.quebra(id)` diz a dureza e o que qualquer bloco solta. Terra, barro, pedra, areia, terra vermelha e azulejo soltos são um `Bloquinho` (`mundo/bloquinho.gd`): um cubo com o desenho do mundo (`chao_leve.png`), em dois shaders como o chão; bloco novo assim = uma linha em `DE` e em `FACES`. Todo o resto de `Acoes.SOLTOS` sai sozinho dali, com o desenho do bloco solto no mundo (`MalhaChunk.no_meio`), menos os de `SO_DE_AMOSTRA` (telha, vidro e janela), que sozinhos não dizem o que são: `Amostra` (`mundo/amostra.gd`).
A forma da telha nunca vai pro save: sai da vizinhança. `Mundo.solido` e `Mundo.barra` respondem pela célula toda; pra saber num ponto, `Mundo.cheio(p: Vector3)`; pra apoiar móvel ou pregar tocha, `Mundo.apoia(c)`.
`MalhaChunk._tapa(id)`: enche a célula e esconde a face do vizinho?

## Telhas (`mundo/telhas.gd`, tudo estático; `tests/test_telhas.gd` segura)
    static func lados(v) -> Array                                # o que há de cada lado, na ordem de `LADOS`: ABERTO, IGUAL, PAREDE, SOBE ou DESCE
    static func jeito(v, l) -> Dictionary                        # {altos, baixos, cantos}: pra onde sobe e pra onde desce
    static func alto(j, u: float, w: float) -> float             # quanto o telhado subiu nesse ponto da célula
Telha um degrau acima ou abaixo manda; sem nenhuma, a beira de telhas na mesma altura desce e o miolo fica. A parede de baixo é desenhada até o forro, no material dela.

    static func proxima(mundo, mirada, face, olha: int) -> Vector3i   # onde vai a telha posta mirando em outra: um degrau acima, pra dentro

## Fila (`jogador/fila.gd`, em `Jogador.fila`) e Sombra (`jogador/sombra.gd`, em `Jogador.sombra`)
Segurar o botão de colocar: o primeiro bloco vai onde se mira, e a `Fila` segue dele em linha reta. `Acoes.destino(mirado, face, item, jeito, na_fila)` diz onde e com que número qualquer bloco cai, e `Acoes.cabe(p, bloco, quem)` se dá: quem coloca e a sombra perguntam às duas. O pedido `colocar` ganha `na_fila`. `MalhaChunk.um(mundo, p, id)` desenha um bloco só, já emendado; `no_meio(vazia(), p, id)`, o bloco sem nada em volta.

## Vigamento (`mundo/vigamento.gd`, tudo estático; `tests/test_vigamento.gd` segura)
A borda que nasce sozinha no bloco de construção: fina (1/16 do bloco), nas seis faces, e só no contorno do grupo. A regra é uma: onde o grupo acaba, encosta em outra coisa ou muda de material, corre uma tira na beirada da face. Dali saem a moldura do bloco sozinho, a do vão e as duas vigas do andar. Quina aberta por `ALTA` (3) blocos ou mais em pé ganha o pilar grosso da casa, inteiro mesmo ao lado de janela e porta; mureta e muro solto não. `canto`, em `JEITOS`, reforça o canto da moldura no bloco sozinho e na ponta da fila.
    static func tem(id: int) -> bool
    static func por(malha: Malha, blocos: PackedByteArray, i: int, p: Vector3i, k: int, id: int) -> void   # as da face k; roda em outra linha
Material novo = uma linha em `JEITOS`. A face inteira é um molde só. Olha os 26 em volta, e dois pra cima e pra baixo, então nada vai pro save e a divisa entre pedaços não aparece. Molde que se faz uma vez só: `Molde.pronto(chave, fazer)`.

## Mundo (`mundo/mundo.gd`, class_name Mundo)
O mundo tem 1280 x 1280, com a ilha de casa no meio. **Ela vai de 0 a 255 em x e z, como sempre foi, e o resto em volta tem coordenada negativa também**: nada do que já existe mudou de lugar. Divisão e resto de coordenada pedem cuidado: use `pedaco()`, `floori` e `posmod`, nunca `/` e `%` direto.
    const TAM := Vector3i(256, 64, 256)    # a ilha de casa, e a altura de tudo
    const DE := -512; const ATE := 768     # x e z em que o mundo começa, e o primeiro em que já acabou
    const MEIO := 128                      # x e z do começo
    const CHUNK := 16
    const NIVEL_AGUA := 32
    static func dentro(p: Vector3i) -> bool # do mundo todo
    static func em_casa(x: int, z: int) -> bool
    static func pedaco(x: int, z: int) -> Vector2i   # o pedaço de 16 x 16 em que a coluna fica
    static func indice(p: Vector3i) -> int  # vai no save; na ilha de casa é x + z * 256 + y * 65536, e fora dela é maior que CASA. Não depende do tamanho do mundo
    static func lugar(i: int) -> Vector3i   # a volta
    func linha(x: int, y: int, z: int, n: int) -> PackedByteArray   # n blocos seguidos em x, atravessando ilha e mar: pra quem percorre muito
    func quadrado(x0: int, z0: int, lado: int) -> PackedByteArray   # as linhas de um quadrado de até CHUNK + 2 colunas, do chão ao alto: x + z * lado + y * lado * lado
    func nasceu(x: int, z: int) -> int      # y do bloco de cima quando a ilha nasceu; 0 = água
    func topo_da_luz(x: int, z: int) -> int # até onde a luz do dia desce agora
    func por_terra(t: Trecho) -> void       # uma ilha nova
    func assentar(novos: Dictionary) -> void   # célula -> Bloco que passa a valer como se a ilha tivesse nascido assim
    func selado(p: Vector3i) -> bool        # ninguém quebra, põe nem molha: é de uma dungeon com o chefe vivo
    func tem_coisa(p: Vector3i) -> bool     # algo fincado ali, mesmo que esteja longe e fora de `ocupados`
    func barra_mesmo_longe(p: Vector3i) -> bool   # o `barra` pra quem pergunta de longe (covil, água)
    func bloco(p: Vector3i) -> int          # fora do mundo = AR; y < 0 = PEDRA
    func definir_bloco(p: Vector3i, id: int) -> void   # emite bloco_mudou
    func solido(p: Vector3i) -> bool        # AR e AGUA não são sólidos
    func barra(p: Vector3i) -> bool         # o corpo não passa: sólido, objeto sólido ou borda do mapa
    func firme(p: Vector3i) -> bool         # sólido ou peça da casa: segura o que se apoia, para o golpe, a câmera e o item que cai
    func cheio(p: Vector3) -> bool          # o mesmo num ponto certo: passa por cima do meio bloco
    func apoia(p: Vector3i) -> bool         # segura móvel e tocha: bloco inteiro ou peça
    func coberto(p: Vector3) -> bool        # tem peça da casa ou bloco de obra em cima
    var ocupados: Dictionary                # Vector3i -> ObjetoMundo fincado ali, só do que está montado em volta de quem joga; construção e muda estão sempre
    func bioma(p: Vector3) -> int           # Terreno.Bioma
    func fundo(p: Vector3) -> float         # metros de rocha acima; 0 = vê o céu
    const ESCURO := 6.5                     # com tanta rocha em cima, a luz do dia não chega
    const SEM_SOL := 4                      # camada de desenho do que está lá: o sol não toca nela
    func camada(p: Vector3) -> int          # SEM_SOL ou 1
    const SO_DO_SOL := 8                    # camada do que só faz sombra no sol: a da tocha não conta
    func sombrear(no: Node3D, p: Vector3) -> void   # dá a camada de p ao que se desenha em `no`; quem se move chama todo quadro
    func correnteza(p: Vector3i) -> Vector3i   # pra onde o rio ou a corrente vai ali, num eixo só; ZERO = parada ou sem água
    const CAINDO := 8; const FONTE := 9; const LAGO := 10   # LAGO = parada como a fonte, mas posta pela bomba
    var corrente: Dictionary                # índice -> força (+ 16 se veio de bomba); água que não está aqui é fonte
    func agua(p: Vector3i) -> int           # 0 = não tem; 1 a 7; CAINDO; FONTE; LAGO
    func da_bomba(p: Vector3i) -> bool      # o lago e o que escorre dele: não gira roda
    func por_agua(p: Vector3i, forca: int, bomba := false) -> void   # 0 seca; emite agua_mudou, e não bloco_mudou
    signal agua_mudou(p: Vector3i)
    signal desocupou(p: Vector3i)           # o que estava fincado saiu
    func rumo(p: Vector3i) -> Vector2       # pra onde a corrente vai ali (x, z); ZERO = parada, rio ou sem água
    func altura_da_agua(p: Vector3i) -> float   # 0 a 1, dentro da célula
    func altura(x: int, z: int) -> int      # y do primeiro ar acima do sólido mais alto
    func altura_da_terra(x: int, z: int) -> int   # sem contar o que a pessoa ergueu: é com ela que se sabe se é caverna (`fundo`, a luz)
`blocos`, `biomas` e `topo` são só da ilha de casa, na ordem de `indice()`.
Save: só os blocos diferentes do gerado, e a `corrente`. Pôr bloco com `definir_bloco` apaga a força; `AGUA` posta assim é fonte.

## Trecho (`mundo/trecho.gd`) e Arredores (`mundo/arredores.gd`, em `Mundo.fora`): o mundo fora da ilha de casa
Onde não tem `Trecho` é mar igual, calculado na hora (`Arredores.do_mar`, com o fundo de `Ilhas.fundura`): não ocupa memória. Quem cava ou constrói no mar cria sozinho um de 16 x 16.
    Trecho.new(origem: Vector2i, lado: Vector2i)   # o canto e o tamanho, em blocos, múltiplos de 16
    blocos (x + z * lado.x + y * lado.x * lado.y), topo e bioma (x + z * lado.x), contados da origem; rio, em coordenada do mundo
**Pra acrescentar uma ilha**, ver §Ilhas. Deixe mar fundo em toda a beirada do quadrado dela: é ali que a água do trecho emenda com a placa do mar.
O que só olha a ilha de casa, por ler `Terreno.da(semente)`: baús das ruínas de lá (`Principal`), `Covil`. `Grutas` e `Tocas` somam as das outras ilhas quando elas chegam.
O `Mundo` mexe nos blocos do `Trecho`: se o gerador guardar a ilha pra depois, entregue uma cópia.

## Ilhas (`mundo/ilhas.gd`), Ilha (`mundo/ilha.gd`), Arquipelago (`mundo/arquipelago.gd`, em `Jogo.arquipelago`) e Horizonte (`mundo/horizonte.gd`)
`Ilhas` (tudo estático) é o mapa do mundo:
    static func lista(semente: int) -> Array[Dictionary]   # as outras, sem a de casa: {id, nome, centro, raio, origem, lado, giro}
    static func em(p: Vector3) -> Dictionary               # a ilha em que p está, contando o mar em volta dela; {} = mar aberto
    static func mora(quem: String, p: Vector3) -> int      # quantos deste inimigo cabem aqui; 0 = não mora
    static func bichos(p: Vector3, bioma: int) -> Array    # os mansos daqui; [] = os de sempre do bioma
    static func ate(ilha: Dictionary, p: Vector3) -> float # m de p até a praia dela
    static func pra_que_lado(de: Vector3, ate_la: Vector3) -> String
    static func ar(p: Vector3) -> int                      # o bioma de que é o ar aqui (névoa, poeira, vento): no braço de mar do cânion é o do cânion
    static func fundura(x: int, z: int) -> int             # blocos de água em volta da ilha de casa
**Inimigo que mora numa ilha:** uma linha em `Ilhas.MORAM`, e quem faz ele nascer pergunta `Ilhas.mora("nome", onde)`.
**Ilha nova:** uma linha em `FORMAS` (o `lado` é múltiplo de 16; `tests/test_arquipelago.gd` cobra que não encoste em nada), outra em `MORAM`, os passos do ruído em `Ilha.PASSOS` e a forma dela numa função de coluna, em `Ilha._coluna`. O resto (mapa, luz, save, silhueta, barco) já funciona. Entra no fim da lista, que o sorteio das de antes não pode mudar, e em `Ilhas.NOVAS`: na partida que já existia ela só aparece se `Arquipelago.sem_lugar(semente, sistemas)` não achar nada de ninguém no quadrado dela. Isso se olha a cada vez que se abre, antes de tudo (`adiantar`), e quem não entra sai de `Ilhas.lista` (`Ilhas.tirar`); a que entrou vai no save (`novas`) e fica.
**A do cânion** (`Canion`, `mundo/canion.gd`, tudo estático): a forma em `u` (metros do meio pro lado de casa) e `v` (de lado); `Ilha.pra_local(u, v)` dá a coluna, `Ilha.de_frente(coluna)` a volta. O arco é uma coluna inteira em `ponto`, e o furo dele sai em `Ilha._lapidar`: ali `topo` é o chão de baixo, e o arco é obra em cima, pra luz do dia descer até ele. O que nasce lá é `Canion.plantar`, que desvia de `Canion.na_trilha`. Bioma `CANION`, só lá: tem poeira no vento, `Moitas` (`sistemas/moitas.gd`, só enfeite) e o som `canion`, mais forte no fundo. O mato (`Relva.somar`) só ela pede: as outras três ilhas nascem sem.
**Ponte de corda** (`PonteDeCorda`, `mundo/ponte_de_corda.gd`; `tests/test_ponte_de_corda.gd` segura), de um ponto a outro, pra qualquer lugar:
    static func piso(de: Vector3, ate: Vector3, cai: float) -> Dictionary       # célula -> `Formas.CORDA` ou `CORDA + 1`: os blocos em que se pisa, de meio em meio metro. Ninguém quebra
    static func mouroes(de, ate, ponta) -> Array[Vector3]                       # onde vão os dois postes daquela ponta
    PonteDeCorda.new(de, ate, cai)                                              # o desenho, que balança; `de` e `ate` são onde se pisa em cada ponta, na mesma altura
`AldeiaDoParedao` (`mundo/aldeia_do_paredao.gd`; `tests/test_aldeia.gd` segura) abre a gruta com as casas e põe três baús (na aldeia, na mesa do outro lado da ponte e no alto do arco). `SegredosDoCanion` (`mundo/segredos_do_canion.gd`) põe os outros dois: na ramada do mirante e na gruta do mar, em que se entra de barco. A ordem em `Ilha.baus` é essa. A turquesa (`veio_turquesa`) nasce em `Canion._por_turquesa`.
A ilha guarda as dela em `Ilha.pontes`, e o `Arquipelago` põe o desenho quando ela chega.
**O bosque de outono** (`Outono`, `mundo/outono.gd`, tudo estático; `tests/test_outono.gd` segura): a forma, também em `u` e `v`; `Outono.plantar` e `Outono.enfeitar` põem as árvores, o lago (água de `rio` parada) e os cogumelos; `Outono.de_longe` desenha as copas e o cogumelo na silhueta do `Horizonte`. Bioma `OUTONO`, só lá: folha caindo (`FolhasCaindo`, uma malha só, com a conta no shader) e folha no chão, que é uma das malhas da `Relva`. As árvores são `arvore_outono` e `bordo`, e as mudas delas (`muda_dourada`, `muda_bordo`) se plantam em qualquer lugar.
**Cogumelo em que se sobe:** `Ilha.cogumelos`, com `{pos, alto, raio}` e, no gigante, `gigante`. O corpo é `Formas.COGUMELO` (célula cheia, invisível, que ninguém quebra); o desenho é o nó que o `Arquipelago` põe: `CogumeloGigante.new(pos)`, firme, ou `CogumeloMola.new(pos, alto, raio)`, que joga pra cima quem pisa, uns cinco blocos. Um chapéu fica até três blocos acima do outro e a uns 4,6 m do meio ao meio.
`Ilha.new(info, semente).levantar()` só faz conta e roda fora da linha principal: não pode tocar em `Jogo`, `Mundo` nem em cena. Dá `trecho`, `objetos`, `baus`, `rio`, `janelas` (as cavernas: `{salas, bocas, de, semente, enfeites}`, com o plano num quadrado de 256 que começa em `de`), `mirante` e
    terreiros: Array[Dictionary]   # {pos: Vector3i, onde se pisa no meio, raio (chão plano), rocha (raio sem nenhuma caverna embaixo), bioma}: o lugar guardado pra uma ruína grande. São dois na Terra Grande
No APK, `Ilha.trazer(versão)` guarda a ilha pronta em `user://ilhas/` e da segunda vez só lê. O arquivo vale só pra mesma versão do jogo; mudou o que vai nele, suba `Ilha.FORMATO`. Depois de posta no mundo ela larga o rascunho (`esquecer`): `janelas`, `objetos` e `por_chunk` ficam vazios.
`Arquipelago` levanta cada ilha só pra quem está no barco ou nadando, a menos de `COMECA_A` da praia dela, ou antes de abrir a partida que tem alguma coisa lá (`adiantar` e `preparar`):
    signal chegou(ilha: Ilha)
    var prontas: Dictionary                  # id -> Ilha
    func garantir(id: String) -> void        # agora, na hora (teste e foto)
    func rascunho(x: int, z: int) -> int     # a coluna de uma ilha que ainda não foi levantada, como em Ilha.ponto; 0 = não é. É o que o mapa mostra de quem só viu de longe
Save: ilhas visitadas e as que já ganharam os baús. O baú é posto uma vez só, quando alguém pisa lá, também em partida antiga: antes disso não há nada fora de casa, e a partida abre leve.
`Horizonte`: a silhueta de cada ilha além de onde a neblina fecha, uma malha por ilha, sem sombra. A de casa aparece pra quem saiu dela e, onde a vista é curta (`Horizonte.da_de_casa`), também pra quem está nela. `Horizonte.fecha(vista, ate)` = quanto a neblina fecha (`fog_density`): 1 onde a vista não encurta, 0,55 com a vista curta, que é o tom em que a silhueta começa.
`Nuvens` (`mundo/nuvens.gd`, filha do `ao_longe`): um desenho só, sem transparência, desenhado atrás das ilhas de longe. `Bolota` (`sistemas/bolota.gd`): a bola facetada de toda fumaça e das nuvens; `Bolota.material(perto, encolhe)` diz de que distância ela some e quanto encolhe perto da câmera. Fumaça nova usa as duas.

## Barco (`sistemas/barco.gd`, Node3D) e Barcos (`sistemas/barcos.gd`, em `Jogo.barcos`)
    Barcos: lista: Array[Barco]; por(onde: Vector2, giro: float) -> Barco; perto(quem: Pessoa) -> Barco; lancar(quem: Jogador) -> String   # "" ou o motivo
    static func Barco.cabe(mundo: Mundo, p: Vector2) -> bool   # água na altura do mar, sem encostar em nada
    Barco: piloto: Jogador; giro; anda (m/s); remar(pra: Vector3, dt); onde_descer() -> Variant   # Vector3, ou null: só tem água funda em volta
    Jogador: barco: Barco; embarcar(em: Barco); desembarcar(onde: Vector3)
Remar é o mesmo comando de andar. A bordo não se bate, não se coloca nem se rola. O desenho é do `Estaleiro` (`mundo/estaleiro.gd`), a pose do boneco é `PoseDeRemar`.
Save: `{lista: [[x, z, giro]], a_bordo}`.
`Nado` (`jogador/nado.gd`, estático): em `Mundo.mar_aberto(p)` (fora das ilhas, água de 3 blocos ou mais, e só água de p até a tona: sala ou caverna embaixo do mar não é mar) se boia, nadar é lento e gasta fôlego, e sem fôlego se afoga. Lá o item solto (`Drop`) fica na tona, ao alcance de quem nada e de quem está no barco.

## O que se monta em volta de quem joga (`VisaoMundo`, `Objetos`, `Relva`, `Grutas`)
Cada um tem a sua fila `PertoPrimeiro` (`mundo/perto_primeiro.gd`): monta até onde a qualidade deixa ver mais `ALEM`, do mais perto pro mais longe, e solta o que passou de mais `SOBRA`. Com amigo na ilha, chão, mato e grutas olham só quem joga nesta máquina (`PertoPrimeiro.de_quem_joga_aqui()`), e os `Objetos`, todos: neles se bate (`tests/test_desenha_so_aqui.gd` segura). O bloco, a construção, a muda, a fábrica e o bicho não dependem disso.
    VisaoMundo.ver_ate(vista); Objetos.montar_ate(vista)   # quem chama é a Principal, pela qualidade; sem isso, monta tudo
    montado() -> bool          # já está tudo que dá pra ver daqui?
    terminar()                 # monta tudo e não solta mais nada (teste e foto)
    terminar_perto()           # o que está a menos de `PertoPrimeiro.PERTO`, na hora
A malha do chão é calculada fora da linha principal (`MalhaChunk.faces`, que só faz conta). O que ela precisa ler sai em dois quadros, a luz num e os blocos no outro, e o capim e os enfeites de caverna, um pouco por quadro: no celular, junto, era um tranco por pedaço. Bloco mexido refaz na hora, como antes. No pedaço que é só mar (`Mundo.so_mar`), a placa do `MarLiso` fica até a água própria dele entrar na cena.
`Objetos` guarda do que saiu da cena a vida e a hora da fruta. Quem precisa saber se tem árvore num lugar longe pergunta `Objetos.copa_em`, `Mundo.tem_coisa` ou `barra_mesmo_longe`, nunca `ocupados`.
A `Relva` cobre toda ilha que chega (`somar`), com o mesmo mato por bloco que em casa; na Leve, pedaço de mata fora de casa fica sem (`_aparece`). Em 3ª pessoa, a árvore entre a câmera e quem joga usa `Malha.material_furado()` (`ObjetoMundo.furar`): um furo pontilhado em volta dele, sem transparência. Se a câmera entrou na copa (`dentro_da_copa`), a copa sai inteira (`Malha.material_sem_copa()`). `GeometryInstance3D.transparency` não funciona no celular (OpenGL): não usar pra abrir visão. `Folhagem` (`mundo/folhagem.gd`): as cores da copa da mata e o formato oval, tirado do primeiro modelo.
`MapaDaLuz` (`mundo/mapa_da_luz.gd`, em `VisaoMundo.luz`): as texturas por coluna que os shaders leem (altura, água, cor da grama, correnteza), de 512 x 512, que dão a volta. O 512 está também nos shaders do chão, da água, da relva e da luz; tem que passar do dobro do que se monta. Dois pedaços a 512 colunas um do outro caem no mesmo lugar: manda o que foi posto por último, e quem sai (`tirar`) só apaga o que ainda é dele, porque quem pula longe monta o novo antes de soltar o velho. `MarLiso` (`mundo/mar_liso.gd`): o mar sem `Trecho`, num desenho só.

## Agua (`sistemas/agua.gd`, Node)
A regra da água, como a do Minecraft. Acorda com `bloco_mudou` e anda sozinha até assentar.
    const PASSO_S := 0.25
    const POR_QUADRO := 24                  # células, no máximo
    func montar(mundo: Mundo) -> void
    func passo() -> void                    # um passo inteiro, na hora
    func parada() -> bool                   # nada por fazer
    func encher(p: Vector3i) -> void        # vira LAGO

## Lago (`sistemas/lago.gd`, Node)
Enche o buraco fechado na ponta da calha com água. Não salva nada: o lago está na `corrente` do mundo.
    const PASSO_S := 0.5
    const MAIOR := 400                      # blocos numa camada
    func montar(mundo: Mundo, agua: Agua, construcao: Construcao, fabrica: Fabrica) -> void
    func passo() -> void
    func enchendo() -> bool
    var material: Material                  # o da água, pra desenhar o jorro
`Jorro` (`sistemas/jorro.gd`) é só o desenho do filete na ponta da calha. `Estrutura.bicas`: os lados em que a calha está despejando.

## Gerador (`mundo/gerador.gd`)
    static func gerar(semente: int) -> PackedByteArray        # a ilha de casa; índice = Mundo.indice(p)
    static func terras(semente: int) -> Array[Trecho]         # as outras, todas de uma vez (teste); jogando, é o Arquipelago
    static func objetos(semente: int, blocos: PackedByteArray) -> Array[Dictionary]  # {tipo, pos: Vector3i}
    static func rio(semente: int) -> Dictionary               # Vector2i(x, z) -> Vector2i da correnteza (ZERO = nascente)
Mesma semente = mesmo resultado. Proibido `randi()` global.
`tipo` é sempre o nome do objeto. Veio só nasce em chão de caverna; o minério de dentro da rocha já vem em `gerar`, como bloco.

## Filoes (`mundo/filoes.gd`)
    static func achar(t: Terreno) -> Dictionary   # índice -> Bloco (COBRE, ESTANHO, FERRO ou CARVAO)
Grupos de 2 a 5 blocos na parede da caverna, um terço deles escondido na rocha, em conta fixa por andar. Só troca PEDRA: o que é sólido não muda, e partida antiga abre igual.
O carvão é sorteado depois, com semente própria: mexer nele não tira nenhum metal do lugar. Dois filões à vista a até 40 passos de cada boca. O veio do chão (`veio_carvao`) também só entra onde não ia nascer mais nada.

## Terreno (`mundo/terreno.gd`)
    enum Bioma { MAR, CAMPO, MATA, SERRA, PANTANO, CANION, OUTONO }
    static func da(semente: int) -> Terreno     # guarda a última
    var topo: PackedByteArray                   # y do bloco de cima de cada coluna (x + z * 256); 0 = água
    var bioma: PackedByteArray
    var rio: Dictionary
`VisaoMundo`, `Objetos` e `Relva` têm `montar(..., tudo := true)`: com `false`, montam o que está perto e terminam aos poucos; `terminar()` faz o resto na hora.

## Cavernas (`mundo/cavernas.gd`)
Planejadas pelo `Terreno` (que rebaixa o chão nas bocas) e abertas pelo `Gerador`.
    var vazios: Dictionary        # índice do bloco -> andar (0 raso, 1 médio, 2 fundo)
    var pisos: Array[Vector3i]    # onde se pisa lá dentro
    var bocas: Array[Dictionary]  # {pos: Vector3i, rumo: Vector2 (pra dentro)}

## Ruinas (`mundo/ruinas.gd`)
Planejadas pelo `Terreno`, depois das cavernas; o `Gerador` põe os blocos e os objetos.
    var lista: Array[Dictionary]  # {tipo, pos: Vector3i (centro, onde se pisa), raio}
    var blocos: Dictionary        # índice -> Bloco
    var objetos: Array[Dictionary]
    var baus: Array[Dictionary]   # {pos, giro, tem: {id: n}}; só mundo novo recebe

## Planta (`mundo/planta.gd`; `tests/test_planta.gd` segura): o plano de uma dungeon
Só conta. Uma grade de casas de 14 × 14 blocos; a sala tem 1 casa, a central e a do chefe têm 2 de lado. No fundo (-z) o chefe, na frente (+z) a escada.
    static func gerar(qual: String, semente: int, vez := 0) -> Planta   # vez = outra planta pra mesma semente; null = a receita não tem jeito
    var salas: Array[Sala]     # {tipo, casa, lado, galho, guarda ("chave", "mestra" ou ""), desenho, giro, inimigos, bau}; 0 = CENTRO, 1 = CHEFE, 2 = ENTRADA
    var portas: Array[Vao]     # {de, ate, meio (em meias casas), lado, liga: ABERTA, CHAVE, MESTRA ou ATALHO}
    func salvar() -> Dictionary; static func ler(d) -> Planta   # inteira: mudar o gerador não muda a dungeon de quem já tem
**Dungeon nova** = uma entrada em `data/masmorras.json`: `nome`; `chaves` (as pequenas; há um galho a mais que elas); `galho` [de, até] salas; `largo` (casas); `longe` (no mínimo tantas portas da mestra ao centro); `tipos` (peso de cada tipo nas salas do meio); `guarda` (que tipos guardam cada chave); `inimigos` (por galho, os bandos que podem sair); `bau` (o que tem em cada um); `chefe` (a espécie); `altar`. `fora_do_jogo` = só pra teste. `frio` = nas salas sem `quente` esfria como na neve (`Frio.aqui`), e braseiro esquenta. `{id da dungeon}` no `como` de uma quest vira o lado em que ela está (`Berco.dizer`). `tema` = a cara dela, em `Alvenaria.TEMAS` (pedra, chão, minério na parede, escora nos vãos), e só entram as salas do mesmo `tema`; sem ele, ruína.
**Sala publicada não se edita nem se apaga:** a dungeon salva guarda o nome do desenho. Mudou, nome novo. **Sala nova** = um desenho em `data/salas.json`, 11 × 11 ou 25 × 25, com o meio de cada lado livre: `.` chão, `#` parede até o teto, `o` bloco baixo, `T` tocha (até 2), `C` onde a chave aparece, `B` baú, `A` alavanca, `i` inimigo, `L` altar, `X` chefe. Sala com `fixa` não gira. Até 4 tochas na de 25 × 25.
Da mina: `E` escora (e a viga até a outra `E` da mesma fileira), `=` trilho, `F` fim da linha, `V` vagonete parado no trilho, `v` no chão, `*` cristal, `b` tralha, `H` painel vazio, `K` vagonete que se empurra, `P` placa, `D` desvio, `Y` a alavanca do desvio mais perto, `a` lanterna de acender. Nas duas células de cada lado do meio da parede (três, na porta grande) vai a escora do vão: deixe `.`.

## PlantaDesenhada (`mundo/planta_desenhada.gd`) e ChaoDaSala (`mundo/chao_da_sala.gd`): a planta escrita à mão; `tests/test_planta_desenhada.gd` e `tests/confere_planta.gd` seguram
Pra dungeon com forma própria. A entrada em `data/masmorras.json` leva `planta` (o nome dela em `data/plantas.json`) no lugar de `chaves`, `galho`, `largo`, `longe`, `tipos` e `guarda`; o resto é igual. Tudo em blocos: x pra direita, z pra baixo na folha (a frente), y pra cima. Exemplo inteiro: a `toca`. O menor que funciona:
    "toquinha": {"escada": [3, 0, 10],
      "salas": [{"nome": "salão", "tipo": "centro", "onde": [0, 0, -14], "desenho": "gruta"}, {"nome": "ninho", "tipo": "chefe", ...}, {"nome": "entrada", "tipo": "entrada", "onde": [0, 0, 0], "desenho": "boca"}, ...],
      "portas": [{"de": "salão", "ate": "ninho", "onde": [3, 0, -16], "lado": "norte", "liga": "mestra"}, {"de": "salão", "ate": "fundo", "onde": [-2, 0, -9], "lado": "oeste", "liga": "chave", "custa": 3}]}
- **As três primeiras salas são, nesta ordem, o centro, o chefe e a entrada.** `onde` = o bloco do canto do desenho (menor x e z) no chão 0 dela. Também: `galho` (qual bando de `inimigos` sai), `guarda` ("chave", "mestra"), `inimigos` (no lugar do sorteio), `giro`. `desenho` pode ser uma lista: sai um, sorteado, e só repete depois que saíram todos.
- **O desenho,** em `data/salas.json`, com `"solta": true` e do tamanho que for: as letras de sempre e **espaço em branco = a pedra do morro**. `alto` = m do chão 0 ao teto. `chao`, opcional: as mesmas linhas com a altura de cada célula, de `0` a `9` e de `a` (10) a `z` (35). `rampa` = o teto acompanha o chão. Sobe-se um bloco por célula. `quente` = a outra pedra do tema (`quente` e `brasa`, em `Alvenaria.TEMAS`): na geleira, as salas de baixo. `@`, na entrada = onde se acorda depois de desmaiar.
- **A porta:** `onde` = o bloco do meio do vão, no chão, e `lado` = pra onde se vai de `de` pra `ate` (norte = -z). O vão tem 3 de fundo: a sala de cada lado começa a 2 blocos do meio, no mesmo chão, com 3 de largura livre (5 na mestra). `liga`: aberta, chave, mestra ou atalho (`de` = o lado de dentro). `custa` = quantas chaves pequenas a porta pede. Só pros quatro lados: porta inclinada não existe.
- **A escada** começa a 4 blocos da última linha da entrada e sobe pro sul.
- **Uma sala por cima da outra:** entre os dois ares ficam 2 blocos de pedra, pelo menos. À vista, como ponte e poço, é só deixar o ar de uma entrar no da outra: o chão da de cima continua lá, e cada ponto é da sala que tem o chão logo embaixo dele.
- **Beirada de ponte:** a letra `^` é o `Parapeito` (`mundo/parapeito.gd`, `Formas.PARAPEITO`): grade de gelo de 2 de altura, sem chão embaixo quando há ar ali. Não se pula, e se vê por ela. Vai por fora do caminho, numa célula a mais do desenho. O par que se vê de propósito se escreve na planta: `"a_vista": [["corredor", "poço"]]`.
- `Planta.gerar(id, semente, vez)`: `vez` ímpar sai espelhada. Virar pros quatro lados é com o `Lote`. Vai inteira no save.
- **Escreveu uma, confira:** `tests/confere_planta.gd` diz o que não fecha e em que bloco (porta que dá na parede, sala encostada em outra), e já roda sozinho em toda planta de `data/plantas.json`.
    static func ChaoDaSala.de(nome, giro) -> ChaoDaSala   # linhas, tam, faixas (o ar em caixas), chao(x, z) -> int (FORA = não é da sala). Não toca em nada: serve fora da linha principal
    static func Alvenaria.faixas(planta, sala) -> Array[AABB]   # o ar de verdade; `miolo` é só a caixa em volta, e na sala solta sobra pedra dentro dela
    Masmorra: meio_da_sala(k) -> Vector3   # onde se pisa mais perto do meio
              na_sala(p, folga, k) -> bool; faixas(k) -> Array   # o contorno, no mundo; `miolo(k)` é só a caixa em volta
    Planta: a_vista(sala) -> Array   # as que se veem dela sem porta no meio (ponte e poço): acordam e se acendem juntas
            grande(sala) -> bool; acorda() -> Vector3i
`Animal.curral` (`na_sala` com o número da sala) segura o bicho no contorno; `Animal.na_cerca(p, folga)` é a pergunta certa, e não `cerca.has_point`. `tests/test_planta_livre.gd` segura tudo isto, com o robô.
Planta.Sala e Planta.Vao têm `onde`, em blocos, também nas da grade.

## Raizame (`mundo/raizame.gd`), Gomo (`mundo/gomo.gd`) e Caracol (`mundo/caracol.gd`): a planta que cresce; `tests/test_raizame.gd` segura
Pra dungeon que tem forma mas não tem molde: numa ilha cheia de caverna, planta fixa de 90 m não coube em nenhuma de 12. A receita leva `cresce` no lugar de `planta`: `{centro, entrada, chefe, cofre (o grupo de cada um), cofres (quantos baús; ao menos um), galhos: [{pecas: [grupo, ...], guarda, porta, custa, tapa, numero (qual bando de inimigos)}]}`. O galho mais difícil de caber vem primeiro na lista.
Peça = um desenho solto com `peca` (o grupo) e `bocas`: `[x, z, lado]` da célula do meio de cada abertura, com 3 de largura livre e nada na frente; a primeira é por onde se entra. No centro e na entrada, `eixo` = a célula do meio do tronco. No centro, a primeira boca dá pro tronco e a segunda, pra porta grande.
    static func Raizame.achar(lote, id, semente, nota) -> Array   # [planta, lugar], ou []. O tronco fica no melhor lugar plano, e cada raiz sai dele de boca em boca, só em rocha inteira. Prefere a planta em que uma raiz passa por baixo da outra. Quem chama é o Masmorras.achar_em
O resultado é uma Planta livre como as outras, com `caracol`: a sala da entrada sobe até a rua com a mesma forma, com os degraus rodando encostados na parede e o meio aberto (no jogo não se machuca de cair). `Caracol.porta(desce)` = onde se sai em cima, contado do eixo; `rumo` = pra que lado. O chão em volta pode ser mais alto que o piso do tronco: `Masmorra.obra` tira essa terra do vão até a porta, três de largo, e dali em diante corta o morro em degraus.
`tapa`, numa porta de qualquer planta livre = o que fecha o vão além da porta ("teia"): quem tira é a dungeon.
As peças da mata saem de um roteiro (`mata/pecas.py`, nas simulações). Peça publicada não muda: nome novo.

## Alvenaria (`mundo/alvenaria.gd`), Lote (`mundo/lote.gd`), Masmorra (`sistemas/masmorra.gd`) e Masmorras (`sistemas/masmorras.gd`, em `Jogo.masmorras`); `tests/test_alvenaria.gd` e `tests/test_lote.gd` seguram
    Alvenaria.new(planta, degraus)    # blocos: célula -> Bloco e pecas: [{o_que (a letra), onde, sala}], contando do canto da casa (0, 0); y 0 = onde se pisa. Só conta
    static func miolo(planta, sala) -> AABB; static func vao(porta) -> AABB; static func pe_da_escada(planta) -> Vector3i
    Lote.new(mundo, janela: Rect2i); proibir(p); achar(planta, nota: Callable) -> Dictionary   # {canto, giro, desce} do melhor lugar, ou {}; nota recebe um desses e devolve o quanto ele serve
    Masmorras: lista; nova(id, janela, nota) -> Masmorra   # acha lugar e põe; null = não coube. É por aqui que uma dungeon entra no jogo (uns 2 s no Mac)
          func procurar(id, janela, nota) -> Array   # [planta, lugar], sem pôr nada
          func lote(janela) -> Lote     # já sem o que é de alguém: bloco mexido, construção, planta, corpo, item, barco, gente, covil e outra dungeon
          func por(planta, lugar) -> Masmorra; func em(p: Vector3i) -> Masmorra; func selado(p) -> bool
    Masmorra: planta; canto; giro; desce; pecas; caixa; no_mundo(local) -> Vector3i; daqui(p) -> Vector3i; sala_em(p: Vector3) -> int; miolo(sala) -> AABB; dela(p) -> bool; porta_de_fora() -> Vector3i
`Berco` (`sistemas/berco.gd`; `tests/test_berco.gd` segura) põe sozinho as dungeons de `QUAIS`, uma vez por partida, com a tela de montar a ilha na frente: `nota` diz quanto um lugar vale. Sem janela fica desligado (`Berco.ligado`). `Masmorras.tentou` guarda as que não couberam. `Mundo.aberta(p)`: a coluna em que a escada abriu o chão, onde nada do mapa nasce. A torre da entrada é a `EntradaDaMina`; a boca de gelo da geleira, a `EntradaDaGeleira` (`tests/test_entrada_da_geleira.gd` segura).
**Nascer em outra ilha** é dado: em `data/masmorras.json`, `nasce`: `{ilha (o id em Ilhas), alvo ("terreiro da mata", "terreiro do campo" ou "pico"), raio (até quantos m do alvo se procura), bioma (da porta), degraus [de, até] (que a escada tem sem perder ponto), basta (a nota com que já serve: -40 = até 40 m do alvo)}`. `tests/test_nasce_na_ilha.gd` segura.
    Berco.pedido(info) -> Dictionary            # na linha principal: o que é de alguém lá, e quais faltam
    Berco.construir(ilha, pedido) -> void       # fora dela, com a ilha ainda fora do mundo: acha o lugar e põe a pedra direto no Trecho. Fica em Ilha.dungeons, e o Masmorras.somar recebe
O lugar se procura uns segundos depois de abrir a partida, em segundo plano (`Arquipelago._reconhecer`), e vai pro save: quando alguém chega de barco só falta a pedra. **O que tem dentro entra aos poucos** (`tests/test_dungeon_aos_poucos.gd` segura): `Masmorras.somar` deixa cada uma com os passos do `Recheio.passos` por fazer, e o `_process` faz `POR_QUADRO_MS` por quadro; até lá, `Masmorra.montando()` é true e a `SalasVivas` não anda. `Arquipelago.garantir(id)` acaba as daquela ilha na hora. Móvel novo que custe conta grande faz a conta no `Berco.construir`, como `Copa.adiantar()`; malha, só na linha principal. Ilha que já estava lá ao abrir, porque alguém tem coisa nela, ganha a dungeon atrás da tela de carregar. `Lote` olha o `Mundo` ou uma `TerraDeIlha` (`mundo/terra_de_ilha.gd`), que responde igual sem tocar no jogo. Quem roda lá não lê `Jogo`, `Mundo` nem cena.
Só entra em rocha inteira: nunca corta caverna, nem fica a menos de `Lote.FOLGA` do que é de alguém. A pedra dela entra por `Mundo.assentar(novos)`, que troca **como a ilha nasceu**: não vai pras `diferencas`, e o que alguém mudou continua por cima. No save, em `masmorras`, vão a planta inteira e o lugar, contado de `Mundo.MEIO`; quem põe de volta é `preparar`, antes de o mundo abrir. Sem nenhuma dungeon, o save sai igual ao de antes. Numa ilha que ainda não foi levantada, ela espera a ilha chegar.

## Ravina (`mundo/ravina.gd`) e Ravinas (`sistemas/ravinas.gd`, em `Jogo.ravinas`); `tests/test_ravina.gd`, `test_ravina_na_ilha.gd` e `test_ravina_nova.gd` seguram
`Ravina` é o plano de um rasgo a céu aberto: só conta, e o mesmo plano na mesma terra dá sempre os mesmos blocos. Mudou a conta, suba `FORMA` e deixe a antiga valendo: o save guarda o plano, e não os blocos.
    daqui(x, z) -> Vector2                  # (ao longo, de lado) contando do meio dela; coluna(u, v) faz a volta
    trilha_em(u) -> int; trilha_de_lado(u) -> float   # onde se pisa na trilha que desce encostada na parede
    obra(terra) -> {blocos, abertas: coluna -> y do chão mais fundo, objetos}   # terra = o Mundo ou a TerraDeIlha
    da_pra_subir(terra) -> bool             # do fundo se volta a pé por dentro dela: lugar em que não dá não serve
`Ravinas` põe uma na Terra Grande, uma vez por partida, na nova e na antiga, e uma menor na ilha de casa, só em mundo novo. Segue o caminho das dungeons (`preparar`, `pedido`, `construir`, `marcar`, `somar`, `nascer`) e sempre procura depois delas. `lista` são todas; `feitas`, as que já estão no mundo.
`SalasDaRavina` (`mundo/salas_da_ravina.gd`, tudo estático; `tests/test_salas_da_ravina.gd` segura): acampamento, geodo, lago e a sala atrás da parede que sopra. `Ravina.salas` guarda as que couberam, `[qual, u, lado]`, escolhidas uma vez (`escolher`) e gravadas com ela; `vazio(r, sala)` dá as células de ar de cada uma, e `agua(r, sala)`, as do lago. Sala nova: uma linha em `LUGARES`, a forma em `vazio` e o recheio em `abrir`. A busca experimenta lugares até caberem todas; ravina gravada antes de elas existirem ganha as dela em `Ravinas.completar`, se ninguém mexeu por perto.
`Ravina.obra` devolve também `enfeites` (vão pro `Grutas.juntar`), `luzes`, `baus` (entram uma vez, quando alguém chega a `Ravinas.BAU_A` m), `lago` (`LagoDaRavina`, que desenha a água e os peixes) e `sopro` (`ParedeQueSopra`).
`VerdeDaRavina` (`mundo/verde_da_ravina.gd`; `tests/test_verde_da_ravina.gd` segura): cipó, raiz, musgo e samambaia, só enfeite, numa malha por pedaço; some o que perde o apoio. O musgo é um quadro liso pintado pelo `musgo.gdshaderinc`, em pontinhos de 1/16 m e na cor da grama do lugar. `BicaDaRavina` (`sistemas/bica_da_ravina.gd`): o fio d'água, só desenho, com o material da água, ou com o `bica_leve.gdshader` na pintura de celular; para no primeiro bloco do caminho.
`Ravinas.mais_perto(p)`, `onde_fica()` ("na sua ilha, pro norte", o `{ravina}` das quests) e `o_que_viu(p)` são pra quest, dica e quem quiser pôr bicho lá.
`Mundo.abrir_rasgo(colunas)`: a luz do dia desce até o fundo nelas, mesmo com ponte ou saliência em cima, e nada do mapa nasce ali. `Objetos.juntar(lista)` põe o que nasce lá embaixo. `Mundo.no_rasgo(x, z)`: a coluna é de ravina? O `Clima` usa isso: lá dentro a neblina do bioma dá lugar à `Clima.NO_RASGO`.

## SalasVivas (`sistemas/salas_vivas.gd`, em `Masmorra.vivas`), EstadoDaMasmorra (`sistemas/estado_da_masmorra.gd`, em `Masmorra.estado`), MovelDeMasmorra e PortaDeMasmorra; `tests/test_salas_vivas.gd` segura, com o robô de `tests/robo_de_dungeon.gd`
`Saque` (`sistemas/saque.gd`; `tests/test_saque.gd` segura) diz o que sai de cada baú: as tabelas estão em `data/saque.json`, por dungeon e raridade, `[item, de, até, peso]`, e em `data/masmorras.json` cada baú tem `certo`, `comum`, `raro` (vezes; a parte quebrada é chance) e `unico` (chance). O do chefe leva `unico: 1`. Lista fixa de itens continua valendo. `raridade` em `itens.json` dá a cor do nome (`Saque.cor`).
Sem ninguém dentro nem embaixo da terra ali do lado, `Recheio.desenhar` esconde tudo menos a torre, o chão de fora e a sala da entrada: móvel novo entra nessa conta sozinho, desde que seja filho de `SalasVivas`, e por isso ninguém mais mexe no `visible` dele.
`Recheio` (`sistemas/recheio.gd`) põe as portas e um móvel por letra do desenho; `Moradores` (`sistemas/moradores.gd`) diz quem mora em cada sala, e faz nascer e sumir.
`EstadoDaMasmorra` é só a conta, e é o que vai no save: `vistas`, `feitas`, `pegos`, `abertas`, `ligadas`, `vitorias`.
    func chaves() -> int; func tem_mestra() -> bool     # as que estão com a pessoa: valem só nesta dungeon e não vão pra mochila
    func aberta(porta) -> bool; func motivo(porta, sala) -> String; func abrir(porta, sala) -> String   # "" = abriu; sala = de que lado se mexe nela
Sala **feita**: os inimigos caíram, ou todas as alavancas estão ligadas. É aí que a chave dela aparece (pega-se passando). Tipo que está em `SalasVivas.TRANCAM` desce a `grade` em todos os vãos enquanto há gente dentro e bicho vivo; vencida, nunca mais tranca. Quem desmaia lá dentro deixa a sala como estava.
Derrubados de fora, pela porta, valem do mesmo jeito. Os inimigos nascem quando alguém chega na sala do lado, um por `i` do desenho, e somem duas salas depois. `Animal.cerca: AABB` prende qualquer bicho dentro da sala dele, também empurrado; quem tem `cerca` não é da `Fauna`.
`PortaDeMasmorra`: `fechada()`, `presa` (a grade), `prender(sim) -> bool` (false = tem alguém embaixo, nem que seja o ombro: `CorpoVoxel.ocupa`). `MovelDeMasmorra.MOVEIS`: alavanca, arca, chave, mestra, braseiro. Nada disso é `Construcao`. O desenho é da `Ferragem` (`mundo/ferragem.gd`). A luz do braseiro só acende na sala em que se está e nas do lado que não estão atrás de porta trancada, sem sombra.

`trancam`, em `data/masmorras.json` = os tipos de sala que descem a grade na briga (sem ele, `TRANCAM`). `a_vista(k)`: sala de passagem sem ninguém que guarda chave mostra ela desde o começo. `inimigos` numa sala da planta vale pra qualquer tipo.

Enigma novo = um `MovelDeMasmorra` que chama `SalasVivas.fazer(sala)` quando se resolve, uma linha em `Recheio.DE_LETRA` e outra em `Recheio._novo`. `Trilhos` (`mundo/trilhos.gd`) desenha a linha de uma sala e diz o `caminho` do carrinho; `Vagonete` corre ele e volta sozinho se não parou na placa, e não passa por cima de ninguém; `ChaveDoTrilho` vira o desvio, que nasce sempre pro lado errado; `LanternaApagada` dura `DURA_S`. Sala da entrada com placa fica de grade fechada até a placa afundar (`Recheio.fecha`).
`tests/test_mina.gd` segura, com o mesmo robô, que resolve por tentativa.

## A geleira por dentro: RecheioDaGeleira, GeloDoVao, Ventania, LagoQueCongela (`sistemas/`) e ChamaViva (`jogador/chama_viva.gd`, em `Jogador.chama`); `tests/test_fogo_de_dragao.gd` segura
    ChamaViva: pegar(); apagar(); acesa() -> bool; resta   # o fogo que se leva de um braseiro da geleira, por `DURA_S`
Enquanto dura, `Jogador.segunda()` devolve `ChamaViva.ITEM`: a chama e a luz aparecem como se fosse um item, em toda visão, e o escudo sai da mão. Na mochila não muda nada: quem quer saber o que está guardado lê `inventario.no(Inventario.SEGUNDA)`.
- `GeloDoVao`: em toda porta com `tapa: "gelo"`. Derrete quando alguém chega a `PERTO` com o fogo. Fica em `estado.ligadas`, e devolve as células à grade como a `TeiaDoVao`.
- `Ventania` (letra `r`, a fresta, encostada na parede; `tests/test_ventania.gd` segura): a onda corre pela distância a pé até a fresta, célula a célula, e apaga o fogo de quem pega. `abrigado(onde)`: há bloco até `ABRIGO` contra o vento, na altura do peito. Pilar é `#`.
- `LagoQueCongela` (`tests/test_lago_que_congela.gd` segura): `m` a alavanca de cá, `M` a de lá, `x` onde o gelo sobe, `w` água. A `Alvenaria` enche `w` e `x` de água até 2 do fundo da sala. **Água de dungeon não se desenha sozinha** (a `MalhaAgua` só cobre o nível do mar e as correntes): a sala desenha a dela, opaca.
- `FarolDaGeleira` (`l`), `EspelhoDeGelo` (`e`) e `GeloDaChave` (`t`), com `tests/test_espelhos.gd`: `caminho()` diz por onde a luz passa e se `chega`; `reflete(d)` dobra, ou devolve ZERO nas costas. O farol olha pro espelho mais perto alinhado com ele. Os pontos dos dois traçados estão no planta.py.

## A árvore oca por dentro: RecheioDaMata, TeiaDoVao, CogumeloDaOrdem, PonteDeCasulo, NoDoFio, FioQueSobe e EntradaDaArvore (`sistemas/`); `tests/test_arvore_oca.gd` segura, com o mesmo robô
Letras da mata: `T` cogumelo que ilumina, `g` cogumelo do enigma, `j` casulo pendurado (no fundo do buraco), `n` o nó que o prende, na beira de cá, `s` o fio que sobe (um no salão, outro na sala da mestra).
- `TeiaDoVao`: em toda porta com `tapa: "teia"`. Lâmina em três golpes, tocha de uma vez (e o fogo corre pra teia do lado), o resto em seis. Fica em `estado.ligadas`. **Móvel que tapa um vão divide as células com a grade:** quando ele some, chame `fincar` na `PortaDeMasmorra`, senão a sala não tranca mais.
- `CogumeloDaOrdem`: piscam numa ordem que sai da ilha e da sala; o de `numero` 0 conta. `ordem()`, `tocaram(qual)`.
- `PonteDeCasulo`: `soltar(com_fogo)`. Caída, ocupa as cinco células do vão. Flecha no casulo também solta.
- `FioQueSobe`: `vale()`; em cima só depois que alguém subiu.
- `MovelDeMasmorra.flechado(id) -> bool`: uma flecha bateu nele. true = ele cuida dela, e ela não finca.
- `ForroDaSala`: a raiz da parede, uma malha por sala, feita fora da linha principal quando alguém chega perto. `EntradaDaArvore`: a árvore de cima, que barra o corpo. `Masmorra.obra` diz as colunas em que nada do mapa nasce (`limpas`).
**Forma em curva:** `Torno` (`mundo/torno.gd`, estático): `tubo(molde, pontos, raios, lados, cores, torce)`, `roda(molde, perfil, lados, cores, onde, amassa)`, `curva`, `barriga`, `fio`. Faces retas, um tom por face. Os desenhos da mata estão em `Mata` e `Copa` (`mundo/`).

## Selo (`sistemas/selo.gd`) e PontoFraco (`sistemas/ponto_fraco.gd`, em `Animal.ponto`); `tests/test_selo.gd`, `tests/test_ponto_fraco.gd` e `tests/test_dungeon_no_jogo.gd` seguram
`Mundo.selado(p)`: ninguém quebra, põe nem molha ali. Vale pra tudo que é da dungeon (`Masmorra.dela`: salas, escada e casca) até o chefe **dela** cair; depois, só pra sala do chefe, pra sempre. Já perguntam: `Acoes` (golpe, fila e sombra, por `cabe`), `Construcao._celula_livre`, `Encaixe.problema`, `Pomar.pode_plantar`, `Agua.entra`, `Fauna.lugar`. **Jeito novo de mudar o mundo pergunta também.** Quem recusa devolve `Selo.negar(mundo, p, face)`, que acende a runa, toca e diz por quê.
O chefe de dungeon é a espécie `chefe_<id da dungeon>`: a linha do bicho `de`, com o que está em `chefe`, em `data/masmorras.json`, por cima (`Animal.linha(especie)`). Campos: `de`, `chefe` (o nome), `vida`, `sequencia`, `golpes` e `furia` (só o que muda; `furia.sequencia` é a ordem da segunda fase) e
    ponto: {parte, onde [x, y, z] (m, do pé), raio, dura (s), depois_de ([] = qualquer golpe, ou os `jeito`), furia (por quanto `dura` se multiplica na segunda fase), cor}
O olho abre quando o golpe acaba (`BATE` -> `DESCANSA`), e o bicho fica parado enquanto ele está aberto. Fechado, `Animal.resvala(de)` devolve true, faz a faísca e o som, e **nada tira vida**: quem mostra número de dano (`acertou`) pergunta antes. A `BarraDeLuta` mostra o olho e acende quando ele abre. Bicho comum tem `ponto` null. `ponto.batida` multiplica `dura` quando o golpe acabou em pedra (`bateu` no bicho); `ponto.forma` = "lanterna" troca o desenho (`PontoDeLanterna`), e `ponto.aviso`, a fala.
`SalasVivas._vencer`: a vitória. Na primeira, o selo cai à vista, as portas se destrancam e o baú do chefe (`bau_do_chefe`, no `B` da arena) aparece.

## AltarDoChefe (`sistemas/altar_do_chefe.gd`, em `SalasVivas.altar`); `tests/test_altar.gd` segura
Dorme até a primeira vitória. Depois aceita o `invocador` e chama o chefe de novo. Em `data/masmorras.json`, `altar`: `{invocador (id do item), dias (de espera, contados da última vitória), raro ({id: n}), chance (na primeira vitória), sobe (quanto a chance ganha a cada vitória sem ele)}`.
    EstadoDaMasmorra: chamado; pronto_em (Jogo.tempo); falta() -> float; motivo_do_altar(mochila) -> String; cai_o_raro(vitoria, semente) -> bool
`bandos` ({peça: [bando, ...]}) diz quem mora em cada peça da planta livre, no lugar de `inimigos`; `do_teto` ([espécie]) faz uma sim, outra não, esperar pendurada. Porta com `custa` maior que 1 tem um fecho por chave, que acende (`PortaDeMasmorra.fechos_acesos()`).
`voltam_em` (dias) e `de_volta` ({id: n}), na dungeon: quando os inimigos das salas de luta voltam (`Moradores.voltaram`), e o que o bando que voltou deixa. A hora está em `EstadoDaMasmorra.limpas`; sala em que se construiu não os recebe, e a grade não desce pra eles.
O que o chefe solta toda vez (`chefe.solta`) paga o invocador seguinte; o raro dá pra uma peça inteira: na geleira, 5 escamas, as três peças da armadura.
A sorte do raro sai da ilha e do número da vitória: salvar e abrir não muda. Quem desmaia na revanche perde o invocador, e a espera não recomeça. Salvo no meio, o chefe volta inteiro e o invocador continua gasto.

## PlantaNaTela (`ui/planta_na_tela.gd`) e ChavesNaTela (`ui/chaves_na_tela.gd`); `tests/test_planta_na_tela.gd` segura
    static func PlantaNaTela.de(quem: Jogador) -> Masmorra   # a dungeon em que a pessoa está, contando os vãos e a escada; null = lá fora
Dentro dela, o `Minimapa` troca a folha pela planta: as salas em `estado.vistas`, com porta, grade, chave à vista, baú por abrir, chefe e altar pronto. As chaves ficam do lado da vida, e somem na rua.

`Masmorras.no_fundo()` = todo mundo está nas salas de baixo de uma dungeon `livre` (a árvore, a geleira) inteira: a `Principal` esconde `objetos`, `relva`, o horizonte e o que flutua no ar (`Clima`), que têm rocha no meio. O chão de cima nunca se esconde, porque o teto das salas é da mesma malha e segura a sombra do sol. `Masmorra.furada()` = depois da vitória, alguém abriu buraco na casca: aí se desenha tudo.

Em 3ª pessoa, com a lente a menos de `Jogador.COLADA` do corpo, o boneco some da câmera e continua fazendo a sombra do sol (`Boneco.so_sombra`), com tudo que carrega, e nenhuma na luz da tocha; só volta depois de `Jogador.DESCOLADA`, pra não piscar. `tests/test_camera.gd` segura.

Enfeite de parede que sai pra dentro da sala (raiz, moldura, cabo) usa `Molde.malha_que_some()` no lugar de `malha()`: em 3ª pessoa, o que fica entre a lente e quem joga não se desenha. O `CameraRig` diz ao material a que distância ela está (`Malha.material_que_some()`), e a conta é por triângulo, no vértice.

Quem desmaia dentro de uma dungeon acorda na sala da entrada (`Masmorras.onde_acordar`), e não na cama.

## Malha (`mundo/malha.gd`) e Modelos (`mundo/modelos.gd`); `tests/test_modelo_num_so.gd` segura
    static func num_so(fosca: Malha, polida: Malha, acesa: Malha) -> ArrayMesh   # o fosco e o polido numa superfície; o que acende noutra
    static func brilha(cor: Color) -> bool
O polido é marcado na transparência da cor de cada ponto (0), e o `modelo.gdshader` lê. Na Leve o brilho não existe. Separar os dois por superfície ou por material não funciona mais: pergunte `brilha`. É zero de verdade: a peça feita com a cor do chão (a janela na mão) traz ali o número da camada, e não brilha.

## MalhaChunk (`mundo/malha_chunk.gd`)
    static func construir(mundo: Mundo, c: Vector3i, tetos := PackedByteArray(), funda: Malha = null) -> ArrayMesh   # só faces expostas; null se vazio
    static func janela(mundo: Mundo, c: Vector3i) -> PackedByteArray   # os blocos do pedaço e uma coluna em volta: 18 x 18 x 64
    static func faces(blocos: PackedByteArray, c: Vector3i, tetos: PackedByteArray, funda: Malha, capas := PackedByteArray()) -> Malha   # só conta: roda em outra linha
Com `tetos` (o topo mais baixo em volta de cada coluna da janela, 18 x 18, `MapaDaLuz.tetos_de`), as faces sem luz do dia vão pra `funda`, e não pra malha devolvida.
    const ABERTO := 64   # a transparência da cor leva o número do bloco, mais isto se não há bloco em cima; o mesmo número está nos dois shaders do chão
Bloco de minério é desenhado como `PEDRA`, e o número dele só aparece nos cristais que saem da face.

`Cobertura` (`mundo/cobertura.gd`; `tests/test_cobertura.gd` segura): a neve e a grama por cima da pedra da serra, só no desenho. `Cobertura.da(mundo, c)` diz por coluna em que y o topo nasceu, e 0 onde alguém mexeu (ali a pedra fica limpa); é o `capas` de `faces`, e vem vazia onde não tem serra. No andar em que o `Gerador` sorteia, a pedra usa a pele do vizinho; nas manchas, o canto do quadro leva `Cobertura.CANTO` (128) somado ao código, e o alfa da camada da pedra em `chao_leve.png` diz a ordem em que os pixels se cobrem. Quem lê o código do vértice usa `& ABERTO`, nunca `>= ABERTO`.
**Duas tintas** (`tests/test_chao_liso.gd` segura): `MalhaChunk.material_chao()` é a completa, `material_chao(false)` a lisa, e quem escolhe por pedaço é o `tem_raro`: neve, gelo, brasa, terra vermelha (`RAROS`, e as formas feitas deles) ou serra pedem a completa. No celular as duas saem do `chao_leve.gdshaderinc`, com e sem `RARO`; no PC são o mesmo `chao.gdshader`. O que se manda pro chão vai pra `tintas_do_chao()`. Bloco novo que brilha sozinho ou muda de cor com o lugar entra em `RAROS`, e a conta dele dentro do `#ifdef`: solta, ela volta a custar em toda grama e caverna do jogo.

## Cristais (`mundo/cristais.gd`)
    static func tem(id: int) -> bool   # este bloco solta cristal da face?
    static func por(malha: Malha, blocos: PackedByteArray, i: int, p: Vector3i, k: int, id: int, qual := "") -> void   # os da face k do bloco p, índice i da janela; roda em outra linha
    static func rachadura(mundo: Mundo, p: Vector3i) -> Malha   # o risco que dá a volta em cada cristal deste bloco; a `Rachadura` mostra aos poucos
Metal novo = uma linha em `JEITOS` (cores, forma e tamanho das peças). Cada arranjo tem uma `fenda` escura rente à face, e as peças nascem ao longo dela. Os arranjos se fazem uma vez, ao carregar; o pedaço só copia. A raiz fica dentro da pedra, e a ponta a até `ALTO` da face, menos quem encosta em bloco do lado.

## Esqueleto (`mundo/esqueleto.gd`, RefCounted): bicho de pele inteira; `tests/test_esqueleto.gd` segura
Uma malha só, que os ossos dobram no shader (`ossos.gdshaderinc`, no `modelo_vivo` e no `modelo_vivo_leve`): um desenho por bicho. Não usa o `Skeleton3D` do Godot pra desenhar, que no OpenGL custa várias vezes mais. O modelo é um GLB com esqueleto comum, até 64 ossos, o pai antes do filho, e em repouso nenhum osso tem giro. Bicho novo que não é de quatro patas: `referencia/modelos/pele_de_tubos.py` tem a malha, os pesos e o GLB prontos (`Pele`: osso, tubo, rede, calota, tufo, grava); exemplo, `aranha_rainha.py`. O `dragao.py` é de antes dele. **Sem a normal:** o GLB sai sem ela e com `ensure_tangents`, `generate_lods` e `create_shadow_meshes` desligados no `.import`; o jogo conta a de cada face ao ler (0,5 ms no Mac pro dragão), e cada face tem que ter três pontos só dela.
    Esqueleto.new(nome, em)                                   # pele: MeshInstance3D, já dentro de `em`
    girar(osso, Quaternion); girar_em(osso, Vector3); deslocar(osso, Vector3); escalar(osso, Vector3)   # contado da pose em que ele foi feito
    agora(osso) -> Transform3D; casa(osso) -> Vector3          # onde está, e onde nasce, contado do pé do bicho. Vale também fora da cena
    por_o_pe(cima, baixo, ponta, alvo, dobra, pisa)            # perna de dois ossos: a ponta vai no alvo, e o meio dobra pra `dobra`
    prender(osso) -> Node3D; pintar(campo, valor); vestir()    # vestir manda tudo pra pele: uma vez por quadro, no fim
    vestir_pronto(ossos: Array[Transform3D])                   # no lugar do vestir, pra quem já calculou cada osso contado do pé do bicho, na ordem de nomes(). `agora` e `prender` seguem o que veio; girar, virar e por_o_pe só voltam a valer com o vestir()
    encostar(de, dir) -> Array                                 # onde uma reta bate na pele dobrada: [osso, ponto], contados do pé, ou []. Pra uma flecha, não pra todo quadro
    nomes(); pais(); casas()                                   # os ossos do modelo, na mesma ordem
    Esqueleto.Corrente.new(gomos, da_raiz, da_ponta)           # passar(alvo, arrasto, firme, dt); x = o giro de cada gomo: rabo e pescoço que atrasam
O que acende sozinho está no modelo: `UV.x` = quanto brilha (passando de 1 faz halo; na pintura do celular, que não tem halo, para em 1); `UV.y` = altura no caminho do fogo, com `fogo` e `brasa` no material. Cada bicho tem a sua cópia de `Malha.material_vivo()`. No OpenGL do Godot, atributo CUSTOM de um byte só entrega o primeiro número: aqui vai em ponto flutuante.

## MalhaAgua (`mundo/malha_agua.gd`)
    static func construir(mundo: Mundo, c: Vector3i, tetos := PackedByteArray(), funda: Malha = null) -> ArrayMesh   # null se não tem
    static func canto(mundo: Mundo, x: int, y: int, z: int) -> float   # altura da água no canto (x, z) da camada y, 0 a 1
`tetos` e `funda` como na MalhaChunk. A cor do vértice é recado pro shader: `rg` = pra onde corre, `b` = quanto a onda mexe nele, `a` = 1 fonte, 0,5 corrente na altura do rio, 0 corrente mais embaixo.
A cor da água sai do bioma (`tintas`, a mesma textura da grama): turquesa no raso, azul ao largo e, no pântano, água de brejo sem espuma. Bioma novo de cor quente: conferir em `tests/test_beira_da_agua.gd` se não virou brejo.

## CorpoVoxel (`jogador/corpo_voxel.gd`, extends Node3D)
    var largura := 0.6
    var altura := 1.8
    var no_chao: bool
    func mover(desejo: Vector3, dt: float) -> void
    func encosta(dir: Vector3) -> bool   # tem parede encostada, pra este lado?
    func pular() -> void     # no chão, pula (`pulo` m/s); na água, nada pra cima; no ar, nada
    func na_agua() -> bool   # funda o bastante pra nadar
    const CORRENTEZA := 1.3   # m/s que a corrente empurra
Colisão AABB contra a grade, eixo por eixo; sobe 1 bloco sozinho, e de meio em meio no que não enche a célula (§Formas); gravidade; se nascer ou cair encostado em parede, é empurrado pra fora (nunca fica preso). Jogador e animais usam isto. Sem CharacterBody3D.

## CameraRig (`jogador/camera_rig.gd`)
    enum Modo { PRIMEIRA, TERCEIRA }           # V alterna as duas; o cursor só se solta com o jogo pausado
    func girar(delta: Vector2) -> void
    func aproximar(passos: int) -> void        # 3ª pessoa 3..12 m
    func alternar() -> void
    func direcao(entrada: Vector2) -> Vector3  # WASD relativo à câmera; (0,-1) = frente

## Mira (`jogador/mira.gd`)
    func raio(origem: Vector3, dir: Vector3, alcance: float, no_desenho := false) -> Dictionary
    # {} ou {bloco: Vector3i, normal: Vector3i, objeto: ObjetoMundo|null}; DDA na grade + objetos. Forma traz também `caixa: AABB`
    # no_desenho: pra o que voa. Árvore, pedra e construção contam pelo que se vê (`Encosto`), e não pela caixa; vem com `longe` (m) e `mexe` (a peça gira)
Quem colhe, bate e encosta usa a caixa, que tem folga. `Encosto` (`jogador/encosto.gd`): na árvore só a madeira segura, achada pelo começo do nome das peças do GLB (`MADEIRA`), e pela folha se passa, menos no meio da copa. Peça da casa e `MovelDeMasmorra` seguem como eram. Árvore nova: as peças do tronco e dos galhos têm que começar com um desses nomes.
Peça da casa conta por célula, como bloco: vem com `objeto` e com `normal`. Os outros objetos vêm com `normal` ZERO.
`Jogador.alvo` tem o mesmo formato e ganha `bicho: Animal` quando há um na frente e ao alcance.

## Animal (`sistemas/animal.gd`) e Fauna (`sistemas/fauna.gd`)
    func apanhar(dano: float, de: Vector3, forca := 1.0, rende := true) -> void   # é jogado pra longe de `de`; forca > 1 no golpe forte; rende = false: morto por outro bicho, não solta nada
    func caixa() -> AABB
    Fauna: func criar(especie: String, onde: Vector3) -> Animal   # e a lista `bichos`
Bicho não fica dentro de bicho (`Animal.ESPACO`). Carne crua no chão some em 5 minutos (`Drop.ESTRAGA`); o resto fica.
Bicho novo = uma linha em `Animal.ESPECIES`, e o corpo: o de quatro patas é um `Quadrupede`, o de duas pernas é um `Bipede`; outro tem classe própria, que monta o modelo e a pose.

### Quadrupede (`sistemas/quadrupede.gd`, RefCounted): o bicho de quatro patas de pele inteira; `tests/test_quadrupede.gd` segura
Quem está em `Animal.VIVOS` é de pele inteira (§Esqueleto), com o corpo que `Animal._corpo_de(qual)` devolve, em `Animal._vivo` (null em quem é de peças). Só desenho: caixa, golpe e tempo continuam no `Animal` e no `Ataque`.
    func posar(jeito: String, ataque: Ataque, raiva: float, dt: float)            # escolhe a pose: `_nome(raiva)`, ou no golpe `_jeito(fase, p)`; sem nada, `_calmo()`
    func passar(dt, onde: Transform3D, vel: Vector3, chao: Callable)              # o andar, a espinha, a cabeça e o rabo; chao(x, z, y) -> a altura do chão ali
    func plantar(onde, chao)                                                      # já de pé no lugar, sem andar até lá
    func derrubar(lado: float)                                                    # as pernas cedem e ele tomba
    func prender(junta: String) -> Node3D; func onde_crava(de, dir) -> Array      # [o que seguir, ponto], contados do pé dele
    var andar: Dictionary; var troca: Array                                       # o jeito de cada passo, e em que m/s troca de um pro outro
Bicho novo da família = um GLB com as mesmas juntas (gerador com `referencia/modelos/pele.py`; o lobo é o exemplo), uma classe que estende `Quadrupede` com `modelo()` e as poses, e o nome dela em `VIVOS` e em `_corpo_de`. As medidas saem dos ossos. Pose escreve em `alvo`; os canais estão em `CALMO`.
Calmo e em `Estado.PASTA`, a pose é `_pasta`, em quem tem. `maos` põe as patas da frente no peito (o coelho sentado), e `salta`, no `andar`, tira o corpo do chão quando nenhuma pata está nele.
A pata no chão fica presa num ponto do mundo. A pose é feita todo quadro até `POSE_PERTO` m da câmera, um em cada dois até `POSE_LONGE`, daí um em cada três, e nunca fora da vista. Quem está `quieto()` já poupa a partir de `POSE_CALMO`.

### CorpoVivo (`sistemas/corpo_vivo.gd`, RefCounted) e Bipede (`sistemas/bipede.gd`): quem anda com os próprios pés; `tests/test_bipede.gd` segura
`CorpoVivo` é o que o `Quadrupede` e o `Bipede` têm em comum: o pé preso no mundo, o tempo dos passos, a perna que dobra, e `posar`, `passar`, `plantar`, `derrubar`, `prender` e `onde_crava`, como acima. É o tipo de `Animal._vivo`. Quem estende com `_init` próprio chama `super()` antes de mexer no `andar`.
`Bipede`: juntas `quadril`, `cintura`, `peito`, `pescoco`, `cabeca`, e por lado `braco_`, `ante_`, `mao_`, `coxa_`, `canela_`, `pe_`, `dedos_`; `barriga`, `mandibula`, `olhos` e `testa`, se tiver. `_d` é a direita dele, -X. Pose escreve em `alvo`; os canais, cada um um Vector3, estão em `CALMO`.
    var pula: float                               # m do chão com os dois pés, dito pela pose a cada quadro
    var toques: int                               # quantas vezes um pé bateu no chão, andando: é daí o barulho do passo dos pesados
    CorpoVivo: var estica: float; var tonto: bool # quanto a perna presa passa do tamanho antes de soltar; apararam o golpe dele
    "pega" + "alvo_d"/"alvo_e"                    # leva a mão a um ponto da cabeça (ou da junta em `pega_em`), e o cotovelo se acerta; pega.z = a esquerda segura a arma também, em `segura`
    func _arma(); func _na_arma(); func _enfeites()   # quem estende: a arma na mão direita, onde ela está, e orelha, cabelo, chapéu
Preso na teia (`Animal.enrolado`), a pose é `_enrolado(raiva)`, em quem tem; sem ela, a de quem está à toa.
Bicho de tamanho variado: `Animal.no_mundo()` leva do desenho dele pro mundo, com a escala do modelo.
    var casa: Vector3; var quintal: float                         # onde mora e até quantos metros passeia; INF = anda por aí

### Raros (`sistemas/raros.gd`, tudo estático; `tests/test_raros.gd` segura)
O que o bicho solta de vez em quando: `"raros": {"item": chance}` na linha dele em `ESPECIES`, com a chance de 0 a 1. Bicho ou item novo = uma linha, e nada mais: o aviso, o som, o brilho no chão e a porcentagem no Diário saem dali.
    static func sortear(especie: String, sorte: RandomNumberGenerator, vezes := 1.0, certo := false) -> Array[StringName]   # cada item é um sorteio à parte; vezes = quem tem mais sorte (`Raros.vezes(jogador)`: o pé de coelho); certo = sai pelo menos um
    static func soltar(a: Animal) -> void                                          # quem chama é `Animal.apanhar`, só no que a pessoa derrubou
`Drop.realcar(raridade)` põe o facho da cor de `Saque.COR` no item caído, e vai no save. A cor é a `raridade` do item em data/itens.json, ou a de raro. `Eventos.fez` conta `raro:<bicho>:<item>`.
`Dourado` (`sistemas/dourado.gd`, em `Animal.dourado`; `tests/test_dourado.gd` segura): um em cada `UM_EM`. Quem faz nascer bicho no mundo passa ele por `Fauna.talvez_dourado(a)`. `Animal.dourar()` troca as cores da malha, seja de peças ou de pele inteira; chefe e quem não tem raro não douram.
`CadernoDeBichos` (`ui/caderno_de_bichos.gd`, no Diário; `tests/test_caderno.gd` segura) mostra todo bicho que tem `raros`: precisa do ícone `ui_<bicho>.png` (`tools/icones_da_arvore.gd`), e do campo `nome` em `ESPECIES` quando o da tela não é o próprio id.

O lobo não caça outro bicho: só briga com gente. Lobo mora: de dia, em matilha, onde `Fauna.terra_de_lobo(p)` (mata e serra); de noite, em todo lugar. Nasce a 26 m ou mais. Vivos ao mesmo tempo: até 10 bichos e 6 lobos (3 de dia).
    var jeito: String                                             # o que faz calmo e a pose disso: `fareja`, `deita`, `uiva` ou ""
    Fauna: func a_vista(p: Vector3) -> bool                       # alguém está olhando pra lá
    Fauna: func lugar(centro, de, ate, longe_do_fogo, longe_das_pessoas, morro, serve) -> Variant   # chão livre, fora da vista e nunca em cima de obra, ou null
Nenhum bicho nasce onde `a_vista`.

## Atencao (`sistemas/atencao.gd`, RefCounted), em `Animal.atencao` (null em quem só foge)
O que o bicho sabe de gente. Só vê e ouve; nunca adivinha.
    enum Fase { CALMO, DESCONFIA, ENCARA, BRAVO, PROCURA }
    var raiva: float                            # 0 a 1, encarando: quanto do pavio já queimou
    var ultimo: Vector3                         # onde viu ou ouviu gente por último
    func passo(dt: float) -> Variant            # a velocidade dele, ou null: está calmo, cuide da vida
    func encarar(); func enfurecer(); func desistir()   # as viradas, na mão (teste, roteiro, luta marcada)
    static func ve_daqui(mundo, de, ate) -> bool        # nada tapando: bloco, peça, tronco, pedra, arbusto
Inimigo novo = o campo `olho` na linha dele em `ESPECIES` (os campos estão no topo de `atencao.gd`), com `de_noite` pro que muda no escuro. O `_decidir()` de `Animal` já usa: calmo, chama `_passear()`; bravo, `_investir()`. Troque só esses dois.
Ganchos: `repara()` (0 a 1, o quanto enxerga agora), `briga_em(p)` (aceita brigar com quem está ali?), `sossegar(de)` (desistiu).
Cada fase tem a sua pose, em `Animal.JEITOS`: `alerta`, `ameaca` (cresce com `raiva`) e `procura`, desenhadas no corpo de cada um (`corpo_de_*.gd`, `pose_de_*.gd`). Pose nova = um `_nome(raiva)` lá. O som da ameaça é o `som` do `olho`. `OlhosNoEscuro` é o brilho do olho do lobo que te olha.
Encara pelo menos `ENCARA_S` antes de atacar, a não ser que apanhe. Quem não andou na direção dele não o provoca, se `insiste` for 0. Quem vê conta pro `bando` até 14 m. Olha a cada `OLHA_A_CADA`, cada um num quadro.

### Flechado (`tests/test_flechado.gd` segura)
    func flechado(dano: float, de: Vector3, forca: float) -> void   # Animal: chama `apanhar`, e quem vem é só ele; com `grita` em ESPECIES, o bando todo
    func ouvir_flecha(onde: Vector3, de: Vector3) -> void           # uma bateu a menos de `Flechas.ASSUSTA`: o arisco dispara, o calmo vira pra olhar
Levando flecha de quem não alcança (`_alcanca(pessoa)`), preso ou no pé de quem subiu por `DESISTE_S`, chama `_desistir_da_flecha()`: corre pra longe `SOME_S`, e por `LEMBRA_S` nem tenta. O ogro, em vez de correr, vai pra casa e sara. No chão, flechado, ele vem `Ogro.FLECHADO` vezes mais depressa. O goblin fica e joga pedra (`de_longe`, em `ESPECIES`), e em quem está puxando o arco avançam até `Goblin.CONTRA_ARCO` juntos. Bicho que alcança mais alto troca `_alcanca`; o que é segurado por outra coisa que não parede (o fogo, no lobo) marca `_barrado` no passo.

## Ataque (`sistemas/ataque.gd`, RefCounted), em `Animal.ataque`
O golpe do bicho: avisa, bate, descansa. Dano em gente só sai daqui, nunca direto por `ferir`.
    enum Fase { NADA, AVISA, BATE, DESCANSA }
    var p: float                                # 0 a 1, dentro da fase
    func comecar(golpe: Dictionary) -> void     # qualquer golpe, não só o da tabela: dá pra ter vários
    func ativo() -> bool; func armado() -> bool # armado = avisando ou batendo
    func preso() -> bool                        # a mira travou (`TRAVA`, 0,15 s antes): a área não muda mais
    func interromper() -> void                  # só no aviso; a pancada forte chama, menos em quem é `firme`
    func largar() -> void                       # desiste em qualquer fase, sem ficar de guarda aberta
    func desequilibrar() -> void; var tonto: float   # apararam: fica `TONTO_S` (1,1 s) a mais de guarda aberta
Golpe com `atropela` pega em volta do corpo enquanto ele corre, e passa por cima; com `joga`, quem machuca é o que ele jogou: a `Dinamite` (`sistemas/dinamite.gd`, `Dinamite.jogar(pai, mundo, de, ate, golpe)`), a única fora daqui, também por `Pessoa.receber`.
Inimigo novo = a linha em `ESPECIES` com `golpe` (os campos estão no topo de `ataque.gd`) e com `olho` (§Atencao), que quando fica bravo chama `_investir()`: chega perto, espera a vez no bando (`_tem_vez`), rodeia (`_rodear`) e começa o golpe.
O aviso tem no mínimo 0,5 s. A pose é um `_jeito(fase, p)` novo no `corpo_de_*.gd` dele (quatro patas), e o "!" (`marca_de_golpe.gd`) vem sozinho.

## Ritmo (`sistemas/ritmo.gd`, RefCounted), em `Animal.ritmo` (null em quem não tem `ritmo` na linha dele); `tests/test_ritmo.gd` segura
O que faz o chefe não se decorar. `ritmo` em `ESPECIES`: `segura` (golpes que às vezes seguram), `combo` ([menos, mais] golpes emendados na fúria), `sozinho` (fora de combo, e nunca dois seguidos). `sequencia` e `furia.sequencia` dizem só quanto sai de cada um.
    func proximo(ordem: Array) -> String        # olhar não gasta
    func dar(golpe, qual, furia) -> void        # vai bater este: gasta, e muda os tempos do golpe, que tem que ser uma cópia
    func comecar(com := "") -> void; func parar() -> void   # luta ou fase nova, com o golpe que abre; e perdeu o combo
Campos que ele põe no golpe: `segura` (s a mais parado no alto: `Ataque.segurando()`, com o corpo encolhido, e a mancha parada e o "!" piscando em amarelo; depois ainda sobram a `trava` e 0,12 s) e `emenda` (não é o último do combo: descansa 0,3 s, e o `PontoFraco` não abre). O aviso de cada golpe do combo é inteiro.

## ChaoEmChamas (`sistemas/chao_em_chamas.gd`, Node3D); `tests/test_chao_em_chamas.gd` segura
    static func acender(pai, mundo, onde, raio) -> ChaoEmChamas   # null = não é chão livre, ou fecharia a saída de alguém
    static func acesos(mundo) -> Array; static func tem_saida(mundo, p, fogos) -> bool
Golpe com `chamas` (raio em m) deixa um: a dinamite onde estoura, o sopro em dois pontos do caminho e, se uma coluna o segura, também atrás dela, o cuspe onde bate. Meio segundo só de borda, 3,5 s ao todo, no máximo três. Quem entra pega fogo (§Males); rolando se passa. Dois desenhos cada, sem luz.

## Ogro (`sistemas/ogro.gd`, extends Animal), Covil (`sistemas/covil.gd`, Node3D, em `Jogo.covil`) e BarraDeLuta (`ui/barra_de_luta.gd`)
O grandão da serra: um por ilha. **Todos os números da luta moram na linha `ogro` de `Animal.ESPECIES`** (golpes, ordem, fúria, coleira, o que solta); a vida, em `constantes.json` (`animais_vida`); quando volta e onde mora, nas constantes do `Covil`.
    var golpe_atual: String                     # `porretada`, `varrida` ou `investida`: o de agora, ou o último
    var furia: bool                             # abaixo da metade da vida: os mesmos golpes, mais depressa
    func urrando() -> bool; func dormindo() -> bool
    static func tremer(onde: Vector3, forca: float) -> void   # a câmera de quem está a menos de 18 m balança
    Covil: var lugar: Vector3; var ogro: Ogro; var volta_em: float; func em_casa() -> bool; func perto(p, quanto) -> bool; func aquece(p) -> bool
Campos novos em `ESPECIES`, pra qualquer bicho: `corpo` (Vector2, largura e altura do que bate em parede; sem ele, no máximo 0,8 × 1,8), `pesado` (não é empurrado nem separado dos outros), `solta` ({id: n}, além de carne e pele), `chefe` (o nome na `BarraDeLuta`, que serve pra qualquer um que tenha).
Campos novos de golpe, em `Ataque`: `raio` e `longe` (círculo que cai na frente), `miolo` (em volta, menos em quem está colado), `trava`, `altura`, `vem`, `dor`, `esmaga` (nem escudo segura). `MarcaNoChao` desenha a área no chão com a mesma conta: mudou a conta em `Ataque.pega`, mude no `marca_no_chao.gdshader`.
O corpo é o `CorpoDeOgro` (§Bipede), numa pele só; gerador: `referencia/modelos/ogro.py`. A `QuedaDoOgro` faz o barulho, e a pose da queda é a do corpo (`JOELHO_S`, `TOMBA_S`, `CHAO_S`). O `ponto` do guarda da ruína, que é um ogro, tem `parte` `corpo`: aqui, o osso `barriga`.
O `Covil` escolhe o lugar pelo `Terreno`, então a ilha dá sempre o mesmo, a 58 a 96 m do meio, longe de caverna, ruína e obra. Vai no save contado de `Mundo.MEIO`. Derrotado, volta em `Covil.DIAS`. Ele só existe com alguém a menos de 74 m. Lobo não entra a menos de 24 m de lá.

## ReiDaMina (`sistemas/rei_da_mina.gd`, extends Animal), CorpoDoRei (extends Bipede) e QuedaDoRei; `tests/test_rei_da_mina.gd` e `tests/test_corpo_do_rei.gd` seguram
O chefe da mina. A ordem dos golpes é sorteada (§Ritmo); batendo na pedra ele perde o combo e abre a lanterna; a vida e a lanterna, em `data/masmorras.json`. A `volta` corre a linha da sala dele, de um `F` ao outro; sala sem trilho, ele dispara no lugar. Quem não deixa chegar perto leva dinamite depois de `LARGA_S`.
Ele e o carrinho são uma pele só: o osso `corpo` é o carrinho, e é nele que a lanterna se prende, então o giro dele em cada golpe não muda sem mudar a mira de quem luta. A conta do Bipede é feita no fundo do carrinho parado, e no fim tudo que é dele acompanha o carrinho.
    CorpoDoRei: bateu, bravo: bool; jogou()   # a esquerda arremessa, no meio do que estiver fazendo
    var solto: Array[Transform3D]                # vencido: onde estão o carrinho, ele e a coroa. Vazio = cada um no seu lugar
    Esqueleto.peca(nome, ossos) -> ArrayMesh     # só o que é destes ossos, como coisa solta: a dinamite que voa é a da mão dele

## Dragao (`sistemas/dragao.gd`, extends Animal), CorpoDeDragao, PoseDeDragao, SoproDeFogo, QuedaDoDragao e ColunaDeGelo (`sistemas/coluna_de_gelo.gd`, extends MovelDeMasmorra); `tests/test_dragao.gd` segura, no salão de `tests/salao_do_dragao.gd`
O chefe da geleira. Golpe nenhum passa da escama: quem abre o peito (`ponto`, de `forma` "escama" e `depois_de` ["soterrado"]) é o teto. O `sopro` corre no chão até a primeira `ColunaDeGelo` do caminho, que o segura e derrete; se ele está a menos de `ColunaDeGelo.PEGA` dela, o gelo cai nele: `soterrar()`, e o primeiro golpe depois disso é a rabada, com `LEVANTA_S` de aviso. Quem está atrás da coluna não se queima. Na fúria ele voa (`voando`): `cospe` de cima e `pouso`; o teto o derruba do céu, com `bateu`.
    PoseDeDragao.quadro(jeito, fase, p, t, ritmo) -> Dictionary   # só diz a pose, sem guardar nada
    CorpoDeDragao: montar(em); passar(ataque, jeito, anda, olha, dt); vestir(inclina, treme); saltar(jeito, fase, p, t); pisou: int; boca() -> Vector3   # põe a pose no esqueleto, com o passo, o atraso e o fogo na garganta
    ColunaDeGelo: letra `G` do desenho, a quina de menor x e z de 2 × 2 células; fase; derreter(quem); static de_pe(mundo) -> Array   # volta sozinha em `SUMIDA_S`, nunca em cima de alguém
    SoproDeFogo.passar(aceso, boca, pe, rumo, vai, dt, coluna, direto, raio)   # o jato que se vê: uma malha só, movida pelo shader
    GeloDaColuna: static desenho(teto, passo) -> ArrayMesh   # da inteira (0) à derretida (PASSOS), guardado; lasca(molde, pe, alto, raio, tomba)
De pé ela tapa o corpo, o golpe, a flecha e a câmera (`Mundo.firme`). `Ataque.derrubar(com)` põe um bicho direto no descanso de um golpe; `PontoFraco.abrir()` abre o ponto por outro motivo que não o fim do golpe; `Animal._junta(parte)` e `_pivo(parte)` dizem onde ele se prende; `MarcaNoChao.andar(de, longe)` leva a marca com quem voa; `ate(m)` encurta a faixa. `Dragao.faixa_ate() -> float`: até onde a do sopro se pinta, pela mesma conta do golpe.

## CorpoDeRainha e PoseDeRainha (`sistemas/`); `tests/test_corpo_de_rainha.gd` segura
O corpo da Aranha-rainha, com a mesma divisão do dragão: a pose só conta, o corpo põe no esqueleto e dá o passo, o atraso e o olhar.
    PoseDeRainha.quadro(jeito, fase, p, t, ritmo, alto) -> Dictionary   # "", ameaca, tece, escala (sobe no fio), cai, queda (de costas; p de 0 a 1 vai do baque a ficar de pé), bote, cuspe, varrida, morta
    CorpoDeRainha: montar(em); passar(ataque, jeito, anda, olha, dt); vestir(inclina, treme); saltar(jeito, fase, p, t); pisou: int
    var pendurada: bool                          # de barriga pros fios, com os pés a `PoseDeRainha.ALTO` m do pé dela
    var segura: Callable                         # (Vector3) -> Vector3, no mundo: onde um pé que quer pisar ali encosta de verdade
Cada pé fica onde pisou até ficar pra trás, e não sai com um vizinho no ar: a onda vem disso. Perna solta (`par_1` a `par_4`) dobra sempre de lado pra ela mesma; dar o lado do joelho na mão faz a canela girar quando a perna passa por ele.

## Rainha (`sistemas/rainha.gd`, extends Animal), TeiaDaRainha, AmarraDaRainha, OvoDaRainha, CuspeDeTeia, QuedaDaRainha e PontoDaBarriga; `tests/test_rainha.gd` segura, no ninho de `tests/ninho_da_rainha.gd`
A chefe da árvore oca. `modo`: ALTO (na teia), MERGULHA, CHAO, SOBE, CAI. Só apanha caída de costas (`caida()`), e quem derruba é a falta de cabo. Fora do CHAO quem diz o lugar dela é `_no_ar`, e não o andar dos bichos.
    TeiaDaRainha: tecer(onde, piso, tocos, ganchos); cortar(k); inteiros() -> int; no_de(k) -> Vector3; segura(p) -> Vector3; agora() -> Vector3   # só desenho e conta
    AmarraDaRainha: letra `q`, o toco; ligar(quando_cortar); desligar(); romper(); ligada() -> bool; static de(mundo, sala) -> Array   # sem cabo, golpe nele não faz nada
    OvoDaRainha: letra `u`, o casulo; quebrar(); refazer(); inteiro
    TeiaNoPe (`jogador/teia_no_pe.gd`), em `Jogador.teia`: grudar(s); preso() -> bool   # mal anda, não pula nem rola; golpe e tocha soltam antes
Os tocos do ninho são seis, em dois triângulos em volta do meio: a cada vez ela usa os outros. Sala nova dela pede pelo menos quatro `q`, longe da escada. `aranhinha` é a `aranha` com `tamanho` (a escala do modelo) e `vida` na própria linha.

## O que a Aranha-rainha deixa: Arco da rainha e Fio da rainha (`jogador/puxao.gd`, RefCounted, em `Jogador.puxao`); `tests/test_premios_da_rainha.gd` segura
    Animal: enrolar(s) -> bool; enrolado: float   # preso na teia: não anda nem bate, e quem voa cai. Chefe não; quem saiu espera SOLTO_S. Bicho com `_physics_process` próprio chama `_na_teia(dt)` primeiro
Arco com `enrola` (s) em data/itens.json prende quem a flecha acerta, da força MEIA em diante (`Flecha.arco` diz de qual saiu). O modelo vergado é `<id>_puxado`, com as medidas de `Corda`.
    Puxao: `tool` "gancho"; fase; ponto; parar(); passo(dt) -> bool   # true = foi ele que mexeu no corpo neste passo
Ele só anda pelo `CorpoVoxel._colide_em`: o que barra quem anda barra o puxão. Quem para o arco (barco, sono, desmaio) para ele também.

## Golpe (`jogador/golpe.gd`, RefCounted), em `Jogador.golpe`
O golpe de luta: bicho na mira, espada na mão ou lança no vazio. Quebrar e cortar não passam por aqui.
    enum Jeito { DIREITA, ESQUERDA, CIMA, ESTOCADA, PANCADA, SOCO }
    var p: float                  # 0 a 1; a lâmina passa em PASSA, e é aí que o dano sai
    func ativo() -> bool
    func parar() -> void          # morre sem bater: trocou de item, abriu menu, desmaiou
    func rumo() -> Vector3        # pra que lado bate, no plano
    func pegos() -> Array[Animal] # o mirado e, com `arco`, quem estiver dentro dele sem parede no meio
Arma nova = uma linha em `data/itens.json`: `tool`, `tier`, `dano`, `alcance`, `ritmo` (s) e `arco` (graus). Sem eles: 1, 2,3 m, 0,42 s e só o mirado.
As poses moram em `jogador/pose_de_luta.gd`: `CORPO` pra 3ª pessoa e `PERTO` pra 1ª. `Rastro` é a fita da lâmina. A mão da ferramenta é a direita, -X do boneco.
Parado, quem põe a mão e a arma é `jogador/pose_de_descanso.gd`, só na direita. Pose nova por cima de `Boneco.animar` pode torcer braço e perna à vontade: o quadro seguinte começa do zero.

## Flechas (`sistemas/flechas.gd`, Node3D, em `Jogo.flechas`) e Flecha (`sistemas/flecha.gd`, a que está no ar); `tests/test_flecha.gd` segura
    func atirar(quem: Jogador, id: StringName, de: Vector3, dir: Vector3, forca: float) -> Flecha   # forca de 0 a 1: manda na velocidade e no dano
    static func dano(id, forca) -> float; static func velocidade(forca) -> float   # o dano de cada uma é o campo `flecha` em data/itens.json
    static func mirar(de: Vector3, ate: Vector3, forca: float) -> Vector3   # pra que lado soltar pra passar por `ate`, contando a queda
    func voando() -> Array[Flecha]; func passo(dt)
Para na primeira coisa que a `Mira` (com `no_desenho`) ou a `Fauna.no_raio` acham. No bicho, passa por `Acoes.acertar(bicho, dano, de, forca, cansado, autor)`, o mesmo caminho do golpe: ele pergunta `Animal.resvala(de)`, e regra nova de quem apanha vale pras duas sozinha. No chefe de olho fechado a flecha cai no chão; nele, `flechado` não muda o jeito. Quem tem `cerca` conta quem está fora dela como fora do alcance.
A que finca vira um `Drop` com `fincado`: fica no lugar até tirarem o bloco, ou, longe da mão, `Drop.SOLTA_S`. No save é um item no chão. A que pega num bicho vai com ele e cai em `morreu`. No máximo `FINCADAS` na cena, e a mais velha se junta à vizinha; `QUEBRA` diz quantas se perdem, além das que caem na água. Na peça que gira (roda, pá) ela bate e cai.
Flecha nova: a linha em `data/itens.json` com `flecha`, o GLB em pé, de ponta pra cima, com `Flecha.TAMANHO` de comprimento, e o ícone.

## Arco (`jogador/arco.gd`, RefCounted), em `Jogador.arco`; `tests/test_arco.gd` segura
Segura `quebrar` pra puxar, solta pra atirar. É arma quem tem `tool` = `bow` (`Arco.e_arco(id)`).
    var puxada: float             # 0 a 1, em `PUXA_S`; solta antes de `MINIMO`, a flecha fica
    var flecha: StringName; var numero: int; var solto: float   # a da corda; muda a cada tiro; s desde o último
    func puxando() -> bool; func mirando() -> bool   # mirando = puxando, ou acabou de atirar: o corpo olha pra `rumo()`
    func proxima() -> StringName; func quantas() -> int   # vai a primeira da mochila, na ordem dos lugares
    func parar() -> void          # larga sem gastar; quem segura o botão tem que soltar pra puxar de novo
    func abalar() -> void         # levou pancada: volta pro zero e segue puxando
Colocar, defender, rolar, trocar de item, tela aberta e barco largam a puxada. O escudo fica no braço: puxando não protege, e levantar larga.
A flecha sai reta pro que está na mira. No dedo e no controle ela entorta até `AJUDA_DEDO` ou `AJUDA_CONTROLE` graus, pra pegar o bicho perto da mira ou contar a queda; no mouse, nunca. No modo touch, encostar em cima de um bicho puxa na hora (`tem_bicho_na_mira`); puxando, o dedo leva a mira e a câmera só gira na beirada da tela (`ToqueDireto.leva_a_mira`). `MiraDoArco` (`ui/mira_do_arco.gd`) é o anel que enche.

Desenho: `PoseDeArco` (`jogador/pose_de_arco.gd`), em `Boneco.tiro`, vale pras duas câmeras, e `Corda` (`jogador/corda.gd`) é o arco enquanto se puxa: a vara vergada (`arco_puxado.glb`, sem corda), a corda em V e a flecha. Na 1ª pessoa a flecha da mão aponta sempre pra onde se mira (`Corda.rumo`, `Arco.na_lente`): a cruz ou, no modo touch, o dedo, e a que sai começa desenhada em cima dela e encontra o caminho de verdade em `Flecha.ENDIREITA` m (`Flecha.do_arco`): é só desenho. A direita segura o arco, a esquerda puxa; o escudo fica no braço dela, e a tocha some da mão, não a luz. Mudou a medida do modelo, mude as constantes da `Corda`. `tests/test_pose_de_arco.gd` segura.

`Eventos.fez` conta `flechou:<bicho>` quando é a flecha que derruba. Na barra, `Slot.contar` põe no arco as flechas que sobraram.

## Bumerangue (`jogador/bumerangue.gd`, RefCounted, em `Jogador.bumerangue`); `tests/test_bumerangue.gd` segura
Um botão só, o de bater (`"tool": "boomerang"`): joga, bate, faz a curva e volta pra mão de quem jogou. O item não sai da mochila; no ar, `mao_vazia` esconde o da mão no `Boneco` e na `MaoDePerto`.
    enum Fase { NA_MAO, VAI, VOLTA }
    static func e_ele(id) -> bool; func fora() -> bool; func passo(dt) -> void     # `passo` é chamado por `Jogador._agir`
    func parar() -> void                       # volta na hora (barco, cama, desmaio): o que ele trazia chega junto
    var ponto: Vector3; var numero: int; var trouxe: int
Na ida, bloco, construção e tronco param, pelo desenho; fruta, cogumelo e o resto que se pega ele colhe; pote ele quebra; em `MovelDeMasmorra` chama `flechado`, como a flecha. Na volta, corta caminho por dentro da pedra, sem acertar nem pegar nada ali. Cada bicho apanha uma vez por jogada, por `Acoes.acertar(..., flecha = true)`: a aranha despenca da copa. Traz até `CABEM` itens soltos, e flecha fincada. Conta na jornada: `trouxe`.

## Pesca (`jogador/pesca.gd`, RefCounted, em `Jogador.pesca`) e Peixes (`sistemas/peixes.gd`, tudo estático); `tests/test_pesca.gd`, `tests/test_peixes.gd` seguram
A vara de pesca (`"tool": "rod"`) num botão só, o de bater: joga, espera a boia afundar, puxa. A `Pesca` só decide; quem desenha é a `LinhaDePesca`.
    enum Fase { NADA, VOA, BOIA, BELISCA, FISGOU, VOLTA }
    static func e_vara(id: StringName) -> bool
    func ativo() -> bool; func na_agua() -> bool; func fisgou() -> bool   # a linha está fora; a boia está na água; é a hora de puxar
    func passo(dt: float) -> void      # chamado por `Jogador._agir`
    func parar() -> void               # guarda a linha na hora (trocou de item, apanhou, abriu a mochila). O que já vinha voando é entregue
    func verbo() -> String             # "Jogar", "Recolher" ou "Puxar!"
    var ponto: Vector3; var onde: String; var presa: StringName; var ha: float; var beliscadas: int; var numero: int
    static func lugar(m: Mundo, p: Vector3i) -> String       # Peixes: "mar", "rio", "pantano", "caverna", ou "" (corrente, bomba, dungeon, poça)
    static func porque_nao(m: Mundo, p: Vector3i) -> String  # o motivo do ""
    static func sortear(onde: String, noite: bool, sorte: RandomNumberGenerator, vezes := 1.0) -> StringName
    static func vira(id: StringName) -> Array                # o que vai pra mochila: [id, quantos]
Peixe novo: uma linha em `PEIXES` e o id em `LUGARES`, o modelo `assets/modelos/peixe_<nome>.glb` (nariz em +X, 4 vezes o tamanho) e o desenho `assets/icones/peixe_<nome>.png`. O comum não é item: vira `peixe`. O raro (`carne` 0) é, com linha em `data/itens.json`. A chance escrita é a de cada fisgada, sorteada antes de tudo.
Conta na jornada: `pescou` (peixe, nunca lixo) e `pescou:<id>`.
`LinhaDePesca` (`jogador/linha_de_pesca.gd`, Node3D): a boia, a linha, a sombra que chega, o anel, o respingo e o que vem voando. Nasce na primeira jogada e só trabalha com a linha fora. Boia, sombra e anel crescem com a distância (`CRESCE`), pra se verem a 14 m na tela do celular. `traco` = por onde a linha passa.
`PoseDePesca` (`jogador/pose_de_pesca.gd`, em `Boneco.vara` e `MaoDePerto.vara`): os braços, a vara nas duas visões e a curva dela, em `NIVEIS` malhas que ficam prontas na primeira vez. Com a linha fora, a câmera da 3ª pessoa chega `Pesca.DE_LADO` pro lado, pro boneco não tapar a boia.
`CadernoDePesca` (`ui/caderno_de_pesca.gd`): no Diário, um cartão por água.

## Pratos (`sistemas/pratos.gd`, tudo estático) e o efeito, no `Status`; `tests/test_pratos.gd`, `tests/test_prato_na_tela.gd` seguram
Comida de fogueira que, além de encher, faz um bem por um tempo. `Pratos.PRATOS[id] = {efeito, quanto, dura, nome, ficha}`; a fome que ela enche continua em `Status.COMIDA`. Comida não cura: `"vida"` ali é só do remédio e do curativo (na hora) e do que está cru (faz mal); sozinha, a vida volta com a fome em `Status.FOME_CHEIA` (80) ou mais, ponto que a barra marca. Remédio e curativo têm `"espera"` em `COMIDA` (20 e 10 s), uma só pros dois: `Status.espera` é o que falta (vai no save, dormir e desmaiar zeram) e `Status.falta_da(id)`, de 0 a 1, é o que `Slot.esperar` e o botão do toque desenham (`RelogioDeEspera`); `tests/test_espera_da_pocao.gd` segura.
    static func e_prato(id) -> bool; static func dura(id) -> float; static func nome(id) -> String; static func frase(id) -> String   # "Mais fôlego por 5 min"
    var prato: StringName; var prato_por: float                  # Status: qual, e quantos segundos faltam. &"" = nenhum
    func da(efeito: String, sem := 1.0) -> float                 # Status: por quanto multiplicar agora; `sem` = o que vale sem ele
Um por vez: outro prato troca, o mesmo recomeça. Quem pergunta: `folego` em `Jogador.estamina_max`, `corre` em `Jogador._physics_process`, `luta` em `Rolamento.custo()` e `Escudo._segurar`, `fome` e `sara` em `Status.passar`. Dormir gasta o tempo, desmaiar acaba com ele, e só vai no save enquanto dura.
Prato novo: uma linha em `PRATOS`, uma em `COMIDA`, a receita na estação `fire`, item, modelo e desenho, e o id na quest `panela`. Nenhum esquenta (só fogo e casaco), nem faz arma ou ferramenta render mais.
`PratoNaTela` (`ui/prato_na_tela.gd`): embaixo das barras, o desenho, o que ele faz e quanto falta. `CadernoDePratos` (`ui/caderno_de_pratos.gd`): no Diário. Conta na jornada: `fabricou:<id>` e `comeu_prato`.

## Trofeus (`sistemas/trofeus.gd`, tudo estático); `tests/test_trofeus.gd` segura
O que se pendura na parede. `TROFEUS[id] = {de, ossos, sem, tam, gira, sobe, entra}`: a malha sai do modelo do próprio bicho, por `Esqueleto.peca`, em cima de uma tábua (brasão pra chefe, redonda e com o bicho em ouro pro dourado, oval pro peixe). `PEIXES`: o peixe raro é o próprio item.
    static func tem(id) -> bool; static func todos() -> Array; static func malha(id) -> ArrayMesh   # costas em z 0, olhando pra +Z, o meio da tábua na origem
    static func sai(especie, dourado, ja_tem, dado) -> StringName   # &"" = não deu. Quem chama é o `soltar(a)`, de dentro de `Raros.soltar`
    static func de_quem(especie) -> String                          # `chefe_<dungeon>` -> o bicho dela, se tem o mesmo nome de chefe; o resto fica como é
    static func soltar_o_que_faltou(dungeon, onde) -> void          # a quem já venceu o chefe dela e não tem o troféu; quem chama é a `SalasVivas`, com gente no salão
    static func ganhou(id) -> bool                                  # "trofeu:<id>", ou "pescou:<id>" no peixe
Em `Estrutura.ESTRUTURAS`, `so_parede` = não vai no chão, e fica rente à parede. Conta na jornada: `pendurou`. No Diário: `CadernoDeTrofeus`.
Troféu novo: uma linha em `TROFEUS`, uma em `ESTRUTURAS`, o item e o desenho. O bicho não precisa ter um.

## Modelo de arma e ferramenta (`assets/modelos/<id>.glb`; `tests/test_armas_na_mao.gd` segura)
Um GLB por item, com o nome do item. Arma com ordem de golpes própria tem `sequencia` em `itens.json` (nomes de `Golpe.Jeito`), e `guarda_aberta` multiplica o dano em quem está em `DESCANSA`. Em pé: pé do cabo em y 0, cabo em +Y passando por x 0 e z 0, lâmina ou ponta que bate em +X. Escudo: em pé, frente em +Z, alça na altura de `PoseDeEscudo.PEGA`.
- A mão fecha a 0,125 m do pé na 3ª pessoa (lança 0,45, tocha 0,2) e na altura `segura` de `MaoDePerto.JEITO` na 1ª. Ali o cabo fica no eixo, com 5 a 8 cm de grossura: galho torto entorta acima disso.
- Comprimento: ferramenta 0,85 a 0,91, enxada 0,95, lança 1,74, arco 1,28 (pego pelo meio, a 0,64; atira pra +X, corda em -X), tocha 0,99, espadas 0,84, 0,98 e 1,12. As poses e o rastro contam com ele.
- Cada degrau se conhece sem a cor. Primitivo (e escudo de madeira): galho torto `#8f6238`, cipó verde `#7f9a4a`, pedra lascada `#8a7f73`. Pedra: cabo reto `#7d4f2e`, pedra polida `#9b9992`, corda em xis `#cdb27a`. Cobre: chapa `#c4642c` que atravessa o cabo. Bronze `#a87428`. Ferro: olho e martelo forjados `#7f8992` e `#5f6973`, couro azul `#3b3f58`.
- Material `metal` é o corpo, mais escuro; `metal_claro` é o fio. De 180 a 340 triângulos. Ícone: `tools/icones.tscn`.

## Régua do dano (`tests/test_dano.gd` segura; `data/itens.json`, `constantes.json` e `Animal.ESPECIES` guardam)
Vida da pessoa: 100. Golpes que pegam, com a sequência da espada. Arma ou bicho novo entra por aqui.
- Arma, por golpe: mão 1; picaretas 2 a 3; machados 2,5 a 3,5; espada de cobre 4; lança 5 (de longe, um por vez); flecha de pedra 5 e de cobre 8, com a força toda, a 0,7 por segundo: de perto, contra lobos, perde da lança e de toda espada; contra o bando de goblins, a de pedra apanha mais que a lança, e a de cobre é mais rápida que a espada de bronze (12 s contra 17), apanhando mais; bronze 6; ferro 9. Ferramenta sempre perde da espada mais fraca.
- Fraco de bando (goblin, 15 de vida), aranha (15), slime (15; os dois pequenos, 5 cada) e lobo (15): 6 com o machado primitivo, 3 com a lança, 4 com cobre, 3 com bronze, 2 com ferro. Javali e sapo (17): 7, 4, 5, 3 e 2.
- Regra pra bicho comum: 3 a 6 golpes da arma da hora, e cada espada nova leva menos que a anterior em todo bicho que já existia. Um sozinho dura 2 a 5 s; um bando de três, 8 a 20 s com a arma da hora.
- Bumerangue: 5 por jogada em cada bicho do caminho, uma jogada a cada 1,1 s de perto e 2,1 s no fim do alcance. Sozinho contra um lobo leva 4,4 s (lança 5,0; espada de cobre 2,6); três lobos, 9,4 (11,2 e 7,8); o bando de goblins, que foge, 12,4 (22,8 e 23,4), como a flecha de cobre.
- Morcego (9): fraco e em trio, 3 golpes com cobre, 2 com bronze ou lança, 1 com ferro. Golem (280): fora da régua, porque nele a arma é a picareta (35, 30, 27 e 24 golpes, da primitiva à de ferro); espada e flecha tiram 16% do que tirariam.
- Mini chefe (slime rei, 260, e os filhotes): uns 45 s com cobre. Cavaleiro (150): uns 42 s com cobre e 27 com bronze, porque metade dos golpes bate no escudo.
- Chefe (ogro, 580): uns 70 s com bronze, 105 com cobre, 47 com ferro.
- Pancadas que a pessoa aguenta: comum, 10 ou mais (goblin 6 e 9, aranha 7 e 8, sapo 6 e 10, slime 7 e 4, lobo 9, javali 10); chefe, 3 ou mais (20 a 34). Quem avisa mais dói mais. Parada, ela cai em uns 25 s com um lobo, 12 com três, 10 com o ogro.
- Armadura (`tool` = `armor`, `defende` em `data/itens.json`), as três peças somadas: couro 0,2; ferro 0,35; ogro 0,5; escama 0,62, que é o teto (§Armadura). Pancadas que se aguenta sem nada, de couro, ferro, ogro e escama: mordida de lobo 12, 14, 18, 23 e 30; porrete de goblin o mesmo; porretada do ogro 3, 4, 5, 6 e 8. Cada uma ganha ao menos uma pancada da anterior em todo golpe.
- A armadura desconta em `Jogador.receber`, do que o escudo deixou passar (`Escudo.passou`). Fome, frio, afogamento e `ferir` direto não passam por ela. Não gasta.
- `esquenta` (`Brasa`, em `Jogador.brasa`; `tests/test_brasa.gd` segura): em brasa, no quarto golpe seguido que pega, o dano da arma se multiplica por ele, ela clareia `Fogo.NA_LAMINA` e troca pelo desenho em `Brasa.QUENTE`. Fria, a presa perde da espada de ferro; em brasa, ganha por uns 40%.
- Acessório: o coração de pedra segura 20% do que passou pela armadura (com a de escama, 69,6%), e o colar de presas dá 30% a mais em quem está com menos da metade da vida.
- Ritmo, alcance, arco e empurrão não são da régua: o dono aprovou a sensação. Acerte dano e vida.

Na tela, quem mostra é `LutaNaTela` (`ui/luta_na_tela.gd`): o número de cada golpe, por `Eventos.acertou(bicho, dano, forca, cansado)`, e a barra de `com_barra(a)`. Arma que não passa por `Acoes.golpear` (flecha) emite `acertou` com o dano que tirou. Chefe não ganha essa barra: usa a `BarraDeLuta`. A opção `numero_do_golpe` desliga o número.

## Régua da ferramenta (`sistemas/regua.gd`, tudo estático; `tests/test_regua.gd` segura)
Quantos golpes cada coisa aguenta. O jogo bate por ela, e a ficha do item lê dela: número de golpe não se escreve em outro lugar.
    const GOLPES: Dictionary                 # dureza -> golpes por nível: 0 mão, 1 primitiva, 2 pedra, 3 cobre, 4 ferro, 5 a 7 esperando metal novo; 0 golpes = nem arranha
    static func golpes(dureza: String, item: StringName, vida := TAMANHO) -> int
    static func minimo(dureza: String) -> int; static func precisa(dureza: String) -> String
Nível = `tier` da ferramenta certa (`ferramenta(dureza)`: machado na árvore, picareta no resto); com qualquer outra coisa, 0.
- Bloco: `Acoes.BLOCOS[id] = [dureza, item, quantos]`. Objeto: `dureza` e `vida` na linha dele em `TIPOS`; `vida` 24 é o tamanho normal, e a árvore da mata (32) aguenta um terço a mais. `ObjetoMundo.golpes(item)` diz quantos.
- Um bloco de pedra: 12, 9, 7, 6, 5, 4, 3, 2. Um golpe a cada 0,42 s: túnel de 10 m (2 de alto) em 78, 60, 52 e 43 s com as quatro de hoje, e 34, 26 e 17 com as três que virão.
- Coisa dura nova: uma linha em `GOLPES` e outra em `DURAS`. Nenhum nível empata com o de antes, e no ferro sobram pelo menos 4 golpes. Metal novo entra no nível 5, sem mexer na tabela.
- O que é mole ou a pessoa assentou sai depressa, de propósito. Construção usa `ObjetoMundo.DANO`.
Quem mostra a resistência: `Rachadura` (`jogador/rachadura.gd`), no bloco de `Acoes.rachando()`, por `rachado()` (0 a 1); `Sons.golpe(tipo, onde, quebrou, golpes, ja_foi)`, mais grave no que aguenta muito e com um estalo no penúltimo golpe; `Lascas.faisca` e o som `resvala` quando a ferramenta não dá conta.
## Ficha (`itens/ficha.gd`, tudo estático) e FichaDoItem (`ui/ficha_do_item.gd`); `tests/test_ficha.gd` segura
Os números de um item pra quem joga. `Ficha` só lê: `Regua`, `Acoes`, `Golpe.por_segundo` e `data/itens.json`. Número que o jogo não usa não entra.
    static func tipo(id) -> String                       # "arma", "pick", "axe", "shield", "armor", "casaco", "luz", "arco", "flecha" ou "": o que se compara com o quê
    static func numeros(id) -> Array[Dictionary]         # {nome, texto, valor, menor, icone}; menor = quanto menos, melhor; valor INF = não dá
    static func em_uso(id, quem: Jogador) -> StringName  # com o que se compara: o da mão, do braço ou do corpo; senão, o melhor do tipo que ele carrega
    static func compara(n: Dictionary, outro: StringName) -> int   # 1 melhor, -1 pior, 0 igual
    static func aguenta(id, golpe: Dictionary) -> int    # quantos golpes destes derrubam quem veste esta armadura (&"" = nenhuma)
    static func serve(id) -> String
`FichaDoItem.new(jogador)` numa tela (CanvasLayer) segue o cursor em cima de qualquer `Slot` que pega item; no dedo, `seguir(escolha, boneco)`: flutua do lado do item marcado, sem tapar o boneco, o item nem o dedo, onde cobre menos lugares, e um toque nela a esconde. É curta (uns 2 x 2 lugares): nome, `Ficha.curta(id)` e, se couber, de onde vem (só do que é `Origem.so_de_briga`) e os números. Todo item tem frase: item novo leva `serve`, ou a `desc` da receita, e `curta` quando a primeira frase dela passa de 48 letras (`tests/test_ficha.gd` cobra). `FichaDoItem.tira(id, jogador, letra)` é a mesma coisa numa linha, pra pôr em qualquer lugar; null = item sem número.
`Ficha.nivel(id)` é o degrau (`tier`), 0 pra quem não tem. `MarcaDeNivel.por(desenho, id)` põe a plaquinha no canto de um `TextureRect`; `MarcaDeNivel.tracar(em, onde, n)` é pra quem desenha na mão. Desenho de item em tela nova chama uma das duas.
Tipo novo = um caso em `tipo()` e outro em `numeros()`, e a parte do `test_ficha.gd` que prova o número no jogo. Nome curto: no dedo, a linha inteira tem 240 pontos.
## Origem (`itens/origem.gd`, tudo estático); `tests/test_origem.gd` segura
O Diário ao contrário: de quem vem o que se ganha lutando. Lê `Animal.ESPECIES`, `data/masmorras.json` e `data/saque.json`; coisa nova ali já aparece aqui. Bicho ou dungeon que solta alguma coisa precisa de `pista`: o lugar ou o jeito, nunca o nome, até 90 letras, começando em "De" ou "Do".
    static func linhas(id) -> Array          # [{texto, quanto}]: até três que a pessoa já venceu, e a pista de um que falta (`quanto` vazio)
    static func frase(id) -> String          # o mesmo numa frase, pra receita e quest
    static func so_de_briga(id) -> bool      # não se acha, não se cava, não se planta, e nenhuma receita faz sem coisa de bicho. Na receita e na quest, só estes aparecem

## Rolamento (`jogador/rolamento.gd`, RefCounted), em `Jogador.rolamento`
O desvio: um aperto, uns 3 m em `DURA` (0,5 s) pra onde se anda, ou pra trás. Custa `CUSTO` (4,5) de fôlego.
    var p: float                  # 0 a 1; 1 = acabou
    var dir: Vector3              # pra onde vai, no plano
    func ativo() -> bool          # não bate, não coloca e não pula
    func ileso() -> bool          # os primeiros `ILESO_S` (0,3 s): nada acerta
    func pode() -> bool           # tem fôlego e não está na água
    func parar() -> void          # abriu menu, desmaiou, caiu na água
Para na beirada de 3 blocos ou mais e não atravessa bicho. A cambalhota do boneco é `jogador/pose_de_rolar.gd`, em `Boneco.cambalhota`: tem relógio próprio e sempre termina a volta.

## Escudo (`jogador/escudo.gd`, RefCounted), em `Jogador.escudo`
Mora na segunda mão (`Inventario.SEGUNDA`), no lugar da tocha. Item com `tool` = `shield`, `segura` (0 a 1, quanto do dano fica nele) e `cansa` (fôlego por ponto de dano), em `data/itens.json`.
    enum Defesa { PASSOU, SEGUROU, APAROU, ABRIU }
    var erguido: bool             # não bate, não corre, não come, não coloca, e o fôlego não volta
    var numero: int; var defesa: Defesa   # muda a cada golpe que ele leva, e no que deu
    func tem() -> bool            # há um escudo no braço
    func aberta() -> bool         # sem fôlego: a guarda abriu e ainda não sobe
    func frente() -> Vector3      # pra onde a câmera olha
    func largar() -> void         # abriu menu, desmaiou
Quem levanta: a ação `defender` (o botão do celular, com qualquer coisa na mão) ou `colocar`, com arma, ferramenta ou nada na mão. Cobre `ARCO` (140 graus). Levantado há menos de `APARA_S` (0,3 s) num aperto novo, apara.
O golpe chega por `Pessoa.receber(golpe, de) -> Escudo.Defesa`, nunca por `ferir` direto. Golpe com `esmaga` atravessa e abre a guarda. Aparado, `Ataque.desequilibrar()`: `tonto` segundos a mais de guarda aberta, `Animal.cambalear()` e as estrelinhas (`Tontura`).
Desenho: `jogador/pose_de_escudo.gd`, em `Boneco.defesa`, vale pras duas câmeras. Escudo novo: as duas linhas em `data/`, o GLB em pé com a frente em +Z, a altura da alça em `PoseDeEscudo.PEGA`, as cores em `Lascas.DE_OBJETO`.

## Goblin (`sistemas/goblin.gd`, extends Animal), Tocas (`sistemas/tocas.gd`, Node3D, em `Jogo.tocas`) e Trilha (`sistemas/trilha.gd`, tudo estático)
O corpo é o `CorpoDeGoblin` (§Bipede), numa pele só: faca, porrete, panela e topete têm cada um o seu osso, e o que não está em uso encolhe até sumir (`arma`, `lider`). Gerador: `referencia/modelos/goblin.py`.
Bando na caverna: atrevido junto, medroso sozinho. Os números estão na linha `goblin` de `Animal.ESPECIES`; a vida, em `constantes.json`.
    enum Medo { NADA, FOGE, ESCONDE, ESPIA }    # só quando não sobrou ninguém do `bando`; aí ele nunca bate
    func armar(qual: String) -> void            # `faca` ou `porrete`: cada arma é um golpe em `golpes`
    func apavorado() -> bool
    var trancado: bool                          # a grade da sala dele desceu (`Grades`): sozinho, corre `ACUADO_S` e aí se vira e briga
Em bando usa a `Atencao` como todo mundo; bate um por vez, de preferência quem está pelas costas da pessoa, e quem bateu corre. `sorteia`, em `ESPECIES`, pra qualquer bicho: solta uma das coisas da lista, e só.
    Tocas: var lista: Array[Toca]               # Toca: lugar, raio, quantos, vivos, volta_em, bichos, meio()
    Tocas: func morar(lugar: Vector3, raio: float, quantos: int) -> void   # mais uma sala com bando; serve pra ruína: basta ter chão, parede e teto
    Tocas: func ocupada(t: Toca) -> bool        # tem luz de gente ou construção na sala: ninguém nasce
As da caverna saem de `Cavernas.salas`: nas rasas, só a `LONGE_DA_BOCA`. Nascem com alguém a menos de 34 m no mesmo andar e fora da vista; até `MAXIMO` vivos somando todas. Quem caiu volta em `Tocas.DIAS`. No save, só as que faltam alguém, contadas de `Mundo.MEIO`.
    Tocas: var breu: Breu                       # morcego e golem, nas salas em que goblin não mora
    Tocas: func cuidar(t, gente) -> bool; func da_pra_nascer(t, gente) -> bool   # as regras de todo mundo que mora em caverna
`Breu` (`sistemas/breu.gd`; `tests/test_breu.gd` segura) escolhe as salas pela semente, sempre as mesmas, e garante um de cada por ilha. `Tocas.MAXIMO` soma os três; `Breu.JUNTOS` diz quantos de cada vivem ao mesmo tempo. Quem falta vai no mesmo `faltando` das tocas. Bicho de caverna novo = uma linha em `JUNTOS`, a parte dele em `das_salas` e o caso em `_povoar`.
    Trilha: static func chao(mundo: Mundo, de: Vector3i, passos: int, maximo := 700) -> Dictionary   # as células de pisar a que se chega: {célula: a anterior}
    Trilha: static func ate(veio: Dictionary, alvo: Vector3i) -> Array[Vector3]                      # o caminho até uma delas
    Trilha: static func meio(c: Vector3i) -> Vector3
`Trilha.chao` custa uns milissegundos no celular a cada centena de células: chame uma vez e guarde.
Embaixo da terra: `Atencao` não ouve quem está a 4 m ou mais de altura, e bicho abaixo do nível do rio não toma ele por água.

## Aranha (`sistemas/aranha.gd`, extends Animal) e CorpoDeAranha (`sistemas/corpo_de_aranha.gd`, extends CorpoVivo); `tests/test_aranha.gd` e `tests/test_corpo_de_aranha.gd` seguram
A de tocaia: mora no alto, avisa, desce no fio e cai. Os números estão na linha `aranha` de `Animal.ESPECIES`; a vida, em `constantes.json`.
    func morar(base: Vector3, alto: float, firme := Callable()) -> void   # base = o chão embaixo; alto = m até onde se esconde; firme() = a árvore está de pé?
    func escondida() -> bool; func despencar() -> void                     # cai na hora, sem golpe: apanhou pendurada, flecha na copa, árvore no chão
    func onde_cai() -> Vector3                                             # o meio da mancha
`CorpoDeAranha`: oito `patas` que plantam, em duas turmas de quatro. `no_fio` solta os pés, `sobe_fio` puxa o fio com as da frente, e `ponta_do_fio()` diz, no mundo, de onde ele sai. O modelo sai de `referencia/modelos/aranha.py`.
Sem `morar`, briga no chão. Sem `firme` (o teto de uma sala), aparece pendurada lá em cima em vez de sumir na copa. Respeita a `cerca`.
A queda é um golpe de círculo (`raio`, `longe`) em que `longe` acompanha a pessoa até a mira travar; `MarcaNoChao.cair_a(longe)` leva a mancha junto. Quem reage em 0,4 s sai andando. Escondida, `caixa()` não se mira.
`Tocaias` (`sistemas/tocaias.gd`, em `Fauna.tocaias`; `tests/test_tocaias.gd` segura) diz onde cada uma mora: no máximo um lugar por quadra de `QUADRA` metros, sorteado pela semente, sempre o mesmo. Quantas vivem ao mesmo tempo sai de `Ilhas.mora`. Quem caiu volta em `Tocaias.DIAS`; isso não vai no save. Perto de construção ou fogo não nasce. Fora do limite dos bichos soltos (`Fauna.soltos`). Bicho de tocaia novo = uma linha em `PARTE`, um caso em `_escolher` e outro em `_nascer`.
    func lugar(especie: String, q: Vector2i) -> Vector3   # INF = nesta quadra não mora
    func livre(especie: String, p: Vector3) -> bool
Bicho com mais de um golpe e que usa o `_investir` de `Animal` troca `_golpe_da_vez()`.

## Sapo (`sistemas/sapo.gd`, extends Animal) e CorpoDeSapo (`sistemas/corpo_de_sapo.gd`, extends CorpoVivo); `tests/test_sapo.gd` e `tests/test_corpo_de_sapo.gd` seguram
O gigante do pântano. Os números estão na linha `sapo` de `Animal.ESPECIES`: `lingua` (em linha, puxa) e `barrigada` (círculo, de perto).
    func puxando() -> bool; func na_agua() -> bool
`CorpoDeSapo`: recebe do `Sapo` o `pulo` (de 0 a 1), `na_agua` e `coaxa`; `boca()` diz, no mundo, de onde a língua sai, e a ponta dela segue as contas do golpe. O modelo sai de `referencia/modelos/sapo.py`.
A língua que pega traz a pessoa até `PUXA_ATE` metros, por `Pessoa.arrastar(quanto: Vector3) -> bool` (não atravessa nada; no barco e na cama não arrasta). No escudo ela fica: ninguém é puxado. Aparada, quem anda é o sapo, até a pessoa, e fica tonto. Rolar ou bater nele solta. Quem foi trazido leva a barrigada em seguida (`EMENDA_S`), com o aviso inteiro. Alcança quem subiu até `SUBIDO` metros.
Em terra anda aos pulos (`_aos_pulos`), na água vai `NADA` vezes mais depressa. Só o mar aberto segura ele.
Golpe que faz mais do que doer: `Animal.acertou(pessoa, deu)` é chamado a cada um que chega, com o que o escudo fez; `Ataque.agarrou()` para o golpe ali.

## Slime (`sistemas/slime.gd`, extends Animal) e CorpoDeSlime (`sistemas/corpo_de_slime.gd`, extends CorpoVivo); `tests/test_slime.gd` segura
Anda aos pulos: só sai do lugar no ar, entre `JUNTA` e `CAI` do pulo (`_salto`, 0 a 1), e na média dá o passo que pediram. `vira`, em `ESPECIES`, diz em quem ele se divide quando é vencido; `de` + `tamanho` fazem o pequeno com o mesmo corpo.
O corpo não tem perna: quatro ossos empilhados (`gel_0` a `gel_3`) e a cara, por cima de duas molas. O que perde de altura ganha de largura. Pose escreve em `alvo`: `alt`, `largo`, `pende`, `inclina`, `boca`, `olho`, `bravo`, `olha`, `sobe`.
    func tranco(quanto: float); func levar(de: Vector3, forca: float)   # um empurrão na mola da altura; e o de uma pancada, contada do corpo dele
    var pulo: float; var enfeite: String                                # o pulo de andar; `broto`, `flor` ou `cogumelo` na cabeça

## Raposa (`sistemas/raposa.gd`) e Cabra (`sistemas/cabra.gd`), extends Animal, com CorpoDeRaposa e CorpoDeCabra (Quadrupede); `tests/test_raposa.gd` e `tests/test_cabra.gd` seguram
Quem faz as duas nascerem são as Visitas. A raposa só olha o que está em `Jogo.drops`: `serve(d)` diz se vale a pena, `na_boca` é o que ela leva, e `largar()` devolve ao chão. A cabra joga quem levou por `Pessoa.arrastar`.

## SlimeRei (`sistemas/slime_rei.gd`, extends Slime), CorpoDoSlimeRei e QuedaDoSlimeRei; `tests/test_slime_rei.gd` segura
Os números da luta moram na linha `slime_rei` de `ESPECIES`, como os do ogro. `tamanho` é [vencido, inteiro]: a escala, a `caixa()` e a largura dele seguem a vida. `pula` = [menos, mais] m que o golpe alcança: o `longe` segue quem ele mira até a mira travar. `so_dele` sai na primeira vitória, e com a chance `depois` nas outras.
`Mola` (`sistemas/mola.gd`) é o que o `trampolim` faz: quem está no chão em cima dele sobe a `SOBE` m/s, ou mais, se veio caindo.

## Redutos (`sistemas/redutos.gd`, Node3D, em `Jogo.redutos`); `tests/test_redutos.gd` segura
**Cochilo** (`Animal.cochila`; `tests/test_quadro_parado.gd` segura): quem mora aqui e o ogro do `Covil`, calmos, inteiros, a mais de 30 m de quem joga e fora da tela, param de pensar até alguém chegar, olhar ou acertar. Quem liga é quem os põe no mundo; bicho solto e de dungeon, nunca.
O covil dos mini chefes soltos no mundo, um lugar por espécie na ilha de casa, sempre o mesmo na mesma partida. Mini chefe novo = uma linha em `Redutos.QUEM` e o enfeite do lugar em `_enfeitar` (só desenho: nenhum bloco muda).
    var todos: Dictionary                      # espécie -> Um: lugar, volta_em (Jogo.tempo), visto, bicho (null = longe, ou vencido)
    func em_casa(especie: String) -> bool; func pra_que_lado(especie: String, p: Vector3) -> String

## Visitas (`sistemas/visitas.gd`, RefCounted, em `Fauna.visitas`; null em teste sem ilha); `tests/test_visitas.gd` segura
Quem aparece em volta de quem joga, sem lugar marcado, também em partida antiga. Fica fora do limite da caça e tem sorteio próprio. Bicho novo = uma linha em `Visitas.QUEM` (biomas, distância, de quanto em quanto tempo, quanto guarda de fogueira e de obra) e quantos ao mesmo tempo em cada ilha, em `Ilhas.MORAM`.
    static func de_visita(a: Animal) -> bool; static func familia(a: Animal) -> String   # o pequeno é da família do grande

## Bichinhos (`sistemas/bichinhos.gd`, Node3D, em `Jogo.bichinhos`); `tests/test_bichinhos.gd` segura
Borboleta de dia e vagalume de noite: só desenho, um MultiMesh por espécie, fora da Fauna e do save. `HORA` é a parte do dia em que cada um aparece; `QUANTOS`, o limite.
    func perto(quem: Jogador) -> NaMao      # o que a mão alcança, ou null; a Interacao pergunta por último. Com bicho bravo por perto, sempre null
Pegar emite `pegou:borboleta` ou `pegou:vagalume`. Modelo parado feito à mão sai de `referencia/modelos/solto.py`.

## Bicho que cai na água (`Animal`; `tests/test_bicho_na_agua.gd` segura)
Bicho de terra não entra na água sozinho (`_molha`). Empurrado, `caiu_na_agua()` é verdade, e `_desviar` boia ele até a beira, até pisar em terra. Quem sabe nadar devolve `false`, como o Sapo; quem tem `cerca` fica como estava.

## Mimico (`sistemas/mimico.gd`, extends Animal), CorpoDeMimico e BausFalsos (`sistemas/baus_falsos.gd`, em `Tocas.falsos`); `tests/test_mimico.gd` segura
Fechado, é `disfarcado()`, não repara em ninguém e não sai do lugar; a `Interacao` recebe a `isca` dele no lugar do bicho. `acordar(quem)` abre ele e já começa a dentada. `virar_pra(giro)` encosta ele na parede, como baú. O modelo sai do GLB do baú (`referencia/modelos/mimico.py`): mudou o baú, rode de novo.

## Cavaleiro (`sistemas/cavaleiro.gd`, extends Animal), CorpoDeCavaleiro e CavaleiroEmPaz; `tests/test_cavaleiro.gd` segura
`guardando()` diz se a guarda está fechada; `resvala(de)` segura o que vem de frente enquanto ela está. Vencido, vira `CavaleiroEmPaz` (só desenho), que `Redutos.descansar(q)` guarda até a revanche. Em `Redutos.QUEM`, `ruinas` no lugar do sorteio por bioma: mora do lado de uma. `Redutos.aquece(p)`: a fogueira dele. Escudo com `apara` no item tem o seu próprio tempo de aparar.

## Morcego (`sistemas/morcego.gd`, extends Animal) e CorpoDeMorcego (`sistemas/corpo_de_morcego.gd`, extends CorpoVivo); `tests/test_morcego.gd` e `tests/test_corpo_de_morcego.gd` seguram
O da caverna, que voa. Os números estão na linha `morcego` de `Animal.ESPECIES`; a vida, em `constantes.json`.
`CorpoDeMorcego`: recebe do `Morcego` se está `pendurado`, a `altura` do corpo e o `ritmo`. A asa é braço, punho e três dedos, e o pano vai com eles; aberta em repouso ela fica em pé, e é a pose que a deita no voo. O modelo sai de `referencia/modelos/morcego.py`.
    func pendurar_em(teto: Vector3) -> void     # o ponto da pedra em que se agarra. Sem chamar, no primeiro passo ele acha o teto em cima de onde nasceu
    var pendurado: bool; var poleiro: Vector3; var preso: float   # preso = s querendo ir e não saindo do lugar
    func ve_luz(pessoa: Pessoa) -> bool         # `Pessoa.alumia()`: luz acesa na mão ou na cintura. Com `cerca`, sempre
Não usa `CorpoVoxel.mover`: `_voar` anda um eixo por vez contra `_colide_em`, sem gravidade. Quando não vê a pessoa, segue o chão da caverna por `Trilha`, a `SOBE_NO` m dele. Sem luz não enxerga, e larga a briga. Com goblin ou golem em cima da pessoa, os que dormem não acordam.
`Estrutura.adubar(com := &"adubo") -> String` ("" = adubou) adianta a espera do canteiro; quanto, é o `aduba` do item em `data/itens.json` (0,5 = metade). `pode_adubar()` diz "" ou o motivo, e `adubada` se a planta de agora já levou. Na árvore é o `Pomar`. Adubo novo = um item com `aduba`.

## Golem (`sistemas/golem.gd`, extends Animal), CorpoDeGolem e QuedaDoGolem; `tests/test_golem.gd` segura
O corpo é o `CorpoDeGolem` (§Bipede), numa pele só, mas cada pedra é inteira de um osso, e nenhuma dobra. Gerador: `referencia/modelos/golem.py`. Encolhido, cada osso vai pro lugar dele em `CorpoDeGolem.PEDRA`; `dormir(sono, p, respira, olha, dt)` diz quanto. A pedra da pedrada é o osso `pedra`. Na `QuedaDoGolem` cada osso cai sozinho.
O do fundo, que finge ser pedra com minério. Os números estão na linha `golem` de `Animal.ESPECIES`; a vida, em `constantes.json`.
    enum Sono { DORME, ESPIA, LEVANTA, DE_PE }; var sono: Sono; func encolhido() -> bool
    func fingir(bloco: int, giro: float) -> void   # de que minério (`Golem.MINERIOS`) ele se veste, com as peças de `Cristais`, e pra onde olha. Solta esse minério
    func levantar() -> void                        # acorda na hora; apanhar também acorda
Encolhido, `Animal.disfarcado()` é verdade: a tela não pode chamar de bicho. A menos de `ESPIA_DE` m abre os olhos; a menos de `ENCOSTOU`, por `PACIENCIA` s, levanta. Largou a briga, volta pro lugar dele e sara. Na sala de uma dungeon (`cerca`) levanta sozinho em `NA_SALA_S`.
Bicho que sente mais uma ferramenta que outra: `Animal.sofre(com: StringName) -> float` multiplica o dano, e abaixo de 1 `Acoes.acertar` chama `so_arranhou(de)`, que avisa quem bateu. Vale pro golpe e pra flecha: os dois dizem com o que foi (`com`).

## Lampiao (`jogador/lampiao.gd`, RefCounted), em `Jogador.lampiao`, e Cinto (`jogador/cinto.gd`, Node3D), em `Boneco.cinto`
    var aceso: bool; var alumia: bool   # vai no save do jogador; é dele a luz de agora
    func tem() -> bool; func trocar() -> void; func acender(sim: bool) -> void
A luz que se carrega é uma só (`Jogador._tocha`), sem sombra: lampião na mão, senão tocha na mão, senão o da cintura, se estiver aceso. Alcance: `Fogo.ALCANCE` na mão, `Fogo.NA_CINTURA` na cintura; a cor é `Fogo.FRIA`. Luz carregada não impede goblin de nascer: só a que se deixa na sala.
`Cinto` pendura o desenho no quadril esquerdo: balança a prumo, a coxa empurra ele pra fora, e rolando ele se encolhe junto dela. `pousar(onde)` põe em pé fora do corpo (na cama).

O que vai na cintura está em `Lampiao.DA_CINTURA`. Com a Lanterna do rei acesa, o `Faro` (`jogador/faro.gd`) mostra o minério em volta através da pedra, o da parede e o veio do chão, uma camada de blocos por passo.

## Armadura (`itens/armadura.gd`, tudo estático); `tests/test_armadura_em_pecas.gd`, `tests/test_conjunto.gd` e `tests/test_armadura_antiga.gd` seguram
Capacete, colete e calça com bota (que vão em `Inventario.CABECA`, `ARMADURA` e `CALCA`), de quatro armaduras. Os números de cada peça moram em `data/itens.json`: `peca`, `conjunto` e `defende`.
Cada peça tira um terço do mal da armadura dela, e as três tiram tudo: couro, lentidão; ogro, veneno; escama, fogo. No ferro, um sexto do que o escudo cansa. As três juntas dão um jeito de lutar: couro rola por dois terços do fôlego (`ROLA`); com ferro, golpe que `esmaga` não abre a guarda, passa a metade e gasta o fôlego todo (`ESMAGA`); com ogro, 15% a mais em bicho (`BATE`); escama não tem outro.
    static func de(id) -> String; static func peca(id) -> String   # "couro"; "capacete", "colete", "calca". "" = não é
    static func inteira(id) -> bool                 # `armadura_x`, de partida de antes de 28/12/2026: não se faz mais, e vale pelas três
    static func repartir(inv) -> void               # troca cada inteira pelas três peças, se couberem todas; senão ela fica como está
    static func ao_abrir(inv) -> void; do_arquivo(id) -> Array   # o que chama quem lê a partida: baú e mochila; o chão e o corpo de quem desmaiou. Na ilha de um amigo não fazem nada: ela fica como está em quem hospeda
    static func repartida(id) -> Array              # os ids dela em três, ou ela mesma
    static func segura(inv, mal) -> float; rola(inv); escudo_cansa(inv); bate(inv)   # quem sente o efeito pergunta aqui
A inteira se reparte no fim de `carregar` (baú) e de `carregar_bolso` (a mochila de quem joga e a de quem visitou), e em `devolver_preso`, ao fechar a mochila, que roda igual nos dois lados. O que está dentro de máquina ou em cima de esteira fica inteiro até chegar numa mochila.

## Vestuario (`jogador/vestuario.gd`, RefCounted), em `Boneco.vestes`: a armadura no corpo; `tests/test_vestuario.gd` segura
    var id: StringName                       # a que ele veste; &"" = nenhuma. Quem troca é `Boneco.vestir`
    static func pecas(item: StringName) -> Dictionary   # {junta: {malha, pivo}} do que ela põe, sem o corpo
    func tirar(sim: bool) -> void            # na cama ela sai do corpo, e volta
    func seguir() -> void                    # depois da pose pronta: a ombreira vai atrás do braço
Cada junta veste a peça do lugar dela (`Vestuario.PECA`): capacete, a cabeça; colete, tronco, ombreiras e antebraços; calça, coxas e canelas. Sem colete, a calça traz o cinto dela (`COS`), e de elmo o rolo da mochilinha sai da nuca. `Vestuario.solta(id)` é a peça sozinha: o item no chão e o ícone.
O desenho de cada armadura é `assets/modelos/veste_x.glb`: um grupo por junta (`tronco`, `cabeca`, `ombreira_e/d`, `ante_e/d`, `coxa_e/d`, `canela_e/d`), na medida do `Boneco`. Cada um vira uma malha só com o pedaço do corpo que cobre; só as ombreiras são desenho a mais. `armadura_x.glb` é a inteira de antes no chão.
Armadura nova: as três linhas em `data/itens.json` (`armor`, `tier`, `peca`, `conjunto`, `defende`), as três receitas, o `veste_x.glb`, `COS`, os ícones, `Armadura.CONJUNTOS` e `Ficha.CONTRA`; a ficha, o slot e o save vêm sozinhos.
- Elmo fechado atrás e dos lados: o cabelo some com ela, e o teste olha dali. O que se reconhece de longe mora na cabeça e nos ombros, que a mochila tapa as costas; ela recua `RECUO`.
- O que cobre a perna vai em `coxa`, nunca no `tronco`: saia presa no tronco a coxa fura. Espinho vai em `ombreira`, que segue só `SEGUE` do braço, ou nas costas do antebraço: do lado de fora ele fura o escudo.
- O tronco passa por cima do casaco (0,25 de meia largura, 0,17 de meia grossura), e o lampião pendura em `Cinto.COM_ARMADURA`.
- Na 1ª pessoa, `MaoDePerto.vestir(id)` mostra o `ante_d` dela deitado no braço, nas duas mãos.
- Metal que brilha (rugosidade abaixo de 0,6) é um desenho a mais na junta: só na cabeça, no tronco e na ombreira.

## Enfeites (`jogador/enfeites.gd`, RefCounted), em `Boneco.enfeites`: os acessórios no corpo; `tests/test_acessorios.gd` segura
    func por(ids: Array, casaco: bool, cobre: Array) -> void   # quem chama é `Boneco.vestir` e `Boneco.agasalhar`
    func a_vista() -> Array[StringName]; func tirar(sim: bool) -> void  # na cama somem
Acessório novo: a linha em `data/itens.json` com `acessorio` = o canto do corpo em que aparece (dois do mesmo canto: só o primeiro) e `serve`; de onde ele vem; o GLB e o ícone; o número em `Ficha._do_acessorio`; o desenho em `Enfeites`, com um lugar pra cada camada (camisa, casaco, armadura): `PENDE` se balança num cordão, senão `assets/modelos/enfeite_<id>.glb`, um grupo por junta (`JUNTAS`) ou por peça que se mexe sozinha (`DONA`), na medida do `Boneco`; e quem sente o efeito pergunta `inventario.usa(id)`. Slot, save, desmaio, retrato e corpo caído vêm sozinhos.
A mochila de viajante toma o lugar da mochilinha que faz parte do corpo (`Vestuario.tirar_mochilinha`), e o que se pendura na mochilinha (`PENDE[id]["na_mochila"]`) passa pro lado dela.
O da mão (`acessorio` = `mao`, `Inventario.na_mao()`) aparece também na 1ª pessoa: `MaoDePerto.calcar`, que troca a pele da mão (`MaoViva.PELES`); acessório de mão novo pede a dele em `referencia/modelos/mao.py`. Os modelos nascem de um gerador só, com os números lá em cima.

## MaoViva (`jogador/mao_viva.gd`, Node3D), em `MaoDePerto._mao`: a mão da 1ª pessoa, de pele inteira; `tests/test_mao_viva.gd` segura
    func passar(dt: float, pose: String, vira: Quaternion, grosso := FINO) -> void   # corre atrás da pose; vira = quanto o pulso acompanha o cabo; grosso = o raio dele, que abre os dedos. Sem mudança, não faz conta
    func saltar(pose: String, vira := Quaternion.IDENTITY) -> void
    func calcar(id: StringName) -> void; func mangas(quais: Array[String]) -> void   # "manga", "casaco", "gola"
    var ante: Node3D   # no antebraço: a braçadeira se pendura aqui
Item com cabo (`MaoDePerto.JEITO`) é segurado na pose `fechada`; o que não tem cabo vai na `aberta`, apoiado na palma, ou na `beirada`, se é mais largo que ela (`desvio`). No escuro, quem não segura luz é clareado pela luz mais perto do grupo `clareia` (`Fogo.clareia(luz, p)`): fogo, cristal, flor do brejo, cogumelo. Luz nova que fica parada no mundo entra no grupo. Item novo não pede nada. Gesto novo é uma linha em `POSES`, e quem escolhe a pose é `MaoDePerto._fechar`.

## Acessorios (`jogador/acessorios.gd`, RefCounted), em `Jogador.acessorios`: o que os vestidos mudam no andar; `tests/test_andar_com_acessorio.gd` segura
    func passo(desejo: Vector3, pode_pular: bool, dt: float) -> void   # um passo a pé: pula, sobe parede, plana e chama `corpo.mover`
    func soltar() -> void                    # quem leva o corpo de outro jeito (rolar, fio, barco, cama) chama antes
    func planando() -> bool; func agarrado() -> bool; func pendurado() -> bool   # pendurado: subiu parede e ainda não pisou; o fôlego não volta
    func corrida() -> float; func cansa_correndo() -> float; func nado() -> float; func cansa_nadando() -> float; func peso() -> float; func puxada() -> float
    func presas(bicho: Animal) -> float      # quanto o golpe dele machuca mais neste bicho, agora: quem multiplica é `Acoes.acertar`; `tests/test_lutar_com_acessorio.gd` segura os de luta
`CorpoVoxel.pulo` e `CorpoVoxel.queda_max` são dele. Subir e planar pedem o pulo apertado, e a queda nunca muda de uma vez: a câmera anda com o corpo. As poses são de `PoseDeAcessorio`. Quem plana e chega no chão só pula de novo soltando a tecla. Dentro de dungeon a capa não abre, a garra não crava e a mola sobe só 1,7 m, com aviso (`_em_dungeon`): sem isso se passava o lago da geleira sem o gelo e se pulava o `Parapeito`, que tem 2 blocos. O que separa sala de sala tem que ter 2 de altura ou mais.

## Males (`jogador/males.gd`, RefCounted), em `Status.males`; `tests/test_males.gd` segura
O que um golpe deixa em quem leva: `fogo`, `lento` e `veneno`. Golpe com `mal`, em `Animal.ESPECIES`, deixa sozinho, por `Pessoa.receber`; o que o escudo segura ou apara não deixa.
    func pegar(qual, segura := 0.0) -> void                    # um dos três, ou de onde vem a lentidão (`gelo`, `teia`, `lama`): de novo, só recomeça o tempo
    func tem(qual) -> bool; func falta(qual) -> float   # 1 = agora, 0 = acabou, pro relógio
    func tirar(qual); func limpar(); func soltar(de_onde); func esquentar()
    func anda() -> float; func rola() -> float  # por quanto se multiplicam a velocidade e o fôlego de rolar
Fogo: 3 por segundo, 4 s, e só a água apaga. Lentidão: 3 s; a do gelo passa perto do fogo, a da teia batendo, a da lama saindo da beira da poça. Veneno: 1 por segundo, 10 s, a vida não volta sozinha, para em 5, e o curativo tira. O dano deles não passa pela armadura; o tempo, sim: `Pessoa.pegar_mal` desconta o que as peças seguram (§Armadura).
Na tela, `MalesNaTela` (`ui/males_na_tela.gd`): um redondo por mal, do lado da vida, com o `RelogioDeEspera` ao contrário: a parte colorida é o que falta.
No corpo, `MalesNoCorpo` (`jogador/males_no_corpo.gd`), em `Boneco.males`, `MaoDePerto.males` (antebraço) e `MaoDePerto.na_beira` (a beira de baixo da tela, na 1ª pessoa): um desenho por mal em cada um, sem luz nem sombra; `de` é o `Males` de quem é o corpo, null em boneco que só enfeita.
Quem limpa: dormir e desmaiar. No save, `males`, dentro do `status`; a versão de antes não lê, e abre.

## Pessoa (`jogador/pessoa.gd`) e Pedidos (`nucleo/pedidos.gd`)
`Pessoa` é todo boneco de gente: `nome`, `corpo`, `boneco`, `status`, `ocupa(p)`, `ferir(dano)`, `intocavel()` (rolando, `ferir` não tira nada), `receber(golpe, de)` (§Escudo: é por aqui que golpe de bicho chega). `barulho()`: de quantos metros um bicho ouve o que ela faz com as mãos. `Jogador extends Pessoa`: câmera, tecla, mira e mochila.
    static func aplicar(pedido: Dictionary, executar: Callable) -> String   # "" ou o motivo; recusado não executa
Todo clique que muda o mundo vira `{tipo, quem, item, celula, face, alvo}` e passa por aqui. Sozinho, é atendido na hora. Na fiação, `ate` é a outra ponta; na tela de máquina, `guardar` e `retirar` levam `que` e `n`, e `bau` leva o slot clicado. Na fornalha, `onde` diz o lugar (`Maquina.lugar`), e `melhorar` gasta um kit elétrico na fornalha a lenha.

## Mapa (`sistemas/mapa.gd`, Node), em `Jogo.mapa`
O que já se viu da ilha e os marcadores. São da partida, não de uma pessoa.
    var marcadores: Array[Dictionary]       # {id, nome, cor (posição em CORES), a_vista, lugar: Vector3}; só ler
    signal marcou                           # criou, mudou ou apagou um
    func visto(x: int, z: int) -> bool
    func revelar(em: Vector2, raio: float) -> void   # sozinho ele revela em volta de cada pessoa: 42 m, ou 8 m na caverna
    func criar(quem: Jogador, lugar: Vector3, nome: String, cor: int) -> String   # "" ou o motivo; passa por Pedidos
    func mudar(quem: Jogador, id: int, dados: Dictionary) -> String   # só o que muda: nome, cor, a_vista
    func apagar(quem: Jogador, id: int) -> String
    func terminar() -> void                 # pinta na hora o que falta (teste e foto)
Save: visto em quadras de 4 m e marcador em metros, os dois contados de `Mundo.MEIO`, nunca pelo índice. O desenho não vai pro save.
`FolhasDoMapa` (`mundo/folhas_do_mapa.gd`), em `Jogo.mapa.folhas`: um pixel por coluna, em folhas de 64 × 64 que só existem onde já se viu. Quem muda o que se vê de cima emite um dos sinais que o Mapa ouve: `bloco_mudou`, `agua_mudou`, `Objetos.mudou`, `Construcao.entrou` e `saiu`. Minério sai da cor da pedra: o mapa não entrega veio.
`DesenhoMapa` (`ui/desenho_mapa.gd`) põe as folhas na tela, norte (-z) pra cima; o `Minimapa` e a `TelaMapa` usam o mesmo. `Fachos` (`sistemas/fachos.gd`): o facho de luz e o nome de cada marcador à vista, no mundo.
O corpo de quem desmaiou aparece nos três (minimapa, mapa e facho) por `Caidos.marcas()`, com a mochila (`DesenhoMapa.mochila`) no lugar do losango. Não é marcador: não entra em `marcadores` nem no save do mapa.

## Interagivel (qualquer nó no grupo `interagivel`)
    func texto_acao() -> String     # "" = nada a fazer agora
    func interagir(quem: Node) -> void   # null = o jogador desta máquina

## EscolhaNoDedo (`ui/escolha_no_dedo.gd`, uma por tela, só com `Toque.usando`) e Carreto (`sistemas/carreto.gd`, tudo estático); `tests/test_toque_na_mochila.gd` segura
No dedo o item nunca sai do lugar enquanto está marcado, e `Inventario.preso` não entra na história: o gesto só decide, e no fim o `Carreto` leva tudo de uma vez. Por isso gesto interrompido não tem o que devolver.
    EscolhaNoDedo.new(levar: Callable)   # (de: Slot, pra: Slot, n: int) -> String; n 0 = a pilha inteira
    var marcado: Slot; var quantos: int  # a parte dividida, 0 = tudo
    func marcar(s: Slot, n := 0); func limpar()   # `limpar` ao fechar a tela e ao trocar de aba
    signal disse(texto)                  # por que não deu
    Carreto.levar(pedido) -> String      # o pedido `&"levar"`: `de`, `pra`, `que`, `n` e, com baú ou máquina, `celula`. Quem chama é `Interacao.levar`
Um lugar é `{"slot": i}` (mochila ou corpo), `{"bau": i}`, `{"maquina": onde}` (com `"sai": true` dali só se tira; com `"so_mostra": true`, como no filtro, só se escolhe) ou `{"chao": true}`. Tela nova que pega item: preencha `Slot.lugar` e crie a dela. Dois toques emitem o `clicado` com Shift do próprio slot; no controle, A duas vezes faz o mesmo.

## Inventario (`itens/inventario.gd`) e LugaresDoInventario (`itens/lugares_do_inventario.gd`, RefCounted)
O `Inventario` estende o outro, e é sempre por ele que se chama. Pegar, largar, juntar e trocar moram nele; os lugares, o que se veste e como o corpo vai no save, no de baixo.
    const TAMANHO := 26   # do jogador: 0..7 (`BARRA`) são a barra rápida, 8..25 a mochila
    const BAU := 24       # do baú, sem barra: `new()` nasce assim
    var cabem: int        # quantos guardam coisa neste; depois deles vêm os do corpo
    const PILHA := 99     # ferramenta não empilha
    const CASACO := 26; SEGUNDA := 27; CINTURA := 28; ARMADURA := 29; BOTA := 30; COSTAS := 31; PESCOCO := 32; CABECA := 33; LUVA := 34; ANEL := 35; CALCA := 38   # o corpo. Só em `do_jogador()`; não contam como mochila (contar, cabe, remover, adicionar)
    const CINTO: Array[int] = [28, 36, 37]   # três: a luz e os acessórios de cinto, em qualquer ordem. Quem quer a luz pergunta `luz_da_cintura()`, e nunca `no(CINTURA)`
    const ACESSORIOS: Array[int]   # todos os lugares em que se veste acessório; `DO_CANTO` diz quais são os de cada canto do corpo
    const BOLSO: Array[int] = [39..44]; const DAS_COSTAS := &"mochila_de_viajante"   # os seis que ela dá, enquanto está vestida
    func bolso_aberto() -> bool; func guardam() -> Array   # os lugares que guardam coisa agora: a mochila, e os seis se estão abertos. Quem percorre a mochila usa isto, e não `range(cabem)`
    func tirar(i: int, n: int) -> String   # tira do slot, pra jogar no chão; "" ou o motivo
    func usa(id: StringName) -> bool; func acessorios() -> Array[StringName]   # este está vestido? / os que ela veste. Dois iguais valem um
    static func do_jogador() -> Inventario    # 45 slots; baú usa `new()`, com 24
    static func limite(i: int, id: StringName) -> int   # quantos deste item cabem no slot `i` vazio; 0 = não é dali
    static func lugares_de(id: StringName) -> Array; static func lugar_de(id: StringName) -> int   # os lugares do corpo que são deste item, e o primeiro deles ou -1. Shift + clique veste no livre; acessório com o lugar ocupado por outro troca
    func veste() -> Dictionary         # o que aparece no boneco além do casaco: {"cintura": id, "capacete": id, "armadura": o colete, "calca": id, "acessorio1": id, ...}; é o que vai pro `Boneco.vestir`, o `Retrato` e o `Caidos.deixar`
    func defesa() -> float             # quanto de cada golpe de bicho fica nas peças vestidas, somadas até `Armadura.TETO`, e no coração de pedra, de 0 a 1
    func pecas_de(qual: String) -> int; func conjunto() -> String   # quantas das três desta armadura estão no corpo; e a que está completa, ou ""
    func no(i: int) -> StringName      # o id do slot, ou &""
    func salvar_lugares() -> Array     # chave `lugares`: o corpo inteiro. Só vai no save quando é diferente do `corpo`
    func salvar_corpo() -> Array       # chave `corpo`, com a forma de até 28/12/2026 (casaco, 2ª mão, luz, armadura e três acessórios quaisquer): a versão de antes ainda abre
    func carregar_corpo(lista: Variant) -> Array[StringName]   # uma ou outra; null = save antigo, veste o casaco. Acessório fora do lugar vai pro dele; sem lugar, pra mochila (são os que devolve), e com ela cheia fica onde couber
    var slots: Array      # null ou {id: StringName, n: int}
    func adicionar(id: StringName, n: int) -> int     # devolve o que NÃO coube
    func remover(id: StringName, n: int) -> bool      # tudo ou nada
    func contar(id: StringName) -> int
    func cabe(id: StringName, n: int) -> bool
    func mover(de: int, para: int) -> void
    func levar(i: int, pra: Inventario, k: int, n: int) -> String   # até `n` do slot `i` pro slot `k` de `pra`, de uma vez: vazio recebe, igual junta, diferente troca (só a pilha inteira). "" ou o motivo
    func gastar(i: int, n: int) -> void               # tira `n` do slot
    var preso: Variant    # null ou {id, n}: a pilha na ponta do mouse
    func clicar(i: int, direito := false, onde: Inventario = self) -> String   # slot `i` de `onde`; "" ou por que não deu
    func trocar_de_fileira(i: int) -> String          # barra <-> mochila; "" ou por que não deu
    func passar(i: int, pra: Inventario) -> void      # o slot inteiro pra outro inventário
    func salvar_bolso() -> Array; func carregar_bolso(lista: Array) -> void   # chave `bolso`, só quando há algo nos seis
    func organizar() -> void                          # junta as pilhas e ordena por `Dados.ordem`; o corpo não entra
    func devolver_preso() -> Dictionary               # o que não coube, ou {}
No save, `inventario` continua com os 24 de quando a barra tinha seis (e o que estava na mão no fim), e o 7º e o 8º vão na chave `barra` do jogador, só quando têm alguma coisa: a versão de antes ainda abre a partida. Lugar novo na barra ou na mochila segue a mesma regra.
Tudo que pode tirar a mochila das costas do lugar (`clicar`, `levar`, `trocar_de_fileira`, `tirar`) passa por `_mexendo`: o que está nos seis vai pro resto, ou nada acontece e a resposta é `NAO_SAI`. Jeito novo de mexer no corpo passa por lá também; `tests/test_mochila_de_viajante.gd` sorteia milhares de mexidas e confere a soma. Coisa nos seis sem ela vestida (save estranho) continua à vista.
Lugar novo no corpo: a constante no fim, `do_jogador()`, `lugares_de` (e `DO_CANTO` e `ACESSORIOS`, se é de acessório) aqui; o lugar na tela, o nome e o que ele diz vazio em `CorpoNaMochila.LUGARES`; o desenho apagado em `GradeItens.VAZIOS`; e o que aparece em `Boneco.vestir`. Save, desmaio, retrato e corpo caído vêm sozinhos: no save velho o lugar abre vazio.

## Craft (`itens/craft.gd`)
    static func visiveis(conhecidas: Dictionary, estacao: StringName) -> Array   # de Jogo.receitas, as desta estação; "" = todas
    static func motivo(receita: Dictionary, inv: Inventario, estacoes_perto: Array) -> String   # "" = pode
    static func fabricar(receita: Dictionary, inv: Inventario, estacoes_perto: Array = []) -> bool   # tudo ou nada
    static func superada(receita: Dictionary, inv: Inventario) -> bool   # ferramenta que ele já tem, ou melhor do mesmo tipo (mouse conta): sai da lista
`fabricar` recebe no fim, opcional, `baus: Array[Inventario]` (os de `Despensa.baus(jogador)`), e `motivo`, `nos_baus: Dictionary` (os mesmos já somados por `Despensa.contar`, uma vez pra tela toda): a conta soma mochila e baús, e gasta a mochila primeiro. Na tela quem fabrica é `Interacao.fabricar(receita)`, que passa por `Pedidos` (`&"fabricar"`).
Receita: `{id, saida, qtd, custo:{id:n}, estacao, exige, desc}`. Objetivo não trava receita: ver §Descobertas. As de estação `furn` são da fornalha: aparecem na lista, mas não se fabricam à mão. A fornalha prefere a última do arquivo, e o `carvao`, que é a primeira, fica pro fim; receita nova entra logo depois dele, pra não embaralhar o que está no meio num save.

## Caminhos (`sistemas/caminhos.gd`) e Progressao (`sistemas/progressao.gd`)
A árvore de caminhos. Nó novo é uma linha em `data/objetivos.json`: `{id, ramo, icone, nome, desc, vale, como, passos, condicoes, pede: [ids], recompensa: {id: n}, repete, ilha}`. `ilha`: a quest só aparece na partida que tem aquela ilha (ver `Ilhas.tirar`). `{mina}` e `{canion}` no texto viram o lado em que a dungeon ou a ilha está (`Berco.dizer`). Os ramos, com nome, cor e ícone, estão em `Caminhos.RAMOS`. `pede` só pode ter nó do tronco ou do mesmo ramo (fora a aba Dungeons, que nasce de `entrada`, da Exploração: a primeira quest de cada dungeon pede ela); `repete` = não acaba, conta de novo. Condição: `"fabricou:machado1"`, `"a|b"` = tanto faz qual, `"matou:goblin*3"` = três vezes.
`Caminhos` é só a conta, a partir dos ids já feitos (`Jogo.concluidos`):
    static func no(id: String) -> Dictionary
    static func do_ramo(ramo: String) -> Array
    static func estado(n: Dictionary, feitos: Array) -> Estado    # FECHADO, ABERTO ou FEITO
    static func ramo_a_vista(ramo: String, feitos: Array) -> bool
    static func depois(id: String) -> Array; static func falta(n: Dictionary, feitos: Array) -> Array
    static func proximo(ramo: String, feitos: Array) -> Dictionary
    static func abas() -> Array                                   # os ramos que são aba da Jornada, na ordem. As seis primeiras são as teclas da barra; daí em diante, 7 e 8 (`AbasDaJornada.tecla`)
    static func abre_com(ramo: String) -> Dictionary              # o nó que abre a aba: do tronco, ou da Exploração, nas Dungeons (`entrada`) e nas Ilhas (`marcador`)
    static func quantos(ramo: String, feitos: Array) -> Vector2i  # (já foram, de quantos), sem os que não acabam
`Arrumacao.da_aba(ramo) -> Dictionary` (`sistemas/arrumacao.gd`): id -> Vector2i(coluna, fileira), tirado do `pede` de cada nó. Quest nova se arruma sozinha; até 6 colunas e 3 fileiras cabem na tela sem arrastar. `Arrumacao.linha(de, ate)` é o traço entre dois nós.
`Progressao`, em `Jogo.progressao`, guarda o que se fez e o que se segue:
    func marcar(condicao: String, quantos := 1) -> void
    func feito(condicao: String) -> bool; func feitos() -> Array
    func passo_feito(id: String, n: int) -> bool; func quanto(id: String, n: int) -> Vector2i   # (já foi, precisa)
    func atual() -> Dictionary                    # o que ele segue ou, sem escolha, o que o jogo sugere; nunca {}
    func seguir(id: String) -> void; func largar() -> void; func seguindo() -> String
    func vezes(id: String) -> int                 # voltas de um nó que não acaba
    func passo_de_agora(n: Dictionary) -> int                # o primeiro por fazer
    func receita_de_agora(n: Dictionary) -> Dictionary       # a que ele pede; {} = não se faz com material, ou já está na mochila
    static func leva(r: Dictionary) -> Dictionary            # o custo mais a ferramenta de antes, que a melhoria gasta
    func ordem_de_agora(n: Dictionary) -> String             # o passo pra ler sozinho: antes de colocar, "Fabricar fornalha"
A recompensa de um nó entra na mochila quando ele se cumpre, antes de `objetivo_concluido`. Texto que quebra linha no `PainelObjetivo` passa por `_medir()`, senão ele pisca enorme.
A `Jornada` (`ui/jornada.gd`) tem as `AbasDaJornada` (`ui/abas_da_jornada.gd`, uma por ramo), a `Arvore` (`ui/arvore.gd`, o mapa da aba) e a `FichaDoNo` (`ui/ficha_do_no.gd`), sempre aberta. `ir_pra(id)` leva até um nó, na aba dele; `mudar_aba(ramo)` troca. Aberta, ela cai sempre no nó de agora. `abas.novas` são as que têm quest nova ou prêmio que a pessoa não olhou: só vale enquanto o jogo está aberto, não vai no save. `icone` de um nó é um item ou um dos `ui_` de `tools/icones_da_arvore.tscn`. `tests/test_arvore_na_tela.gd` reprova aba que não cabe na tela e nome que não cabe embaixo do nó.

Partida de antes da árvore (sem `concluidos` no save): `Passado.lembrar` (`sistemas/passado.gd`) diz o que ela já fez pelo que tem, vestiu, construiu e viu; nada disso comemora nem dá recompensa. Nó novo com condição que a partida já cumpriu também abre feito, em silêncio.

Quem faz a coisa acontecer emite `Eventos.fez`: `matou:<espécie>`, `achou:dungeon` (chegou a `Pegadas.ENTRADA` da boca de uma), `revanche` e `revanche:<dungeon>`, `venceu` (bicho que briga), `defendeu`, `aparou`, `dormiu`, `navegou`, `marcou`, `descobriu` (quadras do mapa), `colheu`, `plantou_muda`, `cresceu_muda`, `ergueu` (bloco) e `ergueu:parede`, `:telha`, `:escada` ou `:janela` (`Formas.parte`; vale com qualquer material, e `Progressao.COM_O_QUE` diz a receita que o quadro mostra). `Pegadas` (`sistemas/pegadas.gd`) emite `chegou:<ilha>`, `chegou:baia`, `entrou:caverna` `vestiu:casaco`, `vestiu:lampiao`, `vestiu:acessorio` e `vestiu:tres_acessorios`. Nunca ao abrir uma partida.

## Descobertas (`itens/descobertas.gd`, Node)
As receitas que a pessoa conhece, em `Jogo.receitas` (id -> true). Cada uma aparece, com um aviso curto, quando ela já teve na mochila tudo o que está no `custo` e a mesa da `estacao`. O que se aprendeu não se esquece.
    func visto(id: StringName) -> bool            # já passou pela mochila
    static func todas() -> Dictionary             # pra teste e foto
Ferramenta, arma ou escudo achado pronto vale como fabricado pra jornada (`fabricou:<id>`); material achado, não. Na lista aberta, receita nova entra no fim. Partida de quando objetivo travava receita: `data/jornada_antiga.json` guarda o que cada um liberava, e nada do que ela já via some; esse arquivo não muda mais. Só as receitas que estão nele dizem o que a pessoa já teve na mão: a que nasceu depois, não.

## ObjetoMundo (`mundo/objeto_mundo.gd`) e Estrutura (`sistemas/estrutura.gd`)
Tudo que fica fincado numa célula. Tipo novo = uma linha em `TIPOS` (natureza) ou `ESTRUTURAS` (construção) e o modelo em `mundo/modelos.gd`.
    func tapa(c: Vector3i) -> bool   # o corpo não atravessa esta célula dela; quem pergunta é Mundo.barra
    func golpear(item: StringName, quem: Jogador = null) -> String   # "" ou o motivo de não funcionar; null = o jogador desta máquina
    var rumo: Vector3                # quem bate é uma máquina: pra onde a próxima pancada empurra. Vale pra uma só

## Pomar (`mundo/pomar.gd`, Node3D), em `Jogo.pomar` e `Objetos.pomar`
O que alguém plantou. O que nasce com a ilha continua nos `Objetos`, pelo índice.
    const MUDAS: Dictionary                 # item da muda -> tipo de `TIPOS` que ela vira
    static func quantas() -> int            # mudas que caem de uma árvore: 0, 1 ou 2, 1,15 em média
    func pode_plantar(muda: StringName, p: Vector3i) -> String   # "" ou o motivo; o pedido é o `colocar` de sempre
    func plantar(muda: StringName, p: Vector3i) -> void
    func em(p: Vector3i) -> ObjetoMundo; func copa_em(p: Vector3i) -> String
    func crescer() -> void                  # sozinho, a cada 2 s, na ilha toda
    func pode_adubar(p: Vector3i) -> String; func adubar(p: Vector3i, com: StringName) -> String   # a regra do canteiro; só no que alguém plantou
    func adubada(p: Vector3i) -> bool       # já levou adubo; vai no save, no fim da linha do pé, só quando é sim
Fases: `muda_x` (pega com E), `meia_x` (aos 40% do tempo) e a árvore, em `Objetos.DIAS_PRA_RENASCER`. Só a última segura o corpo; ela espera se tem gente ou bicho a 2 m, bloco posto em cima ou `Peca` a 3 blocos (`LONGE_DA_CASA`). Plantada que se corta não renasce.
Save: `pomar`, com cada pé contado de `Mundo.MEIO`, a fase e quando foi plantado. Árvore nova = uma linha em `MUDAS`, três em `TIPOS`, `muda` na adulta, o item e o GLB `muda_x`.
`Objetos.em` e `Objetos.copa_em` respondem pelas duas.

## Construcao (`sistemas/construcao.gd`)
    func pode_colocar(id: StringName, p: Vector3i, dir := 0) -> String   # "" = pode
    func colocar(id: StringName, p: Vector3i, dir: int) -> void
    func quebrar(p: Vector3i) -> void        # qualquer célula dela
    func em(p: Vector3i) -> Estrutura        # qualquer célula dela
    func encaixe(id: StringName, mirada: Vector3i, dir: int, de: Vector3, face := Vector3i.UP) -> Dictionary   # {p, dir} de quem mirou ali
    signal entrou(e: Estrutura)
    signal saiu(e: Estrutura, quebrada: bool)   # false = o save foi recarregado
`p` é sempre o menor canto da construção (x, y, z). Na linha de `ESTRUTURAS`: `base` (tamanho em células, giro 0), `na_agua` (só na correnteza; a água passa por ela), `na_beira` (encostada na água), `parede` (vai no chão ou na parede: `dir` 4 a 7 = presa em `LADOS[dir - 4]`). Modelo montado: `Obras.obra(id)`.
    func estacoes_perto(pos: Vector3) -> Array[StringName]   # a mais perto primeiro

## EscadaDeCorda (`sistemas/escada_de_corda.gd`, extends Estrutura) e PoseDeEscada; `tests/test_escada_de_corda.gd` segura
Guarda só a célula de cima e o lado da parede (`giro` 4 a 7, como a tocha); `comprida` sai do buraco, e `celulas()` vai pra baixo. Não barra ninguém (`tapa` é falso).
Quem sobe e desce é o `CorpoVoxel`, com `escala = true` (só gente): `escada` é a em que ele está, ou null. Andar pra parede ou pular sobe, andar pra longe desce, parado fica, de lado sai.

## Peca (`sistemas/peca.gd`, extends Estrutura), Encaixe (`sistemas/encaixe.gd`, estático) e Casario (`sistemas/casario.gd`)
A casa de peças prontas. **Já não se fabrica: a casa é de bloco (§Vigamento, §Telhas, §Formas).** O código fica pra quem já tem: continua de pé, e quebrada devolve o material. Repete de 4 em 4 nos três eixos: módulo (fundação, piso, telhado) de 4 × 4 com 1 de altura, e parede de 3 × 3 na divisa. Peça nova = uma linha em `ESTRUTURAS` com `casa` ("modulo" ou "parede"), o desenho em `Carpintaria` e a receita na estação `mason`.
`celula` é o canto do miolo dela (3 × 3, ou 3 × 1 na parede), e por aí ela vai pro save, como qualquer construção. A beira de 1 em volta (pilar, borda) é dividida: `Mundo.ocupados` aponta pra quem chegou primeiro, e passa pra vizinha quando essa sai.
    Peca: func quina() -> Vector3i          # a célula do pilar de onde se conta tudo
          func miolo(c) -> bool; func prende(c) -> bool   # só dela; dá pra pregar tocha ali
          var aberta: bool                  # a porta (vai no save)
          static func e_peca(id) -> bool; static func forma(id) -> String
    Encaixe.achar(id, giro, raio, de, obras) -> Dictionary   # {p, dir} da vaga mais perto de onde se olha, ou {}; raio = Jogador.raio
    Encaixe.problema(id, p, dir, obras) -> String            # é o pode_colocar das peças
    Construcao.pecas: Array[Peca]; Construcao.no_canto(p) -> Estrutura; Construcao.vaga(j) -> Dictionary; Construcao.casario
Colocar peça é o pedido `peca`, com a vaga pronta. Segurar o botão põe uma só.
`Casario` junta num desenho só as peças do mesmo andar num pedaço de 32 m; a folha da porta é à parte.

## Repetidas (`sistemas/repetidas.gd`, em `Construcao.repetidas`); `tests/test_repetidas.gd` segura
Só na Leve: o que não anda nas construções iguais de um pedaço de 32 m (`Estrutura.parados()`: corpo, mastro, isolador) é um `MultiMesh`. A peça que foi pro monte fica com `layers` 0, e o nó e a malha dela continuam lá.
Quem troca a malha, o lugar ou a visibilidade de uma peça parada emite `Estrutura.mudou`, senão o monte fica com a de antes. Peça que anda fica fora de `parados()`. Construção cujo corpo se mexe entra em `SOLTAS`.
Cada desenho no celular só recebe 8 luzes. Onde chegam mais que `LUZES`, o monte se parte ao meio até caber, e no meio de muita tocha cada uma volta a ser a sua.
`Telhado` (`mundo/telhado.gd`): `aguas(modulos: Dictionary) -> Array` acha os maiores retângulos do conjunto, `altura(aguas, p: Vector2)` vale o mais alto deles. Dali saem cumeeira, quina, empena e as células duras.
`Molde` (`mundo/molde.gd`): desenho de caixas guardado solto, pra somar vários numa malha.

## Drop (`itens/drop.gd`)
    func configurar(id: StringName, n: int, atraso_coleta: float) -> void
A mão pega num raio de 1,5 m; com o ímã de cobre vestido, `RAIO_DO_IMA`, só o que está à vista e a pessoa não largou de propósito (`largado`). Item largado pelo jogador: atraso 2 s. Item em esteira não é puxado. Drops são salvos.

## NoChao (`itens/no_chao.gd`, Node3D): o desenho do item solto; `tests/test_no_chao.gd` segura
    func _init(malha: ArrayMesh); func passar(dt: float, caindo: bool) -> void; func bater(queda: float) -> void   # quica
    func prender(lugar: Transform3D, dentro: Transform3D) -> void   # parado e no tamanho de verdade: a flecha fincada
Tamanho e jeito saem da caixa do modelo: item novo não pede nada. O que é polido no modelo (`Malha.brilha`) reluz sozinho, se tem luz.

## Caido (`sistemas/caido.gd`, Node3D) e Caidos (`sistemas/caidos.gd`, em `Jogo.caidos`)
O corpo de quem desmaiou, com metade de cada pilha dentro. Um por desmaio, sem prazo pra sumir.
    Caidos: lista: Array[Caido]; deixar(quem: Pessoa, tem: Array, casaco: bool, veste := {}) -> Caido   # tem = [{id, n}]; veste = Inventario.veste(); vazio não deixa corpo (null)
    func perto(quem: Jogador) -> Caido; static func alcanca(quem: Jogador, c: Caido) -> bool   # 3 m, ou 4,5 m de dentro do barco
    func marcas() -> Array[Dictionary]       # {id, nome, lugar} pro mapa e pro facho; o id é negativo
    signal mudou                             # chegou um, ou um se esvaziou
    Caido: tem; casaco; serve_a(quem) -> bool (cabe algo na mochila dele?); acomodar() (acha onde deitar); conferir() (mexeram em volta?)
Ele não está em `Mundo.ocupados`: não barra ninguém nem construção. Quem escolhe entre ele, o barco e o que está na mira é `Interacao.alvo`. O que ele veste vem do boneco (`Boneco.vestir(veste)`).
Save: `{lista: [[x, y, z, giro, casaco, [[id, n]], veste]]}`, com x e z contados de `Mundo.MEIO`. O de quem visita leva mais dois: o número e o nome dele.

## Sono (`sistemas/sono.gd`, Node), em `Jogo.sono`
    func adiantar(segundos: float) -> void   # o mundo inteiro anda isto agora, em passos de meia esteira
Sistema novo que conta tempo: guarde a hora em `Jogo.tempo` e nada mais precisa. Se só dá pra contar por passo, entre no grupo `passa_junto` e tenha `adiantar(dt: float)`, senão ele para enquanto se dorme. Hoje: `Fabrica`, `Lago`, `Agua`, `Drops` e `Covil`.
    func usar(quem: Jogador, e: Estrutura) -> void   # o que a cama faz: marca que é nela que se acorda e, se der, deita
    func motivo(quem: Pessoa) -> String      # por que não dá pra dormir agora; "" = dá
    func levantar(quem: Pessoa) -> void      # só enquanto espera os outros deitarem
    func apagou() -> bool; func escuro() -> float; func passou() -> float   # a noite está passando; 0 a 1 da tela escura; 0 a 1 da noite
    func onde_acordar() -> Dictionary        # {onde, aviso} de quem desmaiou; sem `onde`, no centro da ilha; {} = nunca usou cama
    func ao_lado(e: Estrutura) -> Vector3    # onde ficar em pé encostado nela; INF = tapada
A noite só passa com todas as `Jogo.pessoas` com `dormindo`; passa em pedaços, com a tela escura, e salva no fim. `Pessoa.leito` é onde ela está deitada; o corpo continua em pé do lado. No save, a cama vai contada de `Mundo.MEIO`.
Com amigo na ilha, quem decide é o `Sono` de quem hospeda: `Junto.noite` (`NoiteNaRede`, `nucleo/noite_na_rede.gd`; `tests/test_noite_na_rede.gd` segura) manda a cada um deitar e a fase da noite, e o `Sono` de lá acompanha por `por_de_fora`. Quem parou de responder não segura a noite. O que a noite muda chega como sempre, por `Junto.coisas`, `mudancas` e `itens`.
`Cortina` (`ui/cortina.gd`) é a tela escura, com a lua, e segura o que se aperta enquanto ela dura; `PoseDeDormir` deita o boneco no `leito`, pelas medidas do `cama.glb`.
`Fauna.amanhecer()`: some o lobo que só veio pela noite. `Status.dormir(segundos)`: a fome cai o mesmo, com um piso, e a vida volta um pouco.

## Fabrica (`sistemas/fabrica.gd`, Node)
O único lugar que faz a produção andar: energia, máquina, esteira e irrigação, nesta ordem, a cada passo.
    var energia: Energia
    func peca(e: Estrutura) -> RefCounted    # Maquina, Bau, Esteira, Filtro, Quebrador, Colocador, Funil, Composteira, Portal ou null
    func eletrificar(e: Estrutura) -> Dictionary   # a fornalha a lenha vira elétrica no mesmo lugar; devolve o que estava no fogo
Salva como `fabrica`: os fios e o conteúdo de cada peça, pela célula. Quebrou, o conteúdo e os fios caem no chão. Fornalha gravada sem `combustivel` é de antes do carvão: se estava numa rede com roda ou gerador, abre elétrica.
Com a tela de uma máquina aberta o mundo para, mas a `TelaMaquina` continua chamando `passo`.

## Energia (`sistemas/energia.gd`, RefCounted)
    const ALCANCE := 12.0
    func pode_ligar(a: Estrutura, b: Estrutura) -> String   # "" = pode
    func ligar(a: Estrutura, b: Estrutura) -> void
    func soltar(a: Estrutura, b: Estrutura) -> bool         # tinha fio?
    func recalcular(todas: Array, fontes: Array) -> void    # só quando algo entra, sai, liga ou muda de estado
    func energizado(e: Estrutura) -> bool                   # a rede dela gera alguma coisa
    func rede(e: Estrutura) -> Rede                         # null = não está ligada em nada
    func molhado(e: Estrutura) -> bool
`Rede` (`sistemas/rede.gd`): `gera`, `usa` (inteiros), `dentro` (quem está nela) e `passo()`, de 0 a 1. Faltou força, tudo na rede anda mais devagar, na proporção, e nada desliga. A conta é pelo que está ligado, trabalhando ou não. Quem dá tem `fonte` em `ESTRUTURAS` (roda 6, gerador 4), quem gasta tem `usa` (portal 6, triturador 4, serraria 3, fornalha elétrica 2, o resto 1; esteira 0 = só precisa de energia): quem pergunta usa `e.forca()` e `e.gasto()`. `tests/test_forca.gd` segura.
`Fabrica.quanto(e)` diz a que passo ela anda (0 = parada), e `Fabrica.desligar(e, sim)` é a chave: `e.desligada` para e sai da conta, mas o fio passa por ela; vai no save. `LinhaDaRede.de(e)` é a linha de quem mira.
Fonte → fio → máquina. Sem "raio mágico". Tem ponta de fio quem tem `fio` (Vector3, a partir da posição) em `ESTRUTURAS`. Esteira passa energia por contato. Quem não pode ter fio e merece explicação leva `sem_fio` (o recado).

## Despensa (`sistemas/despensa.gd`, tudo estático); `tests/test_oficina_puxa_do_bau.gd` segura
    const ALCANCE := 8.0
    static func baus(quem: Jogador) -> Array[Inventario]      # o que a oficina alcança, o mais perto primeiro
    static func contar(baus: Array[Inventario]) -> Dictionary  # id -> n
    static func guardar(pedido) -> String                     # `Interacao.guardar_perto()`: da mochila pros baús, só o que eles já têm; a barra e o corpo ficam. Devolve a frase
    static func conta(p: Vector3i, bau: Bau) -> bool          # false = baú do mundo que ninguém abriu
Só baú (`Bau`): máquina, funil e dungeon ficam de fora. Baú que nasce no mundo se reconhece pelo lugar (ruínas, `Ilha.baus`, `Ravinas`), e passa a contar quando alguém abre (`Bau.aberto`, que vai no save). Lugar novo que ponha baú no mundo tem que entrar em `Despensa._nasceu_no_mundo`.

## Maquina (`sistemas/maquina.gd`, RefCounted), Bau (`sistemas/bau.gd`) e Esteira (`sistemas/esteira.gd`)
Os três têm: `aceita(id) -> bool`, `inserir(id, n) -> int` (a sobra), `tirar(id, n) -> int` (quantos saíram), `proximo() -> StringName` (o que uma esteira levaria, ou &""), `conteudo() -> Dictionary` (id -> n), `salvar() -> Dictionary`, `carregar(d)`.
    Maquina: var entrada: Dictionary, var saida: Dictionary, func processar(dt: float, ligada: bool) -> void, func motivo(ligada: bool) -> String   # "" = trabalhando
    Fornalhas (`Maquina.FORNALHAS`): `fornalha` queima, `fornalha_eletrica` pede fio e funde na metade do tempo (`fundir_segundos`). Três lugares, &"entra", &"fogo" e &"sai":
             func lugar(onde) -> Dictionary; `aceita`, `inserir` e `tirar` levam `onde` no fim. Sem ele, como a esteira faz, o que queima vai pro fogo e o resto pra entrada.
             static func queima(id) -> float   # `queima` em data/itens.json, em madeiras: madeira 1, carvao 4, carvao_pedra 6
             LENHA_S = 8 (uma madeira na fornalha), QUEIMA_S = 240, um dia (no gerador); resta e cheio (segundos de fogo), feito() (0..1), fazendo() -> StringName
             O fogo só gasta enquanto funde. Na elétrica, madeira que chega vira carvão, e carvão que chega pela esteira passa direto pro `sai`.
    Esteira: var item: StringName, var andou: float (0..1), var dir: Vector3i. Um item por segmento.
## Braco (`sistemas/braco.gd`, RefCounted), Quebrador, Colocador, Funil e Filtro (`sistemas/`); `tests/test_quebrador.gd`, `test_colocador.gd`, `test_funil_e_filtro.gd` e `test_farm_sozinha.gd` seguram
Máquina que age na célula da frente (`dir`, como a esteira). Fala a língua de cima, e mais `processar(dt, ligado)`, `trabalhando` e `motivo(ligado)`, como a `Maquina`.
    func frente() -> Vector3i; func problema() -> String   # "" = tem o que fazer ali agora
Quebrador: `ferramenta`, uma só, que não gasta e que a esteira não leva. Um golpe a cada `GOLPE_S`, quantos a `Regua` mandar. Só o que nasceu com a ilha (`NATURAIS`, fora de `Mundo.diferencas`), árvore com `copa` e canteiro maduro. Nunca em dungeon, nem depois do chefe.
Funil: junta do chão a até `LONGE`, no máximo `CABE`, e só entrega ao que está atrás; `aceita` é sempre false. Não pede energia.
Filtro (extends Esteira): `escolhido` segue em frente, o resto sai pro lado que receber (`Esteira.saidas()`); sem saída, espera.
Colocador no mundo: `ColocadorVivo`, a gruazinha. `na_pinca()` é o que ela segura, `postos` conta quantas já pôs (é como o desenho sabe que soltou), e `ida(parte)` vai de 0 (parada, tudo dentro da própria célula) a 1 (no chão da frente).
No filtro, `lado` é por onde o resto sai agora (quem acha é o `Transporte`), e quem escolhe é o pedido `escolher`, com `que`. `corre` na linha de `ESTRUTURAS` = vale como esteira: energia por contato, emenda e `Carga`. No mundo: `FunilVivo` e `FiltroVivo`.
Quem passa as coisas de uma peça pra outra é `Transporte` (`sistemas/transporte.gd`), por ordem da `Fabrica`.
No mundo, quem mexe o braço, as engrenagens e a luz é `QuebradorVivo` (`sistemas/quebrador_vivo.gd`): só lê a conta, e `angulo(parte, bate)` cai em `bate` no instante do golpe. Peça viva de um GLB se separa pelo começo do nome: `Obras.VIVAS` e `Obras.viva(id, comeco, pivo)`. Todo desenho vivo herda `MaquinaViva` (`sistemas/maquina_viva.gd`): só anda com `a_vista()`, a menos de 45 m da câmera. Na qualidade Leve entra o modelo `<id>_leve`, de até 1,5 mil triângulos e com os mesmos nomes de peça; peça miúda passa por `Obras.miuda` (sem sombra, some de longe). A tela é o `PainelDentro` (`ui/painel_dentro.gd`): máquina nova de braço = uma linha em `TITULO`, `APAGADO` e `QUANTOS`.
Colocador: até `TIPOS` coisas, `CABE` de cada; põe a primeira que couber na frente. O que passa de `GUARDA` é o que `proximo()` dá à esteira que sai dele. Adubo: com planta crescendo na frente ele vem antes, o melhor primeiro, e uma vez por planta (`adubada`, seja quem for que adubou). Com a frente vazia e nada de plantar dentro, adubo entra além de `CABE`: a muda pode estar atrás dele na esteira.

## Moinho (`sistemas/moinho.gd`, RefCounted), TorreDoMoinho (extends Estrutura) e MoinhoVivo; `tests/test_moinho.gd` segura
A torre é a construção `moinho`, de 5 x 5 x 10, com frente; a pá é o item `pa_moinho`. `Moinho` fala a língua das peças da `Fabrica`: `pas` (0 a `CABE`), `problema` ("" = pega vento) e `trabalhando`. A força dele é `TorreDoMoinho.forca()`, 1 por pá, e não o `fonte` da tabela.
    static func pode(obras, p, giro) -> String      # céu aberto, espaço pras pás e longe de outro moinho; `Construcao.pode_colocar` pergunta aqui
    static func vento(mundo, p, giro) -> String     # o mesmo, sem o outro moinho; a `Fabrica` confere a cada `OLHA_S`
    static func na_mira(j: Jogador) -> Estrutura    # com a pá na mão: a torre, ou o eixo a até `LONGE` do chão
    Interacao.prender(autor) -> String              # "" = prendeu; de mão vazia, usar a torre tira a última
`Obras.helice(n)` é o cubo com n pás numa malha só, e `Obras.pa_em(k)`, o lugar de cada uma (`Moinho.ORDEM`: uma em frente da outra). `MoinhoVivo.volta(pas, anda)` é quanto gira por segundo: número ímpar puxa pra um lado e gira torto.
Construção larga se usa contando da parede: `ObjetoMundo.pra_encostar()`. O que cada construção guarda dentro nasce em `Pecas.nova(e)` (`sistemas/pecas.gd`).

## Quadro de força: QuadroVivo (`sistemas/quadro_vivo.gd`), TelaQuadro, LinhaDoQuadro e BarraDeForca (`ui/`); `tests/test_quadro.gd` segura
A construção `quadro_forca` se liga como um poste. `Eventos.quadro_aberto(e)` abre a `TelaQuadro`; `Rede.grupos()` é a lista dela, por tipo, já na ordem: `{tipo, nome, n, forca, da, ligado, chave}`. Com a tela aberta ninguém troca de lugar.
    Interacao.desligar(quadro, tipo, sim) -> String   # a chave do grupo; pedido `desligar`. Só quem tem `Rede.tem_chave(tipo)`
    static func QuadroVivo.luz_de(r: Rede) -> String; static func grau_de(r: Rede) -> float   # a luz e o ponteiro; amarelo a partir de `PERTO` (85%)
Quem quer liga e desliga em outra coisa usa o mesmo `Fabrica.desligar(e, sim)`. Tela que anda com o direcional do controle põe quem recebe em `Controle.direcional` ao abrir, e tira ao fechar; `Controle.por_cursor(tela, onde)` leva o cursor.

## Composteira (`sistemas/composteira.gd`, RefCounted) e ComposteiraViva; `tests/test_composteira.gd` e `test_composteira_no_jogo.gd` seguram
Fala a língua das máquinas. Uma planta (`Composteira.serve(id)`: muda, cipó ou semente) vira um `composto` em `LEVA_S`; até `CABE` plantas de `TIPOS` tipos e `CABE_PRONTO` compostos. Não usa energia, e `proximo()` só dá o composto. `feito()` (0 a 1) é a altura da pedra.
`ComposteiraViva` só lê a conta: `volta(parte)` é quanto o tambor girou, sempre em voltas inteiras, pra janela parar na frente. O modelo sai de `composteira/definitivo.py`, nas simulações.

## Triturador (`sistemas/triturador.gd`, extends Maquina), TrituradorVivo e Roleta (`ui/roleta.gd`); `tests/test_triturador.gd` e `test_triturador_no_jogo.gd` seguram
`MOI` diz o que entra e o que sai: um minério vira um triturado, ou dois. O triturado funde como o minério (receitas próprias, de `estacao` "furn") e não volta pro triturador.
    var chance: float; static func chance_com(r: Rede) -> float   # MENOS (1 em 4) sem sobra, MAIS (1 em 2) com SOBRA ou mais; quem põe é a `Fabrica`, a cada passo
    func ponteiro() -> float                     # 0 a 1: onde o ponteiro está. De 0 até `chance` é a fatia do dobro, e ele para no próprio sorteio
    var dobrou: bool; var moidos: int            # o último saiu em dobro?; quantos já saíram: é como o desenho sabe a hora do sino
    static func dizer(r: Rede) -> String         # a chance escrita, e o que falta pra ela subir
Máquina que rende diferente do que a receita diz troca `Maquina._vezes()`. O sorteio de agora vai no save. No save da `Maquina`, `fazendo` é o número da receita (`n`), e não o lugar na lista: receita nova de fornalha ganha número a partir de `NOVAS`, senão quem fechou no meio de um lingote abre em outro.
`TrituradorVivo.grau(onde, chance)` vira o ponto da volta em ângulo, no modelo e na tela; `fatia(chance)` é a malha dourada. As canecas são um `MultiMesh`. O modelo sai de `triturador/definitivo.py`, nas simulações.

## Travessia (`sistemas/travessia.gd`, CanvasLayer), em `Jogo.travessia`, e Redemoinho (`ui/redemoinho.gd`); `tests/test_travessia.gd`, `test_travessia_grande.gd` e `test_travessia_ar.gd` seguram
Levar alguém de um canto do mundo a outro de uma vez. Quem pula longe com `_pular_pra` vê o chão brotar; isto não.
    func levar(quem: Jogador, onde: Vector3, olhar: float) -> void   # onde = os pés, num lugar em que se cabe; olhar = pra que lado ele fica virado, como o `_yaw`; na 3ª pessoa a câmera chega de frente. Uma por vez
    func ativa() -> bool; func fechado() -> float   # 0 = tela livre, 1 = toda coberta
    signal chegou(quem: Jogador)             # a tela começou a abrir
`FECHA`, `MONTA`, `ABRE`: a tela se fecha com o mundo parado; coberta, a ilha de lá se levanta (`garantir_em`), a pessoa muda (`Jogador.atravessar`, que larga tudo o que estava fazendo) e o que se vê se monta inteiro (`Principal.quem_monta()`: todos têm `montado()`); desenha uns quadros por trás e abre. Enquanto dura, ninguém a fere e nenhum aperto vale. O ar já é o de lá (`Clima.chegar()`).

## Portal (`sistemas/portal.gd`, RefCounted), Portais (`sistemas/portais.gd`, em `Jogo.portais`), PortalVivo e TelaPortal (`ui/tela_portal.gd`); `tests/test_portal.gd`, `test_portal_modelo.gd`, `test_portal_na_tela.gd` e `test_portal_viagem.gd` seguram
`Portal` é a peça da `Fabrica`: `nome`, `destino` (a célula do outro) e `aberto` (0 a 1, a tampa). Vai no save dela. `Portais` conhece todos:
    var lista: Array[Estrutura]; signal mudou    # entrou, saiu, trocou de nome, de chave ou de destino
    static func de(e: Estrutura) -> Portal; func outros(e) -> Array[Estrutura]; func destino(e) -> Estrutura   # null = nenhum, ou já não existe
    func problema(a, b) -> String            # "" = dá pra ir: os dois ligados, e força em pelo menos um. `motivo` olha também se tem onde sair, e custa mais
    static func saida(e) -> Vector3          # em pé na frente, ou no lado livre; INF = tudo tapado
    func sugerir(e) -> String                # um nome pelo lugar, que nenhum outro tenha
    func batizar(quem, e, nome) -> String; func chave(quem, e, ligar) -> String; func atravessar(quem, e, pra) -> String   # pedido `portal`; "" ou o motivo
    func marcas() -> Array[Dictionary]       # {nome, lugar, ligado}, pro mapa e o minimapa; não são marcadores de ninguém. Quem desenha usa `Portais.no_mapa()`, vazio sem partida
A alavanca é `Fabrica.desligar`. Quem atravessa deixa este virado pra lá; e o de lá, se não ia a lugar nenhum, virado pra cá. Não se põe dentro de dungeon. Ilha com portal é levantada antes de a partida abrir, como a que tem qualquer construção.
`PortalVivo` só lê a conta. As voltas de cada engrenagem saem dos dentes (`DA_PEQUENA`, `DO_ANEL`, `DA_MANIVELA`). O modelo sai de `portal/definitivo.py`, nas simulações, com os eixos.

## Aquecimento (`nucleo/aquecimento.gd`); `tests/test_aquecimento.gd` segura
No OpenGL, o motor só prepara o desenho de um material na primeira vez que ele aparece, e o quadro espera: no celular eram de meio a um segundo e meio no meio da luta. A `Principal` põe um `Aquecimento` na câmera ao abrir; vindo do menu, é atrás da tela de carregar, uma tinta a cada dois quadros, o primeiro caso de luz num e os outros três no outro (`aos_poucos`, `quantas()`, `mostrar(k)`), antes de o próprio mundo aparecer. As tintas do mundo montado ele colhe sozinho (`colher_do_mundo(raiz)`), estejam ou não na vista: o motor só prepara o que a câmera vê. Tinta de coisa que só nasce depois entra na lista. Cada tinta da lista aparece uma vez, miúda demais pra se ver, com e sem luz do lado, no sol e no escuro (`Mundo.SEM_SOL`), que são quatro preparos. O motor guarda o preparo no aparelho, então o preço é da primeira abertura depois de instalar.
**Efeito de luta com material novo** entra lá: uma linha em `_efeitos`, ou a tinta numa função estática (`Sapo.tinta_da_lingua()`). Material padrão com o mesmo jeito (sombra, transparência, cor de vértice, profundidade) divide o preparo: cor e aspereza não contam. Efeito de cor chapada, sem luz, usa a `TintaLisa` (`sistemas/tinta_lisa.gd`), que já está preparada: `TintaLisa.new(cor, {"do_vertice": true})`, com as chaves do `lisa.gdshader`; `albedo_color` troca a cor.

## Carregando (`ui/carregando.gd`); `tests/test_carregando.gd` segura
A tela de quem espera a ilha ficar pronta. O menu abre (`Carregando.abrir(onde, primeira, capa)`), ela fica na raiz enquanto a cena troca, e quem monta a partida diz em que pé está e fecha. `Carregando.atual`: a que está na tela, ou null.
    func parte(qual: String, de: float, ate: float) -> void   # começou esta parte de `FALAS`; o feito vai até `de` e ela termina em `ate`, de 0 a 1. A barra nunca volta
    func fechar() -> void                                     # enche, some em `SOME_S` e solta os comandos na hora
Parte nova = uma linha em `FALAS`: `[ícone, frase]`, a primeira diz o que ela é. `primeira_vez()` e `preparou()` guardam a última versão do jogo que já preparou os efeitos neste aparelho.
**A abertura em passos** (`tests/test_abrir_em_passos.gd` segura): com a tela na frente, a `Principal` para num quadro a cada `_parte(...)`, com a árvore pausada e o que roda na pausa calado, e só solta tudo quando a tela sai. Sem ela, o mesmo código roda inteiro no `_ready`. Passo novo que pesa: `await _parte(...)` antes dele. O que se enche jogando em volta de quem joga tem `montado() -> bool` e entra em `Principal.encher_em_volta()`: atrás da tela ele enche até a vista. Conta comprida que não toca em nó: `await _fora(conta)`, que roda em outra linha; quem é de fora da `Principal` recebe isso num parâmetro `fora`, que por padrão é `Berco.na_hora` (`Berco.nascer`, `Ravinas.nascer` e `preparar`, `Masmorras.preparar`). Com a tela na frente, `Salvar.salvar()` devolve `ERR_BUSY` e não grava. `Salvar.carregar()` responde na hora; `carregar_em_passos(fora, respira)` é o da tela.

## Qualidade (`nucleo/qualidade.gd`, tudo estático)
`Qualidade.LEVE`, `MEDIA`, `ALTA` e `NIVEIS[n]`: `{escala, vista, miudo, relva, sombra, tocha, divisoes, brilho, canto}` (`tocha` = um `Fogo.Sombras`: `SEM`, `PERTO` ou `TODAS`, quais das presas fazem sombra; muda na hora por `Fogo.mudar_sombra(modo)`). `nivel() -> int` e `agora() -> Dictionary` leem a opção `"qualidade"` (-1 = pelo aparelho). Quem muda a opção emite `Eventos.qualidade_mudou`. Quem aplica é a `Principal`: `desenhar_com(q: Dictionary)`.

## Toque (`ui/toque.gd`)
`Toque.usando` (estático): no celular, ou no PC com `-- --toque`. `Toque.mira`: o último dedo no mundo. `Toque.recuo()`: folga dos lados, por causa do corte da tela.
`Toque.direto()` (estático): o modo touch está ligado (opção `modo_toque`: 0 = split, 1 = touch). `Toque.apontando` (estático): no modo touch, há um dedo mirando, e aí a mira é `Toque.mira` em qualquer visão; sem dedo, é o centro.
`centro(nome) -> Vector2` e `lugar(nome) -> Rect2`: onde está um botão: `direcional`, `agir`, `quebrar`, `girar`, `pular`, `rolar`, `defender` (só com escudo no braço), `lampiao` (só com ele na cintura), `usar`, `mochila`, `camera`, `pausa`, `mapa` (o próprio minimapa), `objetivo`, `slot0` a `slot5`. `a_vista(nome) -> bool`. `arrumar(tela: Vector2)` põe todos no lugar.
Lugar e tamanho de cada um saem de `LugaresToque` (`ui/lugares_toque.gd`, estático): o padrão mais o que a pessoa arrumou no `EditorToque`, guardado na opção `botoes` por modo. Botão novo = uma linha em `LADOS` e outra em `todos()`; e o que chega depois de a pessoa já ter arrumado os dela (`NOVOS`) procura a vaga livre mais perto do padrão. `Toque.editando`: o editor está aberto.
Como o controle, só traduz dedo pra ação ou tecla que já existe. No jogo o dedo não vira mouse; nos menus vira.

## Tamanhos (`ui/tamanhos.gd`, tudo estático), Oficina (`ui/oficina.gd`) e BotaoDedo (`ui/botao_dedo.gd`)
As medidas das telas de mexer com a mão. No PC devolvem o número que recebem; no celular, o que o dedo acerta.
    const ALVO := 84.0   # 9 mm no aparelho do dono
    static func letra(pc: int) -> int
    static func lado(pc: int) -> int                      # ícone
    static func slot(pc: int) -> int                      # catorze deitados cabem na largura: a barra e seis do baú
    static func da_barra(tela: Vector2) -> int            # o lado de cada lugar da barra de jogar, no dedo
    static func slot_da_mochila(pc: int) -> int           # treze deitados: a barra e os cinco do corpo, com as abas do lado; nunca maior que `slot`, nem menor que `SLOT_MIN`: em tela estreita (`apertada()`) quem encolhe são as abas e os vãos, por `folga(de_sempre, na_apertada)`.
`CorpoNaMochila.new(grade, retrato, lado)` (`ui/corpo_na_mochila.gd`): o boneco e os lugares em volta. `LUGARES` tem o nome de cada um e o que ele diz vazio (`Slot.diz`: dica no mouse, linha de ajuda no dedo). `casa(nome, slot)` põe um nome em cima de um lugar.
    static func botao(b: Button, largura := ALVO) -> Button
    static func placa(dona: Node, cheio := false) -> PanelContainer   # a placa da tela; `cheio` estica até `Toque.recuo()`
`PainelFornalha.new(maquina)` (`ui/painel_fornalha.gd`): os lugares da fornalha dentro da `TelaMaquina`; `lugares[onde]` são os slots, um pra cada coisa diferente que houver.
`BotaoDedo.new(desenho, nome)`: desenho em cima, nome embaixo; `desenho` é um traço ou o id de um item. `Mochila.oficina` é a aba das receitas: `abrir(estacao)`, `refazer()` (só aqui a ordem muda), `atualizar()`.
Lista que rola: tudo que está dentro de um `ScrollContainer` e recebe toque (cartão, botão, `PanelContainer`) leva `mouse_filter = MOUSE_FILTER_PASS`, senão o arrasto do dedo morre nele. O dedo só vira rolagem depois de 12 pixels (`gui/common/default_scroll_deadzone`).

## Teclas (`nucleo/teclas.gd`; `tests/test_teclas.gd` segura)
O padrão, que a pessoa troca nas opções:
WASD mover · Espaço pular/nadar · Shift correr · C rolar · clique esq. quebrar/usar item · clique dir. colocar, ou defender com arma, ferramenta ou nada na mão e o escudo no braço · E interagir · Tab inventário · 1–8 e scroll barra · Shift+scroll zoom (3ª) · V câmera · M mapa · J jornada · Q largar item · L acende e apaga o lampião da cintura · R gira a construção · F5 salvar · F6 carregar · Esc fechar/pausar

Controle: analógico esq. mover (apertar = correr) · analógico dir. olhar (apertar = câmera) · RT quebrar/usar · LT colocar ou defender, como o clique dir. · A interagir, ou pular se não tem com quê · B largar · X rolar, ou girar a construção se há uma na mão · Y mochila · LB/RB barra · direcional ↑↓ zoom, ← mapa, → lampião · Back jornada · Start pausar.
Nos menus: analógico esq. move o cursor, A clica, X clica com o direito, B fecha, analógico dir. rola, e na Jornada LB/RB trocam de aba (no teclado, 1–8).
`nucleo/controle.gd` traduz botão pra ação; só o que se lê a cada quadro (mover, e RT e LT quando são de bater e colocar) está no InputMap. Tem que ser o último nó da cena.

    Teclas.da(acao, controle := false) -> int       # o código; NENHUMA só em "defender", que então usa a de colocar
    Teclas.trocar(acao, codigo, controle := false) -> String  # troca, guarda e devolve o que dizer; recusou = nada muda
    Teclas.voltar_ao_padrao(controle := false)
    Teclas.apertou(no, evento, acao) -> bool        # pra tela que abre e fecha por tecla: num campo de texto, letra é só letra
    Teclas.nome(codigo, controle := false) -> String
    Teclas.dizer("{rolar} rola. Segure {o defender}") -> String   # como a pessoa está jogando agora: "C rola. Segure o botão direito", "X rola. Segure LT"
Ninguém compara tecla no código: é sempre a ação. Ação nova: o evento padrão no `project.godot`, a linha em `ASSUNTOS` e em `NOMES`, e, se tiver botão próprio no controle, em `ASSUNTOS_DO_CONTROLE` e `NO_CONTROLE`; se divide o botão com outra, em `JUNTO` (as tabelas moram em `nucleo/comandos.gd`, e o `Teclas` as mostra com o mesmo nome). No controle não sobrou botão livre: a próxima divide. Se o padrão dela já estiver em uso na máquina da pessoa, ela ganha uma letra livre sozinha.
Texto com tecla passa por `dizer` (também `{andar}` e `{barra}`); nome de tecla escrito à mão reprova em `tests/test_dicas_e_teclas.gd`. Dica de comando de luta se marca por jeito de jogar (`Dicas._aqui`): quem aprendeu no dedo vê de novo no teclado. A dica mora no alto da tela, tem até 72 letras, some depois de 5 a 9 s e a mesma só volta 2 min depois (`Dicas.VOLTA_S`); a opção `dicas` desliga. Aviso de perigo não é dica: vai por `Eventos.aviso`.
Tela de opções: `ui/tela_opcoes.gd`, na pausa e no menu, em quatro abas (`SOM`, `VIDEO`, `JOGO`, `CONTROLES`; `mostrar(aba)`, `grades[aba]`; `TelaOpcoes.ultima` lembra a aba até fechar o jogo). O desenho das abas é `ui/abas_das_opcoes.gd`, e a barra que não anda quando o dedo rola a lista, `ui/barra_que_rola.gd`. Opção nova: a linha em `Opcoes.PADRAO` e a montagem na aba dela; `tests/test_abas_das_opcoes.gd` segura que no celular nenhuma aba rola.
Tela: `ui/tela_controles.gd`, dentro da `TelaOpcoes`, só no PC. Esperando um botão do controle, ela põe quem ouve em `Controle.escuta`.
Fixos: Esc e Start, a roda do mouse, os analógicos e, dentro das telas, A, B e X. `Eventos.teclas_mudaram` avisa quem escreve tecla na tela. Nas opções: `teclas` e `botoes_do_controle`, só com o que saiu do padrão.
