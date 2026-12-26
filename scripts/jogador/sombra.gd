extends MeshInstance3D
class_name Sombra
# O bloco que está na mão, já emendado, no lugar em que vai ficar: verde se cabe, vermelho se não. Só do que é de obra: terra e pedra bruta vão sem.

const SEM := [&"terra", &"barro", &"pedra"]
const CABE := Color(0.55, 1.25, 0.6, 0.55)
const NAO_CABE := Color(1.3, 0.4, 0.35, 0.5)

var _tinta := StandardMaterial3D.new()
var _ver := []  # o que está desenhado: onde e que bloco

func _init() -> void:
	_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tinta.vertex_color_use_as_albedo = true
	_tinta.vertex_color_is_srgb = true
	material_override = _tinta
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	Eventos.bloco_mudou.connect(func(_p: Vector3i) -> void: _ver = [])

func mostrar(j: Jogador) -> void:
	var onde := _onde(j)
	visible = not onde.is_empty()
	if not visible:
		return
	var p: Vector3i = onde["p"]
	if _ver != [p, onde["bloco"]]:
		_ver = [p, onde["bloco"]]
		mesh = _sem_camada(MalhaChunk.um(j.corpo.mundo, p, onde["bloco"]))
		transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.004), (Vector3(p) + Vector3.ONE * 0.5) * -0.004)  # um fio pra fora, pra não brigar com o vizinho
	_tinta.albedo_color = CABE if j.acoes.cabe(p, onde["bloco"], j) == "" else NAO_CABE

func _onde(j: Jogador) -> Dictionary:
	var id := j.mao()
	if not Acoes.SOLTOS.has(id) or SEM.has(id) or Toque.direto() and not Toque.apontando:
		return {}
	if j.fila.ativa:
		return j.fila.proximo()
	if j.alvo.is_empty() or j.alvo["normal"] == Vector3i.ZERO or j.alvo.get("objeto") != null and not j.alvo["objeto"] is Peca:
		return {}
	return j.acoes.destino(j.alvo["bloco"], j.alvo["normal"], id, Formas.escolher(Acoes.SOLTOS[id], j.alvo, j.raio))

# A transparência da cor leva o número do desenho do chão; aqui ela tem que ser cheia.
static func _sem_camada(m: Malha) -> ArrayMesh:
	for i in m._cores.size():
		m._cores[i].a = 1.0
	return m.fechar(null, null)
