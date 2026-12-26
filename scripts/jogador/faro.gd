extends MultiMeshInstance3D
class_name Faro
# A Lanterna do rei acesa, na cintura ou na mão: o minério em volta brilha através da pedra. Olha uma camada por passo, pra não pesar em quadro nenhum.

const ATE := 9            # m
const ALTO := 6           # m pra cima e pra baixo
const QUANTOS := 16       # os mais perto
const COR := {Mundo.Bloco.COBRE: Color("#ffa238"), Mundo.Bloco.ESTANHO: Color("#8fe0fa"), Mundo.Bloco.FERRO: Color("#ff9d8a"), Mundo.Bloco.CARVAO: Color("#8fa0ff")}
const DO_VEIO := {"cobre": Mundo.Bloco.COBRE, "estanho": Mundo.Bloco.ESTANHO, "ferro": Mundo.Bloco.FERRO, "carvao": Mundo.Bloco.CARVAO}   # a dureza do veio do chão
const LANTERNA := &"lanterna_do_rei"

var _quem: Jogador
var _camada := 0
var _meio := Vector3i.ZERO
var _achou: Array[Dictionary] = []   # desta volta: {onde, cor, longe}
var brilham: Array[Vector3i] = []    # as células acesas agora

func _init(quem: Jogador) -> void:
	_quem = quem
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.15
	multimesh.mesh = q
	multimesh.instance_count = QUANTOS
	multimesh.visible_instance_count = 0
	material_override = ShaderMaterial.new()
	material_override.shader = load("res://scripts/jogador/faro.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(-Vector3.ONE * 2000, Vector3.ONE * 4000)
	layers = 1 | Mundo.SEM_SOL

func ligado() -> bool:
	return _quem.mao() == LANTERNA or _quem.segunda() == LANTERNA or _quem.inventario.no(Inventario.CINTURA) == LANTERNA and _quem.lampiao.aceso

func _physics_process(_dt: float) -> void:
	passar()

func passar() -> void:
	if not ligado():
		multimesh.visible_instance_count = 0
		brilham.clear()
		_camada = 0
		return
	if _camada == 0:
		_meio = Vector3i(_quem.corpo.position.floor())
		_achou.clear()
	var y := _meio.y - ALTO + _camada
	if y >= 0 and y < Mundo.TAM.y:
		for z in range(-ATE, ATE + 1):
			var linha := _quem.corpo.mundo.linha(_meio.x - ATE, y, _meio.z + z, ATE * 2 + 1)
			for x in linha.size():
				var c := Vector3i(_meio.x - ATE + x, y, _meio.z + z)
				var qual := int(linha[x]) if linha[x] != Mundo.Bloco.AR else _veio(c)
				if COR.has(qual):
					var longe := (c - _meio).length()
					if longe <= ATE:
						_achou.append({"onde": c, "cor": COR[qual], "longe": longe})
	_camada += 1
	if _camada > ALTO * 2:
		_camada = 0
		_mostrar()

# O veio que nasce no chão é objeto, não bloco. Conta na célula de baixo, uma vez só.
func _veio(c: Vector3i) -> int:
	var o: ObjetoMundo = _quem.corpo.mundo.ocupados.get(c)
	return DO_VEIO[o.dados()["dureza"]] if o != null and o.celula == c and o.tipo.begins_with("veio_") else Mundo.Bloco.AR

func _mostrar() -> void:
	_achou.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["longe"] < b["longe"])
	var n := mini(_achou.size(), QUANTOS)
	multimesh.visible_instance_count = n
	brilham.clear()
	for i in n:
		brilham.append(_achou[i]["onde"])
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(_achou[i]["onde"]) + Vector3.ONE * 0.5))
		multimesh.set_instance_color(i, Color(_achou[i]["cor"], 1.0 - 0.45 * _achou[i]["longe"] / ATE))
