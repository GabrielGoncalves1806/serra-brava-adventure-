extends Node
class_name Sono
# Passar a noite dormindo, e em que cama se acorda. O que conta por Jogo.tempo (planta, muda, ogro, bando) já anda junto;
# o que conta por passo entra no grupo "passa_junto" e tem adiantar(dt).

enum Fase { ACORDADO, DEITA, NOITE, MANHA }

const PASSO := 1.0 / (2.0 * Esteira.VELOCIDADE)  # s: meia esteira. Passo maior perderia tempo em cada uma
const ACORDA := 0.01       # do dia
const DEITA_S := 0.9       # s de verdade: escurecendo, no escuro e clareando
const NOITE_S := 1.6
const MANHA_S := 0.9
const CONTA_MS := 8        # por quadro, com a tela escura: fábrica grande demora mais no escuro, mas não trava
const POR_QUADRO := 4.0    # s de jogo; mais que Relogio.SALTO pareceria partida aberta
const SOSSEGO := 30.0      # m em volta da cama
const NENHUMA := Vector3i(0, -1, 0)

var fase := Fase.ACORDADO
var cama := NENHUMA        # a célula da última que a pessoa desta máquina usou
var _ha := 0.0             # s nesta fase
var _noite := 0.0          # s de jogo até a manhã
var _andou := 0.0

func _ready() -> void:
	add_to_group("persistente")

# O mundo inteiro anda isto agora.
func adiantar(segundos: float) -> void:
	while segundos > 0.0:
		var dt := minf(PASSO, segundos)
		segundos -= dt
		Jogo.tempo += dt
		get_tree().call_group("passa_junto", "adiantar", dt)

# Alguém usou esta cama: é nela que acorda se desmaiar e, se der, dorme.
func usar(quem: Jogador, e: Estrutura) -> void:
	if quem.dormindo:
		levantar(quem)
		return
	if quem == Jogo.jogador:
		cama = e.celula
	var problema := motivo(quem)
	if problema != "":
		Eventos.aviso.emit(problema)
		return
	quem.leito = Transform3D(Basis(Vector3.UP, e.giro * PI / 2.0), e.position)
	quem.dormindo = true
	Sons.tocar("golpe_folha", e.position)
	if _todos_deitados():
		_ir(Fase.DEITA)
	else:
		Eventos.aviso.emit("Esperando os outros dormirem")

# Por que não dá pra dormir agora; "" = dá.
func motivo(quem: Pessoa) -> String:
	if not Relogio.e_noite():
		return "Se você desmaiar, acorda nesta cama. De noite, dá pra dormir nela"
	if Jogo.fauna != null and Jogo.fauna.tem_atras(quem.corpo.position, SOSSEGO):
		return "Tem bicho atrás de você. Assim não dá pra dormir"
	return ""

# Só enquanto espera os outros: depois que a tela escurece, a noite vai até o fim.
func levantar(quem: Pessoa) -> void:
	if fase == Fase.ACORDADO:
		quem.dormindo = false

func apagou() -> bool:
	return fase != Fase.ACORDADO

# 0 = claro, 1 = tela toda escura.
func escuro() -> float:
	match fase:
		Fase.DEITA:
			return clampf(_ha / DEITA_S, 0.0, 1.0)
		Fase.NOITE:
			return 1.0
		Fase.MANHA:
			return 1.0 - clampf(_ha / MANHA_S, 0.0, 1.0)
	return 0.0

# 0 a 1: quanto da noite já foi.
func passou() -> float:
	return clampf(_andou / _noite, 0.0, 1.0) if _noite > 0.0 else 0.0

func _process(dt: float) -> void:
	_ha += dt
	match fase:
		Fase.ACORDADO:
			if _todos_deitados():
				_ir(Fase.DEITA)
		Fase.DEITA:
			if _ha >= DEITA_S:
				var dia: float = Dados.const_("dia_segundos")
				_noite = dia * (floorf(Jogo.tempo / dia) + 1.0 + ACORDA) - Jogo.tempo
				_andou = 0.0
				_ir(Fase.NOITE)
		Fase.NOITE:
			_andar()
		Fase.MANHA:
			if _ha >= MANHA_S:
				_ir(Fase.ACORDADO)
				for pessoa in _gente():
					pessoa.dormindo = false

func _ir(nova: Fase) -> void:
	fase = nova
	_ha = 0.0

func _gente() -> Array:
	return Jogo.sem_amigos().filter(func(x: Variant) -> bool: return is_instance_valid(x) and not x.is_queued_for_deletion())

func _todos_deitados() -> bool:
	var gente := _gente()
	return not gente.is_empty() and gente.all(func(x: Pessoa) -> bool: return x.dormindo)

# Um pedaço da noite por quadro.
func _andar() -> void:
	var ate := minf(_noite * minf(1.0, _ha / NOITE_S), _andou + POR_QUADRO)
	var limite := Time.get_ticks_msec() + CONTA_MS
	while _andou < ate and Time.get_ticks_msec() < limite:
		var pedaco := minf(PASSO, _noite - _andou)
		adiantar(pedaco)
		_andou += pedaco
	if _andou >= _noite - 0.001 and _ha >= NOITE_S:
		_amanhecer()

func _amanhecer() -> void:
	if Jogo.fauna != null:
		Jogo.fauna.amanhecer()
	for pessoa in _gente():
		pessoa.status.dormir(_noite)
		if pessoa is Jogador:
			pessoa.estamina = pessoa.estamina_max
	Eventos.fez.emit("dormiu", 1)
	Salvar.salvar()  # com a tela ainda escura
	_ir(Fase.MANHA)

# Onde acorda quem desmaiou: {onde: Vector3, aviso: String}. Sem `onde`, no centro da ilha; {} = nunca usou cama.
func onde_acordar() -> Dictionary:
	if cama == NENHUMA:
		return {}
	Jogo.arquipelago.garantir_em(Vector3(cama))
	var e := Jogo.construcao.em(cama)
	if e == null or e.tipo != "cama":
		cama = NENHUMA
		return {"aviso": "Você desmaiou. Sua cama não está mais lá, e você acordou no centro da ilha"}
	var onde := ao_lado(e)
	if onde == Vector3.INF:
		return {"aviso": "Você desmaiou. Sua cama está tapada, e você acordou no centro da ilha"}
	if Jogo.fauna != null:
		Jogo.fauna.sossegar(onde, SOSSEGO)
	return {"onde": onde, "aviso": "Você desmaiou e acordou na sua cama"}

# Um lugar de ficar em pé encostado nela, ou em cima; INF = nenhum.
func ao_lado(e: Estrutura) -> Vector3:
	var dela := e.celulas()
	var retos: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
	var quinas: Array[Vector3i] = [Vector3i(-1, 0, -1), Vector3i(1, 0, -1), Vector3i(-1, 0, 1), Vector3i(1, 0, 1)]
	for y: int in [0, 1, -1]:
		for lados in [retos, quinas]:
			for c in dela:
				for d: Vector3i in lados:
					if not dela.has(c + d) and _cabe(c + d + Vector3i(0, y, 0)):
						return _no_meio(c + d + Vector3i(0, y, 0))
	for c in dela:
		if _cabe(c + Vector3i.UP):
			return _no_meio(c + Vector3i.UP)
	return Vector3.INF

static func _no_meio(c: Vector3i) -> Vector3:
	return Vector3(c) + Vector3(0.5, 0, 0.5)

static func _cabe(c: Vector3i) -> bool:
	var m := Jogo.mundo
	return m.barra(c + Vector3i.DOWN) and [c, c + Vector3i.UP].all(func(q: Vector3i) -> bool: return not m.barra_mesmo_longe(q) and m.agua(q) == 0)

func id_save() -> StringName:
	return &"sono"

# Contada do meio da ilha, que pode mudar de número quando o mapa crescer.
func salvar() -> Dictionary:
	return {} if cama == NENHUMA else {"cama": [cama.x - Mundo.MEIO, cama.y, cama.z - Mundo.MEIO]}

func carregar(d: Dictionary) -> void:
	_ir(Fase.ACORDADO)
	for pessoa in _gente():
		pessoa.dormindo = false
	var c: Array = d.get("cama", [])
	cama = Vector3i(int(c[0]) + Mundo.MEIO, int(c[1]), int(c[2]) + Mundo.MEIO) if c.size() == 3 else NENHUMA
