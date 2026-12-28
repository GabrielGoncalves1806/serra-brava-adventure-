extends Node
class_name Fabrica
# O único lugar que faz a produção andar. O desenho só lê daqui.

const IRRIGADA := 1.8  # vezes mais rápido

signal rede_mudou  # fio novo, fio solto ou energia que chegou ou acabou

var energia := Energia.new()
var _construcao: Construcao
var _pecas: Dictionary = {}      # célula -> Maquina, Bau, Esteira, Braco, Funil, Moinho, Composteira ou Portal
var _fila: Array[Vector3i] = []  # as esteiras, da ponta pro começo: quem está na frente anda primeiro
var _transporte: Transporte
var _refazer := true  # alguém entrou, saiu, ligou ou soltou: a energia tem que ser contada de novo

func montar(construcao: Construcao) -> void:
	_construcao = construcao
	_transporte = Transporte.new(self, construcao, _pecas)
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
			return e.forca() > 0 and not e.desligada and _construcao.molhada(e) and (peca(e) == null or peca(e).trabalhando)))  # gerador só aceso
		_fila = _transporte.ordenar()
		rede_mudou.emit()
	for c: Vector3i in _pecas:
		if _pecas[c] is Maquina:
			var e := _construcao.em(c)
			var antes: bool = _pecas[c].trabalhando
			_processar(_pecas[c], e, dt)
			if e.dados().has("fonte") and _pecas[c].trabalhando != antes:
				_refazer = true
			if _pecas[c].terminou:
				_contar(_pecas[c])
		elif _pecas[c] is Braco or _pecas[c] is Composteira:
			_processar(_pecas[c], _construcao.em(c), dt)
		elif _pecas[c] is Funil and _pecas[c].juntar(dt):
			_transporte.entregar(c, _pecas[c])
		elif _pecas[c] is Portal and Jogo.portais != null:
			_pecas[c].processar(dt, Jogo.portais.passo(_construcao.em(c)))
		elif _pecas[c] is Moinho and _pecas[c].olhar(dt):
			_refazer = true
	for c in _fila:
		var q := quanto(_construcao.em(c))
		if q > 0.0:
			_transporte.levar(c, _pecas[c], dt * q)
	if not _fila.is_empty():
		_transporte.apanhar_do_chao()
	for c: Vector3i in energia.molhadas():
		var e := _construcao.em(c)
		if e != null and e.cultura != "" and e.crescimento() < 1.0:
			e.plantado_em -= (IRRIGADA - 1.0) * dt * energia.passo_da_agua(c)

# A que passo ela anda: 0 = parada, 1 = cheia. Quem dá energia não precisa receber, nem a fornalha a lenha.
func quanto(e: Estrutura) -> float:
	if e.desligada:
		return 0.0
	if not e.dados().has("usa"):
		return 1.0
	var r := energia.rede(e)
	return r.passo() if r != null else 0.0

func _processar(p: RefCounted, e: Estrutura, dt: float) -> void:
	var q := quanto(e)
	if p is Triturador:
		p.chance = Triturador.chance_com(energia.rede(e))
	p.processar(dt * q, q > 0.0)

# A chave dela, no quadro de força. Desligada, para e sai da conta, mas o fio continua passando por ela.
func desligar(e: Estrutura, sim: bool) -> void:
	e.desligada = sim
	_refazer = true

# Por que a máquina está parada; "" = trabalhando.
func motivo(e: Estrutura) -> String:
	return "A chave está desligada no quadro de força" if e.desligada else peca(e).motivo(quanto(e) > 0.0)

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
	return p.trabalhando if p is Maquina or p is Braco or p is Funil or p is Moinho or p is Composteira or p is Portal else quanto(e) > 0.0 and energia.energizado(e) and _construcao.molhada(e)

func _ao_entrar(e: Estrutura) -> void:
	_refazer = true
	var nova := Pecas.nova(e)
	if nova != null:
		_pecas[e.celula] = nova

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
	return {"fios": energia.fios().map(func(f: Array) -> Array: return [f[0].x, f[0].y, f[0].z, f[1].x, f[1].y, f[1].z]), "pecas": pecas,
		"desligadas": _construcao.todas().filter(func(e: Estrutura) -> bool: return e.desligada).map(func(e: Estrutura) -> Array: return [e.celula.x, e.celula.y, e.celula.z])}

func carregar(d: Dictionary) -> void:
	energia.limpar()
	for f: Array in d.get("fios", []):
		var a := _construcao.em(Vector3i(int(f[0]), int(f[1]), int(f[2])))
		var b := _construcao.em(Vector3i(int(f[3]), int(f[4]), int(f[5])))
		if a != null and b != null:
			energia.ligar(a, b)
	for p: Array in d.get("desligadas", []):
		var e := _construcao.em(Vector3i(int(p[0]), int(p[1]), int(p[2])))
		if e != null:
			e.desligada = true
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
