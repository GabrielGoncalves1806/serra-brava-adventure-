extends MovelDeMasmorra
class_name ChaveDoTrilho
# A alavanca que vira o desvio mais perto dela, e a seta pintada de vermelho em cima dele, que diz pra onde o vagonete vai.

var desvio: Vector3i           # a célula do trilho que ela vira
var pra: Array[Vector3i] = []  # os dois lados pra onde ele pode virar; o primeiro é o de quando ninguém mexeu, e nunca é o certo
var virou := false
var _seta := MeshInstance3D.new()

func _visual() -> void:
	super()
	var linha := Recheio.trilho_de(masmorra, sala)
	var todos := linha.keys().filter(func(c: Vector3i) -> bool: return linha[c] == "D")
	todos.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return (a - celula).length_squared() < (b - celula).length_squared())
	desvio = todos[0]
	var leva := func(l: Vector3i, letra: String) -> bool: return _ate(linha, desvio + l).any(func(c: Vector3i) -> bool: return linha[c] == letra)
	for l in Trilhos.ligas(linha, desvio):
		if not leva.call(l, "K"):
			pra.append(l)
	pra.sort_custom(func(a: Vector3i, _b: Vector3i) -> bool: return not leva.call(a, "P"))
	_seta.mesh = Ferragem.seta()
	_seta.position = Vector3(desvio - celula) + Vector3(0, 0.15, 0)
	add_child(_seta)
	_seta.rotation.y = _rumo()
	_movel.rotation.z = _vai()

# Tudo que se alcança pelo trilho saindo de `de`, sem passar pelo desvio.
func _ate(linha: Dictionary, de: Vector3i) -> Array:
	var vistos := {de: true}
	var fila := [de]
	while not fila.is_empty():
		var c: Vector3i = fila.pop_back()
		for l in Trilhos.ligas(linha, c):
			if c + l != desvio and not vistos.has(c + l):
				vistos[c + l] = true
				fila.append(c + l)
	return vistos.keys()

func lado() -> Vector3i:
	return pra[1 if virou else 0]

func _rumo() -> float:
	return atan2(lado().x, lado().z)

func usado() -> bool:
	return masmorra.estado.feitas.has(sala)

func _vai() -> float:
	return -0.6 if virou else 0.6

func texto_acao() -> String:
	return "" if usado() or ChaveDoTrilho.rodando(masmorra.vivas, sala) else "Virar o trilho"

func interagir(_quem: Node = null) -> void:
	if texto_acao() == "":
		return
	virou = not virou
	Sons.tocar("alavanca", position)

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	_movel.rotation.z = move_toward(_movel.rotation.z, _vai(), dt * 6.0)
	_seta.rotation.y = lerp_angle(_seta.rotation.y, _rumo(), minf(1.0, dt * 10.0))

# Pra onde está virado cada desvio desta sala: célula -> lado.
static func desvios(vivas: SalasVivas, sala: int) -> Dictionary:
	var vira := {}
	for m in vivas.moveis:
		if m is ChaveDoTrilho and m.sala == sala:
			vira[m.desvio] = m.lado()
	return vira

# Tem vagonete correndo nesta sala? Com ele andando, o trilho não vira.
static func rodando(vivas: SalasVivas, sala: int) -> bool:
	return vivas.moveis.any(func(m: MovelDeMasmorra) -> bool: return m is Vagonete and m.sala == sala and not m.caminho.is_empty())
