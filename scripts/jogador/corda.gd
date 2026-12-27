extends Node3D
class_name Corda
# O arco puxado: a vara que verga, a corda em V até a mão e a flecha nela. Fica no lugar do arco parado, com o mesmo transform, só enquanto se puxa.
# Medidas do modelo (arco.glb e arco_puxado.glb): em pé, atira pra +X, a corda em -X.

const MEIO := 0.64        # altura da mão, e da flecha
const PARADA := 0.28      # da mão até a corda sem puxar
const CHEIA := 0.68       # e com a força toda
const PONTA := Vector2(0.392, 0.544)  # do meio até o nó da corda, vergado: pra trás, pra cima
const SOLTO := Vector2(0.28 / 0.392, 0.595 / 0.544)  # o vergado, encolhido até virar o parado
const APOIO := 0.055      # a flecha passa por cima da mão do arco
const FIO := Color("#e6dcc0")

var _vara := MeshInstance3D.new()
var _fios: Array[MeshInstance3D] = []
var _flecha := MeshInstance3D.new()
var _qual: StringName = &""
var _arco: StringName = &""

func _init(camada := 1) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = FIO
	material.roughness = 0.9
	var fio := BoxMesh.new()
	fio.size = Vector3(0.012, 1.0, 0.012)
	fio.material = material
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = fio
		_fios.append(m)
	for m: MeshInstance3D in [_vara, _flecha] + _fios:
		add_child(m)
		m.layers = camada
		if camada != 1:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

# puxada de 0 a 1; flecha &"" = já saiu.
func mostrar(puxada: float, flecha: StringName, arco: StringName = &"arco") -> void:
	visible = true
	if arco != _arco:
		_arco = arco
		_vara.mesh = Modelos.malha(String(arco) + "_puxado")
	var verga := SOLTO.lerp(Vector2.ONE, smoothstep(0.0, 1.0, puxada))
	_vara.transform = Transform3D(Basis().scaled(Vector3(verga.x, verga.y, 1)), Vector3(0, MEIO * (1.0 - verga.y), 0))
	var mao := no()
	mao.x = -lerpf(PARADA, CHEIA, puxada)
	for i in 2:
		var ponta := Vector3(-PONTA.x * verga.x, MEIO + PONTA.y * verga.y * (1.0 if i == 0 else -1.0), 0)
		var falta := ponta - mao
		_fios[i].transform = Transform3D(Flecha.virada(falta.normalized()).scaled_local(Vector3(1, falta.length(), 1)), mao + falta / 2.0)
	_flecha.visible = flecha != &""
	if flecha != &"" and flecha != _qual:
		_qual = flecha
		_flecha.mesh = Modelos.item(flecha)
	_flecha.transform = Transform3D(Flecha.virada(rumo(puxada)), mao)

# Onde a ponta da flecha está, no mundo.
func ponta() -> Vector3:
	return _flecha.global_transform * Vector3(0, Flecha.TAMANHO, 0)

# Pra onde a flecha aponta com esta puxada, no espaço do arco.
static func rumo(puxada: float) -> Vector3:
	return (Vector3(0, MEIO + APOIO, 0) - no(puxada)).normalized()

# Onde a mão da corda está com esta puxada, no espaço do arco.
static func no(puxada := 0.0) -> Vector3:
	return Vector3(-lerpf(PARADA, CHEIA, puxada), MEIO, 0)
