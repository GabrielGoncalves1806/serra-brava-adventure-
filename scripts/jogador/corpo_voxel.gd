extends Node3D
class_name CorpoVoxel

var largura := 0.6
var altura := 1.8
var no_chao := false

var mundo: Mundo = null

const GRAVIDADE := 24.0
const QUEDA_MAX := 40.0
const PASSO_MAX := 0.4  # nenhum passo pula um bloco inteiro
const PULO := 7.9        # sobe 1 bloco e pouco
const NADO := 4.0
const CORRENTEZA := 1.3  # o quanto a corrente empurra
const SAI_DA_AGUA := 9.0 # encostado no barranco, sobe os 2 blocos da margem

var velocidade_y := 0.0
var pulo := PULO          # com a bota de mola, mais
var queda_max := QUEDA_MAX  # com a capa aberta, bem menos
var _encostado := false  # bateu numa parede no último passo
var _na_forma := false   # o que barrou agora foi um bloco que não enche a célula

# O corpo inteiro, e não só o centro, encosta nesta célula?
func ocupa(c: Vector3i) -> bool:
	var m := largura / 2.0
	return AABB(position - Vector3(m, 0, m), Vector3(largura, altura, largura)).intersects(AABB(Vector3(c), Vector3.ONE))

func _colide_em(p: Vector3) -> bool:
	var m := largura / 2.0
	for x in range(floori(p.x - m), floori(p.x + m - 0.001) + 1):
		for y in range(floori(p.y), floori(p.y + altura - 0.001) + 1):
			for z in range(floori(p.z - m), floori(p.z + m - 0.001) + 1):
				var c := Vector3i(x, y, z)
				if mundo.barra(c):
					_na_forma = mundo.bloco(c) >= Formas.DE
					if not _na_forma or _bate(c, p):
						return true
	return false

# Meio bloco, escada, telhado: só bate onde eles são cheios.
func _bate(c: Vector3i, p: Vector3) -> bool:
	var eu := AABB(p - Vector3(largura / 2.0, 0, largura / 2.0) - Vector3(c), Vector3(largura, altura, largura)).grow(-0.001)
	return Formas.caixas(mundo, c).any(func(q: AABB) -> bool: return q.intersects(eu))

# Chamar a cada passo enquanto a tecla está apertada, antes de mover.
func pular() -> void:
	if na_agua():
		velocidade_y = SAI_DA_AGUA if _encostado else maxf(velocidade_y, NADO)
	elif no_chao:
		velocidade_y = pulo

func na_agua() -> bool:
	var p := position + Vector3(0, 0.4, 0)
	var c := Vector3i(p.floor())
	var forca := mundo.agua(c)
	return forca >= Mundo.CAINDO or forca > 0 and p.y - c.y < mundo.altura_da_agua(c)

func mover(desejo: Vector3, dt: float) -> void:
	if dt <= 0 or mundo == null:
		return
	_desprender()
	_encostado = false
	velocidade_y = maxf(velocidade_y - GRAVIDADE * dt, -queda_max)
	if position.y < Nado.BOIA + 0.3 and velocidade_y < NADO and mundo.mar_aberto(position):  # lá não dá pé: boia
		velocidade_y = clampf((Nado.BOIA - position.y) * 4.0, -3.0, 3.0)
	var leva := mundo.rumo(Vector3i((position + Vector3(0, 0.1, 0)).floor())) * CORRENTEZA
	var desloc := Vector3(desejo.x + leva.x, velocidade_y, desejo.z + leva.y) * dt
	var passos := ceili(maxf(maxf(absf(desloc.x), absf(desloc.z)), absf(desloc.y)) / PASSO_MAX)
	for i in passos:
		_andar(Vector3(desloc.x / passos, 0, 0))
		_andar(Vector3(0, 0, desloc.z / passos))
		_cair(desloc.y / passos)

func _andar(d: Vector3) -> void:
	if d == Vector3.ZERO:
		return
	var apoiado := _colide_em(position + Vector3(0, -0.05, 0))
	if not _colide_em(position + d):
		position += d
		return
	var pe := floorf(position.y * 2.0 + 0.002) / 2.0
	for sobe: float in [0.5, 1.0] if _na_forma or pe != floorf(pe) else [1.0]:  # meio degrau só onde tem um
		var degrau := Vector3(position.x, pe + sobe, position.z)
		if apoiado and not _colide_em(degrau) and not _colide_em(degrau + d):
			position = degrau + d
			return
	_encostado = true

func _cair(dy: float) -> void:
	var alvo := position + Vector3(0, dy, 0)
	no_chao = false
	if not _colide_em(alvo):
		position = alvo
		return
	if dy < 0:
		var meio := Vector3(alvo.x, floorf(alvo.y * 2.0) / 2.0 + 0.5, alvo.z)
		position.y = meio.y if _na_forma and not _colide_em(meio) else floorf(alvo.y) + 1.0
		no_chao = true
	velocidade_y = 0.0

# Tem parede encostada nele, pra este lado?
func encosta(dir: Vector3) -> bool:
	var lado := Vector3(signf(dir.x), 0, 0) if absf(dir.x) > absf(dir.z) else Vector3(0, 0, signf(dir.z))
	return _colide_em(position + lado * 0.12)

# Nasceu ou ficou dentro de um bloco: sobe até caber.
func _desprender() -> void:
	while position.y < Mundo.TAM.y and _colide_em(position):
		position.y = floorf(position.y * 2.0) / 2.0 + 0.5
