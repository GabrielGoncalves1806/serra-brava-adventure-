extends Node
class_name Agua
# A regra da água, como a do Minecraft: cai primeiro, depois espalha até 7 blocos, e seca quando perde a fonte.
# Só olha quem foi acordado: um bloco que muda acorda as vizinhas, e cada célula que muda acorda as dela.

const PASSO_S := 0.25
const POR_QUADRO := 24   # células; mais que isto engasga o celular
const BICA := 3          # força na ponta da calha: rasa, da altura dela
const PROCURA := 4       # até onde, contando do vizinho, ela enxerga um buraco
const LADOS: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]

var _mundo: Mundo
var _fila: Dictionary = {}          # Vector3i -> true, pro próximo passo
var _agora: Array[Vector3i] = []    # o que falta deste passo
var _bocas: Dictionary = {}         # Vector3i -> true, a ponta de cada calha que despeja
var _espera := 0.0

func montar(mundo: Mundo) -> void:
	_mundo = mundo
	add_to_group("persistente")
	Eventos.bloco_mudou.connect(_acordar)
	mundo.desocupou.connect(_acordar)

func parada() -> bool:
	return _fila.is_empty() and _agora.is_empty()

func passo() -> void:
	_comecar_passo()
	_andar(_agora.size())

func _physics_process(dt: float) -> void:
	if parada():
		return
	_espera += dt
	if _agora.is_empty() and _espera >= PASSO_S:
		_espera = 0.0
		_comecar_passo()
	_andar(POR_QUADRO)

func _comecar_passo() -> void:
	_agora.append_array(_fila.keys())
	_fila.clear()

func _andar(quantas: int) -> void:
	for k in mini(quantas, _agora.size()):
		_cuidar(_agora.pop_back())

func _acordar(p: Vector3i) -> void:
	for q: Vector3i in [p, p + Vector3i.UP, p + Vector3i.DOWN, p + LADOS[0], p + LADOS[1], p + LADOS[2], p + LADOS[3]]:
		if _mundo.agua(q) > 0:
			_fila[q] = true

func _por(p: Vector3i, forca: int) -> void:
	_mundo.por_agua(p, forca & ~Mundo.DE_BOMBA, forca & Mundo.DE_BOMBA != 0)
	if forca > 0 and _mundo.ocupados.has(p):
		_levar(_mundo.ocupados[p])
	_acordar(p)

func _cuidar(p: Vector3i) -> void:
	var forca := _mundo.agua(p)
	if forca == 0:
		return
	if forca < Mundo.FONTE:
		var nova := _quanto(p)
		if nova != forca | _marca(p):
			_por(p, nova)
			forca = nova & ~Mundo.DE_BOMBA
		if forca == 0:
			return
	var baixo := p + Vector3i.DOWN
	if entra(baixo):
		_por(baixo, _quanto(baixo))
	elif forca > 1 and (forca >= Mundo.FONTE or _mundo.agua(baixo) == 0):
		for d in _rumos(p):
			if entra(p + d):
				_por(p + d, _quanto(p + d))

# A força que a célula merece pelas vizinhas de agora, com DE_BOMBA se a água dela vem de lá. No empate, vale a do rio.
func _quanto(p: Vector3i) -> int:
	if _bocas.has(p):
		return BICA | Mundo.DE_BOMBA
	var fontes := 0
	var lagos := 0
	var maior := 0
	var veio := 0
	for d in LADOS:
		var f := _mundo.agua(p + d)
		if f == 0:
			continue
		fontes += 1 if f >= Mundo.FONTE else 0
		lagos += 1 if f == Mundo.LAGO else 0
		f = mini(f, Mundo.CAINDO)
		if f > maior or f == maior and veio != 0:
			veio = _marca(p + d)
		maior = maxi(maior, f)
	var baixo := p + Vector3i.DOWN
	if fontes >= 2 and (_mundo.solido(baixo) or _mundo.agua(baixo) >= Mundo.FONTE):
		return Mundo.LAGO | Mundo.DE_BOMBA if lagos > 0 else Mundo.FONTE
	if _mundo.agua(p + Vector3i.UP) > 0:
		return Mundo.CAINDO | _marca(p + Vector3i.UP)
	return maior - 1 | veio if maior > 1 else 0

func _marca(p: Vector3i) -> int:
	return Mundo.DE_BOMBA if _mundo.da_bomba(p) else 0

# A ponta da calha despejando ali, enquanto estiver aberta. Embaixo é buraco, então ela cai.
func boca(p: Vector3i, aberta: bool) -> void:
	if not aberta:
		_bocas.erase(p)
		_fila[p] = true
	elif not _bocas.has(p):
		_bocas[p] = true
		if entra(p):
			_por(p, _quanto(p))

func encher(p: Vector3i) -> void:
	_por(p, Mundo.LAGO | Mundo.DE_BOMBA)

# Célula vazia em que a água pode entrar.
func entra(p: Vector3i) -> bool:
	return Mundo.dentro(p) and _mundo.bloco(p) == Mundo.Bloco.AR and (not _mundo.ocupados.has(p) or _deixa(_mundo.ocupados[p]))

# A roda fica dentro da água sem segurar.
func _deixa(o: ObjetoMundo) -> bool:
	return _leve(o) or o is Estrutura and o.dados().has("na_agua")

# Tocha e o que se pega com a mão vão embora com ela; o resto segura.
func _leve(o: ObjetoMundo) -> bool:
	return o.tipo == "tocha" or o.tipo != "" and o.dados().has("pega")

func _levar(o: ObjetoMundo) -> void:
	if not _leve(o):
		return  # já tinha água quando puseram, como a roda
	Jogo.drops.soltar(StringName(o.dados().get("pega", o.tipo)), 1, o.position + Vector3(0, 0.3, 0))
	o.destruido.emit(o)
	o.arrancar()

func _cai(p: Vector3i) -> bool:
	return entra(p) or _mundo.agua(p) > 0

# Pra que lados espalha: os do buraco mais perto, ou todos se não tem nenhum por perto.
func _rumos(p: Vector3i) -> Array[Vector3i]:
	if not LADOS.any(func(d: Vector3i) -> bool: return entra(p + d)):
		return []
	var veio := {}  # célula -> bits dos lados por onde se chega nela
	for k in 4:
		var q := p + LADOS[k]
		if entra(q) or _mundo.agua(q) in range(1, Mundo.FONTE):
			veio[q] = 1 << k
	var vistas := {p: true}
	for longe in PROCURA + 1:
		var acertou := 0
		for q: Vector3i in veio:
			vistas[q] = true
			if _cai(q + Vector3i.DOWN):
				acertou |= veio[q]
		if acertou != 0:
			var certos: Array[Vector3i] = []
			for k in 4:
				if acertou & (1 << k):
					certos.append(LADOS[k])
			return certos
		var adiante := {}
		for q: Vector3i in veio:
			for d in LADOS:
				var r := q + d
				if not vistas.has(r) and (entra(r) or _mundo.agua(r) in range(1, Mundo.FONTE)):
					adiante[r] = adiante.get(r, 0) | veio[q]
		veio = adiante
	return LADOS

func id_save() -> StringName:
	return &"agua"

func salvar() -> Dictionary:
	var lista: Array[int] = []
	for p: Vector3i in _fila.keys() + _agora:
		lista.append(Mundo.indice(p))
	return {"fila": lista}

# Vem depois do mundo. A corrente toda acorda: se já estava assentada, nada muda.
func carregar(d: Dictionary) -> void:
	_fila.clear()
	_agora.clear()
	_bocas.clear()
	for i: Variant in d.get("fila", []) + _mundo.corrente.keys():
		_fila[Mundo.lugar(int(i))] = true
