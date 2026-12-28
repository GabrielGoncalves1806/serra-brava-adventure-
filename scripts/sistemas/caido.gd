extends Node3D
class_name Caido
# O corpo de quem desmaiou: o boneco recostado na mochila, apagado de cansaço, com as coisas dentro.
# Não ocupa célula: ninguém tromba nele, e dá pra construir em volta. A cabeça fica em -Z.

signal esvaziou
signal mexeu  # saiu do lugar, ou pegaram uma parte

const PONTAS: Array[float] = [-0.75, 0.0, 0.7]  # cabeça, meio e pés: o que precisa caber deitado
const RECOSTA := 0.8      # rad que ele tomba pra trás, em cima da mochila; 0 = deitado bem de lado
const RODEIA := 2.5        # m: até onde ele escorrega pra caber
const AFUNDA := 0.22       # m do corpo que ficam embaixo da tona
const CASCO := Vector2(1.2, 2.1)  # m do meio do barco: metade da largura e do comprimento, com folga pro corpo
const CONFERE_A_CADA := 0.5
const PERTO := 24.0        # m: de mais longe não confere; o que está em volta pode nem estar montado
const SE_VE := 70.0
const DESCE := 9.0         # m/s, se tirarem o chão dele

var tem: Array = []        # [{id: StringName, n: int}]
var casaco := false
var veste := {}            # o resto que ele tem no corpo (Inventario.veste): só o desenho
var outros: Array[Caido] = []
var numero := 0            # nesta partida aberta: é por ele que o pedido de quem visita diz qual
var de := ""               # de quem é; "" = de quem joga aqui
var dono := ""             # o número de quem visita e o deixou (Visitantes); "" = de quem hospeda
var _mundo: Mundo
var _boneco := Boneco.new()
var _altura := 0.0         # y em que ele descansa
var _era := []             # o chão embaixo dele na última conferida
var _confere_em := 0.0

func montar(mundo: Mundo, coisas: Array, vestido: bool, no_corpo := {}) -> void:
	_mundo = mundo
	tem = coisas
	casaco = vestido
	veste = no_corpo
	add_to_group("interagivel")
	_boneco.montar()
	_boneco.agasalhar(casaco)
	_boneco.vestir(veste)
	_boneco.fechar_olhos(true)
	add_child(_boneco)
	_deitar()

# Tombado meio de lado, com a mochila de encosto, uma mão na barriga e a outra largada: dormindo onde deu.
func _deitar() -> void:
	var b := _boneco
	b.corpo.basis = Basis(Vector3.RIGHT, 0.1) * Basis(Vector3.FORWARD, -RECOSTA) * Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0))
	b.corpo.position = Vector3(-0.05, 0.25, -0.05) - b.corpo.basis.y * 0.88  # o quadril é que senta no chão
	b.cabeca.rotation = Vector3(0.05, -0.1, -0.12)
	b.bracos[0].rotation = Vector3(-0.75, 0, 0.35)
	b.cotovelos[0].rotation = Vector3(-0.35, 0, 0)
	b.bracos[1].rotation = Vector3(-0.42, 0, 0.12)
	b.cotovelos[1].rotation = Vector3(-0.8, 0, 0.55)
	b.pernas[0].rotation = Vector3(-0.3, 0, 0.12)
	b.joelhos[0].rotation = Vector3(0.45, 0, 0)
	b.pernas[1].rotation = Vector3(-0.8, 0, 0.3)
	b.joelhos[1].rotation = Vector3(1.25, 0, 0)
	b.vestes.seguir()

func _process(dt: float) -> void:
	var longe := Fauna._distancia(position, Jogo.jogador.corpo.position) if is_instance_valid(Jogo.jogador) else 0.0
	visible = longe < SE_VE
	if not visible:
		return
	_mundo.sombrear(self, position + Vector3.UP * 0.5)
	_boneco.tronco.rotation.x = 0.025 * sin(Jogo.tempo * 1.7)  # respira
	_confere_em -= dt
	if _confere_em <= 0.0 and longe < PERTO and Jogo.mando:
		_confere_em = CONFERE_A_CADA
		conferir()
	var boia := 0.03 * sin(Jogo.tempo * 1.3 + position.x) if _na_agua() else 0.0
	_boneco.position.y = boia
	if not is_equal_approx(position.y, _altura):
		position.y = move_toward(position.y, _altura, DESCE * dt)

# Mexeram no que está embaixo ou em cima dele?
func conferir() -> void:
	if _pontas(position, rotation.y) != _era:
		acomodar()
		mexeu.emit()

# A altura em que ele fica: pode ainda estar descendo até lá.
func descansa() -> float:
	return _altura if _altura > 0.0 else position.y

func assentar(y: float) -> void:
	_altura = y

# O lugar mais perto em que ele cabe deitado inteiro, sem atravessar parede nem ficar pendurado na beirada.
func acomodar() -> void:
	var de := position
	if _mundo.barra(Vector3i(de.floor())):
		de = _pro_lado(de)
	var chao := {}  # Vector2i -> y em que se deita ali; NAN = não dá
	var y := _chao(de)
	de.y = y
	var onde := de
	var giro := rotation.y
	var melhor := INF
	var n := int(RODEIA / 0.5)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var p := de + Vector3(x, 0, z) * 0.5
			var longe := Vector2(x, z).length() * 0.5
			if longe > RODEIA or longe >= melhor or not _tem_lugar(p) or not _passa(de, p):
				continue
			for k in 8:
				var g := rotation.y + (k + 1) / 2 * (PI / 4.0) * (1 if k % 2 == 1 else -1)
				var nota := longe + 0.04 * ((k + 1) / 2)
				if nota < melhor and _cabe(p, g, y, chao):
					melhor = nota
					onde = p
					giro = g
	position = onde
	rotation.y = giro
	_altura = y
	_era = _pontas(position, giro)

func _cabe(p: Vector3, g: float, y: float, chao: Dictionary) -> bool:
	for ponta in PONTAS:
		var q := p + Basis(Vector3.UP, g).z * ponta
		var c := Vector2i(floori(q.x), floori(q.z))
		if not chao.has(c):
			chao[c] = _chao(q)
		if not is_equal_approx(chao[c], y) or _no_casco(q):  # NAN nunca é igual
			return false
	return true

func _pontas(p: Vector3, g: float) -> Array:
	return PONTAS.map(func(ponta: float) -> int:
		var y := _chao(p + Basis(Vector3.UP, g).z * ponta)
		return -1 if is_nan(y) else roundi(y * 10.0))

# A altura em que se deita nesta coluna, de p pra baixo: no chão, ou na tona da água.
func _chao(p: Vector3) -> float:
	var c := Vector3i((p + Vector3.UP * 0.01).floor())
	if _mundo.barra(c):
		return NAN
	while c.y > 0 and _mundo.agua(c) == 0 and not _mundo.barra(c + Vector3i.DOWN):
		c += Vector3i.DOWN
	if _mundo.agua(c) == 0:
		return c.y
	while _mundo.agua(c + Vector3i.UP) >= Mundo.FONTE and not _mundo.barra(c + Vector3i.UP):
		c += Vector3i.UP
	return c.y + maxf(0.0, _mundo.altura_da_agua(c) - AFUNDA)

func _na_agua() -> bool:
	return _mundo.agua(Vector3i(position.floor())) > 0

# Longe de outro corpo.
func _tem_lugar(p: Vector3) -> bool:
	return not outros.any(func(c: Caido) -> bool: return c != self and c.position.distance_to(p) < 1.3)

# Dentro do casco de um barco? Quem cai dele fica do lado.
func _no_casco(p: Vector3) -> bool:
	return Jogo.barcos != null and Jogo.barcos.lista.any(func(b: Barco) -> bool:
		var dentro := b.global_transform.affine_inverse() * p
		return absf(dentro.x) < CASCO.x and absf(dentro.y) < 2.0 and absf(dentro.z) < CASCO.y)

# Dá pra escorregar daqui até lá, sem parede no meio?
func _passa(de: Vector3, ate: Vector3) -> bool:
	var passos := ceili(de.distance_to(ate) / 0.4)
	for k in range(1, passos):
		if _mundo.barra(Vector3i((de.lerp(ate, float(k) / passos) + Vector3.UP * 0.01).floor())):
			return false
	return true

# Puseram um bloco nele: a célula livre mais perto, ou o primeiro vão pra cima.
func _pro_lado(p: Vector3) -> Vector3:
	var c := Vector3i(p.floor())
	var melhor := p
	var menor := INF
	for x in range(-2, 3):
		for y in range(-1, 3):
			for z in range(-2, 3):
				var longe := Vector3(x, y, z).length()
				if longe < menor and not _mundo.barra(c + Vector3i(x, y, z)):
					menor = longe
					melhor = Vector3(c + Vector3i(x, y, z)) + Vector3(0.5, 0, 0.5)
	if menor == INF:
		while c.y < Mundo.TAM.y and _mundo.barra(c):
			c += Vector3i.UP
		melhor = Vector3(c) + Vector3(0.5, 0, 0.5)
	return melhor

func caixa() -> AABB:
	return AABB(position + Vector3(-0.85, 0, -0.85), Vector3(1.7, 0.7, 1.7))

# Quem mira passa por ele antes de chegar em `coisa`?
func na_frente(raio: Dictionary, coisa: Vector3) -> bool:
	var ponto: Variant = caixa().intersects_ray(raio["origem"], raio["dir"])
	return ponto != null and (raio["origem"] as Vector3).distance_to(ponto) < (raio["origem"] as Vector3).distance_to(coisa)

# Cabe alguma coisa daqui na mochila dele?
func serve_a(quem: Jogador) -> bool:
	return tem.any(func(s: Dictionary) -> bool: return quem.inventario.cabe(s["id"], 1))

func texto_acao() -> String:
	return "Pegar suas coisas" if de == "" else "Pegar as coisas de %s" % de

func interagir(quem: Jogador) -> void:
	var pegou := false
	for s: Dictionary in tem:
		var sobra := quem.inventario.adicionar(s["id"], s["n"])
		pegou = pegou or sobra < s["n"]
		s["n"] = sobra
	tem = tem.filter(func(s: Dictionary) -> bool: return s["n"] > 0)
	if pegou and quem is Amigo:
		Junto.conta.som_pra(quem, "pegar")
	elif pegou:
		Sons.tocar("pegar", position)
	var dele := Jogo.caidos.e_de(self, quem)
	if not tem.is_empty():
		_dizer(quem, "Mochila cheia. O resto continua aqui" if pegou else "Mochila cheia. Abra espaço pra pegar " + ("suas coisas" if dele else "estas coisas"))
		if pegou:
			mexeu.emit()
		return
	_dizer(quem, "Você pegou suas coisas de volta" if dele else "Você pegou as coisas de " + Jogo.caidos.nome_do_dono(self))
	if not dele:
		Jogo.caidos.avisar_o_dono(self, quem)
	Lascas.poeira(_mundo, _mundo.bloco(Vector3i(position.floor()) + Vector3i.DOWN), position + Vector3.UP * 0.2, Vector3.UP)
	esvaziou.emit()

static func _dizer(quem: Jogador, texto: String) -> void:
	if quem is Amigo:
		Junto.conta.aviso(quem, texto)
	else:
		Eventos.aviso.emit(texto)
