extends Node3D
class_name Drop

const RAIO_IMA := 1.5
const VELOCIDADE_IMA := 7.0
const RAIO_DO_IMA := 8.0   # com o ímã de cobre vestido
const ESTRAGA := {&"carne": 300.0}  # segundos no chão até sumir; o resto fica pra sempre
const TONA := Mundo.NIVEL_AGUA + 0.5  # onde não dá pé fica aqui, à mão de quem nada e de quem está no barco
const ALCANCA := 2.4     # fincada na parede, a mão vai um pouco mais longe que o ímã
const SOLTA_S := 25.0    # fincada fora do alcance da mão, fica isto e cai

var numero := 0           # quem dá é o Drops de quem hospeda, e vale nos dois aparelhos
var id: StringName
var n := 1
var atraso := 0.0
var largado := false      # a pessoa jogou fora: o ímã não traz de volta
var _queda := 0.0
var _idade := 0.0
var _visual: NoChao
var fincado := false      # flecha: fica no lugar e do jeito em que bateu
var _em := Vector3i.ZERO  # no que ela está presa
var _solta_em := SOLTA_S
var _dir := Vector3.ZERO  # de ponta pra onde ela fincou
var _acerta := Vector3.INF  # visitando: onde quem hospeda diz que ele está
var raridade := ""       # de bicho: brilha da cor dela (Saque.COR) até alguém pegar

func configurar(novo_id: StringName, quantos: int, atraso_coleta: float) -> void:
	id = novo_id
	n = quantos
	atraso = atraso_coleta
	largado = largado or atraso >= Interacao.ATRASO_LARGADO
	_visual = NoChao.new(Modelos.item(id))
	add_child(_visual)

func realcar(qual: String) -> void:
	raridade = qual
	if qual != "":
		add_child(BrilhoRaro.new(Saque.COR[qual]))

# Fica presa em `em`, de ponta pra `dir`, no tamanho de verdade. A posição é a da ponta.
func fincar(dir: Vector3, em: Vector3i) -> void:
	fincado = true
	_em = em
	_dir = dir
	_visual.prender(Transform3D(Flecha.virada(dir), dir * Flecha.CRAVA), Transform3D(Basis(), Vector3.DOWN * Flecha.TAMANHO))

# Volta a ser um item como os outros, e cai.
func soltar() -> void:
	if not fincado:
		return
	fincado = false
	var dir := _visual.basis.y
	position -= dir * 0.3  # sai de dentro do bloco
	_visual.free()
	configurar(id, n, atraso)

func _presa(dt: float) -> bool:
	if not Jogo.mundo.solido(_em) and not Jogo.mundo.ocupados.has(_em):
		return false
	_solta_em -= dt
	if _solta_em > 0:
		return true
	_solta_em = SOLTA_S
	for i in 5:
		if Jogo.mundo.barra(Vector3i((position + Vector3.DOWN * 0.6 * i - _visual.basis.y * 0.3).floor())):
			return true
	return false

func _process(dt: float) -> void:
	Jogo.mundo.sombrear(self, position)
	if fincado:
		return
	_visual.passar(dt, _queda > 1.5)

func _physics_process(dt: float) -> void:
	if not Jogo.mando:  # quem pega, e o que estraga, é quem hospeda que diz: aqui ele só cai e boia
		_so_cair(dt)
		return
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
		var distancia := INF
		for pessoa: Pessoa in pessoas:
			if not is_instance_valid(pessoa) or pessoa.is_queued_for_deletion() or not pessoa is Jogador or pessoa.corpo == null:
				continue
			var jogador := pessoa as Jogador
			var falta := jogador.corpo.position + Vector3(0, 0.6, 0) - position
			var d := falta.length()
			if d < distancia and _alcanca(jogador, falta) and jogador.inventario.cabe(id, 1):
				melhor = jogador
				distancia = d
		if melhor != null:
			soltar()
			var falta := melhor.corpo.position + Vector3(0, 0.6, 0) - position
			position += falta.normalized() * minf((VELOCIDADE_IMA + maxf(0.0, falta.length() - RAIO_IMA)) * dt, falta.length())
			if falta.length() < 0.4:
				_coletar(melhor)
			return
	if fincado:
		if _presa(dt):
			return
		soltar()
	_boiar(dt)
	_cair(dt)

# A mão pega o que está perto. O ímã, o que está longe e à vista: através de parede ele não puxa.
func _alcanca(quem: Jogador, falta: Vector3) -> bool:
	if falta.length() < (ALCANCA if fincado else RAIO_IMA):
		return true
	if largado or falta.length() > RAIO_DO_IMA or not quem.inventario.usa(&"ima_de_cobre"):
		return false
	var passos := ceili(falta.length() / 0.4)
	for k in range(0 if not fincado else 1, passos):
		if Jogo.mundo.cheio(position + Vector3.UP * 0.25 + (falta - Vector3.UP * 0.25) * k / passos):
			return false
	return true

func _coletar(quem: Jogador) -> void:
	var sobra: int = quem.inventario.adicionar(id, n)
	if sobra < n:
		if quem == Jogo.jogador:
			dizer_que_peguei(id, n - sobra)
		if get_parent() is Drops:
			(get_parent() as Drops).pegaram.emit(self, quem, n - sobra)
	n = sobra
	if n <= 0:
		queue_free()

static func dizer_que_peguei(o_que: StringName, quantos: int) -> void:
	Sons.tocar("pegar")
	Eventos.aviso.emit("+%d %s" % [quantos, Dados.nome(o_que)])

func _so_cair(dt: float) -> void:
	if _acerta != Vector3.INF:
		position = position.move_toward(_acerta, 12.0 * dt)
		if position.is_equal_approx(_acerta):
			_acerta = Vector3.INF
			_queda = 0.0
		return
	if fincado:
		if _presa(dt):
			return
		soltar()
	_boiar(dt)
	_cair(dt)

# Visitando: ele está ali, e não aqui. Pouca diferença não se nota, e deixa estar.
func acertar(onde: Vector3) -> void:
	if position.distance_to(onde) > 0.5:
		_acerta = onde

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
		_visual.bater(_queda)
		_queda = 0.0
	if y < TONA and Jogo.mundo.mar_aberto(position):
		y = minf(maxf(position.y, y) + 2.0 * dt, TONA)
		_queda = 0.0
	position.y = y
