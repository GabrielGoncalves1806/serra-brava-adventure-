extends RefCounted
class_name Ataque
# O golpe de um bicho: avisa, bate onde mirou e descansa de guarda aberta. É só daqui que sai dano em gente.
# golpe, em Animal.ESPECIES: de = a que distância começa; avisa, bate, descansa e folga (até o próximo) em s;
# jeito = a pose, no corpo de cada bicho; som = o do aviso; alcance em m; arco em graus (360 = em volta) ou largura em m (em linha); avanca = m que o corpo anda batendo.
# dos grandes: raio e longe = um círculo de raio m, caindo a longe m na frente, no fim do golpe; miolo = m em volta dele em que não pega;
# atropela = m em volta do corpo em que pega enquanto ele corre, a batida inteira, e passa por cima de quem estiver na frente;
# esmaga = nem escudo segura; trava = s antes de bater em que a mira para; altura = m de diferença de chão; vem = m do chão de onde o golpe sai; dor = o som de quem leva; mal = o que deixa em quem levou (Males.pegar).
# chamas = o raio do fogo que fica no chão (ChaoEmChamas), em m; quem acende é o chefe, ou a dinamite.
# segura = s a mais parado no alto, no meio do aviso; emenda = não é o último do combo. Quem põe os dois é o Ritmo.

enum Fase { NADA, AVISA, BATE, DESCANSA }

const TRAVA := 0.15       # s antes de bater em que a mira para de seguir
const ALTURA := 1.5       # diferença de chão entre os dois
const GENTE := 0.3        # meia largura de uma pessoa
const CAI := 0.7          # em que pedaço do bater o golpe de círculo chega no chão
const PASSA := 0.2        # e em que o de miolo pega todo mundo em volta
const SEGURA := 0.7        # do aviso, em que ele para, segurando; depois ainda sobra a trava e SOBRA_S
const SOBRA_S := 0.12
const TONTO_S := 1.1      # quanto fica, aparado
const ENCOSTA := 0.4      # m entre o focinho e o meio da pessoa: batendo, não entra em ninguém

var fase := Fase.NADA
var p := 0.0              # de 0 a 1, dentro da fase
var rumo := Vector3.ZERO  # pra onde bate, no plano
var golpe: Dictionary
var acertos := 0
var tonto := 0.0          # s a mais de guarda aberta: apararam o golpe
var _segurou := 0.0
var _folga := 0.0
var _de := Vector3.ZERO   # de onde bateu: a área não anda com o bicho
var _ja: Array[Pessoa] = []  # quem este golpe já pegou, ou errou rolando
var _dono: Animal

func _init(dono: Animal) -> void:
	_dono = dono

func ativo() -> bool:
	return fase != Fase.NADA

# Avisando ou batendo.
func armado() -> bool:
	return fase == Fase.AVISA or fase == Fase.BATE

# Vai bater, e a mira não segue mais ninguém.
func preso() -> bool:
	return fase == Fase.AVISA and (1.0 - p) * golpe["avisa"] <= golpe.get("trava", TRAVA)

# Em que ponto do aviso ele para.
static func segura_em(qual: Dictionary) -> float:
	return minf(SEGURA, 1.0 - (qual.get("trava", TRAVA) + SOBRA_S) / qual["avisa"])

# Parado no alto: ia bater, e ainda não.
func segurando() -> bool:
	return fase == Fase.AVISA and _segurou < golpe.get("segura", 0.0) and p >= segura_em(golpe)

func pronto() -> bool:
	return not ativo() and _folga <= 0

func comecar(qual: Dictionary) -> void:
	golpe = qual
	tonto = 0.0
	_segurou = 0.0
	_ja.clear()
	_entrar(Fase.AVISA)
	_mirar()
	Sons.tocar(golpe["som"], _dono.corpo.position)
	_poeira()

func interromper() -> void:
	if fase == Fase.AVISA:
		_entrar(Fase.DESCANSA)

# Bateu num escudo que subiu na hora: cambaleia de guarda aberta.
func desequilibrar() -> void:
	tonto = TONTO_S
	_dono.cambalear(rumo)
	_entrar(Fase.DESCANSA)

# Pegou alguém e não solta: o golpe não segue adiante.
func agarrou() -> void:
	_entrar(Fase.DESCANSA)

# Derrubaram ele no meio do que fazia: vai direto pro descanso deste golpe, sem bater.
func derrubar(com: Dictionary) -> void:
	golpe = com
	tonto = 0.0
	_entrar(Fase.DESCANSA)

# Desiste de vez, sem ficar de guarda aberta.
func largar() -> void:
	_folga = golpe.get("folga", 0.0)
	_entrar(Fase.NADA)

func descansar(dt: float) -> void:
	if not ativo():
		_folga -= dt

# Um passo do golpe; devolve a velocidade do bicho.
func passo(dt: float) -> Vector3:
	if segurando():
		_segurou += dt
		_mirar()
		return Vector3.ZERO
	var dura: float = golpe[["", "avisa", "bate", "descansa"][fase]]
	if fase == Fase.DESCANSA:
		dura += tonto
	p = minf(1.0, p + dt / dura)
	var anda := Vector3.ZERO
	match fase:
		Fase.AVISA:
			if not preso():
				_mirar()
		Fase.BATE:
			_pegar()
			anda = rumo * golpe.get("avanca", 0.0) / dura
			var segura := _na_frente.bind(ENCOSTA + _dono.dados()["caixa"].z / 2.0 + anda.length() * dt)
			if not golpe.has("atropela") and (_gente().any(segura) or _dono.fauna.bichos.any(segura)):
				anda = Vector3.ZERO
	if p >= 1.0:
		if fase == Fase.AVISA:
			_de = _dono.corpo.position
			Sons.tocar("vento", _de)
			_poeira()
		elif fase == Fase.DESCANSA:
			_folga = golpe["folga"]
		_entrar((fase + 1) % Fase.size())
	return anda

func _poeira() -> void:
	var pe := _dono.corpo.position + Vector3(0, 0.1, 0)
	if _dono.corpo.mundo.bloco(Vector3i(pe.floor()) + Vector3i.DOWN) == Mundo.Bloco.AR:  # pendurado
		return
	Lascas.poeira(_dono.corpo.mundo, _dono.corpo.mundo.bloco(Vector3i(pe.floor()) + Vector3i.DOWN), pe, -rumo)

func _entrar(nova: int) -> void:
	fase = nova as Fase
	p = 0.0

func _mirar() -> void:
	var pessoa := Jogo.mais_perto(_dono.corpo.position)
	if pessoa != null and _plano(pessoa, _dono.corpo.position).length() > 0.05:
		rumo = _plano(pessoa, _dono.corpo.position).normalized()

func _pegar() -> void:
	for pessoa in _gente():
		if _ja.has(pessoa) or not pega(pessoa):
			continue
		_ja.append(pessoa)
		if pessoa.intocavel():
			continue
		var deu := pessoa.receber(golpe, _vindo_de(pessoa))
		match deu:
			Escudo.Defesa.PASSOU, Escudo.Defesa.ABRIU:
				Sons.tocar(golpe.get("dor", "mordida"), _dono.corpo.position)
				acertos += 1
			Escudo.Defesa.APAROU:
				desequilibrar()
		_dono.acertou(pessoa, deu)
		if fase != Fase.BATE:
			return

# De onde a pessoa vê o golpe chegar. Com o bicho em cima dela, vale o rumo.
func _vindo_de(pessoa: Pessoa) -> Vector3:
	var onde := _dono.corpo.position
	return onde if _plano(pessoa, onde).length() > 0.6 else pessoa.corpo.position - rumo

# Está na área, que cresce até o alcance enquanto ele bate, e sem parede no meio.
func pega(pessoa: Pessoa) -> bool:
	var falta := _plano(pessoa, _de)
	var frente := falta.dot(rumo)
	if absf(pessoa.corpo.position.y - _dono.corpo.position.y) > golpe.get("altura", ALTURA):
		return false
	if golpe.has("joga"):  # quem pega é o que ele jogou
		return false
	if golpe.has("atropela"):
		return _plano(pessoa, _dono.corpo.position).length() < golpe["atropela"] + GENTE
	if golpe.has("raio"):
		if p < CAI or (falta - rumo * golpe["longe"]).length() > golpe["raio"] + GENTE:
			return false
	elif golpe.has("miolo"):
		if p < PASSA or falta.length() > golpe["alcance"] + GENTE or falta.length() < golpe["miolo"] or rumo.angle_to(falta) > deg_to_rad(golpe["arco"]) / 2.0:
			return false
	elif falta.length() > golpe["alcance"] * p + GENTE:
		return false
	elif golpe.has("arco"):
		if rumo.angle_to(falta) > deg_to_rad(golpe["arco"]) / 2.0:
			return false
	elif frente < 0 or (falta - rumo * frente).length() > golpe["largura"] / 2.0 + GENTE:
		return false
	return Golpe.livre(_dono.corpo.mundo, _de + Vector3.UP * golpe.get("vem", 0.6), pessoa.corpo.position + Vector3.UP * 0.9)

# quem: Pessoa ou Animal
func _na_frente(quem: Node3D, perto: float) -> bool:
	var falta := _plano(quem, _dono.corpo.position)
	return quem != _dono and falta.length() < perto and falta.dot(rumo) > 0

func _plano(quem: Node3D, de: Vector3) -> Vector3:
	return Vector3(quem.corpo.position.x - de.x, 0, quem.corpo.position.z - de.z)

func _gente() -> Array[Pessoa]:
	var todos: Array[Pessoa] = []
	for pessoa: Pessoa in Jogo.sem_amigos() + [Jogo.jogador]:
		if is_instance_valid(pessoa) and not pessoa.is_queued_for_deletion() and pessoa.corpo != null and not todos.has(pessoa):
			todos.append(pessoa)
	return todos
