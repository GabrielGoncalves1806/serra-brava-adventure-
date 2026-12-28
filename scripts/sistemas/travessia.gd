extends CanvasLayer
class_name Travessia
# Levar alguém de um canto do mundo a outro de uma vez: o redemoinho fecha a tela, a pessoa muda de lugar, o que se vê de lá se monta inteiro, e só então ele abre.
# O mundo fica parado enquanto isso: ninguém cai antes de ter chão, e nada bate em quem não está vendo.

enum Fase { PARADA, FECHA, MONTA, ABRE }

const FECHA_S := 0.55
const ABRE_S := 0.7
const MONTA_MS := 24       # por quadro, com a tela coberta
const DESISTE_S := 20.0    # nunca deixa ninguém preso no redemoinho: monta o que está perto e abre
const ESTREIA := 3         # quadros desenhados por trás, já com tudo de pé: o tranco da primeira vez de cada coisa fica escondido
const SOSSEGO := 30.0      # m em volta de onde se chega

signal chegou(quem: Jogador)

var fase := Fase.PARADA
var _partida: Principal
var _redemoinho := Redemoinho.new()
var _quem: Jogador
var _onde := Vector3.ZERO
var _olhar := 0.0
var _ha := 0.0       # s nesta fase
var _estreou := 0

func montar(partida: Principal) -> void:
	_partida = partida
	layer = 6
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_redemoinho)

func ativa() -> bool:
	return fase != Fase.PARADA

# 0 = a tela está livre, 1 = toda coberta.
func fechado() -> float:
	match fase:
		Fase.FECHA:
			return clampf(_ha / FECHA_S, 0.0, 1.0)
		Fase.MONTA:
			return 1.0
		Fase.ABRE:
			return 1.0 - clampf(_ha / ABRE_S, 0.0, 1.0)
	return 0.0

# onde = os pés dele, num lugar em que se cabe em pé; olhar = pra que lado ele fica virado.
func levar(quem: Jogador, onde: Vector3, olhar: float) -> void:
	if ativa():
		return
	_quem = quem
	_onde = onde
	_olhar = olhar
	_ir(Fase.FECHA)
	Jogo.pausar(true)
	Sons.tocar("travessia")

func _ir(nova: Fase) -> void:
	fase = nova
	_ha = 0.0
	visible = ativa()

func _process(dt: float) -> void:
	if not ativa():
		return
	_ha += dt
	match fase:
		Fase.FECHA:
			if _ha >= FECHA_S:
				_ir(Fase.MONTA)
				_redemoinho.mostrar(1.0, dt)
				_mudar()
		Fase.MONTA:
			_montar_la()
		Fase.ABRE:
			if _ha >= ABRE_S:
				_ir(Fase.PARADA)
	_redemoinho.mostrar(fechado(), dt)

func _mudar() -> void:
	_estreou = 0
	Jogo.arquipelago.garantir_em(_onde)
	_quem.atravessar(_onde, _olhar)
	_partida.mudou_de_lugar()

func _montar_la() -> void:
	var limite := Time.get_ticks_msec() + MONTA_MS
	var quem := _partida.quem_monta()
	var pronto := false
	while not pronto and Time.get_ticks_msec() < limite:
		for no in quem:
			no._process(0.0)
		pronto = quem.all(func(no: Node) -> bool: return no.montado())
	if not pronto and _ha >= DESISTE_S:
		_partida.visao.terminar_perto()
		_partida.objetos.terminar_perto()
		pronto = true
	_estreou = _estreou + 1 if pronto else 0
	if _estreou > ESTREIA:
		if Jogo.fauna != null:
			Jogo.fauna.sossegar(_onde, SOSSEGO)
		_ir(Fase.ABRE)
		Jogo.pausar(false)
		chegou.emit(_quem)

# Só o que aperta: soltar passa, senão o dedo que já estava na tela ficava preso.
func _input(event: InputEvent) -> void:
	if ativa() and event.is_pressed():
		get_viewport().set_input_as_handled()
