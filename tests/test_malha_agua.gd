extends RefCounted
# A malha da água (tarefa G2). O mesmo rio reto do test_agua, em x = 50.

const N := Mundo.NIVEL_AGUA
const C := Vector3i(3, 0, 3)  # x de 48 a 63, z de 48 a 63
const Z := 56

var m: Mundo

func _montar() -> void:
	m = Mundo.new()
	for x in range(30, 90):
		for z in range(30, 90):
			for y in range(20, N):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, N, z))] = Mundo.Bloco.AGUA if x == 50 else Mundo.Bloco.TERRA

func _vertices(malha: ArrayMesh) -> PackedVector3Array:
	return malha.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if malha != null else PackedVector3Array()

func _quadros(malha: ArrayMesh, normal: Vector3) -> int:
	var n := 0
	for v: Vector3 in malha.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
		n += 1 if v.dot(normal) > 0.7 else 0
	return n / 4

func test_rio_parado_continua_um_espelho_so() -> bool:
	_montar()
	var v := _vertices(MalhaAgua.construir(m, C))
	var certo := v.size() == 16 * 4
	for p in v:
		certo = certo and absf(p.y - N - MalhaChunk.ALTURA_AGUA) < 0.001
	if not certo:
		print("vértices: ", v.size(), " em vez de 64")
	m.free()
	return certo

func test_vala_desce_sem_fresta() -> bool:
	_montar()
	for x in range(51, 58):
		m.por_agua(Vector3i(x, N, Z), 58 - x)
	var malha := MalhaAgua.construir(m, C)
	var certo := true
	var antes := 1.0
	for x in range(51, 58):
		var h := MalhaAgua.canto(m, x, N, Z)
		if h >= antes or h <= 0.0:
			print("canto ", x, ": ", h, " depois de ", antes)
			certo = false
		antes = h
	# em cada canto, uma altura só: todas as células que dividem o canto concordam
	var topo := {}
	for p in _vertices(malha):
		if p.y > N + 0.001:
			var aqui := Vector2(p.x, p.z)
			if absf(topo.get(aqui, p.y) - p.y) > 0.001:
				print("fresta em ", aqui, ": ", topo[aqui], " e ", p.y)
				certo = false
			topo[aqui] = p.y
	m.free()
	return certo

func test_lado_aparece_onde_encosta_no_vazio() -> bool:
	_montar()
	var fechado := _quadros(MalhaAgua.construir(m, C), Vector3.RIGHT)
	m.blocos[Mundo.indice(Vector3i(51, N, Z))] = Mundo.Bloco.AR
	var aberto := _quadros(MalhaAgua.construir(m, C), Vector3.RIGHT)
	m.free()
	if fechado != 0 or aberto != 1:
		print("lados: ", fechado, " e ", aberto, " em vez de 0 e 1")
	return fechado == 0 and aberto == 1

func test_queda_e_uma_coluna_cheia() -> bool:
	_montar()
	for y in [N - 1, N - 2]:
		m.blocos[Mundo.indice(Vector3i(51, y, Z))] = Mundo.Bloco.AR
		m.blocos[Mundo.indice(Vector3i(52, y, Z))] = Mundo.Bloco.AR
		m.por_agua(Vector3i(51, y, Z), Mundo.CAINDO)
	m.por_agua(Vector3i(51, N, Z), 7)
	var certo := is_equal_approx(MalhaAgua.canto(m, 51, N - 1, Z), 1.0) and is_equal_approx(MalhaAgua.canto(m, 52, N - 2, Z), 1.0)
	var lados := _quadros(MalhaAgua.construir(m, C), Vector3.RIGHT)
	m.free()
	if not certo or lados != 2:
		print("coluna cheia: ", certo, ", lados: ", lados, " em vez de 2")
	return certo and lados == 2

func test_no_fundo_da_rocha_vai_pra_malha_sem_sol() -> bool:
	_montar()
	var fundo := Vector3i(56, 21, Z)
	m.por_agua(fundo, 3)
	var tetos := PackedByteArray()
	tetos.resize(MalhaAgua.LADO * MalhaAgua.LADO)
	tetos.fill(N)
	var funda := Malha.new()
	var claros := _vertices(MalhaAgua.construir(m, C, tetos, funda))
	var escuros := _vertices(funda.fechar())
	var certo := escuros.size() > 0
	for p in claros:
		certo = certo and p.y > 22
	for p in escuros:
		certo = certo and p.y < 22
	m.free()
	if not certo:
		print("claros ", claros.size(), ", escuros ", escuros.size())
	return certo
