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
var chamado := false # o chefe que está lá veio pelo altar
var limpas := {}     # sala de luta -> Jogo.tempo em que caiu o último de lá: quem mora volta depois de uns dias
var pronto_em := 0.0 # Jogo.tempo em que o altar aceita outro invocador
const PARTES := ["vistas", "feitas", "pegos", "abertas"]

func _init(da: Planta) -> void:
	planta = da

func _guardadas(o_que: String) -> int:
	return pegos.keys().filter(func(s: int) -> bool: return planta.salas[s].guarda == o_que).size()

# As pequenas que estão com a pessoa agora.
func chaves() -> int:
	var gastou := 0
	for p: int in abertas:
		gastou += planta.portas[p].custa if planta.portas[p].liga == Planta.Liga.CHAVE else 0
	return _guardadas("chave") - gastou

func tem_mestra() -> bool:
	return _guardadas("mestra") > 0

# Com o chefe vencido, o que ainda estava trancado se destranca sozinho: não sobra canto sem dono.
func aberta(porta: int) -> bool:
	return planta.portas[porta].liga == Planta.Liga.ABERTA or abertas.has(porta) or vitorias > 0

# "" = abre. sala = de onde a pessoa está mexendo nela.
func motivo(porta: int, sala: int) -> String:
	match planta.portas[porta].liga:
		Planta.Liga.CHAVE:
			var faltam := planta.portas[porta].custa - chaves()
			return "" if faltam <= 0 else "Trancada. Falta uma chave" if faltam == 1 else "Trancada. Faltam %d chaves" % faltam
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

func altar() -> Dictionary:
	return Dados.masmorra(planta.id)["altar"]

# Segundos até o altar aceitar outro. Conta por Jogo.tempo: dormir adianta.
func falta() -> float:
	return maxf(0.0, pronto_em - Jogo.tempo)

# "" = dá pra chamar o chefe com isto na mochila.
func motivo_do_altar(mochila: Inventario) -> String:
	if vitorias == 0 or chamado:
		return "O altar está dormindo"
	if falta() > 0:
		return "O altar ainda descansa: " + por_extenso(falta())
	return "" if mochila.contar(StringName(altar()["invocador"])) > 0 else "Falta o invocador: " + Dados.nome(StringName(altar()["invocador"])).to_lower()

static func por_extenso(segundos: float) -> String:
	var dias := segundos / float(Dados.const_("dia_segundos"))
	return "faltam %d dias" % ceili(dias) if dias > 1.0 else "falta menos de 1 dia"

func chamar(mochila: Inventario) -> String:
	var problema := motivo_do_altar(mochila)
	if problema == "" and mochila.remover(StringName(altar()["invocador"]), 1):
		chamado = true
		feitas.erase(Planta.CHEFE)
	return problema

# Quem chamou desmaiou, ou saiu: o chefe vai embora, e o invocador já foi.
func largar() -> void:
	chamado = false
	feitas[Planta.CHEFE] = true

func vencer() -> void:
	vitorias += 1
	chamado = false
	feitas[Planta.CHEFE] = true
	pronto_em = Jogo.tempo + float(altar()["dias"]) * float(Dados.const_("dia_segundos"))

# O raro do chefe cai nesta vitória? A sorte é da ilha e do número da vitória: abrir o jogo de novo não muda. Cada vez sem ele, a chance da próxima sobe.
func cai_o_raro(vitoria: int, semente: int) -> bool:
	var sorte := RandomNumberGenerator.new()
	var secas := 0
	for n in range(1, vitoria + 1):
		sorte.seed = hash("%s %d raro %d" % [planta.id, semente, n])
		var caiu: bool = sorte.randf() < float(altar()["chance"]) + float(altar()["sobe"]) * secas
		if n == vitoria:
			return caiu
		secas = 0 if caiu else secas + 1
	return false

func salvar() -> Dictionary:
	var d := {"vitorias": vitorias, "ligadas": ligadas.keys(), "chamado": chamado, "pronto_em": pronto_em}
	for parte: String in PARTES:
		d[parte] = get(parte).keys()
	if not limpas.is_empty():
		d["limpas"] = limpas.keys().map(func(s: int) -> Array: return [s, limpas[s]])
	return d

func carregar(d: Dictionary) -> void:
	vitorias = int(d.get("vitorias", 0))
	chamado = d.get("chamado", false)
	pronto_em = d.get("pronto_em", 0.0)
	limpas.clear()
	for par: Array in d.get("limpas", []):
		limpas[int(par[0])] = float(par[1])
	ligadas.clear()
	for nome: String in d.get("ligadas", []):
		ligadas[nome] = true
	for parte: String in PARTES:
		get(parte).clear()
		for k: Variant in d.get(parte, []):
			get(parte)[int(k)] = true
