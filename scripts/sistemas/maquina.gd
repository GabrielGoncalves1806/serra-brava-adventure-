extends RefCounted
class_name Maquina
# Transforma o que tem dentro. Só a conta: quem chama processar é a Fabrica, e a tela só lê.

const CABE := 30         # de cada ingrediente
const CABE_PRONTO := 40  # somando tudo que já saiu
const QUEIMA_S := 240.0  # quanto dura uma madeira no gerador: um dia
const LENHA_S := 8.0     # e na fornalha
const FORNALHAS := ["fornalha", "fornalha_eletrica"]
const NOVAS := 100       # as receitas de minério triturado, no número que o save guarda: as de antes ficam com o delas
const PINGO := 0.0001    # erro de soma, pra uma madeira dar exatamente a conta dela

var tipo: String
var entrada: Dictionary = {}  # StringName -> int
var combustivel: Dictionary = {}  # só na fornalha a lenha
var saida: Dictionary = {}
var trabalhando := false
var terminou := false         # acabou uma receita neste passo
var fez: Dictionary = {}      # o que a última deu
var pela_esteira := false     # já recebeu alguma coisa por esteira
var resta := 0.0              # segundos de fogo que o último combustível ainda dá
var cheio := 0.0              # quantos ele deu ao acender
var _andou := 0.0             # segundos na receita de agora
var _fazendo := -1            # qual é ela; o ingrediente só é gasto no fim
var _receitas: Array = []

func _init(novo_tipo: String) -> void:
	tipo = novo_tipo
	_receitas = _numerar(receitas(tipo))

# [{entra: {id: n}, sai: {id: n}, s: segundos}], na ordem em que ela prefere.
static func receitas(de: String) -> Array:
	if de == "serraria":
		var s: Dictionary = Dados.const_("serraria")
		return [{"entra": s["entrada"], "sai": s["saida"], "s": s["segundos"]}]
	if de == "triturador":
		return Triturador.MOI.keys().map(func(id: String) -> Dictionary: return {"entra": {id: 1}, "sai": {Triturador.MOI[id]: 1}, "s": Triturador.LEVA_S})
	if de == "gerador":  # não faz nada além de energia
		return Dados.itens.keys().filter(func(id: String) -> bool: return queima(id) > 0).map(func(id: String) -> Dictionary:
			return {"entra": {id: 1}, "sai": {}, "s": QUEIMA_S * queima(id)})
	if de in FORNALHAS:  # a liga vem antes do minério, e o carvão por último
		var dela := Dados.receitas().filter(func(r: Dictionary) -> bool: return r["estacao"] == "furn")
		dela.reverse()
		return dela.map(func(r: Dictionary) -> Dictionary:
			return {"entra": r["custo"], "sai": {r["saida"]: r["qtd"]}, "s": Dados.const_("fundir_segundos")[de]})
	return []

static func _numerar(lista: Array) -> Array:
	var antigas := 0
	var novas := NOVAS
	for r: Dictionary in lista:
		if r["entra"].keys().any(func(id: String) -> bool: return id in Triturador.MOI.values()):
			r["n"] = novas
			novas += 1
		else:
			r["n"] = antigas
			antigas += 1
	return lista

# Quantas madeiras vale no fogo; 0 = não queima.
static func queima(id: StringName) -> float:
	return Dados.item(id).get("queima", 0.0)

# Tudo que pode entrar ("entra") ou sair ("sai"), sem repetir. É o que a tela mostra.
static func lista(de: String, lado: String) -> Array[StringName]:
	var ids: Array[StringName] = []
	for r: Dictionary in receitas(de):
		for id: String in r[lado]:
			if not ids.has(StringName(id)):
				ids.append(StringName(id))
	return ids

# Vira a elétrica e devolve o que ia queimar. O que estava fazendo continua: as receitas são as mesmas.
func virar_eletrica() -> Dictionary:
	var lenha := combustivel
	tipo = "fornalha_eletrica"
	_receitas = _numerar(receitas(tipo))
	combustivel = {}
	resta = 0.0
	return lenha

func a_lenha() -> bool:
	return tipo == "fornalha"

# &"entra", &"fogo" ou &"sai". &"" = tudo junto.
func lugar(onde: StringName) -> Dictionary:
	match onde:
		&"entra":
			return entrada
		&"fogo":
			return combustivel
		&"sai":
			return saida
	return conteudo()

# Pra que lugar vai. Sem dizer onde, como a esteira faz, o que queima vai pro fogo. &"" = não entra.
func _casa(id: StringName, onde: StringName) -> StringName:
	if a_lenha() and onde != &"entra" and queima(id) > 0:
		return &"fogo"
	if onde != &"fogo" and _receitas.any(func(r: Dictionary) -> bool: return r["entra"].has(String(id))):
		return &"entra"
	# carvão que a elétrica de trás fez passa por esta: senão a fila parava na porta
	return &"sai" if onde == &"" and tipo == "fornalha_eletrica" and queima(id) > 0 else &""

func _vaga(casa: StringName, id: StringName) -> int:
	return CABE_PRONTO - _soma(saida) if casa == &"sai" else CABE - int(lugar(casa).get(id, 0))

func aceita(id: StringName, onde: StringName = &"") -> bool:
	var casa := _casa(id, onde)
	return casa != &"" and _vaga(casa, id) > 0

# Devolve a sobra.
func inserir(id: StringName, n: int, onde: StringName = &"") -> int:
	if not aceita(id, onde):
		return n
	var casa := _casa(id, onde)
	var vai := mini(n, _vaga(casa, id))
	lugar(casa)[id] = lugar(casa).get(id, 0) + vai
	return n - vai

# De um lugar só, ou primeiro o que está pronto e depois o que ainda não usou. Devolve quantos saíram.
func tirar(id: StringName, n: int, onde: StringName = &"") -> int:
	var saiu := 0
	for de: Dictionary in [saida, entrada, combustivel] if onde == &"" else [lugar(onde)]:
		var vai := mini(n - saiu, de.get(id, 0))
		saiu += vai
		_gastar(de, id, vai)
	return saiu

# O que uma esteira levaria agora.
func proximo() -> StringName:
	return &"" if saida.is_empty() else saida.keys()[0]

func conteudo() -> Dictionary:
	var tudo := saida.duplicate()
	for de: Dictionary in [entrada, combustivel]:
		for id: StringName in de:
			tudo[id] = tudo.get(id, 0) + de[id]
	return tudo

func processar(dt: float, ligada: bool) -> void:
	terminou = false
	# o que começou vai até o fim: ingrediente que chega no meio não joga fora o que já andou
	var qual := _fazendo if _da(_fazendo) else _pronta_pra_fazer()
	if qual != _fazendo:
		_fazendo = qual
		_andou = 0.0
	trabalhando = ligada and qual >= 0 and _cabe(_receitas[qual]) and (not a_lenha() or _aceso())
	if not trabalhando:
		return
	if a_lenha():
		resta -= dt
	_andou += dt
	var r: Dictionary = _receitas[qual]
	if _andou < float(r["s"]) - PINGO:
		return
	_andou -= r["s"]
	terminou = true
	fez = r["sai"]
	for id: String in r["entra"]:
		_gastar(entrada, StringName(id), int(r["entra"][id]))
	var vezes := _vezes()
	for id: String in r["sai"]:
		saida[StringName(id)] = saida.get(StringName(id), 0) + int(r["sai"][id]) * vezes
	_fazendo = _pronta_pra_fazer()

# Quanto rende a que acabou agora: o triturador às vezes dobra.
func _vezes() -> int:
	return 1

# Só gasta combustível com o que fundir: o fogo que sobra espera.
func _aceso() -> bool:
	if resta > PINGO:
		return true
	if combustivel.is_empty():
		return false
	var id: StringName = combustivel.keys()[0]
	_gastar(combustivel, id, 1)
	cheio = LENHA_S * queima(id)
	resta += cheio
	return true

# 0 a 1: quanto da receita já andou.
func feito() -> float:
	return clampf(_andou / float(_receitas[_fazendo]["s"]), 0.0, 1.0) if _da(_fazendo) else 0.0

# O que sai da receita de agora, ou da próxima.
func fazendo() -> StringName:
	var qual := _fazendo if _da(_fazendo) else _pronta_pra_fazer()
	return &"" if qual < 0 or _receitas[qual]["sai"].is_empty() else StringName(_receitas[qual]["sai"].keys()[0])

# "" = trabalhando.
func motivo(ligada: bool) -> String:
	if not ligada:
		return "Sem energia. Traga um fio até ela"
	var qual := _pronta_pra_fazer()
	if qual < 0:
		return "Falta " + _o_que_falta()
	if not _cabe(_receitas[qual]):
		return "Saída cheia"
	return "Falta madeira ou carvão no fogo" if a_lenha() and resta <= PINGO and combustivel.is_empty() else ""

# Da receita que está mais perto de completar.
func _o_que_falta() -> String:
	var melhor: Array = []
	for r: Dictionary in _receitas:
		var entra: Dictionary = r["entra"]
		var falta := entra.keys().filter(func(id: String) -> bool: return entrada.get(StringName(id), 0) < int(entra[id]))
		if entra.keys().any(func(id: String) -> bool: return entrada.has(StringName(id))) and (melhor.is_empty() or falta.size() < melhor.size()):
			melhor = falta
	if melhor.is_empty():
		return "o que fundir" if tipo in FORNALHAS else "madeira"
	return " e ".join(melhor.map(func(id: String) -> String: return Dados.nome(StringName(id)).to_lower()))

func _da(i: int) -> bool:
	if i < 0 or i >= _receitas.size():
		return false
	var entra: Dictionary = _receitas[i]["entra"]
	return entra.keys().all(func(id: String) -> bool: return entrada.get(StringName(id), 0) >= int(entra[id]))

func _pronta_pra_fazer() -> int:
	for i in _receitas.size():
		if _da(i):
			return i
	return -1

func _cabe(r: Dictionary) -> bool:
	return _soma(saida) + _soma(r["sai"]) <= CABE_PRONTO

static func _soma(de: Dictionary) -> int:
	return de.values().reduce(func(a: int, b: int) -> int: return a + b, 0)

func _gastar(de: Dictionary, id: StringName, n: int) -> void:
	if n > 0:
		de[id] -= n
		if de[id] <= 0:
			de.erase(id)

func salvar() -> Dictionary:
	var d := {"entrada": entrada, "saida": saida, "fazendo": -1 if _fazendo < 0 else _receitas[_fazendo]["n"], "andou": _andou}
	if a_lenha():
		d.merge({"combustivel": combustivel, "resta": resta, "cheio": cheio})
	return d

# Save de quando a madeira ia junto com o minério.
func acender_com_a_de_dentro() -> void:
	combustivel = {&"madeira": entrada[&"madeira"]} if entrada.has(&"madeira") else {}
	entrada.erase(&"madeira")

func carregar(d: Dictionary) -> void:
	for par: Array in [[entrada, "entrada"], [combustivel, "combustivel"], [saida, "saida"]]:
		par[0].clear()
		for id: String in d.get(par[1], {}):
			par[0][StringName(id)] = int(d[par[1]][id])
	_fazendo = _receitas.find_custom(func(r: Dictionary) -> bool: return r["n"] == int(d.get("fazendo", -1)))
	_andou = d.get("andou", 0.0)
	resta = d.get("resta", 0.0)
	cheio = d.get("cheio", 0.0)
