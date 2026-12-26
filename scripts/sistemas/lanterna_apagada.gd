extends MovelDeMasmorra
class_name LanternaApagada
# As que se acendem na mão. Cada uma dura pouco: com todas acesas ao mesmo tempo, a sala está feita e elas não apagam mais.

const DURA_S := 11.0
const FRACA_S := 3.0     # no fim, ela fraqueja: é o aviso

var resta := 0.0
var _frio := MeshInstance3D.new()

func _visual() -> void:
	super()
	var p := Modelos.partes("lanterna_mina")
	_corpo.mesh = p["poste"]["malha"]
	_corpo.rotation.y = virado
	_movel.mesh = p["vidro"]["malha"]
	_frio.mesh = p["frio"]["malha"]
	_movel.position = p["vidro"]["pivo"]
	_frio.position = p["frio"]["pivo"]
	_movel.reparent(_corpo, false)
	_corpo.add_child(_frio)
	_fogo = Fogo.de_lanterna(false)
	_fogo.position = _movel.position + Vector3(0, 0, 0.25)
	_corpo.add_child(_fogo)
	_mostrar()

func usado() -> bool:
	return masmorra.estado.feitas.has(sala)

func acesa() -> bool:
	return usado() or resta > 0

func texto_acao() -> String:
	return "" if acesa() else "Acender a lanterna"

func interagir(_quem: Node = null) -> void:
	if acesa():
		return
	resta = DURA_S
	Sons.tocar("acende_lanterna", position)
	var todas := masmorra.vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is LanternaApagada and m.sala == sala)
	if todas.all(func(m: LanternaApagada) -> bool: return m.acesa()):
		masmorra.vivas.fazer(sala)
	_mostrar()

func alumiar(_sim: bool) -> void:
	pass

func _tem_vida() -> bool:
	return true

func _process(dt: float) -> void:
	passar(dt)

func passar(dt: float) -> void:
	if resta > 0 and not usado():
		resta -= dt
		if resta <= 0:
			Sons.tocar("apaga_lanterna", position)
	_mostrar()

func _mostrar() -> void:
	var treme := not usado() and resta < FRACA_S and fmod(resta * 5.0, 1.0) < 0.35
	_movel.visible = acesa() and not treme
	_frio.visible = not _movel.visible
	_fogo.alumiar(_movel.visible)
