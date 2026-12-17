extends Node3D
class_name CorpoVoxel

var largura := 0.6
var altura := 1.8
var no_chao := false

var mundo: Object = null

const GRAVIDADE := 24.0

var velocidade_y := 0.0

func _ready() -> void:
	if mundo == null and has_node("/root/Jogo"):
		mundo = get_node("/root/Jogo").mundo

func _bloco(p: Vector3i) -> int:
	if mundo != null:
		return mundo.bloco(p)
	return 0

func _solido(p: Vector3i) -> bool:
	if mundo != null:
		return mundo.solido(p)
	return false

func _meio() -> float:
	return largura / 2.0

func _topo() -> float:
	return altura

func _colide_em(p: Vector3) -> bool:
	var m: float = _meio()
	var min_x: int = int(floor(p.x - m))
	var max_x: int = int(floor(p.x + m - 0.001))
	var min_y: int = int(floor(p.y))
	var max_y: int = int(floor(p.y + altura - 0.001))
	var min_z: int = int(floor(p.z - m))
	var max_z: int = int(floor(p.z + m - 0.001))
	for x in range(min_x, max_x + 1):
		for y in range(min_y, max_y + 1):
			for z in range(min_z, max_z + 1):
				if _solido(Vector3i(x, y, z)):
					return true
	return false

func _pode_subir(nx: float, nz: float, y_atual: float) -> bool:
	var bx: int = int(floor(nx))
	var bz: int = int(floor(nz))
	var by: int = int(floor(y_atual))
	if _solido(Vector3i(bx, by, bz)) and not _solido(Vector3i(bx, by + 1, bz)):
		if not _colide_em(Vector3(nx, y_atual + 1.0, nz)):
			return true
	return false

func mover(desejo: Vector3, dt: float) -> void:
	if dt <= 0:
		return
	if mundo == null:
		return

	var desloc: Vector3 = desejo * dt

	if not no_chao:
		velocidade_y -= GRAVIDADE * dt
		desloc.y += velocidade_y * dt

	# Eixo X
	var nx: float = position.x + desloc.x
	if not _colide_em(Vector3(nx, position.y, position.z)):
		position.x = nx
	elif _pode_subir(nx, position.z, position.y):
		position.x = nx
		position.y += 1.0

	# Eixo Z
	var nz: float = position.z + desloc.z
	if not _colide_em(Vector3(position.x, position.y, nz)):
		position.z = nz
	elif _pode_subir(position.x, nz, position.y):
		position.z = nz
		position.y += 1.0

	# Eixo Y (cai / sobe)
	var ny: float = position.y + desloc.y
	if not _colide_em(Vector3(position.x, ny, position.z)):
		position.y = ny
		no_chao = false
	else:
		velocidade_y = 0.0
		if desloc.y < 0:
			# Caiu no chão: snap para o topo do bloco sólido mais alto abaixo
			var bx: int = int(floor(position.x))
			var bz: int = int(floor(position.z))
			var top_y: int = int(floor(position.y + altura - 0.001))
			for by in range(top_y, -1, -1):
				if _solido(Vector3i(bx, by, bz)):
					position.y = by + 1.0
					break
			no_chao = true
		else:
			# Subiu e bateu no teto
			no_chao = false
