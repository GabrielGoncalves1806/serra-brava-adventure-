extends Node3D
class_name Caidos
# Os corpos de quem desmaiou, cada um onde ficou, até alguém pegar tudo o que tem dentro.

signal mudou  # chegou um, ou um se esvaziou

const DO_BARCO := 4.5     # m: de dentro dele se estica mais o braço
const PRA_CIMA := 3.0     # m de altura entre os pés de quem pega e o corpo

const COR := Color("#ff8fcf")  # nenhum marcador tem esta

var lista: Array[Caido] = []
var _mundo: Mundo

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")

# tem: [{id, n}]. veste: Inventario.veste(). Sem nada dentro não fica corpo: devolve null.
func deixar(quem: Pessoa, tem: Array, casaco: bool, veste := {}) -> Caido:
	if tem.is_empty():
		return null
	var c := _por(tem, casaco, veste)
	c.position = quem.corpo.position
	c.rotation.y = quem.boneco.rotation.y + PI  # cai de costas: a cabeça fica atrás de onde ele olhava
	c.acomodar()
	mudou.emit()
	return c

func _por(tem: Array, casaco: bool, veste: Dictionary) -> Caido:
	var c := Caido.new()
	c.montar(_mundo, tem, casaco, veste)
	c.outros = lista
	c.esvaziou.connect(func() -> void:
		lista.erase(c)
		c.queue_free()
		mudou.emit())
	lista.append(c)
	add_child(c)
	return c

static func alcanca(quem: Jogador, c: Caido) -> bool:
	return Fauna._distancia(c.position, quem.corpo.position) < (DO_BARCO if quem.barco != null else Interacao.ALCANCE) and absf(c.position.y - quem.corpo.position.y) < PRA_CIMA

# O mais perto da mão, ou null.
func perto(quem: Jogador) -> Caido:
	var melhor: Caido = null
	for c in lista:
		if alcanca(quem, c) and (melhor == null or Fauna._distancia(c.position, quem.corpo.position) < Fauna._distancia(melhor.position, quem.corpo.position)):
			melhor = c
	return melhor

# "Suas coisas ficaram a 84 m, pro norte", contado de onde ele acordou.
func onde_ficou(c: Caido, de: Vector3) -> String:
	var ilha := Ilhas.em(c.position)
	var outra: String = " na %s," % ilha["nome"] if not ilha.is_empty() and ilha["id"] != Ilhas.em(de).get("id") and ilha["id"] != "casa" and _mundo.bioma(c.position) != Terreno.Bioma.MAR else ""
	return "Suas coisas ficaram%s a %d m, pro %s" % [outra, roundi(Fauna._distancia(c.position, de)), Ilhas.pra_que_lado(de, c.position)]

# O que o mapa e o facho mostram, um por corpo. O id é negativo: não é marcador de ninguém.
func marcas() -> Array[Dictionary]:
	var todas: Array[Dictionary] = []
	for i in lista.size():
		todas.append({"id": -1 - i, "nome": "Suas coisas", "lugar": lista[i].position})
	return todas

func id_save() -> StringName:
	return &"caidos"

# O lugar vai contado do centro da ilha, como a cama.
func salvar() -> Dictionary:
	return {"lista": lista.map(func(c: Caido) -> Array:
		return [c.position.x - Mundo.MEIO, c.position.y, c.position.z - Mundo.MEIO, c.rotation.y, c.casaco,
			c.tem.map(func(s: Dictionary) -> Array: return [String(s["id"]), s["n"]]), c.veste])}

func carregar(d: Dictionary) -> void:
	for c in lista:
		c.queue_free()
	lista.clear()
	for i: Array in d.get("lista", []):
		var tem := []
		for s: Array in i[5]:
			for id in Armadura.do_arquivo(StringName(s[0])):
				tem.append({"id": id, "n": int(s[1])})
		var c := _por(tem, i[4], i[6] if i.size() > 6 else {})
		c.position = Vector3(i[0] + Mundo.MEIO, i[1], i[2] + Mundo.MEIO)
		c.rotation.y = i[3]
	mudou.emit()
