extends RefCounted
class_name Rede
# Tudo que está ligado junto, por fio ou por esteira: quanto se gera, quanto se usa, e a que passo isso deixa andar.

var gera := 0
var usa := 0
var dentro: Array[Estrutura] = []
var dando: Dictionary = {}  # Estrutura -> a força que ela está dando agora

# 0 = sem energia, 1 = na velocidade cheia. Faltou força, todo mundo divide o que há.
func passo() -> float:
	if gera <= 0:
		return 0.0
	return 1.0 if usa <= gera else gera / float(usa)

func por_cento() -> int:
	return floori(passo() * 100.0)

# Por tipo, pro quadro de força: {tipo, nome, n, forca, da, ligado, chave}. Quem dá, quem usa, do maior pro menor, e o desligado no fim. Esteira não gasta: fica fora.
func grupos() -> Array[Dictionary]:
	var por := {}
	for e in dentro:
		var da := e.dados().has("fonte")
		if not da and int(e.dados().get("usa", 0)) == 0:
			continue
		var g: Dictionary = por.get_or_add([e.tipo, e.desligada], {"tipo": e.tipo, "nome": String(e.dados()["nome"]), "n": 0, "forca": 0, "da": da, "ligado": not e.desligada, "chave": tem_chave(e.tipo)})
		g["n"] += 1
		g["forca"] += dando.get(e, 0) if da else e.gasto()
	var lista: Array[Dictionary] = []
	lista.assign(por.values())
	var peso := func(g: Dictionary) -> Array: return [int(not g["ligado"]), int(not g["da"]), -g["forca"], g["tipo"]]
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return peso.call(a) < peso.call(b))
	return lista

# Desligar vento e água não economiza nada; o gerador economiza lenha.
static func tem_chave(tipo: String) -> bool:
	var dela: Dictionary = Estrutura.ESTRUTURAS.get(tipo, {})
	return tipo == "gerador" or int(dela.get("usa", 0)) > 0

func falta() -> bool:
	return gera > 0 and usa > gera

func conta() -> String:
	return "Rede: gera %d, usa %d" % [gera, usa]

func texto() -> String:
	return conta() + (". Falta força: tudo anda a %d%%" % por_cento() if falta() else "")
