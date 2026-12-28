extends Node3D
class_name Caidos
# Os corpos de quem desmaiou, cada um onde ficou, até alguém pegar tudo o que tem dentro.

signal mudou  # chegou um, ou um se esvaziou

const DO_BARCO := 4.5     # m: de dentro dele se estica mais o braço
const PRA_CIMA := 3.0     # m de altura entre os pés de quem pega e o corpo

const COR := Color("#ff8fcf")  # nenhum marcador tem esta

var lista: Array[Caido] = []
var _mundo: Mundo
var _proximo := 1

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")

# tem: [{id, n}]. veste: Inventario.veste(). Sem nada dentro não fica corpo: devolve null.
func deixar(quem: Pessoa, tem: Array, casaco: bool, veste := {}) -> Caido:
	if tem.is_empty():
		return null
	var c := _por(tem, casaco, veste)
	if quem is Amigo:
		c.de = quem.nome
		c.dono = Junto.gente.get((quem as Amigo).id, {}).get("numero", "")
	c.position = quem.corpo.position
	c.rotation.y = quem.boneco.rotation.y + PI  # cai de costas: a cabeça fica atrás de onde ele olhava
	c.acomodar()
	mudou.emit()
	return c

func _por(tem: Array, casaco: bool, veste: Dictionary) -> Caido:
	var c := Caido.new()
	c.montar(_mundo, tem, casaco, veste)
	c.numero = _proximo
	_proximo += 1
	c.outros = lista
	c.mexeu.connect(mudou.emit)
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
func onde_ficou(onde: Vector3, de: Vector3) -> String:
	var ilha := Ilhas.em(onde)
	var outra: String = " na %s," % ilha["nome"] if not ilha.is_empty() and ilha["id"] != Ilhas.em(de).get("id") and ilha["id"] != "casa" and _mundo.bioma(onde) != Terreno.Bioma.MAR else ""
	return "Suas coisas ficaram%s a %d m, pro %s" % [outra, roundi(Fauna._distancia(onde, de)), Ilhas.pra_que_lado(de, onde)]

# O que o mapa mostra, um por corpo; o facho e o minimapa, só os meus. O id é negativo: não é marcador de ninguém.
func marcas() -> Array[Dictionary]:
	var todas: Array[Dictionary] = []
	for i in lista.size():
		todas.append({"id": -1 - i, "nome": "Suas coisas" if lista[i].de == "" else "Coisas de " + lista[i].de, "lugar": lista[i].position, "meu": lista[i].de == ""})
	return todas

# Este corpo é desta pessoa?
func e_de(c: Caido, quem: Jogador) -> bool:
	return c.dono == (Junto.gente.get((quem as Amigo).id, {}).get("numero", "") if quem is Amigo else "")

func nome_do_dono(c: Caido) -> String:
	return c.de if c.dono != "" else Junto.gente.get(1, {}).get("nome", "")

# Outra pessoa pegou tudo. Quem não está na ilha fica sabendo quando for buscar.
func avisar_o_dono(c: Caido, quem: Jogador) -> void:
	var nome: String = quem.nome if quem is Amigo else Junto.gente.get(1, {}).get("nome", "")
	for outro: Pessoa in Jogo.pessoas:
		if outro is Jogador and outro != quem and e_de(c, outro):
			Junto.conta.aviso(outro, "%s pegou suas coisas" % nome)

func minhas() -> Array[Dictionary]:
	return marcas().filter(func(m: Dictionary) -> bool: return m["meu"])

func com_o_numero(n: int) -> Caido:
	var achei := lista.filter(func(c: Caido) -> bool: return c.numero == n and not c.is_queued_for_deletion())
	return achei[0] if not achei.is_empty() else null

# Como a pessoa deste número os vê: [[número, de quem é ("" = dela), x, y, z, giro, casaco, coisas, veste]].
func pra(quem: String) -> Array:
	var de_ca: String = Junto.gente.get(1, {}).get("nome", "")
	return lista.map(func(c: Caido) -> Array:
		return [c.numero, "" if c.dono == quem else c.de if c.dono != "" else de_ca, c.position.x, c.descansa(), c.position.z, c.rotation.y, c.casaco, _gravar(c.tem), c.veste])

# Visitando: os que há na ilha de quem hospeda.
func por_de_fora(novos: Array) -> void:
	var ficam := {}
	for i: Variant in novos:
		if not (i is Array and i.size() == 9 and i[0] is int and i[1] is String and range(2, 6).all(func(k: int) -> bool: return i[k] is float and is_finite(i[k])) and i[6] is bool and i[7] is Array and i[8] is Dictionary):
			continue
		var c := com_o_numero(i[0])
		if c == null:
			c = _por(_abrir(i[7]), i[6], i[8])
			c.numero = i[0]
		c.tem = _abrir(i[7])
		c.de = i[1]
		c.position = Vector3(i[2], i[3], i[4])
		c.rotation.y = i[5]
		c.assentar(i[3])
		ficam[c.numero] = true
	for c: Caido in lista.duplicate():
		if not ficam.has(c.numero):
			lista.erase(c)
			c.queue_free()
	mudou.emit()

static func _gravar(tem: Array) -> Array:
	return tem.map(func(s: Dictionary) -> Array: return [String(s["id"]), s["n"]])

static func _abrir(tem: Array) -> Array:
	return tem.map(func(s: Array) -> Dictionary: return {"id": StringName(s[0]), "n": int(s[1])})

func id_save() -> StringName:
	return &"caidos"

# O lugar vai contado do centro da ilha, como a cama.
func salvar() -> Dictionary:
	return {"lista": lista.map(func(c: Caido) -> Array:
		return [c.position.x - Mundo.MEIO, c.position.y, c.position.z - Mundo.MEIO, c.rotation.y, c.casaco, _gravar(c.tem), c.veste] + ([c.dono, c.de] if c.dono != "" else []))}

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
		if i.size() > 8:
			c.dono = i[7]
			c.de = i[8]
	mudou.emit()
