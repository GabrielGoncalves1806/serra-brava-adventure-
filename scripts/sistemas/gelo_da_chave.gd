extends MovelDeMasmorra
class_name GeloDaChave
# A chave presa num punhado de pontas de gelo, na sala dos espelhos (letra `t`). Quem esquenta é o FarolDaGeleira; sem luz, ele esfria e fecha de novo.

var calor := 0.0             # 0 a 1

func _visual() -> void:
	super()
	_corpo.mesh = _pontas()
	_corpo.material_override = GeloDoVao.pele()
	_movel.mesh = Ferragem.chave(masmorra.planta.salas[sala].guarda == "mestra")
	_movel.position.y = 0.95
	add_child(_luzinha(Color("#ffd166"), 0.7, 3.0))

func texto_acao() -> String:
	return ""

func golpear(_item: StringName, _quem: Jogador = null) -> String:
	Sons.tocar("gelo_racha", position + Vector3.UP)
	return "A chave está presa no gelo. Bater não adianta: ele precisa de calor, e a luz do farol esquenta"

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	_movel.rotation.y += dt * 0.8

func esquentar(quanto: float) -> void:
	var antes := calor
	calor = clampf(calor + quanto, 0.0, 1.0)
	if antes == 0.0 and calor > 0.0:
		Sons.tocar("gelo_racha", position + Vector3.UP)
	_corpo.scale = Vector3(1.0 - 0.25 * calor, 1.0 - 0.8 * calor, 1.0 - 0.25 * calor)
	if calor < 1.0:
		return
	masmorra.vivas.moveis.erase(self)
	var vivas := masmorra.vivas
	var qual := sala
	arrancar()
	vivas.fazer(qual)

static func _pontas() -> ArrayMesh:
	var m := Molde.new()
	var cores := [Color("#5fb9e6"), Color("#8fd8fb"), Color("#469fd2")]
	for k in 7:
		var a := k * TAU / 7.0
		var fora := Vector3(cos(a), 0, sin(a))
		Torno.tubo(m, PackedVector3Array([fora * 0.36, fora * 0.4 + Vector3.UP * 0.7, fora * (0.2 + 0.06 * (k % 2)) + Vector3.UP * (1.45 + 0.2 * (k % 3))]), PackedFloat32Array([0.16, 0.12, 0.0]), 5, [cores[k % 3], cores[(k + 1) % 3]], 0.2)
	return m.malha()
