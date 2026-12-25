extends RefCounted
class_name Maquina
# Transforma o que tem dentro. Só a conta: quem chama processar é a Fabrica, e a tela só lê.

const CABE := 30         # de cada ingrediente
const CABE_PRONTO := 40  # somando tudo que já saiu
const QUEIMA_S := 20.0   # quanto dura uma madeira no gerador

var tipo: String
var entrada: Dictionary = {}  # StringName -> int
var saida: Dictionary = {}
var trabalhando := false
var terminou := false         # acabou uma receita neste passo
var pela_esteira := false     # já recebeu alguma coisa por esteira
var _andou := 0.0             # segundos na receita de agora
var _fazendo := -1            # qual é ela; o ingrediente só é gasto no fim
var _receitas: Array = []

func _init(novo_tipo: String) -> void:
	tipo = novo_tipo
	_receitas = receitas(tipo)

# [{entra: {id: n}, sai: {id: n}, s: segundos}], na ordem em que ela prefere.
static func receitas(de: String) -> Array:
	if de == "serraria":
		var s: Dictionary = Dados.const_("serraria")
		return [{"entra": s["entrada"], "sai": s["saida"], "s": s["segundos"]}]
	if de == "gerador":  # não faz nada além de energia
		return [{"entra": {"madeira": 1}, "sai": {}, "s": QUEIMA_S}]
	if de == "fornalha":  # as mesmas de fundir à mão; a liga vem antes do minério
		var dela := Dados.receitas().filter(func(r: Dictionary) -> bool: return r["estacao"] == "furn")
		dela.reverse()
		return dela.map(func(r: Dictionary) -> Dictionary:
			return {"entra": r["custo"], "sai": {r["saida"]: r["qtd"]}, "s": Dados.const_("fornalha_auto_segundos")})
	return []

# Tudo que pode entrar ("entra") ou sair ("sai"), sem repetir. É o que a tela mostra.
static func lista(de: String, lado: String) -> Array[StringName]:
	var ids: Array[StringName] = []
	var todas := receitas(de)
	todas.reverse()  # ela prefere a liga; na tela o minério vem primeiro
	for r: Dictionary in todas:
		for id: String in r[lado]:
			if not ids.has(StringName(id)):
				ids.append(StringName(id))
	return ids

func aceita(id: StringName) -> bool:
	return lista(tipo, "entra").has(id) and entrada.get(id, 0) < CABE

# Devolve a sobra.
func inserir(id: StringName, n: int) -> int:
	if not aceita(id):
		return n
	var vai := mini(n, CABE - entrada.get(id, 0))
	entrada[id] = entrada.get(id, 0) + vai
	return n - vai

# Primeiro o que está pronto, depois o que ainda não usou. Devolve quantos saíram.
func tirar(id: StringName, n: int) -> int:
	var saiu := 0
	for de: Dictionary in [saida, entrada]:
		var vai := mini(n - saiu, de.get(id, 0))
		saiu += vai
		_gastar(de, id, vai)
	return saiu

# O que uma esteira levaria agora.
func proximo() -> StringName:
	return &"" if saida.is_empty() else saida.keys()[0]

func conteudo() -> Dictionary:
	var tudo := saida.duplicate()
	for id: StringName in entrada:
		tudo[id] = tudo.get(id, 0) + entrada[id]
	return tudo

func processar(dt: float, ligada: bool) -> void:
	terminou = false
	var qual := _pronta_pra_fazer()
	if qual != _fazendo:
		_fazendo = qual
		_andou = 0.0
	trabalhando = ligada and qual >= 0 and _cabe(_receitas[qual])
	if not trabalhando:
		return
	_andou += dt
	var r: Dictionary = _receitas[qual]
	if _andou < r["s"]:
		return
	_andou -= r["s"]
	terminou = true
	for id: String in r["entra"]:
		_gastar(entrada, StringName(id), int(r["entra"][id]))
	for id: String in r["sai"]:
		saida[StringName(id)] = saida.get(StringName(id), 0) + int(r["sai"][id])

# "" = trabalhando.
func motivo(ligada: bool) -> String:
	if not ligada:
		return "Sem energia. Traga um fio até ela"
	var qual := _pronta_pra_fazer()
	if qual < 0:
		return "Falta " + _o_que_falta()
	return "" if _cabe(_receitas[qual]) else "Saída cheia"

# Da receita que está mais perto de completar. Madeira sozinha não diz qual é.
func _o_que_falta() -> String:
	var melhor: Array = []
	for r: Dictionary in _receitas:
		var entra: Dictionary = r["entra"]
		var comecou := entra.keys().any(func(id: String) -> bool: return id != "madeira" and entrada.has(StringName(id)))
		var falta := entra.keys().filter(func(id: String) -> bool: return entrada.get(StringName(id), 0) < int(entra[id]))
		if comecou and (melhor.is_empty() or falta.size() < melhor.size()):
			melhor = falta
	if melhor.is_empty():
		return "minério e madeira" if tipo == "fornalha" else "madeira"
	return " e ".join(melhor.map(func(id: String) -> String: return Dados.nome(StringName(id)).to_lower()))

func _pronta_pra_fazer() -> int:
	for i in _receitas.size():
		var entra: Dictionary = _receitas[i]["entra"]
		if entra.keys().all(func(id: String) -> bool: return entrada.get(StringName(id), 0) >= int(entra[id])):
			return i
	return -1

func _cabe(r: Dictionary) -> bool:
	var total := 0
	for n: int in saida.values() + r["sai"].values():
		total += n
	return total <= CABE_PRONTO

func _gastar(de: Dictionary, id: StringName, n: int) -> void:
	if n > 0:
		de[id] -= n
		if de[id] <= 0:
			de.erase(id)

func salvar() -> Dictionary:
	return {"entrada": entrada, "saida": saida, "fazendo": _fazendo, "andou": _andou}

func carregar(d: Dictionary) -> void:
	for par: Array in [[entrada, "entrada"], [saida, "saida"]]:
		par[0].clear()
		for id: String in d.get(par[1], {}):
			par[0][StringName(id)] = int(d[par[1]][id])
	_fazendo = int(d.get("fazendo", -1))
	_andou = d.get("andou", 0.0)
