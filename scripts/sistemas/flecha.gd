extends Node3D
class_name Flecha
# Uma flecha no ar. A posição é a da ponta. Quem anda com ela é o Flechas.

const TAMANHO := 0.8  # m, como no modelo, que é em pé e de ponta pra cima
const CRAVA := 0.13   # m que a ponta entra
const ENDIREITA := 6.0  # m: até aqui o desenho, que saiu do arco, já está em cima dela

var id: StringName
var autor: Jogador
var arco: StringName      # de qual saiu: o da rainha enrola
var forca := 1.0
var cansado := false
var velocidade := Vector3.ZERO
var saiu := Vector3.ZERO  # de onde: é pra lá que o bicho vai
var voa := 0.0            # s no ar
var andou := 0.0          # m
var do_arco := Vector3.ZERO  # daqui até onde o desenho aparece, na saída; só na 1ª pessoa de quem atirou
var _corpo: MeshInstance3D

func configurar(novo: StringName, quem: Jogador, com_forca: float) -> void:
	id = novo
	autor = quem
	arco = quem.mao()
	forca = com_forca
	cansado = quem.estamina < Acoes.SEM_FOLEGO
	saiu = quem.corpo.position
	_corpo = desenho(id)
	add_child(_corpo)

func apontar() -> void:
	basis = virada(velocidade.normalized())
	_corpo.position = basis.inverse() * do_arco * maxf(0.0, 1.0 - andou / ENDIREITA) + Vector3.DOWN * TAMANHO

# O modelo com a ponta na origem.
static func desenho(qual: StringName) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Modelos.item(qual)
	m.position.y = -TAMANHO
	return m

# Leva o comprimento dela (+Y) pra `dir`.
static func virada(dir: Vector3) -> Basis:
	var lado := dir.cross(Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT).normalized()
	return Basis(lado, dir, lado.cross(dir))
