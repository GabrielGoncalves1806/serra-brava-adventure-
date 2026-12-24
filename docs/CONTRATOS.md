# Contratos

Leia só as seções que a tarefa citar. 1 bloco = 1 unidade = 1 m. Y é pra cima.

## Pastas
    scripts/nucleo/  mundo/  jogador/  itens/  sistemas/  ui/
    data/  assets/icones/  tests/  tools/

## Autoloads (só estes quatro)
No `project.godot` o caminho leva `*` na frente; sem ele o nome não vira global.
- `Eventos` – só sinais:
  `bloco_mudou(p: Vector3i)`, `inventario_mudou()`, `aviso(texto: String)`, `item_fabricado(id: StringName)`, `construido(id: StringName, p: Vector3i)`, `dia_mudou(dia: int)`, `estacao_aberta(estacao: StringName)`, `ferido(dano: float)`, `extraiu(id: StringName)`, `plantou(cultura: String)`, `objetivo_concluido(id: String)`, `jornada_mudou()`
- `Dados` – `item(id: StringName) -> Dictionary`, `receitas() -> Array`, `objetivos() -> Array`, `const_(chave: String) -> Variant`, `nome(id) -> String`, `icone(id) -> Texture2D`
- `Jogo` – `semente: int`, `mundo: Mundo`, `jogador: Jogador` (o desta máquina), `pessoas: Array[Pessoa]` (todas na ilha), `mais_perto(p: Vector3) -> Pessoa` (no plano, sem altura), `inventario: Inventario`, `drops: Drops`, `construcao: Construcao`, `fauna: Fauna`, `tempo: float` (segundos jogados), `concluidos: Array` (ids de objetivo; quem escreve é a `Progressao`), `progressao: Progressao`, `pausado: bool` (estou num menu), `em_rede: bool` (menu aberto não para o mundo), `pausar(valor: bool)`
- `Salvar` – `salvar() -> Error`, `carregar() -> bool`, `partidas() -> Array[Dictionary]`, `comecar(nome: String, semente: int) -> void`, `abrir(qual: String) -> bool`, `apagar(qual: String) -> void`

## Persistência
Todo sistema com estado entra no grupo `persistente` e tem:
`id_save() -> StringName`, `salvar() -> Dictionary`, `carregar(d: Dictionary) -> void`.
Um arquivo por partida em `user://partidas/`: `{"versao":1,"nome":s,"semente":n,"sistemas":{id_save: dados}}`. O `user://save.json` de antes das partidas vale como mais uma.
`partidas()`: `{caminho, nome, dia, quando, serve}`, da última jogada pra mais velha; `serve = false` = quebrada ou de outra versão. Listar nunca mexe em arquivo.
Quem monta a partida é `nucleo/principal.gd`. Teste usa arquivo próprio, nunca o save de verdade.
Grava em `save.tmp` e renomeia. Versão desconhecida: não sobrescreve.

## Opcoes (`nucleo/opcoes.gd`, tudo estático)
    static func pegar(chave: String) -> Variant   # geral, efeitos, musica (0..1), sensibilidade, inverter_y, campo_visao
    static func mudar(chave: String, valor: Variant) -> void   # vale na hora
    static func guardar() -> void                 # user://opcoes.cfg, fora do save
Canais de áudio: `Efeitos` e `Musica`, em `default_bus_layout.tres`.

## Sons (`sistemas/sons.gd`)
    static func tocar(nome: String, onde := Vector3.INF) -> void   # INF = sem lugar; sem cena montada, não faz nada
    static func golpe(tipo: String, onde: Vector3, quebrou: bool) -> void   # tipo de objeto, bicho ou material
    static func laco(nome: String, volume: float, alcance: float) -> AudioStreamPlayer3D   # som contínuo pra pendurar num nó
Som novo = uma linha em `LISTA` e `assets/sons/<nome>_1.wav` (até `_n`, sorteado).

## Blocos
`enum Bloco { AR, GRAMA, TERRA, PEDRA, AGUA, COBRE, ESTANHO, FERRO, RUINA }`

## Mundo (`mundo/mundo.gd`, class_name Mundo)
    const TAM := Vector3i(128, 64, 128)
    const CHUNK := 16
    const NIVEL_AGUA := 32
    func bloco(p: Vector3i) -> int          # fora do mapa = AR; y < 0 = PEDRA
    func definir_bloco(p: Vector3i, id: int) -> void   # emite bloco_mudou
    func solido(p: Vector3i) -> bool        # AR e AGUA não são sólidos
    func barra(p: Vector3i) -> bool         # o corpo não passa: sólido, objeto sólido ou borda do mapa
    var ocupados: Dictionary                # Vector3i -> ObjetoMundo fincado ali
    func altura(x: int, z: int) -> int      # y do primeiro ar acima do sólido mais alto
Save: só os blocos diferentes do gerado.

## Gerador (`mundo/gerador.gd`)
    static func gerar(semente: int) -> PackedByteArray        # índice = x + z*128 + y*128*128
    static func objetos(semente: int, blocos: PackedByteArray) -> Array[Dictionary]  # {tipo, pos: Vector3i}
Mesma semente = mesmo resultado. Proibido `randi()` global.

## MalhaChunk (`mundo/malha_chunk.gd`)
    static func construir(mundo: Mundo, c: Vector3i) -> ArrayMesh   # só faces expostas; null se vazio

## CorpoVoxel (`jogador/corpo_voxel.gd`, extends Node3D)
    var largura := 0.6
    var altura := 1.8
    var no_chao: bool
    func mover(desejo: Vector3, dt: float) -> void
Colisão AABB contra a grade, eixo por eixo; sobe 1 bloco sozinho; gravidade; se nascer ou cair encostado em parede, é empurrado pra fora (nunca fica preso). Jogador e animais usam isto. Sem CharacterBody3D.

## CameraRig (`jogador/camera_rig.gd`)
    enum Modo { PRIMEIRA, TERCEIRA, CIMA }     # V troca nesta ordem; só na de cima o cursor é solto
    func girar(delta: Vector2) -> void
    func aproximar(passos: int) -> void        # 3ª pessoa 3..12 m, de cima 12..44 m
    func alternar() -> void
    func direcao(entrada: Vector2) -> Vector3  # WASD relativo à câmera; (0,-1) = frente

## Mira (`jogador/mira.gd`)
    func raio(origem: Vector3, dir: Vector3, alcance: float) -> Dictionary
    # {} ou {bloco: Vector3i, normal: Vector3i, objeto: ObjetoMundo|null}; DDA na grade + objetos
`Jogador.alvo` tem o mesmo formato e ganha `bicho: Animal` quando há um na frente e ao alcance.

## Animal (`sistemas/animal.gd`) e Fauna (`sistemas/fauna.gd`)
    func apanhar(dano: float, de: Vector3) -> void
    func caixa() -> AABB
    Fauna: func criar(especie: String, onde: Vector3) -> Animal   # e a lista `bichos`
Bicho novo = uma linha em `Animal.ESPECIES` e o GLB com as partes `corpo`, `cabeca` e `perna_1` a `perna_4`.

## Pessoa (`jogador/pessoa.gd`) e Pedidos (`nucleo/pedidos.gd`)
`Pessoa` é todo boneco de gente: `nome`, `corpo`, `boneco`, `status`, `ocupa(p)`, `ferir(dano)`. `Jogador extends Pessoa`: câmera, tecla, mira e mochila.
    static func aplicar(pedido: Dictionary, executar: Callable) -> String   # "" ou o motivo; recusado não executa
Todo clique que muda o mundo vira `{tipo, quem, item, celula, face, alvo}` e passa por aqui. Sozinho, é atendido na hora.

## Interagivel (qualquer nó no grupo `interagivel`)
    func texto_acao() -> String     # "" = nada a fazer agora
    func interagir(quem: Node) -> void   # null = o jogador desta máquina

## Inventario (`itens/inventario.gd`, RefCounted)
    const TAMANHO := 24   # 0..5 são a barra rápida
    const PILHA := 99     # ferramenta não empilha
    var slots: Array      # null ou {id: StringName, n: int}
    func adicionar(id: StringName, n: int) -> int     # devolve o que NÃO coube
    func remover(id: StringName, n: int) -> bool      # tudo ou nada
    func contar(id: StringName) -> int
    func cabe(id: StringName, n: int) -> bool
    func mover(de: int, para: int) -> void

## Craft (`itens/craft.gd`)
    static func visiveis(concluidos: Array, estacao: StringName) -> Array
    static func motivo(receita: Dictionary, inv: Inventario, estacoes_perto: Array) -> String   # "" = pode
    static func fabricar(receita: Dictionary, inv: Inventario, estacoes_perto: Array = []) -> bool   # tudo ou nada
Receita: `{id, saida, qtd, custo:{id:n}, estacao, requer_objetivo}`. Libera por **id** de objetivo, nunca por posição na lista.

## Progressao (`sistemas/progressao.gd`)
    func marcar(condicao: String) -> void         # "fabricou:machado1", "plantou"...
    func feito(condicao: String) -> bool
    func passo_feito(obj_id: String, n: int) -> bool
    func atual() -> Dictionary                    # objetivo em andamento; {} = acabou o que existe
    static func libera(obj_id: String) -> Array   # ids de receita

## ObjetoMundo (`mundo/objeto_mundo.gd`) e Estrutura (`sistemas/estrutura.gd`)
Tudo que fica fincado numa célula. Tipo novo = uma linha em `TIPOS` (natureza) ou `ESTRUTURAS` (construção) e o modelo em `mundo/modelos.gd`.
    func golpear(item: StringName, quem: Jogador = null) -> String   # "" ou o motivo de não funcionar; null = o jogador desta máquina

## Construcao (`sistemas/construcao.gd`)
    func pode_colocar(id: StringName, p: Vector3i) -> String   # "" = pode
    func colocar(id: StringName, p: Vector3i, dir: int) -> void
    func quebrar(p: Vector3i) -> void
    func estacoes_perto(pos: Vector3) -> Array[StringName]

## Drop (`itens/drop.gd`)
    func configurar(id: StringName, n: int, atraso_coleta: float) -> void
Ímã só num raio de 1,5 m. Item largado pelo jogador: atraso 2 s. Item em esteira não é puxado. Drops são salvos.

## Energia (`sistemas/energia.gd`)
    func registrar(m: Node3D) -> void
    func remover(m: Node3D) -> void
    func recalcular() -> void              # só quando algo é colocado ou quebrado
    func energizado(m: Node3D) -> bool
Fonte → eixo/fio adjacente → máquina. Sem "raio mágico".

## Maquina (`sistemas/maquina.gd`, extends Node3D)
    var entrada: Dictionary   # id -> n
    var saida: Dictionary
    func aceita(id: StringName) -> bool
    func inserir(id: StringName, n: int) -> int     # devolve a sobra
    func retirar() -> Dictionary                    # {id, n} ou {}
    func processar(dt: float) -> void               # só com energia (se exigir) e ingrediente
    func frente() -> Vector3i

## Esteira (`sistemas/esteira.gd`)
Um item por segmento. `var dir: Vector3i`. `func receber(id) -> bool`, `func avancar(dt)`. Entrega para esteira ou máquina à frente; se não couber, espera.

## Teclas (InputMap)
WASD mover · Shift correr · clique esq. quebrar/usar item · clique dir. colocar · E interagir · Tab inventário · 1–6 e scroll barra · Shift+scroll zoom (3ª e de cima) · botão do meio girar (de cima) · V câmera · J jornada · Q largar item · R gira a construção · F5 salvar · F6 carregar · Esc fechar/pausar

Controle: analógico esq. mover (apertar = correr) · analógico dir. olhar (apertar = câmera) · RT quebrar/usar · LT colocar · A interagir · B largar · X girar a construção · Y mochila · LB/RB barra · direcional ↑↓ zoom · Back jornada · Start pausar.
Na visão de cima: analógico dir. move o cursor, direcional ←→ gira. Nos menus: analógico esq. move o cursor, A clica, B fecha, analógico dir. rola.
`nucleo/controle.gd` traduz botão pra tecla que já existe; só o que se lê a cada quadro (mover, RT, LT) está no InputMap. Tem que ser o último nó da cena.
