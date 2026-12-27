extends RefCounted
class_name Transporte
# Como as coisas passam de uma peça da fábrica pra outra. Quem manda andar é a Fabrica.

var _fabrica: Fabrica
var _construcao: Construcao
var _pecas: Dictionary  # a mesma da Fabrica

func _init(fabrica: Fabrica, construcao: Construcao, pecas: Dictionary) -> void:
	_fabrica = fabrica
	_construcao = construcao
	_pecas = pecas

# As esteiras, da ponta pro começo: quem está na frente anda primeiro.
func ordenar() -> Array[Vector3i]:
	var falta := {}  # quantos segmentos até a ponta
	for c: Vector3i in _pecas:
		if _pecas[c] is Esteira:
			var visto := {}
			var a := c
			while _pecas.get(a) is Esteira and not visto.has(a):
				visto[a] = true
				a += _pecas[a].dir
			falta[c] = visto.size()
	var fila: Array[Vector3i] = []
	fila.assign(falta.keys())
	fila.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return falta[a] < falta[b])
	return fila

func levar(c: Vector3i, e: Esteira, dt: float) -> void:
	e.avancar(dt)
	if e is Filtro and e.item != &"":
		_virar(c, e)
	if e.proximo() != &"":
		for lado in e.saidas():
			var destino := _na_ponta(c, lado)
			if destino == null or destino is Esteira and destino.dir == -lado or destino.inserir(e.item, 1) > 0:
				continue
			e.tirar(e.item, 1)
			if e is Filtro and lado != e.dir:
				Eventos.automatizou.emit("separou")
			if destino is Esteira:
				destino.veio = -lado
			else:
				Eventos.automatizou.emit("transportou")
				if destino is Maquina:
					destino.pela_esteira = true
			break
	if e.item == &"":
		var atras := _construcao.em(c - e.dir)
		var origem := _fabrica.peca(atras) if atras != null else null
		if origem != null and not origem is Esteira and origem.proximo() != &"":
			var id: StringName = origem.proximo()
			e.inserir(id, origem.tirar(id, 1))

# O lado do filtro em que tem quem receba, pro desenho sair por ele desde o começo.
func _virar(c: Vector3i, f: Filtro) -> void:
	for lado in f.saidas():
		var la := _na_ponta(c, lado)
		if la != null and not (la is Esteira and la.dir == -lado):
			f.lado = lado
			return

# Quem recebe daquele lado da esteira; no fim dela, também o que está um degrau abaixo.
func _na_ponta(c: Vector3i, lado: Vector3i) -> RefCounted:
	var la := _construcao.em(c + lado)
	if la == null and not _construcao.mundo().solido(c + lado):
		la = _construcao.em(c + lado + Vector3i.DOWN)
	return _fabrica.peca(la) if la != null else null

# Um item do funil pro que está atrás dele.
func entregar(c: Vector3i, funil: Funil) -> void:
	var atras := _construcao.em(c - funil.dir)
	var destino := _fabrica.peca(atras) if atras != null else null
	if destino == null or destino is Funil:
		return
	for id: StringName in funil.conteudo():
		if destino.inserir(id, 1) == 0:
			funil.tirar(id, 1)
			Eventos.automatizou.emit("juntou_sozinho")
			if destino is Esteira:
				destino.veio = funil.dir
			return

# Item solto em cima de uma esteira livre sobe nela, um por vez.
func apanhar_do_chao() -> void:
	for d in Jogo.drops.lista():
		var c := Vector3i(d.position.floor())
		var e: Variant = _pecas.get(c)
		if e is Esteira and e.item == &"" and _fabrica.energia.energizado(_construcao.em(c)):
			e.inserir(d.id, 1)
			d.n -= 1
			if d.n <= 0:
				d.queue_free()
