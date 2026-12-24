extends Node
class_name Fabrica
# O único lugar que faz a produção andar. O desenho só lê daqui.

signal rede_mudou  # fio novo, fio solto ou energia que chegou ou acabou

var energia := Energia.new()
var _construcao: Construcao
var _pecas: Dictionary = {}  # célula -> Maquina
var _refazer := true  # alguém entrou, saiu, ligou ou soltou: a energia tem que ser contada de novo

func montar(construcao: Construcao) -> void:
	_construcao = construcao
	add_to_group("persistente")
	construcao.entrou.connect(_ao_entrar)
	construcao.saiu.connect(_ao_sair)

func _ready() -> void:
	add_child(Fios.new(self))

func _physics_process(dt: float) -> void:
	passo(dt)

func passo(dt: float) -> void:
	if _refazer:
		_refazer = false
		energia.recalcular(_construcao.todas())
		rede_mudou.emit()
	for c: Vector3i in _pecas:
		if _pecas[c] is Maquina:
			_pecas[c].processar(dt, energia.energizado(_construcao.em(c)))

func ligar(a: Estrutura, b: Estrutura) -> void:
	energia.ligar(a, b)
	_refazer = true

func soltar(a: Estrutura, b: Estrutura) -> bool:
	_refazer = true
	return energia.soltar(a, b)

# O que ela tem dentro, ou null se não guarda nada.
func peca(e: Estrutura) -> RefCounted:
	return _pecas.get(e.celula)

func trabalhando(e: Estrutura) -> bool:
	var p := peca(e)
	return p.trabalhando if p is Maquina else energia.energizado(e)

func _ao_entrar(e: Estrutura) -> void:
	_refazer = true
	if e.dados().get("peca", "") == "maquina":
		_pecas[e.celula] = Maquina.new(e.tipo)

func _ao_sair(e: Estrutura, quebrada: bool) -> void:
	var soltos := energia.tirar(e)
	if quebrada and soltos > 0:
		Jogo.drops.soltar(&"fio_cobre", soltos, e.position + Vector3.UP)
	var p := peca(e)
	if quebrada and p != null:
		var tudo: Dictionary = p.conteudo()
		for id: StringName in tudo:
			Jogo.drops.soltar(id, tudo[id], e.position + Vector3(randf_range(-0.6, 0.6), 0.8, randf_range(-0.6, 0.6)))
	_pecas.erase(e.celula)
	_refazer = true

func id_save() -> StringName:
	return &"fabrica"

func salvar() -> Dictionary:
	var pecas: Array = []
	for c: Vector3i in _pecas:
		pecas.append([c.x, c.y, c.z, _pecas[c].salvar()])
	return {"fios": energia.fios().map(func(f: Array) -> Array: return [f[0].x, f[0].y, f[0].z, f[1].x, f[1].y, f[1].z]), "pecas": pecas}

func carregar(d: Dictionary) -> void:
	energia.limpar()
	for f: Array in d.get("fios", []):
		var a := _construcao.em(Vector3i(int(f[0]), int(f[1]), int(f[2])))
		var b := _construcao.em(Vector3i(int(f[3]), int(f[4]), int(f[5])))
		if a != null and b != null:
			energia.ligar(a, b)
	for p: Array in d.get("pecas", []):
		var c := Vector3i(int(p[0]), int(p[1]), int(p[2]))
		if _pecas.has(c):
			_pecas[c].carregar(p[3])
	_refazer = true
