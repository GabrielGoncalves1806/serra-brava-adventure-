extends Node
class_name Lago
# A calha com água que termina na beira de um buraco fechado enche ele até a borda, uma camada por vez.
# Só decide onde e quando: quem mexe na água é a Agua, e o lago pronto fica guardado no mundo.

const PASSO_S := 0.5
const MAIOR := 400           # blocos numa camada; mais que isto conta como aberto
const PASSOS_POR_CAMADA := 12

var _mundo: Mundo
var _agua: Agua
var _construcao: Construcao
var _fabrica: Fabrica
var material: Material
var _bocas: Dictionary = {}  # célula na ponta da calha -> {falta: Array[Vector3i], de_uma_vez: int, encheu: bool, calha: Vector3i, jorro: Jorro}
var _rever := true           # mexeram em algo: procura as pontas de novo
var _espera := 0.0

func montar(mundo: Mundo, agua: Agua, construcao: Construcao, fabrica: Fabrica) -> void:
	_mundo = mundo
	_agua = agua
	_construcao = construcao
	_fabrica = fabrica
	add_to_group("passa_junto")
	var mudou := func(_p: Variant = null) -> void: _rever = true
	fabrica.rede_mudou.connect(mudou)
	construcao.entrou.connect(mudou)
	mundo.desocupou.connect(mudou)
	mundo.recarregado.connect(func() -> void:
		for q: Vector3i in _bocas.keys():
			_soltar(q))
	Eventos.bloco_mudou.connect(mudou)

func enchendo() -> bool:
	return not _bocas.is_empty()

func _physics_process(dt: float) -> void:
	_espera += dt
	if _espera >= PASSO_S:
		_espera = 0.0
		passo()

func adiantar(dt: float) -> void:
	_physics_process(dt)

func passo() -> void:
	if _rever:
		_rever = false
		_achar_bocas()
	for q: Vector3i in _bocas.keys():
		var b: Dictionary = _bocas[q]
		if b["falta"].is_empty() and not _nova_camada(q):
			_fechar(q)
			continue
		for k in mini(b["de_uma_vez"], b["falta"].size()):
			var p: Vector3i = b["falta"].pop_front()
			if _vazio(p):
				_agua.encher(p)
				b["encheu"] = true
		(b["jorro"] as Jorro).bater_em(_onde_bate(q))

func _nova_camada(q: Vector3i) -> bool:
	var camada := _camada(q)
	_bocas[q]["falta"] = camada
	_bocas[q]["de_uma_vez"] = ceili(camada.size() / float(PASSOS_POR_CAMADA))
	return not camada.is_empty()

func _fechar(q: Vector3i) -> void:
	if _mundo.agua(q + Vector3i.DOWN) == Mundo.LAGO:
		Eventos.aviso.emit("O lago encheu")
	elif _bocas[q]["encheu"]:
		Eventos.aviso.emit("O lago parou de subir: tem um lado mais baixo")
	_soltar(q)

# Abre a tampa da calha daquele lado e solta o filete.
func _despejar(q: Vector3i) -> void:
	var calha: Vector3i = _bocas[q]["calha"]
	var jorro := Jorro.new(calha, q - calha, material)
	jorro.bater_em(_onde_bate(q))
	add_child(jorro)
	_mundo.sombrear(jorro, Vector3(q) + Vector3.ONE * 0.5)
	_bocas[q]["jorro"] = jorro
	_tampa(calha, q - calha, true)

func _soltar(q: Vector3i) -> void:
	var b: Dictionary = _bocas[q]
	_bocas.erase(q)
	(b["jorro"] as Jorro).acabar()
	_tampa(b["calha"], q - b["calha"], false)

func _tampa(calha: Vector3i, lado: Vector3i, aberta: bool) -> void:
	var e := _construcao.em(calha)
	if e == null or e.tipo != "calha":
		return
	e.bicas.erase(lado)
	if aberta:
		e.bicas.append(lado)
	Emendas.refazer(_construcao, calha)

# A altura da água ou do chão embaixo da ponta.
func _onde_bate(q: Vector3i) -> float:
	var p := q
	while _agua.entra(p):
		p += Vector3i.DOWN
	return p.y + (_mundo.altura_da_agua(p) if _mundo.agua(p) > 0 else 1.0)

func _achar_bocas() -> void:
	var agora := {}
	for c: Vector3i in _fabrica.energia.molhadas():
		var e := _construcao.em(c)
		if e == null or e.tipo != "calha":
			continue
		for d in Agua.LADOS:
			if _vazio(c + d) and _vazio(c + d + Vector3i.DOWN):
				agora[c + d] = c
	for q: Vector3i in _bocas.keys():
		if not agora.has(q):  # a calha saiu ou a bomba parou
			_soltar(q)
	for q: Vector3i in agora:
		var antes := _bocas.has(q)
		if not antes:
			_bocas[q] = {"encheu": false, "calha": agora[q]}
		if _nova_camada(q):
			if not antes:
				_despejar(q)
		elif antes:
			_fechar(q)
		else:
			_bocas.erase(q)

# Sem bloco, sem nada fincado que segure, e sem água parada.
func _vazio(p: Vector3i) -> bool:
	return _agua.entra(p) or _mundo.agua(p) in range(1, Mundo.FONTE)

# O que falta na camada mais baixa do buraco debaixo de q. Vazio = já encheu, tem saída ou é grande demais.
func _camada(q: Vector3i) -> Array[Vector3i]:
	var comeco := _descer(q)
	while comeco.y < q.y:
		var mais_baixo := comeco
		var falta: Array[Vector3i] = []
		var vistas := {comeco: true}
		var fila: Array[Vector3i] = [comeco]
		var k := 0
		while k < fila.size() and mais_baixo == comeco:
			var p := fila[k]
			k += 1
			if _vazio(p + Vector3i.DOWN):
				mais_baixo = _descer(p)
				break
			if fila.size() > MAIOR or _mundo.agua(p + Vector3i.DOWN) == Mundo.FONTE:
				return []
			if _mundo.agua(p) != Mundo.LAGO:
				falta.append(p)
			for d in Agua.LADOS:
				var r := p + d
				if not Mundo.dentro(r) or _mundo.agua(r) == Mundo.FONTE:
					return []
				if not vistas.has(r) and (_vazio(r) or _mundo.agua(r) == Mundo.LAGO):
					vistas[r] = true
					fila.append(r)
		if mais_baixo == comeco:
			return falta
		comeco = mais_baixo
	return []

func _descer(p: Vector3i) -> Vector3i:
	while _vazio(p + Vector3i.DOWN):
		p += Vector3i.DOWN
	return p
