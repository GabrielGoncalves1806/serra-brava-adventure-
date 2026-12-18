extends Node
class_name Mundo

const TAM := Vector3i(128, 64, 128)
const CHUNK := 16
const NIVEL_AGUA := 32

enum Bloco { AR, GRAMA, TERRA, PEDRA, AGUA, COBRE, ESTANHO, FERRO, RUINA, FORNO, MESA_CRAFT, BAÚ }

var diferencas: Dictionary = {}
var _eventos: Object

func _ready() -> void:
	if not is_inside_tree():
		return
	add_to_group("persistente")
	_eventos = get_node_or_null("/root/Eventos")
	var jogo = get_node_or_null("/root/Jogo")
	if jogo != null:
		jogo.mundo = self

func _chave(p: Vector3i) -> String:
	return str(p.x) + "," + str(p.y) + "," + str(p.z)

func bloco(p: Vector3i) -> int:
	if p.x < 0 or p.x >= TAM.x or p.z < 0 or p.z >= TAM.z:
		return Bloco.AR
	if p.y < 0:
		return Bloco.PEDRA
	var chave := _chave(p)
	if diferencas.has(chave):
		return diferencas[chave]
	return Bloco.AR

func definir_bloco(p: Vector3i, id: int) -> void:
	if p.x < 0 or p.x >= TAM.x or p.z < 0 or p.z >= TAM.z:
		return
	var chave := _chave(p)
	if id == Bloco.AR:
		diferencas.erase(chave)
	else:
		diferencas[chave] = id
	if _eventos != null:
		_eventos.emit_signal("bloco_mudou", p)

func solido(p: Vector3i) -> bool:
	var id := bloco(p)
	return id != Bloco.AR and id != Bloco.AGUA

func altura(x: int, z: int) -> int:
	var mais_alto := -1
	for y in range(TAM.y):
		if solido(Vector3i(x, y, z)):
			mais_alto = y
	if mais_alto == -1:
		return 0  # so rocha abaixo do mapa; ar começa em y=0
	return mais_alto + 1  # primeiro ar acima do solido mais alto

func id_save() -> StringName:
	return "Mundo"

func salvar() -> Dictionary:
	var d: Dictionary = {}
	d["diferencas"] = diferencas.duplicate()
	return d

func carregar(d: Dictionary) -> void:
	if d.has("diferencas"):
		diferencas = d["diferencas"].duplicate()
