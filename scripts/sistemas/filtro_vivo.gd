extends MaquinaViva
class_name FiltroVivo
# O que se mexe no filtro: a portinhola, que desce na frente do que não é pra seguir, e o item escolhido no visor. Só lê a conta.

const PORTA := Vector3(0, 0.445, 0.37)
const SOBE := 0.36     # m: aberta, ela se esconde atrás do visor
const DEPRESSA := 3.0  # m/s
const VISOR := Vector3(0, 1.255, 0.37)
const RODA := Vector3(0.21, 0.8, 0.475)
const NO_VISOR := 0.33

var visores: Array[MeshInstance3D] = []  # o da frente e o de trás
var _porta := MeshInstance3D.new()
var _roda := MeshInstance3D.new()
var _alto := SOBE

func _init(dona: Estrutura) -> void:
	_dona = dona
	_porta.mesh = Obras.viva(&"filtro", "porta_", PORTA)
	_porta.position = PORTA + Vector3(0, _alto, 0)
	add_child(_porta)
	_roda.mesh = Obras.viva(&"filtro", "roda1_", RODA)
	_roda.position = RODA
	Obras.miuda(_roda)
	add_child(_roda)
	for lado: float in [1.0, -1.0]:
		var v := Obras.miuda(MeshInstance3D.new())
		v.position = VISOR + Vector3(0, 0, 0.09 * lado)
		v.visible = false
		v.set_meta("lado", lado)
		visores.append(v)
		add_child(v)

func fechada() -> bool:
	return _alto < 0.05

func _process(dt: float) -> void:
	var f := Jogo.fabrica.peca(_dona) as Filtro if Jogo.fabrica != null else null
	if f == null or not a_vista():
		return
	for v in visores:
		v.visible = f.escolhido != &""
		if v.visible and v.mesh != Modelos.item(f.escolhido):
			_vestir(v, f.escolhido)
	var vai := 0.0 if f.item != &"" and f.saidas()[0] != f.dir else SOBE
	if not is_equal_approx(_alto, vai):
		var antes := _alto
		_alto = move_toward(_alto, vai, dt * DEPRESSA)
		_porta.position.y = PORTA.y + _alto
		_roda.rotate_z((_alto - antes) / 0.09)

# O item no meio do visor, chato como um retrato, pra não sair do aro.
func _vestir(v: MeshInstance3D, id: StringName) -> void:
	v.mesh = Modelos.item(id)
	var caixa := v.mesh.get_aabb()
	var t := NO_VISOR / maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z))
	var lado: float = v.get_meta("lado")
	v.basis = Basis.from_scale(Vector3(t, t, t * 0.35)) * Basis(Vector3.UP, 0.5 if lado > 0 else PI + 0.5)
	v.position = VISOR + Vector3(0, 0, 0.14 * lado) - v.basis * caixa.get_center()
