extends RefCounted
class_name Composteira
# Faz composto da planta que sobra, uma por vez, sem energia. Só a conta: quem chama processar é a Fabrica.

const LEVA_S := 120.0    # de cada planta: meio dia
const CABE := 20         # plantas, somando tudo
const TIPOS := 5         # diferentes
const CABE_PRONTO := 20
const COMPOSTO := &"composto"

var plantas: Dictionary = {}  # StringName -> int, na ordem em que chegaram
var prontos := 0
var trabalhando := false
var andou := 0.0              # s da planta de agora; ela só se gasta no fim

# Muda, semente e cipó: planta que sobra. Flor, cogumelo e comida têm uso.
static func serve(id: StringName) -> bool:
	return Pomar.MUDAS.has(id) or id == &"cipo" or Dados.item(id).has("seed")

func _quantas() -> int:
	return plantas.values().reduce(func(a: int, b: int) -> int: return a + b, 0)

func aceita(id: StringName) -> bool:
	return serve(id) and _quantas() < CABE and (plantas.has(id) or plantas.size() < TIPOS)

func inserir(id: StringName, n: int) -> int:
	if n < 1 or not aceita(id):
		return n
	var vai := mini(n, CABE - _quantas())
	plantas[id] = int(plantas.get(id, 0)) + vai
	return n - vai

func tirar(id: StringName, n: int) -> int:
	if id == COMPOSTO:
		var saem := clampi(n, 0, prontos)
		prontos -= saem
		return saem
	var vai := clampi(n, 0, plantas.get(id, 0))
	if vai > 0:
		plantas[id] -= vai
		if plantas[id] == 0:
			plantas.erase(id)
	if plantas.is_empty():
		andou = 0.0
	return vai

# Pela esteira só sai o que ficou pronto.
func proximo() -> StringName:
	return COMPOSTO if prontos > 0 else &""

func conteudo() -> Dictionary:
	var tudo := plantas.duplicate()
	if prontos > 0:
		tudo[COMPOSTO] = prontos
	return tudo

func _pode() -> bool:
	return not plantas.is_empty() and prontos < CABE_PRONTO

func processar(dt: float, _ligado: bool) -> void:
	trabalhando = _pode()
	if not trabalhando:
		return
	andou += dt
	while trabalhando and andou >= LEVA_S:
		andou -= LEVA_S
		prontos += 1
		tirar(plantas.keys()[0], 1)
		Eventos.automatizou.emit("compostou")
		trabalhando = _pode()
	if not trabalhando:
		andou = 0.0

# 0 a 1: quanto da planta de agora já virou terra. É a altura da pedra.
func feito() -> float:
	return clampf(andou / LEVA_S, 0.0, 1.0)

func motivo(_ligado: bool) -> String:
	if plantas.is_empty():
		return "Falta planta: muda, cipó ou semente"
	return "" if prontos < CABE_PRONTO else "Cheia de composto. Tire um pouco"

func salvar() -> Dictionary:
	return {"plantas": plantas, "prontos": prontos, "andou": andou}

func carregar(d: Dictionary) -> void:
	plantas.clear()
	for id: String in d.get("plantas", {}):
		plantas[StringName(id)] = int(d["plantas"][id])
	prontos = int(d.get("prontos", 0))
	andou = d.get("andou", 0.0)
