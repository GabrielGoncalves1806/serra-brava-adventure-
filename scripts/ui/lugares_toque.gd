extends RefCounted
class_name LugaresToque
# Onde fica e que tamanho tem cada botão do celular: o padrão, mais o que a pessoa arrumou no editor.
# A arrumação mora na opção "botoes": "modo:nome" -> [dx, dy, tamanho], a distância do lugar padrão.

const LADOS := {"direcional": 224.0, "agir": 168.0, "quebrar": 112.0, "girar": 112.0, "pular": 112.0, "rolar": 112.0, "defender": 112.0, "mochila": 96.0, "camera": 80.0, "pausa": 80.0, "lampiao": 80.0, "mapa": 164.0}
const SO_NO_SPLIT := ["agir", "quebrar"]  # no touch quem faz isso é o dedo no mundo
const TAMANHO := Vector2(0.7, 1.5)
const FOLGA := 10.0                        # quanto um pode entrar no outro: de fábrica eles quase se tocam
const NOVOS := ["mochila", "defender", "lampiao"]  # não podem cair em cima do que a pessoa já arrumou: a mochila deu lugar à barra de oito, e os outros dois chegaram depois
const BORDA := 14.0                        # embaixo é do Android
const USAR := Vector2(230, 68)            # o "Pegar": cresce pra esquerda com o texto

static func todos(tela: Vector2, modo: int) -> Dictionary:
	var m := Toque.recuo()
	var agir := tela - Vector2(m + 84, 136)
	var touch := modo == 1  # os dois que ficam vão pro canto dos que somem
	var meio := {"agir": agir, "pular": agir if touch else agir + Vector2(-150, -75),
		"rolar": agir + (Vector2(-128, -18) if touch else Vector2(-268, -110)),
		"defender": agir + (Vector2(-208, 62) if touch else Vector2(-150, 62)),  # embaixo, na curva do dedão
		"quebrar": agir + Vector2(-35, -165), "girar": agir + (Vector2(0, -135) if touch else Vector2(-165, -205)),
		"direcional": Vector2(m + 122, tela.y - 164), "mochila": Vector2(tela.x / 2.0 + 330, tela.y - 67),
		"pausa": Vector2(tela.x - m - 40, 56), "camera": Vector2(tela.x - m - 132, 56), "lampiao": Vector2(tela.x - m - 40, 148),
		"mapa": Vector2(m + 82, 226)}  # entre as barras de vida e o direcional
	if not _arrumou(modo, "mochila"):  # do lado da barra. O número de cima é de quando ela tinha seis: é dele que conta a distância de quem já arrumou
		meio["mochila"].x = barra(tela).end.x + 58.0
	var lugares := {}
	for nome: String in LADOS:
		if touch and nome in SO_NO_SPLIT:
			continue
		var a := ajuste(modo, nome)
		var lado: float = LADOS[nome] * a[1]
		lugares[nome] = _na_tela(Rect2(meio[nome] + a[0] - Vector2.ONE * lado / 2.0, Vector2.ONE * lado), tela)
	for nome: String in lugares:
		if _arrumou(modo, nome) and not Toque.editando and _encosta(lugares[nome], barra(tela)):  # arrumado quando a barra tinha seis: dá um passo pro lado
			lugares[nome] = _vaga(nome, lugares, tela, modo)
	var faltam := NOVOS.filter(func(nome: String) -> bool: return not _arrumou(modo, nome))
	if touch:  # sem os dois grandes, o canto é do escudo: a mochila se ajeita em volta
		faltam.reverse()
	var postos := lugares.duplicate()
	for nome: String in faltam:  # um por um: quem ainda vai procurar lugar não atrapalha o de antes
		postos.erase(nome)
	for nome: String in faltam:
		postos[nome] = lugares[nome]
		postos[nome] = _vaga(nome, postos, tela, modo)
	return postos

static func _arrumou(modo: int, nome: String) -> bool:
	return (Opcoes.pegar("botoes") as Dictionary).has("%d:%s" % [modo, nome])

# O lugar livre mais perto do padrão dele: em tela estreita, ou se já mora alguém ali.
static func _vaga(nome: String, lugares: Dictionary, tela: Vector2, modo: int) -> Rect2:
	var padrao: Rect2 = lugares[nome]
	var pegar := [usar(tela, modo, false), usar(tela, modo, true)]
	for longe in range(0, 1200, 12):
		for k in 24 if longe > 0 else 1:
			var r := _na_tela(Rect2(padrao.position + Vector2.from_angle(TAU * k / 24.0) * longe, padrao.size), tela)
			if r.end.y <= maxf(tela.y - BORDA, padrao.end.y) and not _ocupado(nome, r, lugares, pegar, tela, 0.0):
				return r
	return padrao

# O "Pegar" fica em cima do último botão da mão direita, no lugar padrão dele.
static func usar(tela: Vector2, modo: int, constroi: bool, tamanho := USAR) -> Rect2:
	var topo := tela.y - 136.0 + ((-135.0 if constroi else 0.0) - 56.0 if modo == 1 else (-165.0 - 56.0 if constroi else -84.0))
	var onde := Vector2(tela.x - Toque.recuo() - tamanho.x, topo - (88.0 if modo == 1 else 116.0))
	return _na_tela(Rect2(onde + ajuste(modo, "usar")[0], tamanho), tela)

static func _na_tela(r: Rect2, tela: Vector2) -> Rect2:
	r.position = r.position.clamp(Vector2.ZERO, tela - r.size)
	return r

# [distância do padrão, tamanho]. O que vier estragado do arquivo vale como não arrumado.
static func ajuste(modo: int, nome: String) -> Array:
	var v: Variant = (Opcoes.pegar("botoes") as Dictionary).get("%d:%s" % [modo, nome])
	if typeof(v) != TYPE_ARRAY or v.size() != 3 or not v.all(func(x: Variant) -> bool: return (x is float or x is int) and is_finite(x)):
		return [Vector2.ZERO, 1.0]
	return [Vector2(v[0], v[1]), clampf(v[2], TAMANHO.x, TAMANHO.y)]

static func arrumar(modo: int, nome: String, distancia: Vector2, tamanho: float) -> void:
	var novo: Dictionary = (Opcoes.pegar("botoes") as Dictionary).duplicate()
	novo["%d:%s" % [modo, nome]] = [distancia.x, distancia.y, clampf(tamanho, TAMANHO.x, TAMANHO.y)]
	Opcoes.mudar("botoes", novo)

static func desarrumar(modo: int) -> void:
	var novo: Dictionary = (Opcoes.pegar("botoes") as Dictionary).duplicate()
	for chave: Variant in novo.keys():
		if str(chave).begins_with("%d:" % modo):
			novo.erase(chave)
	Opcoes.mudar("botoes", novo)

static func barra(tela: Vector2) -> Rect2:
	var lado := Tamanhos.da_barra(tela)
	var largura := (lado + 6.0) * Inventario.BARRA + 8.0  # com a folga e a borda da moldura
	return Rect2((tela.x - largura) / 2.0, tela.y - 34.0 - lado, largura, lado + 18.0)

# Está em cima de outro botão, do "Pegar" ou da barra de itens?
static func bate(nome: String, tela: Vector2, modo: int) -> bool:
	var lugares := todos(tela, modo)
	var pegar := [usar(tela, modo, false), usar(tela, modo, true)]
	if nome == "usar":
		return pegar.any(func(r: Rect2) -> bool:
			return r.intersects(barra(tela)) or lugares.keys().any(func(n: String) -> bool: return _encosta(lugares[n], r) and _juntos(n, pegar.find(r))))
	return _ocupado(nome, lugares[nome], lugares, pegar, tela, FOLGA)

static func _ocupado(nome: String, meu: Rect2, lugares: Dictionary, pegar: Array, tela: Vector2, folga: float) -> bool:
	if _encosta(meu, barra(tela), folga):
		return true
	for outro: String in lugares:
		if outro != nome and meu.get_center().distance_to(lugares[outro].get_center()) < (meu.size.x + lugares[outro].size.x) / 2.0 - folga:
			return true
	return range(2).any(func(k: int) -> bool: return _encosta(meu, pegar[k], folga) and _juntos(nome, k))

# Quebrar e girar só aparecem com bloco ou construção na mão, e aí o "Pegar" está mais pra cima.
static func _juntos(nome: String, constroi: int) -> bool:
	return constroi == 1 or not nome in ["quebrar", "girar"]

# Botão é redondo.
static func _encosta(redondo: Rect2, r: Rect2, folga := FOLGA) -> bool:
	var c := redondo.get_center()
	return c.distance_to(c.clamp(r.position, r.end)) < redondo.size.x / 2.0 - folga
