extends Node
class_name Ravinas
# As ravinas do mundo. Uma na Terra Grande, que nasce sozinha uma vez por partida, na nova e na antiga; e mais uma na ilha de casa, só em mundo novo.
# Entra como as dungeons entram: o lugar vai pro save, e a pedra vale como se a ilha tivesse nascido assim (Mundo.assentar). Procura depois delas, pra nenhuma mudar de lugar.

# [m de ponta a ponta, m livres de cada lado do meio dela]
const NA_GRANDE := [[78, 13]]
const EM_CASA := [[52, 8], [44, 8], [38, 7]]   # lá é apertado: rio, mina, boca de caverna
const SOBRA := 5.0          # e depois de cada ponta
const DE_ALGUEM := 14       # m em volta do que alguém fez
const DO_QUE_NASCEU := 6    # em volta de ruína, terreiro e boca de caverna
const PRAIA_ATE := 75.0     # m de onde se desembarca, vindo de casa: dá pra achar cedo
const CASA_LONGE := 62.0    # m do começo, em mundo novo
const PLANO := 5            # quanto o chão pode subir de uma ponta à outra
const PASSO := 5
const TENTA := 14           # lugares em que se experimenta abrir, até um servir
const PARTIDAS := 2         # abertas sem achar lugar: desiste

var lista: Array[Ravina] = []
var feitas: Array[Ravina] = []   # as que já estão no mundo
var tentou := 0
var _bocas: Dictionary = {}       # id da ilha -> [coluna, m] das bocas de caverna dela: depois de posta no mundo, a ilha esquece
var _mundo: Mundo
var _objetos: Objetos

func montar(mundo: Mundo, objetos: Objetos) -> void:
	_mundo = mundo
	_objetos = objetos

# Falta a da Terra Grande?
func falta() -> bool:
	return tentou < PARTIDAS and not lista.any(func(r: Ravina) -> bool: return not Mundo.em_casa(r.meio.x, r.meio.y))

func acrescentar(r: Ravina) -> void:
	lista.append(r)
	add_to_group("persistente")

# Abre a terra. pronta = o que Ravina.obra devolveu, de quem já veio com os blocos no lugar.
func abrir(r: Ravina, pronta := {}) -> void:
	if feitas.has(r):
		return
	feitas.append(r)
	var o := pronta
	if o.is_empty():
		o = r.obra(_mundo)
		_mundo.assentar(o["blocos"])
	_mundo.abrir_rasgo(o["abertas"])
	_objetos.juntar(o["objetos"])

# Antes de o mundo abrir a partida: as que já existem fazem parte da ilha, e o que alguém mudou nelas vem por cima.
func preparar(sistemas: Dictionary) -> void:
	var d: Dictionary = sistemas.get("ravinas", {})
	tentou = int(d.get("tentou", 0))
	for salva: Array in d.get("lista", []):
		if not lista.any(func(r: Ravina) -> bool: return r.salvar() == Ravina.ler(salva).salvar()):
			acrescentar(Ravina.ler(salva))
	for r in lista:
		if _tem_terra(r):
			abrir(r)

func _tem_terra(r: Ravina) -> bool:
	var id: String = Ilhas.em(Vector3(r.meio.x, 0, r.meio.y)).get("id", "")
	return id in ["", "casa"] or Jogo.arquipelago == null or Jogo.arquipelago.prontas.has(id)

# Com a partida aberta: a da Terra Grande, se ela já está de pé porque alguém tem coisa lá, e a da ilha de casa, em mundo novo.
func nascer(nova: bool) -> void:
	if not Berco.ligado:
		return
	if nova:
		_na_casa()
	for ilha: Ilha in Jogo.arquipelago.prontas.values():
		if ilha.info["id"] == "grande" and falta():
			var area := Rect2i(ilha.origem, Vector2i.ONE * ilha.lado)
			_por(achar(_mundo, area, NA_GRANDE, _semente("grande"), _evitar(ilha, Jogo.masmorras.de_alguem(area)) + _bocas.get("grande", []), _nota(ilha.info)))

func _por(r: Ravina) -> void:
	if r == null:
		nao_coube()
		return
	acrescentar(r)
	abrir(r)
	_mundo.recarregado.emit()

func _na_casa() -> void:
	var evitar: Array = Jogo.masmorras.de_alguem(Rect2i(0, 0, Mundo.TAM.x, Mundo.TAM.z)).map(func(p: Vector3i) -> Array: return [Vector2i(p.x, p.z), DO_QUE_NASCEU])
	var t := Terreno.da(Jogo.semente)
	for b: Dictionary in t.cavernas.bocas:
		evitar.append([Vector2i(b["pos"].x, b["pos"].z), DO_QUE_NASCEU])
	for i: int in t.ruinas.blocos:
		evitar.append([Vector2i(i % Mundo.TAM.x, i / Mundo.TAM.x % Mundo.TAM.z), DO_QUE_NASCEU])
	evitar.append([Vector2i.ONE * Mundo.MEIO, 24])
	var perto := func(p: Vector2) -> float: return -absf(p.distance_to(Vector2.ONE * Mundo.MEIO) - CASA_LONGE)
	var r := achar(_mundo, Rect2i(0, 0, Mundo.TAM.x, Mundo.TAM.z), EM_CASA, _semente("casa"), evitar, perto)
	if r != null:
		_por(r)

static func _semente(ilha: String) -> int:
	return hash([Jogo.semente, "ravina", ilha]) % 1000003

func nao_coube() -> void:
	tentou += 1
	add_to_group("persistente")

# Perto de onde se desembarca vindo de casa.
static func _nota(info: Dictionary) -> Callable:
	var centro := Vector2(info["centro"])
	var chega: Vector2 = centro + (Vector2.ONE * Mundo.MEIO - centro).normalized() * float(info["raio"])
	return func(p: Vector2) -> float: return -absf(p.distance_to(chega) - PRAIA_ATE)

# [coluna, m] do que fica longe dela: o que é de alguém, as dungeons, e as ruínas, os terreiros e os baús da ilha.
static func _evitar(ilha: Ilha, de_alguem: Array[Vector3i]) -> Array:
	var tudo: Array = []
	var vistas := {}
	for p in de_alguem:
		var c := Vector2i(p.x, p.z)
		if not vistas.has(c):
			vistas[c] = true
			tudo.append([c, DE_ALGUEM])
	for c in ilha.ruinas:
		tudo.append([c, DO_QUE_NASCEU])
	for t in ilha.terreiros:
		tudo.append([Vector2i(t["pos"].x, t["pos"].z), int(t["raio"]) + DO_QUE_NASCEU])
	for b in ilha.baus:
		tudo.append([Vector2i(b["pos"].x, b["pos"].z), DO_QUE_NASCEU])
	return tudo + _bocas_de(ilha)

static func _bocas_de(ilha: Ilha) -> Array:
	var tudo: Array = []
	for j in ilha.janelas:
		for b: Dictionary in j["bocas"]:
			tudo.append([Vector2i(b["pos"].x + j["de"].x, b["pos"].z + j["de"].y), DO_QUE_NASCEU])
	return tudo

# O que quem vai levantar esta ilha precisa saber dela: {de_pe: a que já tem lugar, ou null, falta, semente}. {} = nada a fazer.
func pedido(info: Dictionary) -> Dictionary:
	if info["id"] != "grande":
		return {}
	for r in lista:
		if not feitas.has(r) and not Mundo.em_casa(r.meio.x, r.meio.y):
			return {"de_pe": r, "falta": false}
	return {"de_pe": null, "falta": true, "semente": _semente("grande")} if Berco.ligado and falta() else {}

# Fora da linha principal, com a ilha ainda fora do mundo e as dungeons dela já de pé.
static func construir(ilha: Ilha, terra: TerraDeIlha, p: Dictionary) -> void:
	var como: Dictionary = p.get("ravina", {})
	if como.is_empty():
		return
	var r: Ravina = como["de_pe"]
	if r == null:
		r = achar(terra, Rect2i(ilha.origem, Vector2i.ONE * ilha.lado), NA_GRANDE, como["semente"], _evitar(ilha, p["de_alguem"]), _nota(ilha.info))
	if r == null:
		ilha.ravina = {"ravina": null}
		return
	var o := r.obra(terra)
	terra.assentar(o["blocos"])
	ilha.ravina = {"ravina": r, "abertas": o["abertas"], "objetos": o["objetos"]}

# Já se sabe onde ela vai, numa ilha que ainda não chegou.
func marcar(ilha: Ilha) -> void:
	if ilha.ravina.is_empty() or not falta():
		return
	if ilha.ravina["ravina"] == null:
		nao_coube()
	else:
		acrescentar(ilha.ravina["ravina"])

# Chegou uma ilha: a ravina de lá veio com ela, ou se abre agora.
func somar(ilha: Ilha) -> void:
	_bocas[ilha.info["id"]] = _bocas_de(ilha)
	marcar(ilha)
	var pronta: Ravina = ilha.ravina.get("ravina")
	for r in lista:
		if pronta != null and r.salvar() == pronta.salvar():
			abrir(r, ilha.ravina)
		elif not feitas.has(r) and _tem_terra(r):
			abrir(r)

# As células que as dungeons e o resto não podem cobrir: a ravina inteira.
func ocupadas() -> Array[Vector3i]:
	var tudo: Array[Vector3i] = []
	for r in lista:
		for u in range(-int(r.metade()) - 2, int(r.metade()) + 3, Lote.FOLGA):
			for v in range(-10, 11, Lote.FOLGA):
				var c := r.coluna(u, v)
				for y in range(Ravina.FUNDO - 3, 48, Lote.FOLGA):
					tudo.append(Vector3i(c.x, y, c.y))
	return tudo

# O melhor lugar pra uma, ou null. Só conta: serve fora da linha principal. nota: Vector2 do meio -> float, ganha a maior.
# tamanhos: [comprimento, lado livre], do melhor pro que se aceita.
static func achar(terra: Object, janela: Rect2i, tamanhos: Array, semente: int, evitar: Array, nota: Callable) -> Ravina:
	var soma := _onde_nao(terra, janela, evitar)
	for t: Array in tamanhos:
		var r := _achar_de(terra, janela, soma, t[0], t[1], semente, nota)
		if r != null:
			return r
	return null

static func _achar_de(terra: Object, janela: Rect2i, soma: PackedInt32Array, longo: int, largura: int, semente: int, nota: Callable) -> Ravina:
	var pontos: Array[Vector3] = []   # x, z, nota
	for x in range(janela.position.x + largura, janela.end.x - largura, PASSO):
		for z in range(janela.position.y + largura, janela.end.y - largura, PASSO):
			if _livre(soma, janela, Vector2i(x, z), largura):
				pontos.append(Vector3(x, z, nota.call(Vector2(x, z))))
	pontos.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	var tentadas := 0
	for p in pontos:
		for k in 8:
			var r := Ravina.new(Vector2i(int(p.x), int(p.y)), (k + Gerador._hash(semente, int(p.x), int(p.y))) * PI / 4.0, longo, semente)
			if not _cabe(r, terra, soma, janela, largura):
				continue
			tentadas += 1
			if r.da_pra_subir(terra):
				return r
			if tentadas == TENTA:
				return null
	return null

# Somas das colunas que não servem: água, serra, pântano, e em volta do que já tem dono ou já nasceu ali. evitar: [Vector2i, m].
static func _onde_nao(terra: Object, janela: Rect2i, evitar: Array) -> PackedInt32Array:
	var nao := PackedByteArray()
	var largo := janela.size.x
	nao.resize(largo * janela.size.y)
	for z in janela.size.y:
		for x in largo:
			var onde := Vector2i(janela.position.x + x, janela.position.y + z)
			if int(terra.nasceu(onde.x, onde.y)) <= Mundo.NIVEL_AGUA or not Ravinas.bioma_em(terra, onde.x, onde.y) in [Terreno.Bioma.CAMPO, Terreno.Bioma.MATA]:
				nao[x + z * largo] = 1
	for e: Array in evitar:
		var area := Rect2i((e[0] as Vector2i) - Vector2i.ONE * int(e[1]), Vector2i.ONE * (int(e[1]) * 2 + 1)).intersection(janela)
		for z in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				nao[x - janela.position.x + (z - janela.position.y) * largo] = 1
	var s := PackedInt32Array()
	s.resize((largo + 1) * (janela.size.y + 1))
	for z in janela.size.y:
		var na_linha := 0
		for x in largo:
			na_linha += nao[x + z * largo]
			s[x + 1 + (z + 1) * (largo + 1)] = s[x + 1 + z * (largo + 1)] + na_linha
	return s

static func bioma_em(terra: Object, x: int, z: int) -> int:
	return terra.bioma(Vector3(x, 0, z)) if terra is Mundo else terra.bioma(x, z)

static func _livre(s: PackedInt32Array, janela: Rect2i, c: Vector2i, raio: int) -> bool:
	var a := c - Vector2i.ONE * raio - janela.position
	var b := c + Vector2i.ONE * (raio + 1) - janela.position
	if a.x < 0 or a.y < 0 or b.x > janela.size.x or b.y > janela.size.y:
		return false
	var largo := janela.size.x + 1
	return s[b.x + b.y * largo] - s[a.x + b.y * largo] - s[b.x + a.y * largo] + s[a.x + a.y * largo] == 0

static func _cabe(r: Ravina, terra: Object, soma: PackedInt32Array, janela: Rect2i, largura: int) -> bool:
	var de := 99
	var ate := 0
	var u := -r.metade() - SOBRA
	while u <= r.metade() + SOBRA:
		var c := r.coluna(u, 0.0)
		if not _livre(soma, janela, c, largura):
			return false
		var y: int = terra.nasceu(c.x, c.y)
		de = mini(de, y)
		ate = maxi(ate, y)
		u += 4.0
	return ate - de <= PLANO

func id_save() -> StringName:
	return &"ravinas"

func salvar() -> Dictionary:
	var d := {"lista": lista.map(func(r: Ravina) -> Array: return r.salvar())}
	if tentou > 0:
		d["tentou"] = tentou
	return d

func carregar(_d: Dictionary) -> void:
	pass  # quem lê é o preparar, antes de o mundo abrir
