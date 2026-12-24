extends Node
class_name Fabrica
# O único lugar que faz a produção andar. O desenho só lê daqui.

signal rede_mudou  # fio novo, fio solto ou energia que chegou ou acabou

var energia := Energia.new()
var _construcao: Construcao
var _refazer := true  # alguém entrou, saiu, ligou ou soltou: a energia tem que ser contada de novo

func montar(construcao: Construcao) -> void:
	_construcao = construcao
	add_to_group("persistente")
	construcao.entrou.connect(func(_e: Estrutura) -> void: _refazer = true)
	construcao.saiu.connect(_ao_sair)

func _ready() -> void:
	add_child(Fios.new(self))

func _physics_process(dt: float) -> void:
	passo(dt)

func passo(_dt: float) -> void:
	if _refazer:
		_refazer = false
		energia.recalcular(_construcao.todas())
		rede_mudou.emit()

func ligar(a: Estrutura, b: Estrutura) -> void:
	energia.ligar(a, b)
	_refazer = true

func soltar(a: Estrutura, b: Estrutura) -> bool:
	_refazer = true
	return energia.soltar(a, b)

func trabalhando(e: Estrutura) -> bool:
	return energia.energizado(e)

func _ao_sair(e: Estrutura, quebrada: bool) -> void:
	var soltos := energia.tirar(e)
	if quebrada and soltos > 0:
		Jogo.drops.soltar(&"fio_cobre", soltos, e.position + Vector3.UP)
	_refazer = true

func id_save() -> StringName:
	return &"fabrica"

func salvar() -> Dictionary:
	return {"fios": energia.fios().map(func(f: Array) -> Array: return [f[0].x, f[0].y, f[0].z, f[1].x, f[1].y, f[1].z])}

func carregar(d: Dictionary) -> void:
	energia.limpar()
	for f: Array in d.get("fios", []):
		var a := _construcao.em(Vector3i(int(f[0]), int(f[1]), int(f[2])))
		var b := _construcao.em(Vector3i(int(f[3]), int(f[4]), int(f[5])))
		if a != null and b != null:
			energia.ligar(a, b)
	_refazer = true
