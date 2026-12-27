extends Node3D
class_name MaoViva
# A mão da 1ª pessoa: uma pele só, com dedo que dobra (referencia/modelos/mao.py), o antebraço e as mangas. Quem diz onde ela está e o que segura é a MaoDePerto.
# Aberta e reta: dedos pra -z, antebraço pra +z, palma pra -x, indicador em cima. O que ela segura passa pela origem.

const DEDOS: Array[String] = ["ind", "med", "ane", "min"]
const CABO := Vector3(0, .546, -.838)   # pra onde o cabo sai da mão FECHADA
const COTOVELO := Vector3(.02, 0, .98)
const FINO := 0.027                     # o raio do cabo em que a FECHADA encosta, e o da GROSSA
const GROSSO := 0.042
const DOBRA_ATE := 0.85                 # rad: o pulso não vira mais que isto; o resto do giro o cabo faz dentro da mão
const DEPRESSA := 16.0                  # quanto a mão corre atrás da pose, por s
const PELES := {&"": "mao", &"luva_de_arqueiro": "mao_luva", &"garra_de_escalada": "mao_garra"}
# Cada pose: as três juntas de cada dedo (graus, do indicador ao mínimo), pra onde aponta cada osso do polegar, o giro da mão (graus) e o lugar dela.
const POSES := {
	"fechada": [[26, 82, 40, 58, 76, 48, 72, 64, 52, 72, 55, 48], [Vector3(-.70, .60, -.62), Vector3(-.62, -.10, -.78), Vector3(-.10, -.62, -.72)], Vector3(-32, 0, 0), Vector3(.002, 0, 0)],
	"grossa": [[24, 55, 40, 48, 55, 44, 60, 43, 52, 56, 43, 36], [Vector3(-.76, .58, -.55), Vector3(-.72, 0, -.72), Vector3(-.25, -.50, -.82)], Vector3(-32, 0, 0), Vector3(.018, 0, .002)],
	"abre": [[14, 26, 16, 18, 28, 18, 24, 32, 20, 32, 36, 22], [Vector3(-.62, .72, -.48), Vector3(-.62, .40, -.70), Vector3(-.50, .15, -.85)], Vector3(-32, 0, 0), Vector3(.006, 0, 0)],
	"soco": [[84, 96, 58, 86, 97, 58, 88, 97, 58, 90, 96, 56], [Vector3(-.85, .30, -.60), Vector3(-.50, -.35, -.80), Vector3(-.15, -.90, -.35)], Vector3(-14, 0, 0), Vector3(0, .01, .03)],
	"solta": [[40, 50, 28, 46, 54, 30, 53, 57, 32, 60, 58, 32], [Vector3(-.62, .40, -.75), Vector3(-.55, -.05, -.85), Vector3(-.40, -.25, -.88)], Vector3(-12, 0, 28), Vector3(0, .01, .03)],
	"aberta": [[14, 24, 16, 10, 22, 14, 12, 24, 14, 20, 28, 16], [Vector3(-.55, .62, -.55), Vector3(-.50, .35, -.79), Vector3(-.60, .05, -.80)], Vector3.INF, Vector3(.002, .013, -.101)],
	"beirada": [[8, 16, 12, 6, 14, 10, 8, 16, 12, 14, 20, 14], [Vector3(-.80, .52, -.28), Vector3(-.86, .06, -.50), Vector3(-.62, -.22, -.75)], Vector3.INF, Vector3(.002, .013, -.101)],
	"puxa": [[34, 84, 48, 36, 86, 48, 40, 84, 46, 78, 88, 50], [Vector3(-.62, .30, -.72), Vector3(-.30, -.40, -.86), Vector3(.05, -.60, -.80)], Vector3(-10, 0, 0), Vector3(0, .01, .03)],
	"parede": [[26, 44, 34, 24, 46, 34, 26, 46, 34, 32, 44, 32], [Vector3(-.45, .70, -.55), Vector3(-.50, .25, -.83), Vector3(-.50, -.15, -.85)], Vector3(0, 0, 140), Vector3(0, 0, .02)],
}
const PALMA_PRA_CIMA := [Vector3(0, -.784, .621), Vector3(.077, .619, .781)]   # onde ficam o x e o z dela: o que não tem cabo se apoia na palma

static var _contas: Dictionary = {}

var _osso: Esqueleto
var _camada := 1
var _qual := "mao"
var desvio := Vector3.ZERO              # o que se segura pela beirada: pra onde a mão sai do meio dele
var calca: StringName = &""             # o acessório da mão: &"" = nenhum
var _nomes: Array[String] = ["manga"]   # as mangas à vista
var _agora := PackedFloat32Array()      # a pose, em 28 números: 12 juntas, 9 do polegar, 4 do giro e 3 do lugar
var _vira := Quaternion.IDENTITY
var _feito := []                        # o que está na pele
var ante: Node3D                        # no antebraço: a braçadeira se pendura aqui

func _init(camada := 1) -> void:
	_camada = camada
	_agora = _conta("solta")
	_montar()

func _montar() -> void:
	var o_que_leva := ante.get_children() if ante != null else ([] as Array[Node])
	for no in o_que_leva:
		ante.remove_child(no)
	if _osso != null:
		_osso.pele.free()
	_osso = Esqueleto.new(_qual, self)
	_osso.pele.layers = _camada
	_osso.pele.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ante = _osso.prender("ante")
	for no in o_que_leva:
		ante.add_child(no)
	_feito = []
	_vestir()

func calcar(id: StringName) -> void:
	calca = id
	var nova: String = PELES.get(id, "mao")
	if nova != _qual:
		_qual = nova
		_montar()

func mangas(quais: Array[String]) -> void:
	if quais != _nomes:
		_nomes = quais
		_feito = []
		_vestir()

func a_vista(manga: String) -> bool:
	return manga in _nomes

# Um quadro: corre atrás da pose, com o pulso virado de `vira`. O que não mudou não se refaz. `grosso` = o raio do cabo, pra pose fechada.
func passar(dt: float, pose: String, vira: Quaternion, grosso := FINO) -> void:
	var alvo := _conta(pose)
	if pose == "fechada" and grosso > FINO:
		var gorda := _conta("grossa")
		for k in alvo.size():
			alvo[k] = lerpf(alvo[k], gorda[k], minf(1.0, (grosso - FINO) / (GROSSO - FINO)))
	var quanto := 1.0 - exp(-DEPRESSA * dt)
	for k in alvo.size():
		_agora[k] = alvo[k] if absf(alvo[k] - _agora[k]) < 0.0005 else lerpf(_agora[k], alvo[k], quanto)
	var torto := vira.get_angle()
	_vira = Quaternion.IDENTITY.slerp(vira, minf(1.0, DOBRA_ATE / maxf(torto, 0.001)))
	_vestir()

# Pula pra pose, sem passar pelo caminho.
func saltar(pose: String, vira := Quaternion.IDENTITY) -> void:
	_agora = _conta(pose)
	passar(0.0, pose, vira)

func _vestir() -> void:
	var a := _agora
	if not _feito.is_empty() and _feito[0] == a and (_feito[1] as Quaternion).is_equal_approx(_vira) and _feito[2] == desvio:
		return
	_feito = [a.duplicate(), _vira, desvio]
	var mao := _vira * Quaternion(a[21], a[22], a[23], a[24]).normalized()
	var onde := _vira * Vector3(a[25], a[26], a[27]) + desvio
	_osso.girar("palma", mao)
	_osso.deslocar("palma", onde)
	for d in 4:
		for k in 3:
			_osso.girar(DEDOS[d] + str(k), Quaternion(Vector3.UP, a[d * 3 + k]))
	var antes := Quaternion.IDENTITY
	for k in 3:
		var osso := "pol%d" % k
		var reto := _osso.casa("pol%d" % (k + 1)) - _osso.casa(osso) if k < 2 else _osso.casa("pol2") - _osso.casa("pol1")
		var giro := Quaternion(reto.normalized(), Vector3(a[12 + k * 3], a[13 + k * 3], a[14 + k * 3]).normalized())
		_osso.girar(osso, antes.inverse() * giro)
		antes = giro
	# o antebraço vai do pulso ao cotovelo, que fica sempre fora da tela, e roda junto com a mão
	var pulso := onde + mao * _osso.casa("ante")
	var pro_cotovelo := (COTOVELO - pulso).normalized()
	_osso.deslocar("ante", pulso - _osso.casa("ante"))
	_osso.girar("ante", Quaternion((mao * Vector3.BACK).normalized(), pro_cotovelo) * mao)
	for m: String in ["manga", "casaco", "gola"]:
		_osso.escalar(m, Vector3.ONE if m in _nomes else Vector3.ZERO)
	_osso.vestir()

static func _conta(pose: String) -> PackedFloat32Array:
	if _contas.has(pose):
		return _contas[pose].duplicate()  # lista de números é uma só pra todo mundo que a pega
	var p: Array = POSES[pose]
	var s := PackedFloat32Array()
	for g: float in p[0]:
		s.append(deg_to_rad(g))
	for v: Vector3 in p[1]:
		v = v.normalized()
		s.append_array([v.x, v.y, v.z])
	var x: Vector3 = PALMA_PRA_CIMA[0].normalized()
	var z: Vector3 = PALMA_PRA_CIMA[1].normalized()
	var giro := Quaternion(Basis(x, z.cross(x), z).orthonormalized()) if p[2] == Vector3.INF else Quaternion.from_euler(p[2] * PI / 180.0)
	s.append_array([giro.x, giro.y, giro.z, giro.w, p[3].x, p[3].y, p[3].z])
	_contas[pose] = s
	return s.duplicate()
