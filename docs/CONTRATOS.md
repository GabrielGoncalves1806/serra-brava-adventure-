# Contratos

Leia só as seções que a tarefa citar. 1 bloco = 1 unidade = 1 m. Y é pra cima.

## Pastas
    scripts/nucleo/  mundo/  jogador/  itens/  sistemas/  ui/
    data/  assets/icones/  tests/  tools/

## Autoloads (só estes quatro)
- `Eventos` – só sinais:
  `bloco_mudou(p: Vector3i)`, `inventario_mudou()`, `aviso(texto: String)`, `item_fabricado(id: StringName)`, `construido(id: StringName, p: Vector3i)`, `dia_mudou(dia: int)`
- `Dados` – `item(id: StringName) -> Dictionary`, `receitas() -> Array`, `objetivos() -> Array`, `const_(chave: String) -> Variant`
- `Jogo` – `semente: int`, `mundo: Mundo`, `inventario: Inventario`, `pausado: bool`
- `Salvar` – `salvar() -> Error`, `carregar() -> bool`, `novo(semente: int) -> void`

## Persistência
Todo sistema com estado entra no grupo `persistente` e tem:
`id_save() -> StringName`, `salvar() -> Dictionary`, `carregar(d: Dictionary) -> void`.
Arquivo `user://save.json`: `{"versao":1,"semente":n,"sistemas":{id_save: dados}}`.
Grava em `save.tmp` e renomeia. Versão desconhecida: não sobrescreve.

## Blocos
`enum Bloco { AR, GRAMA, TERRA, PEDRA, AGUA, COBRE, ESTANHO, FERRO, RUINA }`

## Mundo (`mundo/mundo.gd`, class_name Mundo)
    const TAM := Vector3i(128, 64, 128)
    const CHUNK := 16
    const NIVEL_AGUA := 32
    func bloco(p: Vector3i) -> int          # fora do mapa = AR; y < 0 = PEDRA
    func definir_bloco(p: Vector3i, id: int) -> void   # emite bloco_mudou
    func solido(p: Vector3i) -> bool        # AR e AGUA não são sólidos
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
    enum Modo { PRIMEIRA, TERCEIRA }
    func girar(delta: Vector2) -> void
    func aproximar(passos: int) -> void        # só 3ª pessoa, 6..24 m
    func alternar() -> void
    func direcao(entrada: Vector2) -> Vector3  # WASD relativo à câmera; (0,-1) = frente

## Mira (`jogador/mira.gd`)
    func raio(origem: Vector3, dir: Vector3, alcance: float) -> Dictionary
    # {} ou {bloco: Vector3i, normal: Vector3i, objeto: Node3D|null}; DDA na grade + objetos

## Interagivel (qualquer nó no grupo `interagivel`)
    func texto_acao() -> String     # "" = nada a fazer agora
    func interagir(jogador: Node) -> void

## Inventario (`itens/inventario.gd`, RefCounted)
    const TAMANHO := 24   # 0..5 são a barra rápida
    var slots: Array      # null ou {id: StringName, n: int}
    func adicionar(id: StringName, n: int) -> int     # devolve o que NÃO coube
    func remover(id: StringName, n: int) -> bool      # tudo ou nada
    func contar(id: StringName) -> int
    func cabe(id: StringName, n: int) -> bool
    func mover(de: int, para: int) -> void

## Craft (`itens/craft.gd`)
    static func visiveis(concluidos: Array, estacao: StringName) -> Array
    static func motivo(receita: Dictionary, inv: Inventario, estacoes_perto: Array) -> String   # "" = pode
    static func fabricar(receita: Dictionary, inv: Inventario) -> bool
Receita: `{id, saida, qtd, custo:{id:n}, estacao, requer_objetivo}`. Libera por **id** de objetivo, nunca por posição na lista.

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
WASD mover · Shift correr · clique esq. quebrar/usar item · clique dir. colocar · E interagir · Tab inventário · 1–6 e scroll barra · Shift+scroll zoom · botão do meio girar (3ª) · V câmera · Q largar item · Esc fechar/pausar
