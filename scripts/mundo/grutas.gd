extends Node3D
class_name Grutas
# O enfeite das cavernas: estalactite, estalagmite, cogumelo que brilha e o arco de pedra em cada boca. Não ocupa célula nem colide.

const MALHAS := ["estalactite", "estalactite_2", "estalagmite", "estalagmite_2", "cogumelo_luz"]
enum { TETO, TETO_BAIXO, CHAO, CHAO_BAIXO, COGUMELO }
const VE_ATE := 58.0
const VAO := 2.9  # do meio do arco até o pé dele

var _mundo: Mundo
var _por_chunk: Dictionary = {}  # Vector2i -> [[malha, célula, apoio, Transform3D]]
var _nos: Dictionary = {}        # Vector2i -> Node3D
var _fila := PertoPrimeiro.new()
var _aqui := PertoPrimeiro.NENHUM

# ocupadas = índices em que já tem veio ou cristal
func montar(mundo: Mundo, semente: int, ocupadas: Dictionary, tudo := true) -> void:
	_mundo = mundo
	var c := Terreno.da(semente).cavernas
	for p in c.pisos:
		_no_chao(p, c, semente, ocupadas)
	for p in c.tetos:
		_no_teto(p, c, semente)
	for b: Dictionary in c.bocas:
		_por_arco(b)
	_fila.encher(_por_chunk.keys())
	while tudo and _encher(_fila.proximo()):
		pass
	Eventos.bloco_mudou.connect(func(p: Vector3i) -> void:
		if _nos.has(Mundo.pedaco(p.x, p.z)):
			_fila.pedir(Mundo.pedaco(p.x, p.z)))

func _process(_dt: float) -> void:
	_encher(_fila.proximo(VE_ATE + Mundo.CHUNK))
	var onde := PertoPrimeiro.de_onde()[0]
	if Mundo.pedaco(floori(onde.x), floori(onde.y)) == _aqui:
		return
	_aqui = Mundo.pedaco(floori(onde.x), floori(onde.y))
	for c in PertoPrimeiro.de_sobra(_nos.keys(), VE_ATE + Mundo.CHUNK):
		_nos[c].queue_free()
		_nos.erase(c)
		_fila.pedir(c)

func _anotar(malha: int, celula: Vector3i, apoio: Vector3i, sorte: RandomNumberGenerator, cresce := Vector2(0.75, 1.3)) -> void:
	var onde := Vector3(celula) + Vector3(sorte.randf_range(0.3, 0.7), 0.0 if apoio.y < celula.y else 1.0, sorte.randf_range(0.3, 0.7))
	var base := Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3.ONE * sorte.randf_range(cresce.x, cresce.y))
	_por_chunk.get_or_add(Mundo.pedaco(celula.x, celula.z), []).append([malha, celula, apoio, Transform3D(base, onde)])

func _sorte(p: Vector3i, semente: int) -> RandomNumberGenerator:
	var s := RandomNumberGenerator.new()
	s.seed = hash(p * 7 + Vector3i(semente, 3, semente))
	return s

func _no_chao(p: Vector3i, c: Cavernas, semente: int, ocupadas: Dictionary) -> void:
	var i := Mundo.indice(p)
	var sorte := _sorte(p, semente)
	var dado := sorte.randf()
	if dado > 0.09 or ocupadas.has(i) or c.vazios.has(i - Cavernas.AREA):
		return
	if dado < 0.035 and c.encostado(i):
		_anotar(COGUMELO, p, p + Vector3i.DOWN, sorte, Vector2(0.9, 1.6))
	elif dado > 0.05 and (c.encostado(i) or c.na_sala(p) and dado > 0.075):
		_anotar(CHAO if c.na_sala(p) else CHAO_BAIXO, p, p + Vector3i.DOWN, sorte)

func _no_teto(p: Vector3i, c: Cavernas, semente: int) -> void:
	var sorte := _sorte(p, semente)
	if sorte.randf() > (0.10 if c.vazios.has(Mundo.indice(p) - 4 * Cavernas.AREA) else 0.045):
		return
	_anotar(TETO if c.vazios.has(Mundo.indice(p) - 4 * Cavernas.AREA) else TETO_BAIXO, p, p + Vector3i.UP, sorte)

# O que perdeu o apoio, ou ficou dentro de um bloco, não aparece.
func _encher(c: Vector2i) -> bool:
	if c == PertoPrimeiro.NENHUM:
		return false
	if _nos.has(c):
		_nos[c].queue_free()
		_nos.erase(c)
	if not _por_chunk.has(c):
		return true
	var no := Node3D.new()
	var lugares := {}  # [malha, camada] -> Array de Transform3D
	for e: Array in _por_chunk[c]:
		if _mundo.solido(e[2]) and not _mundo.solido(e[1]) and not _mundo.ocupados.has(e[1]):
			lugares.get_or_add([e[0], _mundo.camada(e[1])], []).append(e[3])
	for k: Array in lugares:
		var g := MultiMeshInstance3D.new()
		g.multimesh = MultiMesh.new()
		g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		g.multimesh.mesh = Modelos.malha(MALHAS[k[0]])
		g.multimesh.instance_count = lugares[k].size()
		for n in lugares[k].size():
			g.multimesh.set_instance_transform(n, lugares[k][n])
			if k[0] == COGUMELO and n % 3 == 0:
				no.add_child(_luz(lugares[k][n].origin))
		g.layers = k[1]
		g.visibility_range_end = VE_ATE
		no.add_child(g)
	add_child(no)
	_nos[c] = no
	return true

func _luz(onde: Vector3) -> OmniLight3D:
	var luz := OmniLight3D.new()
	luz.position = onde + Vector3(0, 0.5, 0)
	luz.light_color = Color("#58e6c8")
	luz.light_energy = 0.7
	luz.omni_range = 4.0
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 20.0
	luz.distance_fade_length = 8.0
	return luz

# Atravessado no caminho, com os pés no chão dos dois lados.
func _por_arco(b: Dictionary) -> void:
	var rumo := Vector3(b["rumo"].x, 0, b["rumo"].y)
	var meio := Vector3(b["pos"]) + Vector3(0.5, 0, 0.5) + rumo * 1.5
	var lado := rumo.cross(Vector3.UP) * VAO
	var arco := MeshInstance3D.new()
	arco.mesh = Modelos.malha("arco_pedra")
	arco.position = Vector3(meio.x, INF, meio.z)
	for pe: Vector3 in [meio + lado, meio - lado]:
		arco.position.y = minf(arco.position.y, _mundo.altura(floori(pe.x), floori(pe.z)))
	arco.rotation.y = atan2(rumo.x, rumo.z)
	add_child(arco)
