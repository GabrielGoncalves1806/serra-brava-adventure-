extends RefCounted
class_name Acessorios
# O que os acessórios vestidos mudam em quem joga: o pulo, a queda, a parede, a corrida e o nado. Quem está vestido é o Inventario que sabe (`usa`).

const PULO_DE_MOLA := 10.6   # m/s: sobe 2 blocos e pouco
const PULO_EM_DUNGEON := 9.0 # 1,7 m: mais que o pulo comum, e menos que a grade de 2 blocos que separa uma sala da outra
const PLANA := 2.4           # m/s de queda com a capa aberta
const FREIA := 45.0          # m/s²: abrindo no meio da queda, ela segura aos poucos
const VAI_LONGE := 1.35      # planando se anda mais que no chão
const SOBE := 2.6            # m/s na parede, com a garra
const ESCORREGA := 1.1       # m/s, agarrado sem subir
const CANSA_SUBINDO := 3.0   # fôlego por segundo
const CANSA_PARADO := 0.8
const CORRE := 1.2           # com a pena, vezes a corrida
const CANSA_CORRENDO := 0.6
const NADA := 2.4            # com a nadadeira, vezes o nado no mar
const NADA_NO_RIO := 1.5
const CANSA_NADANDO := 0.35
const CORACAO_SEGURA := 0.2  # do golpe que passou pela armadura
const CORACAO_PESA := 0.94   # do andar
const LUVA := 0.65           # do tempo de puxar o arco
const PRESAS := 1.3          # vezes o dano, em quem está ferido
const FERIDO := 0.5          # da vida cheia
const SORTE := 2.0           # vezes a chance do drop raro, com o pé de coelho
const MAO_A_CADA := 0.62     # m de parede entre uma mão e a outra

var fase := 0.0              # da subida: 1 = uma mão
var molas := 0               # muda a cada pulo de mola
var _abertura := 0.0         # velocidade de queda que a capa deixa agora
var _planando := false
var _agarrado := false
var _subindo := false
var _pendurou := false       # subiu parede desde que pisou no chão: o fôlego só volta lá embaixo, ou lá em cima
var _livre := true           # chegou no chão planando: só pula de novo quem soltar a tecla
var _vento_em := 0.0
var _avisou := {}            # o que já se disse que não funciona em dungeon
var _quem: Jogador

func _init(quem: Jogador) -> void:
	_quem = quem

func planando() -> bool:
	return _planando

func agarrado() -> bool:
	return _agarrado

func subindo() -> bool:
	return _subindo

func pendurado() -> bool:
	return _pendurou

func corrida() -> float:
	return CORRE if _quem.inventario.usa(&"chapeu_de_pena") else 1.0

func cansa_correndo() -> float:
	return CANSA_CORRENDO if _quem.inventario.usa(&"chapeu_de_pena") else 1.0

func nado() -> float:
	return NADA if _quem.inventario.usa(&"nadadeira") else 1.0

func cansa_nadando() -> float:
	return CANSA_NADANDO if _quem.inventario.usa(&"nadadeira") else 1.0

func peso() -> float:
	return CORACAO_PESA if _quem.inventario.usa(&"coracao_de_pedra") else 1.0

func puxada() -> float:
	return LUVA if _quem.inventario.usa(&"luva_de_arqueiro") else 1.0

# Quanto o golpe dele machuca mais neste bicho, agora.
func presas(bicho: Animal) -> float:
	return PRESAS if _quem.inventario.usa(&"colar_de_presas") and bicho.vida < bicho.vida_cheia() * FERIDO else 1.0

# Rolando, no barco, na cama, pendurado no fio: nada disto vale.
func soltar() -> void:
	_planando = false
	_agarrado = false
	_subindo = false
	_quem.corpo.queda_max = CorpoVoxel.QUEDA_MAX

# Um passo a pé, no lugar do `corpo.mover`: pula, sobe parede, plana e anda.
func passo(desejo: Vector3, pode_pular: bool, dt: float) -> void:
	var c := _quem.corpo
	var inv := _quem.inventario
	var aperta := pode_pular and Input.is_action_pressed("pular")
	var vinha := _planando
	soltar()
	_pendurou = _pendurou and not c.no_chao and not c.na_agua()
	if not aperta:
		_livre = true
	elif vinha and c.no_chao:
		_livre = false
	if inv.usa(&"nadadeira") and c.na_agua() and not Nado.nadando(_quem):
		desejo *= NADA_NO_RIO
	if aperta and _livre:
		c.pulo = CorpoVoxel.PULO
		if inv.usa(&"bota_de_mola"):
			c.pulo = PULO_EM_DUNGEON if c.no_chao and _em_dungeon("O chão daqui não dá impulso: a mola pula menos") else PULO_DE_MOLA
		if c.no_chao and c.pulo != CorpoVoxel.PULO and not c.na_agua():
			molas += 1
			Sons.tocar("mola", c.position)
		c.pular()
	if inv.usa(&"garra_de_escalada") and c.escada == null:  # na escada de corda quem segura são os degraus
		_escalar(desejo, aperta, dt)
	if aperta and not _agarrado and c.escada == null and inv.usa(&"capa_de_morcego"):
		_planar(vinha, dt)
	c.mover(desejo * (VAI_LONGE if _planando else 1.0), dt)

func _escalar(desejo: Vector3, aperta: bool, dt: float) -> void:
	var c := _quem.corpo
	if desejo == Vector3.ZERO or _quem.cansado() or c.na_agua() or c.no_chao or not c.encosta(desejo) or _em_dungeon("A pedra daqui é dura demais: a garra não crava"):
		return
	if aperta:
		if c.velocidade_y > SOBE + 0.1:  # ainda no embalo do pulo
			return
		c.velocidade_y = SOBE + CorpoVoxel.GRAVIDADE * dt
		var antes := floori(fase)
		fase += SOBE * dt / MAO_A_CADA
		if floori(fase) != antes:
			Sons.tocar("crava", c.position + Vector3.UP, 1.35)
	elif c.velocidade_y > 0.0:
		return
	else:
		c.velocidade_y = maxf(c.velocidade_y, -ESCORREGA + CorpoVoxel.GRAVIDADE * dt)
	_agarrado = true
	_pendurou = true
	_subindo = aperta
	_quem.estamina = maxf(0.0, _quem.estamina - (CANSA_SUBINDO if aperta else CANSA_PARADO) * dt)

func _planar(vinha: bool, dt: float) -> void:
	var c := _quem.corpo
	if c.no_chao or c.velocidade_y > 0.0 or c.na_agua() or Nado.nadando(_quem):
		return
	if _em_dungeon("Aqui embaixo o ar é parado: a capa não abre"):
		return
	_planando = true
	if not vinha:
		_abertura = maxf(PLANA, -c.velocidade_y)
		_vento_em = 0.7
		Sons.tocar("asas", c.position, 0.7)
	_abertura = move_toward(_abertura, PLANA, FREIA * dt)
	c.queda_max = _abertura
	_vento_em -= dt
	if _vento_em <= 0.0:
		_vento_em = 1.1
		Sons.tocar("vento", c.position, 0.8)

# Dentro de dungeon (as salas, os vãos e a escada, com pedra em cima) a capa e a garra não funcionam, a mola pula menos, e o jogo diz por quê, uma vez cada. É o que segura os enigmas: com as duas primeiras se atravessava o lago da geleira sem o gelo, e com a mola se pulava o parapeito pra sala de baixo.
func _em_dungeon(aviso: String) -> bool:
	var p := _quem.corpo.position + Vector3.UP * 0.5
	var d := Jogo.masmorras.em(Vector3i(p.floor())) if Jogo.masmorras != null else null
	if d == null or d.sala_em(p) < 0 and Jogo.mundo.fundo(p) < 1:
		return false
	if not _avisou.has(aviso):
		_avisou[aviso] = true
		Eventos.aviso.emit(aviso)
	return true
