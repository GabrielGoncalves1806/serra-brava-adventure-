extends Node3D
class_name Drop

const RAIO_IMA := 1.5
const VELOCIDADE_IMA := 7.0

var id: StringName
var n := 1
var atraso := 0.0
var _queda := 0.0
var _visual := Sprite3D.new()

func configurar(novo_id: StringName, quantos: int, atraso_coleta: float) -> void:
	id = novo_id
	n = quantos
	atraso = atraso_coleta
	_visual.texture = Dados.icone(id)
	_visual.pixel_size = 0.028
	_visual.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_visual.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_visual.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_visual.position.y = 0.25
	add_child(_visual)

func _physics_process(dt: float) -> void:
	atraso = maxf(0, atraso - dt)
	if atraso <= 0 and Jogo.jogador != null:
		var peito: Vector3 = Jogo.jogador.corpo.position + Vector3(0, 0.6, 0)
		var falta := peito - position
		if falta.length() < RAIO_IMA and Jogo.inventario.cabe(id, 1):
			position += falta.normalized() * minf(VELOCIDADE_IMA * dt, falta.length())
			if falta.length() < 0.4:
				_coletar()
			return
	_cair(dt)

func _coletar() -> void:
	var sobra: int = Jogo.inventario.adicionar(id, n)
	if sobra < n:
		Eventos.aviso.emit("+%d %s" % [n - sobra, Dados.nome(id)])
	n = sobra
	if n <= 0:
		queue_free()

func _cair(dt: float) -> void:
	_queda = minf(_queda + 20.0 * dt, 20.0)
	var y := position.y - _queda * dt
	if Jogo.mundo.solido(Vector3i(Vector3(position.x, y, position.z).floor())):
		y = floorf(y) + 1.0
		_queda = 0.0
	position.y = y
