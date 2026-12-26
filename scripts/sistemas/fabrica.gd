extends Node
class_name Fabrica
# O único lugar que faz a produção andar. O desenho só lê daqui.

const IRRIGADA := 1.8  # vezes mais rápido

signal rede_mudou  # fio novo, fio solto ou energia que chegou ou acabou

var energia := Energia.new()
var _construcao: Construcao
var _pecas: Dictionary = {}      # célula -> Maquina, Bau ou Esteira
var _fila: Array[Vector3i] = []  # as esteiras, da ponta pro começo: quem está na frente anda primeiro
var _refazer := true  # alguém entrou, saiu, ligou ou soltou: a energia tem que ser contada de novo

func montar(construcao: Construcao) -> void:
	_construcao = construcao
	add_to_group("persistente")
	add_to_group("passa_junto")
	construcao.entrou.connect(_ao_entrar)
	construcao.saiu.connect(_ao_sair)
	construcao.mundo().agua_mudou.connect(_ao_molhar)
	Eventos.bloco_mudou.connect(_ao_molhar)

func _ready() -> void:
	add_child(Fios.new(self))

func _physics_process(dt: float) -> void:
	passo(dt)

func adiantar(dt: float) -> void:
	passo(dt)

# Encheu ou secou do lado de uma roda ou de uma bomba.
func _ao_molhar(p: Vector3i) -> void:
	for d: Vector3i in Construcao.LADOS + [Vector3i.ZERO, Vector3i.LEFT + Vector3i.UP, Vector3i.RIGHT + Vector3i.UP, Vector3i.FORWARD + Vector3i.UP, Vector3i.BACK + Vector3i.UP]:
		var e := _construcao.em(p + d)
		if e != null and (e.dados().has("na_agua") or e.dados().has("na_beira")):
			_refazer = true

func passo(dt: float) -> void:
	if _refazer:
		_refazer = false
		energia.recalcular(_construcao.todas(), _construcao.todas().filter(func(e: Estrutura) -> bool:
			return e.dados().has("fonte") and _construcao.molhada(e) and (peca(e) == null or peca(e).trabalhando)))  # gerador só aceso
		_ordenar_esteiras()
		rede_mudou.emit()
	for c: Vector3i in _pecas:
		if _pecas[c] is Maquina:
			var e := _construcao.em(c)
			var antes: bool = _pecas[c].trabalhando
			_pecas[c].processar(dt, _pode_andar(e))
			if e.dados().has("fonte") and _pecas[c].trabalhando != antes:
				_refazer = true
			if _pecas[c].terminou:
				_contar(_pecas[c])
	for c in _fila:
		if energia.energizado(_construcao.em(c)):
			_levar(c, _pecas[c], dt)
	if not _fila.is_empty():
		_apanhar_do_chao()
	for c: Vector3i in energia.molhadas():
		var e := _construcao.em(c)
		if e != null and e.cultura != "" and e.crescimento() < 1.0:
			e.plantado_em -= (IRRIGADA - 1.0) * dt

# Quem dá energia não precisa receber, nem a fornalha a lenha.
func _pode_andar(e: Estrutura) -> bool:
	return not e.dados().has("usa") or energia.energizado(e)

# Por que a máquina está parada; "" = trabalhando.
func motivo(e: Estrutura) -> String:
	return peca(e).motivo(_pode_andar(e))

# Pra jornada.
func _contar(m: Maquina) -> void:
	if m.tipo == "serraria":
		Eventos.automatizou.emit("serrou")
		if m.pela_esteira:
			Eventos.automatizou.emit("serrou_sozinha")
	elif m.tipo in Maquina.FORNALHAS:
		for id: String in m.fez:
			Eventos.automatizou.emit("fabricou:" + id)
		if m.tipo == "fornalha_eletrica" and not m.fez.has("carvao"):
			Eventos.automatizou.emit("fundiu_sozinha")

func _levar(c: Vector3i, e: Esteira, dt: float) -> void:
	e.avancar(dt)
	if e.proximo() != &"":
		var frente := _construcao.em(c + e.dir)
		if frente == null and not _construcao.mundo().solido(c + e.dir):
			frente = _construcao.em(c + e.dir + Vector3i.DOWN)  # cai no degrau de baixo
		var destino := peca(frente) if frente != null else null
		if destino != null and not (destino is Esteira and destino.dir == -e.dir) and destino.inserir(e.item, 1) == 0:
			e.tirar(e.item, 1)
			if destino is Esteira:
				destino.veio = -e.dir
			else:
				Eventos.automatizou.emit("transportou")
				if destino is Maquina:
					destino.pela_esteira = true
	if e.item == &"":
		var atras := _construcao.em(c - e.dir)
		var origem := peca(atras) if atras != null else null
		if origem != null and not origem is Esteira and origem.proximo() != &"":
			var id: StringName = origem.proximo()
			e.inserir(id, origem.tirar(id, 1))

# Item solto em cima de uma esteira livre sobe nela, um por vez.
func _apanhar_do_chao() -> void:
	for d in Jogo.drops.lista():
		var e: Variant = _pecas.get(Vector3i(d.position.floor()))
		if e is Esteira and e.item == &"" and energia.energizado(_construcao.em(Vector3i(d.position.floor()))):
			e.inserir(d.id, 1)
			d.n -= 1
			if d.n <= 0:
				d.queue_free()

func _ordenar_esteiras() -> void:
	var falta := {}  # quantos segmentos até a ponta
	for c: Vector3i in _pecas:
		if _pecas[c] is Esteira:
			var visto := {}
			var a := c
			while _pecas.get(a) is Esteira and not visto.has(a):
				visto[a] = true
				a += _pecas[a].dir
			falta[c] = visto.size()
	_fila.assign(falta.keys())
	_fila.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return falta[a] < falta[b])

func ligar(a: Estrutura, b: Estrutura) -> void:
	energia.ligar(a, b)
	_refazer = true

func soltar(a: Estrutura, b: Estrutura) -> bool:
	_refazer = true
	return energia.soltar(a, b)

# O que ela tem dentro, ou null se não guarda nada.
func peca(e: Estrutura) -> RefCounted:
	return _pecas.get(e.celula)

# A fornalha a lenha vira elétrica, no mesmo lugar. Devolve o que estava no fogo dela.
func eletrificar(e: Estrutura) -> Dictionary:
	e.trocar_tipo("fornalha_eletrica")
	_refazer = true
	return (peca(e) as Maquina).virar_eletrica()

func trabalhando(e: Estrutura) -> bool:
	var p := peca(e)
	return p.trabalhando if p is Maquina else energia.energizado(e) and _construcao.molhada(e)

func _ao_entrar(e: Estrutura) -> void:
	_refazer = true
	match e.dados().get("peca", ""):
		"maquina":
			_pecas[e.celula] = Maquina.new(e.tipo)
		"bau":
			_pecas[e.celula] = Bau.new()
		"esteira":
			_pecas[e.celula] = Esteira.new(e.giro)

func _ao_sair(e: Estrutura, quebrada: bool) -> void:
	var soltos := energia.tirar(e)
	if quebrada and soltos > 0:
		Jogo.drops.soltar(&"fio_cobre", soltos, e.position + Vector3.UP)
	var p := peca(e)
	if quebrada and p != null:
		var tudo: Dictionary = p.conteudo()
		for id: StringName in tudo:
			Jogo.drops.soltar(id, tudo[id], e.position + Vector3(randf_range(-0.6, 0.6), 0.8, randf_range(-0.6, 0.6)))
	_pecas.erase(e.celula)
	_fila.erase(e.celula)
	_refazer = true

func id_save() -> StringName:
	return &"fabrica"

func salvar() -> Dictionary:
	var pecas: Array = []
	for c: Vector3i in _pecas:
		pecas.append([c.x, c.y, c.z, _pecas[c].salvar()])
	return {"fios": energia.fios().map(func(f: Array) -> Array: return [f[0].x, f[0].y, f[0].z, f[1].x, f[1].y, f[1].z]), "pecas": pecas}

func carregar(d: Dictionary) -> void:
	energia.limpar()
	for f: Array in d.get("fios", []):
		var a := _construcao.em(Vector3i(int(f[0]), int(f[1]), int(f[2])))
		var b := _construcao.em(Vector3i(int(f[3]), int(f[4]), int(f[5])))
		if a != null and b != null:
			energia.ligar(a, b)
	var antigas: Array[Estrutura] = []
	for p: Array in d.get("pecas", []):
		var c := Vector3i(int(p[0]), int(p[1]), int(p[2]))
		if _pecas.has(c):
			_pecas[c].carregar(p[3])
			if _construcao.em(c).tipo == "fornalha" and not p[3].has("combustivel"):
				antigas.append(_construcao.em(c))
	_atualizar_fornalhas(antigas)
	_refazer = true

# Save de quando toda fornalha aceitava energia: a que estava numa rede vira elétrica, e a fábrica não para.
func _atualizar_fornalhas(antigas: Array[Estrutura]) -> void:
	var fontes := _construcao.todas().filter(func(e: Estrutura) -> bool: return e.dados().has("fonte"))  # mesmo apagada agora
	while not antigas.is_empty():
		energia.recalcular(_construcao.todas(), fontes)
		var na_rede := antigas.filter(func(e: Estrutura) -> bool: return energia.tem_fio(e) or _encosta_em_esteira_ligada(e))
		if na_rede.is_empty():
			break
		for e: Estrutura in na_rede:  # e a energia agora atravessa ela, e pode chegar em outra
			eletrificar(e)
			antigas.erase(e)
	for e in antigas:
		(peca(e) as Maquina).acender_com_a_de_dentro()

func _encosta_em_esteira_ligada(e: Estrutura) -> bool:
	return Construcao.LADOS.any(func(d: Vector3i) -> bool:
		var outra := _construcao.em(e.celula + d)
		return outra != null and outra.tipo == "esteira" and energia.energizado(outra))
