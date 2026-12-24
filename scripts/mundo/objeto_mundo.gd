extends Node3D
class_name ObjetoMundo
# Qualquer coisa fincada numa célula do mundo: árvore, pedra, graveto, cerca, fogueira...

signal destruido(objeto: ObjetoMundo)

const DANO := [1, 2, 4, 6, 10]  # por tier; 0 = mão
const FRUTA_VOLTA_S := 80.0
# ferramenta = a que rende; exige = sem ela nem arranha; tier = o mínimo dela; pega = item que E recolhe
const TIPOS := {
	"arvore": {"nome": "árvore", "vida": 24, "altura": 4, "ferramenta": "axe", "solta": {"madeira": 5, "cipo": 1}, "caixa": Vector3(1, 3.8, 1)},
	"pedra": {"nome": "pedra", "vida": 24, "altura": 2, "ferramenta": "pick", "exige": true, "solta": {"pedra": 4}, "caixa": Vector3(1, 1.1, 1)},
	"veio_cobre": {"nome": "veio de cobre", "vida": 24, "altura": 2, "ferramenta": "pick", "exige": true, "tier": 2, "solta": {"cobre": 3}, "caixa": Vector3(1, 1.1, 1)},
	"veio_estanho": {"nome": "veio de estanho", "vida": 26, "altura": 2, "ferramenta": "pick", "exige": true, "tier": 2, "solta": {"estanho": 3}, "caixa": Vector3(1, 1.1, 1)},
	"veio_ferro": {"nome": "veio de ferro", "vida": 30, "altura": 2, "ferramenta": "pick", "exige": true, "tier": 3, "solta": {"ferro": 3}, "caixa": Vector3(1, 1.1, 1)},
	"arbusto": {"nome": "arbusto", "caixa": Vector3(1, 1, 1)},
	"graveto": {"nome": "graveto", "pega": "graveto", "caixa": Vector3(.8, .35, .8)},
	"pedrinha": {"nome": "pedra", "pega": "pedra", "caixa": Vector3(.7, .35, .7)},
	"cipo": {"nome": "cipó", "pega": "cipo", "caixa": Vector3(.8, .6, .8)},
}
const VARIANTES := {"arvore": ["arvore", "arvore_2"], "pedra": ["pedra", "pedra_2"]}

var tipo: String
var celula: Vector3i
var vida := 1
var solido := false
var fruta_em := 0.0  # Jogo.tempo em que a fruta volta
var _mundo: Mundo
var _frutas: MeshInstance3D

func configurar(novo_tipo: String, onde: Vector3i) -> void:
	tipo = novo_tipo
	celula = onde
	vida = dados().get("vida", 1)
	solido = dados().has("altura")
	position = Vector3(onde) + Vector3(0.5, 0, 0.5)
	_visual()
	add_to_group("interagivel")

func dados() -> Dictionary:
	return TIPOS[tipo]

# Variante, giro e tamanho saem da célula: variado pela ilha, mas sempre igual no mesmo lugar.
func _visual() -> void:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = hash(celula)
	var opcoes: Array = VARIANTES.get(tipo, [tipo])
	var m := MeshInstance3D.new()
	m.mesh = Modelos.malha(opcoes[sorte.randi() % opcoes.size()])
	m.rotation.y = sorte.randf() * TAU
	var folga := 0.14 if tipo == "arvore" else 0.07
	m.scale = Vector3.ONE * sorte.randf_range(1.0 - folga, 1.0 + folga)
	m.scale.y *= sorte.randf_range(1.0 - folga, 1.0 + folga / 2.0)
	add_child(m)
	if tipo == "arbusto":
		_frutas = MeshInstance3D.new()
		_frutas.mesh = Modelos.malha("frutas")
		m.add_child(_frutas)

func celulas() -> Array[Vector3i]:
	var lista: Array[Vector3i] = []
	for y in int(dados().get("altura", 1)):
		lista.append(celula + Vector3i(0, y, 0))
	return lista

func fincar(mundo: Mundo) -> void:
	_mundo = mundo
	for c in celulas():
		mundo.ocupados[c] = self

func arrancar() -> void:
	if _mundo != null:
		for c in celulas():
			if _mundo.ocupados.get(c) == self:
				_mundo.ocupados.erase(c)
	queue_free()

func caixa() -> AABB:
	var t: Vector3 = dados()["caixa"]
	return AABB(position - Vector3(t.x / 2, 0, t.z / 2), t)

func _process(_dt: float) -> void:
	if _frutas != null:
		_frutas.visible = Jogo.tempo >= fruta_em

func texto_acao() -> String:
	if tipo == "arbusto":
		return "Colher frutas" if Jogo.tempo >= fruta_em else ""
	return "Pegar " + String(dados()["nome"]) if dados().has("pega") else ""

func interagir(_jogador: Node) -> void:
	if texto_acao() == "":
		return
	if tipo == "arbusto":
		fruta_em = Jogo.tempo + FRUTA_VOLTA_S
		Jogo.drops.soltar(&"fruta", 3, position + Vector3.UP)
		if randf() < 0.45:
			Jogo.drops.soltar([&"semente_cenoura", &"semente_batata", &"semente_milho"].pick_random(), 1, position + Vector3.UP)
		return
	var item := StringName(dados()["pega"])
	if Jogo.inventario.adicionar(item, 1) > 0:
		Eventos.aviso.emit("Mochila cheia")
		return
	destruido.emit(self)
	arrancar()

# Devolve "" ou o motivo de não ter funcionado.
func golpear(item: StringName) -> String:
	var info := Dados.item(item)
	if texto_acao() != "" and not dados().has("vida"):
		interagir(null)
		return ""
	if not dados().has("vida"):
		return ""
	var certa: bool = info.get("tool", "") == dados()["ferramenta"]
	var minimo := int(dados().get("tier", 0))
	if dados().get("exige", false) and (not certa or int(info["tier"]) < minimo):
		return "Precisa de " + (Dados.nome(StringName("picareta%d" % minimo)).to_lower() if minimo > 0 else "uma picareta na mão")
	vida -= DANO[int(info.get("tier", 0))] if certa else 1
	if vida <= 0:
		for id: String in dados()["solta"]:
			Jogo.drops.soltar(StringName(id), dados()["solta"][id], position + Vector3(0, 0.6, 0))
		destruido.emit(self)
		arrancar()
	return ""

func vida_restante() -> float:
	return float(vida) / dados().get("vida", 1)
