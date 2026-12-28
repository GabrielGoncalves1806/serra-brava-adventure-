extends RefCounted
class_name Berco
# As dungeons que nascem sozinhas, uma vez por partida: na ilha nova e na antiga. O lugar se escolhe olhando o que já existe, e nunca encosta no que é de alguém (Lote).
# As de casa, ao abrir: custa um segundo e pouco no computador, então é atrás da tela de "Montando a ilha".
# As de outra ilha dizem onde em data/masmorras.json (`nasce`) e vêm com ela: quem levanta a ilha, fora da linha principal, procura o lugar e já põe a pedra.
# Se a ilha já estava lá quando a partida abriu, porque alguém tem coisa nela, é ao abrir também.

const QUAIS := {"mina": Rect2i(12, 12, 232, 232)}  # id -> que pedaço do mundo olhar
const LONGE := [42.0, 82.0]   # m do meio da ilha até a porta: dá pra achar cedo
const DE_CASA := 26.0         # m entre a porta e o que a pessoa construiu
const DO_COVIL := 34.0
const DEGRAUS := 30           # mais que isto cansa
const BASTA := -14.0         # nota de lugar bom: abaixo dela, olha outras plantas
const TENTA := 2              # partidas abertas: sem lugar em nenhuma, desiste
const FORA_DO_BIOMA := 60.0  # m a mais que a dungeon aceita andar pra não sair do bioma dela

static var ligado := DisplayServer.get_name() != "headless"  # sem janela é teste: quem quer a mina liga

static func na_hora(conta: Callable) -> Variant:
	return conta.call()

# Chamada com a partida já aberta e o mundo inteiro no lugar. fora(conta) roda uma conta que não mexe em nó nenhum; quem quiser esperar por ela em outra linha passa a sua (ver Principal._fora).
static func nascer(fora: Callable = na_hora) -> void:
	if not ligado or Jogo.masmorras == null or not Jogo.mando:
		return
	for id: String in QUAIS:
		if _falta(id):
			await _nascer_em(id, QUAIS[id], nota(_obras()), BASTA, fora)
	for ilha: Ilha in Jogo.arquipelago.prontas.values() if Jogo.arquipelago != null else []:
		for id in _de(ilha.info["id"]):
			var nasce: Dictionary = Dados.masmorra(id)["nasce"]
			await _nascer_em(id, _janela(ilha, nasce), nota_na_ilha(nasce, alvo(ilha, nasce), _obras(), ilha.trecho), float(nasce.get("basta", BASTA)), fora)

static func _nascer_em(id: String, janela: Rect2i, vale: Callable, basta: float, fora: Callable) -> void:
	var donos := Jogo.masmorras.de_alguem(janela)
	var onde: Array = await fora.call(func() -> Array: return Masmorras.achar_em(Jogo.masmorras.lote(janela, donos), id, Jogo.semente, vale, basta))
	if onde.is_empty():
		Jogo.masmorras.nao_coube(id)
	else:
		Jogo.masmorras.por(onde[0], onde[1], await fora.call(func() -> Dictionary: return Masmorra.obra(onde[0], onde[1], Jogo.mundo)))

static func _falta(id: String) -> bool:
	return Jogo.masmorras.tentou.get(id, 0) < TENTA and not Jogo.masmorras.lista.any(func(m: Masmorra) -> bool: return m.planta.id == id)

# As que ainda têm que nascer nesta ilha.
static func _de(ilha: String) -> Array:
	return Dados.masmorras().filter(func(id: String) -> bool:
		var d := Dados.masmorra(id)
		return d.get("nasce", {}).get("ilha", "") == ilha and not d.get("fora_do_jogo", false) and _falta(id))

# O que quem vai levantar esta ilha precisa saber do jogo pra pôr as dungeons dela. {} = nada a pôr.
static func pedido(info: Dictionary) -> Dictionary:
	if Jogo.masmorras == null:
		return {}
	var area := Rect2i(info["origem"], Vector2i.ONE * int(info["lado"]))
	var de_pe := []
	for m in Jogo.masmorras.lista:
		if m.vivas == null and area.has_point(Vector2i(m.canto.x, m.canto.z)):
			de_pe.append({"planta": m.planta, "lugar": {"canto": m.canto, "giro": m.giro, "desce": m.desce}})
	var novas := _de(info["id"]) if ligado else []
	var rasgo := Jogo.ravinas.pedido(info) if Jogo.ravinas != null else {}
	return {"semente": Jogo.semente, "de_pe": de_pe, "novas": novas, "ravina": rasgo, "de_alguem": Jogo.masmorras.de_alguem(area)} if not (de_pe + novas).is_empty() or not rasgo.is_empty() else {}

# Fora da linha principal, com a ilha ainda fora do mundo: a pedra das que o save já tinha, e o lugar e a pedra das que faltam. Quem recebe é o Masmorras.somar.
static func construir(ilha: Ilha, p: Dictionary) -> void:
	var terra := TerraDeIlha.new(ilha)
	var de_alguem: Array[Vector3i] = p["de_alguem"]
	for d: Dictionary in p["de_pe"]:
		_erguer(ilha, terra, d["planta"], d["lugar"])
	for id: String in p["novas"]:
		var nasce: Dictionary = Dados.masmorra(id)["nasce"]
		var lote := Lote.new(terra, _janela(ilha, nasce))
		for c in de_alguem:
			lote.proibir(c)
		var achou := Masmorras.achar_em(lote, id, p["semente"], nota_na_ilha(nasce, alvo(ilha, nasce), [] as Array[Vector2], ilha.trecho), float(nasce.get("basta", BASTA)), true)
		if achou.is_empty():
			ilha.sem_lugar.append(id)
			continue
		_erguer(ilha, terra, achou[0], achou[1])
		de_alguem.append_array(Masmorras.enchendo(Masmorra.caixa_de(achou[0], achou[1])))  # a próxima não encosta nela
	Ravinas.construir(ilha, terra, p)

static func _erguer(ilha: Ilha, terra: TerraDeIlha, planta: Planta, lugar: Dictionary) -> void:
	if planta.caracol:
		Copa.adiantar()
	var feita := Masmorra.obra(planta, lugar, terra)
	var abertas := terra.assentar(feita["blocos"])
	abertas.append_array(feita["limpas"])
	ilha.dungeons.append({"planta": planta, "lugar": lugar, "pecas": feita["pecas"], "abertas": abertas})

# Perto de que ponto da ilha ela quer sair: "terreiro da mata", "terreiro do campo" (os guardados, planos e com rocha embaixo) ou "pico".
static func alvo(ilha: Ilha, nasce: Dictionary) -> Vector2:
	match nasce["alvo"]:
		"terreiro da mata", "terreiro do campo":
			var t: Vector3i = ilha.terreiros[0 if nasce["alvo"] == "terreiro da mata" else 1]["pos"]
			return Vector2(t.x, t.z)
	return Vector2(ilha.info["centro"]) + Vector2.from_angle(ilha.info["giro"]) * Ilha.PICO

static func _janela(ilha: Ilha, nasce: Dictionary) -> Rect2i:
	var raio := int(nasce["raio"])
	return Rect2i(Vector2i(alvo(ilha, nasce)) - Vector2i.ONE * raio, Vector2i.ONE * raio * 2).intersection(Rect2i(ilha.origem, Vector2i.ONE * ilha.lado))

# Quanto um lugar serve, em metros da porta até o alvo. nasce: `bioma` da porta, `degraus` [de, até] que a escada pode ter sem perder ponto.
static func nota_na_ilha(nasce: Dictionary, ponto: Vector2, obras: Array[Vector2], trecho: Trecho) -> Callable:
	var bioma: int = Terreno.Bioma[String(nasce["bioma"]).to_upper()]
	var degraus: Array = nasce.get("degraus", [0, DEGRAUS])
	return func(lugar: Dictionary) -> float:
		var porta := Vector2(lugar["porta"].x, lugar["porta"].z)
		var vale := -porta.distance_to(ponto) - maxf(0.0, degraus[0] - lugar["desce"]) * 2.0 - maxf(0.0, lugar["desce"] - degraus[1]) * 2.0
		if trecho.bioma[trecho.coluna(lugar["porta"].x, lugar["porta"].z)] != bioma:
			vale -= FORA_DO_BIOMA
		for o in obras:
			vale -= maxf(0.0, DE_CASA - porta.distance_to(o)) * 0.5
		return vale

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

# O texto de uma quest com {mina}, ou o id de qualquer outra que nasce sozinha, trocado pelo lado em que ela está.
static func dizer(texto: String) -> String:
	if texto.contains("{ravina}"):
		texto = texto.replace("{ravina}", Jogo.ravinas.onde_fica() if Jogo.ravinas != null else "na Terra Grande")
	for id: String in Dados.masmorras():
		if not texto.contains("{%s}" % id):
			continue
		var lado := pra_que_lado(id)
		texto = texto.replace("{%s}" % id, lado if lado != "" else "horizonte")
	for ilha in Ilhas.lista(Jogo.semente) if Jogo.jogador != null else []:  # ou de uma ilha
		texto = texto.replace("{%s}" % ilha["id"], Ilhas.pra_que_lado(Jogo.jogador.corpo.position, Vector3(ilha["centro"].x, 0, ilha["centro"].y)))
	texto = texto.replace("{canion}", "horizonte").replace("{outono}", "horizonte")
	return texto

# Pra que lado fica a porta de uma delas, de onde a pessoa está; "" = não tem.
static func pra_que_lado(id: String) -> String:
	if Jogo.masmorras == null or Jogo.jogador == null:
		return ""
	for m in Jogo.masmorras.lista:
		if m.planta.id == id:
			return Ilhas.pra_que_lado(Jogo.jogador.corpo.position, Vector3(m.porta_de_fora()))
	return ""
