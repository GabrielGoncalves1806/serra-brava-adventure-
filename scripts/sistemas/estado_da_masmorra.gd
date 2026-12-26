extends RefCounted
class_name EstadoDaMasmorra
# O que já se fez numa dungeon: por onde se passou, o que se pegou, o que se abriu, e quantas vezes o chefe caiu. As chaves moram aqui, e não na mochila: valem só nela.
# Só conta. Quem mostra são as SalasVivas.

var planta: Planta
var vistas := {}     # sala -> true: alguém já pisou
var feitas := {}     # sala -> true: os inimigos caíram, ou as alavancas estão todas ligadas
var pegos := {}      # sala -> true: a chave ou o baú dela já foi
var abertas := {}    # porta -> true
var ligadas := {}    # "sala alavanca" -> true
var vitorias := 0
const PARTES := ["vistas", "feitas", "pegos", "abertas"]

func _init(da: Planta) -> void:
	planta = da

func _guardadas(o_que: String) -> int:
	return pegos.keys().filter(func(s: int) -> bool: return planta.salas[s].guarda == o_que).size()

# As pequenas que estão com a pessoa agora.
func chaves() -> int:
	return _guardadas("chave") - abertas.keys().filter(func(p: int) -> bool: return planta.portas[p].liga == Planta.Liga.CHAVE).size()

func tem_mestra() -> bool:
	return _guardadas("mestra") > 0

# Com o chefe vencido, o que ainda estava trancado se destranca sozinho: não sobra canto sem dono.
func aberta(porta: int) -> bool:
	return planta.portas[porta].liga == Planta.Liga.ABERTA or abertas.has(porta) or vitorias > 0

# "" = abre. sala = de onde a pessoa está mexendo nela.
func motivo(porta: int, sala: int) -> String:
	match planta.portas[porta].liga:
		Planta.Liga.CHAVE:
			return "" if chaves() > 0 else "Trancada. Falta uma chave"
		Planta.Liga.MESTRA:
			return "" if tem_mestra() else "Trancada. Falta a chave mestra"
		Planta.Liga.ATALHO:
			return "" if sala == planta.portas[porta].de else "Só abre pelo outro lado"
	return ""

func abrir(porta: int, sala: int) -> String:
	var problema := motivo(porta, sala)
	if problema == "" and not aberta(porta):
		abertas[porta] = true
	return problema

func selada() -> bool:
	return vitorias == 0

func salvar() -> Dictionary:
	var d := {"vitorias": vitorias, "ligadas": ligadas.keys()}
	for parte: String in PARTES:
		d[parte] = get(parte).keys()
	return d

func carregar(d: Dictionary) -> void:
	vitorias = int(d.get("vitorias", 0))
	ligadas.clear()
	for nome: String in d.get("ligadas", []):
		ligadas[nome] = true
	for parte: String in PARTES:
		get(parte).clear()
		for k: Variant in d.get(parte, []):
			get(parte)[int(k)] = true
