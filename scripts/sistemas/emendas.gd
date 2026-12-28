extends RefCounted
class_name Emendas
# O que muda de forma conforme a vizinha: cerca, porta, esteira e calha. Só desenho.

const LADOS := Construcao.LADOS

# Alguém entrou ou saiu de p: acerta o que está ali e em volta.
static func refazer(obras: Construcao, p: Vector3i) -> void:
	for d: Vector3i in [Vector3i.ZERO] + LADOS:
		for y in [-1, 0, 1]:  # a calha também se liga um degrau acima e abaixo
			var e := obras.em(p + d + Vector3i(0, y, 0))
			if e == null or e.celula != p + d + Vector3i(0, y, 0):
				continue
			match e.tipo:
				"cerca":
					e.ligar_cerca(LADOS.filter(func(l: Vector3i) -> bool: return _tipo(obras, e.celula + l) == "cerca"))
				"porta":  # duas lado a lado: cada uma prende no seu canto
					var pra := Vector3i((Basis(Vector3.UP, e.giro * PI / 2.0) * Vector3.RIGHT).round())
					(e as Porta).virar(_tipo(obras, e.celula - pra) == "porta" and _tipo(obras, e.celula + pra) != "porta")
				"esteira":
					e.curvar(_curva(obras, e))
				"calha":
					_abrir(obras, e)

static func _tipo(obras: Construcao, c: Vector3i) -> String:
	var e := obras.em(c)
	return e.tipo if e != null else ""

# Esteira que só recebe de um lado vira curva. Vindo de trás, ou dos dois lados, é reta.
static func _curva(obras: Construcao, e: Estrutura) -> StringName:
	var frente: Vector3i = Esteira.DIRECOES[e.giro]
	var esquerda := Vector3i(-frente.z, 0, frente.x)
	var chega := func(de: Vector3i) -> bool:
		var la := obras.em(e.celula + de)
		return la != null and la.dados().has("corre") and Esteira.DIRECOES[obras.em(e.celula + de).giro] == -de
	var atras := obras.em(e.celula - frente)
	if chega.call(-frente) or atras != null and atras.dados().get("peca", "") in ["maquina", "bau", "funil", "filtro", "colocador", "composteira"]:
		return &"esteira"
	if chega.call(esquerda) == chega.call(-esquerda):
		return &"esteira"
	return &"esteira_da_esquerda" if chega.call(esquerda) else &"esteira_da_direita"

# Calha abre pra cada lado que tem calha, bomba ou canteiro.
static func _abrir(obras: Construcao, e: Estrutura) -> void:
	var abertos: Array = e.bicas.duplicate()
	var desce: Array = []
	for d in LADOS:
		var outra := Energia.calha_ao_lado(obras.mundo().ocupados, e.celula, d)
		if outra != null or _tipo(obras, e.celula + d) in ["bomba", "canteiro"]:
			abertos.append(d)
		if outra != null and outra.celula.y < e.celula.y:
			desce.append(d)
	e.ligar_calha(abertos, desce)
