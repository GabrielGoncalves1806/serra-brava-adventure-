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
const SAI_DA_AGUA := 9.0 # encostado no barranco, sobe os 2 blocos da margem

var velocidade_y := 0.0
var _encostado := false  # bateu numa parede no último passo

func _colide_em(p: Vector3) -> bool:
	var m := largura / 2.0
	for x in range(floori(p.x - m), floori(p.x + m - 0.001) + 1):
		for y in range(floori(p.y), floori(p.y + altura - 0.001) + 1):
			for z in range(floori(p.z - m), floori(p.z + m - 0.001) + 1):
				if mundo.barra(Vector3i(x, y, z)):
					return true
	return false

# Chamar a cada passo enquanto a tecla está apertada, antes de mover.
func pular() -> void:
	if na_agua():
		velocidade_y = SAI_DA_AGUA if _encostado else maxf(velocidade_y, NADO)
	elif no_chao:
		velocidade_y = PULO

func na_agua() -> bool:
	return mundo.bloco(Vector3i((position + Vector3(0, 0.4, 0)).floor())) == Mundo.Bloco.AGUA

func mover(desejo: Vector3, dt: float) -> void:
	if dt <= 0 or mundo == null:
		return
	_desprender()
	_encostado = false
	velocidade_y = maxf(velocidade_y - GRAVIDADE * dt, -QUEDA_MAX)
	var desloc := Vector3(desejo.x, velocidade_y, desejo.z) * dt
	var passos := ceili(maxf(maxf(absf(desloc.x), absf(desloc.z)), absf(desloc.y)) / PASSO_MAX)
	for i in passos:
		_andar(Vector3(desloc.x / passos, 0, 0))
		_andar(Vector3(0, 0, desloc.z / passos))
		_cair(desloc.y / passos)

func _andar(d: Vector3) -> void:
	if d == Vector3.ZERO:
		return
	var apoiado := _colide_em(position + Vector3(0, -0.05, 0))
	var degrau := Vector3(position.x, floorf(position.y + 0.001) + 1.0, position.z)
	if not _colide_em(position + d):
		position += d
	elif apoiado and not _colide_em(degrau) and not _colide_em(degrau + d):
		position = degrau + d
	else:
		_encostado = true

func _cair(dy: float) -> void:
	var alvo := position + Vector3(0, dy, 0)
	no_chao = false
	if not _colide_em(alvo):
		position = alvo
		return
	if dy < 0:
		position.y = floorf(alvo.y) + 1.0
		no_chao = true
	velocidade_y = 0.0

# Nasceu ou ficou dentro de um bloco: sobe até caber.
func _desprender() -> void:
	while position.y < Mundo.TAM.y and _colide_em(position):
		position.y = floorf(position.y) + 1.0
