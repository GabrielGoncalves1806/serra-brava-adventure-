extends Node3D
class_name Engenho
# A parte viva de uma construção: o que gira quando ela trabalha e o isolador onde o fio prende.

const ALTURA_DO_ISOLADOR := 0.28

var _dona: Estrutura
var _gira: MeshInstance3D
var _eixo := Vector3.UP
var _voltas := 0.0
var _embalo := 0.0  # 0 = parada, 1 = no ritmo dela

static func precisa(tipo: String) -> bool:
	return Modelos.GIRAM.has(tipo) or Estrutura.ESTRUTURAS[tipo].has("fio")

func _init(dona: Estrutura) -> void:
	_dona = dona
	if Modelos.GIRAM.has(dona.tipo):
		var g := Modelos.girante(StringName(dona.tipo))
		_eixo = g["eixo"]
		_voltas = g["voltas"]
		_gira = MeshInstance3D.new()
		_gira.mesh = g["malha"]
		_gira.position = g["pivo"]
		add_child(_gira)
	if dona.dados().has("fio") and dona.tipo != "poste":  # o do poste já vem no modelo
		var isolador := MeshInstance3D.new()
		isolador.mesh = Modelos.malha("isolador")
		isolador.position = dona.dados()["fio"] - Vector3(0, ALTURA_DO_ISOLADOR, 0)
		add_child(isolador)

func _process(dt: float) -> void:
	if _gira == null:
		return
	var trabalha := Jogo.fabrica != null and Jogo.fabrica.trabalhando(_dona)
	_embalo = move_toward(_embalo, 1.0 if trabalha else 0.0, dt * 0.8)
	if _embalo > 0:
		_gira.rotate_object_local(_eixo, _voltas * TAU * _embalo * dt)
