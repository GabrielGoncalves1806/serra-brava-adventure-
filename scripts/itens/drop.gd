extends Node3D
class_name Drop

const RAIO_IMA := 1.5
const VELOCIDADE_IMA := 7.0
const ESTRAGA := {&"carne": 300.0}  # segundos no chão até sumir; o resto fica pra sempre
const TONA := Mundo.NIVEL_AGUA + 0.5  # onde não dá pé fica aqui, à mão de quem nada e de quem está no barco
const TAMANHO := 0.42  # a maior medida do modelo no chão

var id: StringName
var n := 1
var atraso := 0.0
var _queda := 0.0
var _idade := 0.0
var _visual := Node3D.new()

func configurar(novo_id: StringName, quantos: int, atraso_coleta: float) -> void:
	id = novo_id
	n = quantos
	atraso = atraso_coleta
	var m := MeshInstance3D.new()
	m.mesh = Modelos.item(id)
	var caixa := m.mesh.get_aabb()
	m.scale = Vector3.ONE * TAMANHO / caixa.get_longest_axis_size()
	m.position = -caixa.get_center() * m.scale  # gira em volta do meio
	_visual.add_child(m)
	_visual.rotation.y = randf() * TAU
	add_child(_visual)

# Flutua e gira devagar, pra chamar o olho.
func _process(dt: float) -> void:
	Jogo.mundo.sombrear(self, position)
	_visual.rotation.y += dt * 1.1
	_visual.position.y = 0.32 + 0.05 * sin(Jogo.tempo * 2.4 + position.x * 3.0)

func _physics_process(dt: float) -> void:
	atraso = maxf(0, atraso - dt)
	_idade += dt
	if _idade >= ESTRAGA.get(id, INF):
		queue_free()
		return
	if atraso <= 0:
		var pessoas: Array[Pessoa] = Jogo.pessoas.duplicate()
		if is_instance_valid(Jogo.jogador) and not pessoas.has(Jogo.jogador):
			pessoas.append(Jogo.jogador)
		var melhor: Jogador = null
		var distancia := RAIO_IMA
		for pessoa: Pessoa in pessoas:
			if not is_instance_valid(pessoa) or pessoa.is_queued_for_deletion() or not pessoa is Jogador or pessoa.corpo == null:
				continue
			var jogador := pessoa as Jogador
			var falta := jogador.corpo.position + Vector3(0, 0.6, 0) - position
			var d := falta.length()
			if d < distancia and jogador.inventario.cabe(id, 1):
				melhor = jogador
				distancia = d
		if melhor != null:
			var falta := melhor.corpo.position + Vector3(0, 0.6, 0) - position
			position += falta.normalized() * minf(VELOCIDADE_IMA * dt, falta.length())
			if falta.length() < 0.4:
				_coletar(melhor.inventario, melhor == Jogo.jogador)
			return
	_boiar(dt)
	_cair(dt)

func _coletar(mochila: Inventario, local: bool) -> void:
	var sobra: int = mochila.adicionar(id, n)
	if sobra < n and local:
		Sons.tocar("pegar")
		Eventos.aviso.emit("+%d %s" % [n - sobra, Dados.nome(id)])
	n = sobra
	if n <= 0:
		queue_free()

# A corrente carrega até onde ela acaba.
func _boiar(dt: float) -> void:
	var leva := Jogo.mundo.rumo(Vector3i((position + Vector3(0, 0.1, 0)).floor())) * CorpoVoxel.CORRENTEZA * dt
	for passo: Vector3 in [Vector3(leva.x, 0, 0), Vector3(0, 0, leva.y)]:
		if not Jogo.mundo.barra(Vector3i((position + passo + passo.normalized() * 0.2 + Vector3(0, 0.1, 0)).floor())):
			position += passo

func _cair(dt: float) -> void:
	_queda = minf(_queda + 20.0 * dt, 20.0)
	var y := position.y - _queda * dt
	if Jogo.mundo.cheio(Vector3(position.x, y, position.z)):
		y = floorf(y * 2.0) / 2.0 + 0.5
		if Jogo.mundo.cheio(Vector3(position.x, y, position.z)):
			y = floorf(y) + 1.0
		_queda = 0.0
	if y < TONA and Jogo.mundo.mar_aberto(position):
		y = minf(maxf(position.y, y) + 2.0 * dt, TONA)
		_queda = 0.0
	position.y = y
