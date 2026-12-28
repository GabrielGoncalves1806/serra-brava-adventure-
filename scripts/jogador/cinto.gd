extends Node3D
class_name Cinto
# O que vai pendurado no cinto do boneco, no quadril esquerdo, na frente: hoje, o lampião. Balança solto, sempre a prumo, e não entra no corpo.

const LUGAR := Vector3(.232, .07, .15)   # no tronco: o passador, na frente da perna e por dentro da mão
const COM_CASACO := Vector3(.232, .05, .205)
const COM_ARMADURA := Vector3(.25, .05, .25)
const TAMANHO := .46
const ALCA := .485            # altura da alça no modelo
const TIRA := .035            # m de couro entre o passador e a alça
const PUXA := 70.0            # mola e freio do balanço
const FREIA := 7.0
const FORA := 1.1             # rad: o mais longe que ele abre do corpo
const DENTRO := -.04          # e o quanto pode encostar
const LADO := .25
const COXA := .155            # m: do meio da coxa até o meio dele, sem encostar
const MEIO := TIRA + .3 * TAMANHO  # m do passador até o meio dele
const ENCOLHIDO := 2.1       # rolando, ele vai junto da coxa dobrada: solto, bateria no chão

var aceso := true
var _id: StringName = &""
var _coisa := MeshInstance3D.new()
var _couro := MeshInstance3D.new()
var _anda := Vector2.ZERO     # quanto abriu, pra frente e pro lado
var _vai := Vector2.ZERO

func _init() -> void:
	_couro.mesh = Malha.voxels([[.045, .06, .03, 0, 0, -.012, "#3b2b1f"], [.022, .05, .014, 0, -TIRA * .7, 0, "#6b4a2e"]])
	add_child(_couro)
	add_child(_coisa)
	_coisa.scale = Vector3.ONE * TAMANHO
	_coisa.rotation.y = PI / 4.0
	pendurar(false)
	visible = false

func por(id: StringName) -> void:
	visible = id != &""
	if id != _id and visible:
		_coisa.mesh = Modelos.item(id)
	_id = id
	acender(aceso)

# Apagado, o cristal continua lá, sem brilho.
func acender(sim: bool) -> void:
	aceso = sim
	if _coisa.mesh != null:
		_coisa.set_surface_override_material(_coisa.mesh.get_surface_count() - 1, null if sim else Malha.material_polido())

# cobre: Vestuario.cobre(). A calça sozinha empurra ele tanto quanto o casaco.
func pendurar(casaco: bool, cobre: Array = []) -> void:
	transform = Transform3D(Basis(), COM_ARMADURA if cobre.has("armadura") else COM_CASACO if casaco or cobre.has("calca") else LUGAR)
	_coisa.position.y = -TIRA - ALCA * TAMANHO
	_couro.visible = true

# Fora do corpo, em pé: `onde` é o lugar do fundo dele, no tronco.
func pousar(onde: Transform3D) -> void:
	transform = onde
	_coisa.position.y = 0.0
	_couro.visible = false
	_anda = Vector2.ZERO
	_vai = Vector2.ZERO

# Quanto ele abriu, em rad: a luz vai junto.
func balanco() -> Vector2:
	return _anda

# passo e anda: os da passada do boneco. prumo: pra baixo, no tronco dele. encolhe: 0 a 1, o quanto ele é uma bola. coxa: a esquerda, no tronco.
func balancar(dt: float, passo: float, anda: float, prumo: Vector3, encolhe: float, coxa: Transform3D) -> void:
	if not visible:
		return
	var cai := Vector2(atan2(prumo.z, -prumo.y), atan2(prumo.x, -prumo.y)) if prumo.y < -.2 else Vector2(FORA * .5, 0)
	var quer := cai + Vector2(sin(passo * 2.0) * .10 + .06, cos(passo) * .09) * anda
	var h := minf(dt, .05)
	_vai += ((quer - _anda) * PUXA - _vai * FREIA) * h
	_anda += _vai * h
	_parar_em(DENTRO, FORA)
	if encolhe > 0.0:
		_anda = _anda.lerp(Vector2(ENCOLHIDO, 0), smoothstep(0.0, .6, encolhe))
		_vai = Vector2.ZERO
	rotation = Vector3(-_anda.x, 0, _anda.y + _empurrao(coxa))

# A coxa que sobe do lado empurra ele pra fora, em rad.
func _empurrao(coxa: Transform3D) -> float:
	var meio := coxa.affine_inverse() * (position + Basis.from_euler(Vector3(-_anda.x, 0, _anda.y)) * Vector3(0, -MEIO, 0))
	var perto := smoothstep(.17, .11, absf(meio.z)) * smoothstep(.1, 0.0, meio.y)
	return clampf((COXA - meio.x) / MEIO, 0.0, .6) * perto

func _parar_em(de: float, ate: float) -> void:
	var livre := Vector2(clampf(_anda.x, de, ate), clampf(_anda.y, -LADO * .3, LADO))
	if livre != _anda:
		_vai *= Vector2(float(livre.x == _anda.x), float(livre.y == _anda.y))
		_anda = livre
