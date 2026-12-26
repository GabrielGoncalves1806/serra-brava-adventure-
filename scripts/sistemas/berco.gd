extends RefCounted
class_name Berco
# As dungeons que nascem sozinhas na ilha de casa, uma vez por partida: na ilha nova e na antiga, ao abrir. O lugar se escolhe olhando o que já existe,
# e nunca encosta no que é de alguém (Lote). Custa um segundo e pouco no computador, então é atrás da tela de "Montando a ilha".

const QUAIS := {"mina": Rect2i(12, 12, 232, 232)}  # id -> que pedaço do mundo olhar
const LONGE := [42.0, 82.0]   # m do meio da ilha até a porta: dá pra achar cedo
const DE_CASA := 26.0         # m entre a porta e o que a pessoa construiu
const DO_COVIL := 34.0
const DEGRAUS := 30           # mais que isto cansa
const BASTA := -14.0         # nota de lugar bom: abaixo dela, olha outras plantas
const TENTA := 2              # partidas abertas: sem lugar em nenhuma, desiste

static var ligado := DisplayServer.get_name() != "headless"  # sem janela é teste: quem quer a mina liga

# Chamada com a partida já aberta e o mundo inteiro no lugar.
static func nascer() -> void:
	if not ligado or Jogo.masmorras == null:
		return
	for id: String in QUAIS:
		var tentou: int = Jogo.masmorras.tentou.get(id, 0)
		if Jogo.masmorras.lista.any(func(m: Masmorra) -> bool: return m.planta.id == id) or tentou >= TENTA:
			continue
		if Jogo.masmorras.nova(id, QUAIS[id], nota(_obras()), BASTA) == null:
			Jogo.masmorras.nao_coube(id)

# Um ponto pra cada pedaço de 4 m em que tem coisa que alguém pôs.
static func _obras() -> Array[Vector2]:
	var onde := {}
	for i: int in Jogo.mundo.diferencas:
		if Jogo.mundo.diferencas[i] != Mundo.Bloco.AR and Jogo.mundo.diferencas[i] != Mundo.Bloco.AGUA:
			var p := Mundo.lugar(i)
			onde[Vector2i(p.x / 4, p.z / 4)] = true
	for e: Estrutura in Jogo.construcao.todas() if Jogo.construcao != null else []:
		onde[Vector2i(int(e.position.x) / 4, int(e.position.z) / 4)] = true
	var lista: Array[Vector2] = []
	lista.assign(onde.keys().map(func(c: Vector2i) -> Vector2: return Vector2(c) * 4.0 + Vector2.ONE * 2.0))
	return lista

# Quanto um lugar serve; ver Lote.achar.
static func nota(obras: Array[Vector2]) -> Callable:
	return func(lugar: Dictionary) -> float:
		var porta := Vector2(lugar["porta"].x, lugar["porta"].z)
		var longe := porta.distance_to(Vector2.ONE * Mundo.MEIO)
		var vale := -maxf(0.0, LONGE[0] - longe) - maxf(0.0, longe - LONGE[1]) * 0.7 - maxf(0.0, lugar["desce"] - DEGRAUS) * 2.0
		if Jogo.covil != null and Jogo.covil.lugar != Vector3.INF:
			vale -= maxf(0.0, DO_COVIL - porta.distance_to(Vector2(Jogo.covil.lugar.x, Jogo.covil.lugar.z))) * 2.0
		if vale < -200.0:
			return vale
		for o in obras:
			vale -= maxf(0.0, DE_CASA - porta.distance_to(o)) * 0.5
		match Jogo.mundo.bioma(Vector3(lugar["porta"])):  # na serra se congela antes de achar, e no pântano a boca alaga
			Terreno.Bioma.SERRA:
				vale -= 60.0
			Terreno.Bioma.PANTANO:
				vale -= 25.0
		return vale

# O texto de uma quest com {mina} trocado pelo lado em que ela está.
static func dizer(texto: String) -> String:
	for id: String in QUAIS:
		var lado := pra_que_lado(id)
		texto = texto.replace("{%s}" % id, lado if lado != "" else "horizonte")
	return texto

# Pra que lado fica a porta de uma delas, de onde a pessoa está; "" = não tem.
static func pra_que_lado(id: String) -> String:
	if Jogo.masmorras == null or Jogo.jogador == null:
		return ""
	for m in Jogo.masmorras.lista:
		if m.planta.id == id:
			return Ilhas.pra_que_lado(Jogo.jogador.corpo.position, Vector3(m.porta_de_fora()))
	return ""
