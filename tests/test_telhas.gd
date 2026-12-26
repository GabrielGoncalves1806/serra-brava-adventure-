extends RefCounted
# W2: o telhado de bloco inclina sozinho, sem buraco, e quem anda, mira ou cai respeita a forma dele.

const T := Formas.TELHA
const O := Vector3i(5, 20, 5)

# As águas de um telhado: [x0, z0, x1, z1, cumeeira ao longo de x?]. Onde duas se cruzam vale a mais alta.
const CASAS := {
	"duas águas, par": [[0, 0, 8, 5, true]],
	"duas águas, ímpar": [[0, 0, 4, 8, false]],
	"em L": [[0, 0, 9, 4, true], [0, 0, 4, 8, false]],
	"em T, ímpar no par": [[0, 0, 10, 5, true], [3, 0, 7, 9, false]],
	"em T, par no ímpar": [[0, 0, 10, 4, true], [3, 0, 8, 9, false]],
	"em cruz": [[0, 3, 10, 7, true], [3, 0, 7, 10, false]],
	"em cruz, par": [[0, 3, 11, 8, true], [3, 0, 8, 11, false]],
	"em T, par no par": [[0, 0, 10, 5, true], [3, 0, 8, 9, false]],
	"em L, par": [[0, 0, 10, 5, true], [0, 0, 5, 10, false]],
}

func _alturas(aguas: Array) -> Dictionary:
	var cheias := {}
	for a: Array in aguas:
		for x in range(a[0], a[2] + 1):
			for z in range(a[1], a[3] + 1):
				var h: int = mini(z - a[1], a[3] - z) if a[4] else mini(x - a[0], a[2] - x)
				cheias[Vector2i(x, z)] = maxi(cheias.get(Vector2i(x, z), 0), h)
	return cheias

func _quatro_aguas(x1: int, z1: int) -> Dictionary:
	var cheias := {}
	for x in x1 + 1:
		for z in z1 + 1:
			cheias[Vector2i(x, z)] = mini(mini(x, x1 - x), mini(z, z1 - z))
	return cheias

# Telha em cima, e parede de tábua embaixo da beira, até ela.
func _erguer(cheias: Dictionary, parede := true) -> Mundo:
	var m := Mundo.new()
	for c: Vector2i in cheias:
		m.definir_bloco(O + Vector3i(c.x, 2 + cheias[c], c.y), T)
		if parede and [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return not cheias.has(c + d)):
			for y in 2 + int(cheias[c]):
				m.definir_bloco(O + Vector3i(c.x, y, c.y), Mundo.Bloco.TABUA)
	return m

# [a, b, c, normal, camada do desenho]
func _triangulos(m: Mundo) -> Array:
	var todos := []
	for c: Vector3i in [Vector3i.ZERO, Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 1)]:
		var mesh := MalhaChunk.construir(m, c)
		if mesh == null:
			continue
		var arr := mesh.surface_get_arrays(0)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			todos.append([v[idx[i]], v[idx[i + 1]], v[idx[i + 2]], arr[Mesh.ARRAY_NORMAL][idx[i]], arr[Mesh.ARRAY_COLOR][idx[i]].a8 % MalhaChunk.ABERTO])
	return todos

# A primeira coisa virada pra cá que o raio encontra: [distância, camada], ou [].
func _bate(tri: Array, de: Vector3, ate: Vector3) -> Array:
	var perto := INF
	var qual := []
	var rumo := (ate - de).normalized()
	for t: Array in tri:
		if (t[3] as Vector3).dot(rumo) >= 0.0:
			continue
		var p: Variant = Geometry3D.segment_intersects_triangle(de, ate, t[0], t[1], t[2])
		if p != null and de.distance_to(p) < perto:
			perto = de.distance_to(p)
			qual = [perto, t[4]]
	return qual

# Vindo de fora, a primeira coisa que o raio encontra nunca pode ser o avesso de uma face: isso é ver por dentro do telhado.
func _avesso(tri: Array, de: Vector3, ate: Vector3) -> bool:
	var perto := INF
	var por_dentro := false
	var rumo := (ate - de).normalized()
	for t: Array in tri:
		var p: Variant = Geometry3D.segment_intersects_triangle(de, ate, t[0], t[1], t[2])
		if p != null and de.distance_to(p) < perto - 0.0005:
			perto = de.distance_to(p)
			por_dentro = (t[3] as Vector3).dot(rumo) > 0.02
	return por_dentro

# De cima só se vê telha e a viga da cumeeira, sempre na altura que a forma manda.
func _sem_buraco(nome: String, cheias: Dictionary) -> bool:
	var m := _erguer(cheias)
	var todos := _triangulos(m)
	m.free()
	for c: Vector2i in cheias:
		for rumo: Vector3 in [Vector3(3, 2, 1.3), Vector3(-3, 1.6, 1), Vector3(1.1, 1.8, -3), Vector3(-0.9, 1.4, 3)]:
			var alvo := Vector3(O) + Vector3(c.x + 0.47, 2.4 + cheias[c], c.y + 0.53)
			if _avesso(todos, alvo + rumo * 4.0, alvo - rumo * 0.3):
				print("   ", nome, ": se vê por dentro em ", c, " olhando de ", rumo)
				return false
	var tri := todos.filter(func(t: Array) -> bool: return t[3].y > 0.1)
	for c: Vector2i in cheias:
		for d: Vector2 in [Vector2(0.03, 0.51), Vector2(0.97, 0.49), Vector2(0.52, 0.02), Vector2(0.48, 0.98), Vector2(0.24, 0.73)]:
			var de := Vector3(O) + Vector3(c.x + d.x, 14, c.y + d.y)
			var achou := _bate(tri, de, de + Vector3.DOWN * 16)
			if achou.is_empty() or achou[1] not in [Telhas.PELE, Vigamento.PELE]:
				print("   ", nome, ": buraco em ", c, " ", d, " ", achou)
				return false
			var y: float = 14.0 - achou[0]
			var pe: float = 2 + cheias[c]
			if y < pe - 0.01 or y > pe + 1.35:
				print("   ", nome, ": em ", c, " o telhado está a ", y, " e devia ficar entre ", pe, " e ", pe + 1.0)
				return false
	return true

func test_nenhum_buraco_visto_de_cima() -> bool:
	var certo := true
	for nome: String in CASAS:
		certo = _sem_buraco(nome, _alturas(CASAS[nome])) and certo
	for par: Vector2i in [Vector2i(6, 6), Vector2i(7, 7), Vector2i(8, 5), Vector2i(5, 8), Vector2i(0, 0), Vector2i(6, 0)]:
		certo = _sem_buraco("quatro águas %s" % par, _quatro_aguas(par.x, par.y)) and certo
	return certo

# Nem de lado: da rua, entre a parede e a telha, não se vê o céu do outro lado.
func test_a_empena_fecha_ate_o_telhado() -> bool:
	for nome: String in ["duas águas, par", "duas águas, ímpar"]:
		var a: Array = CASAS[nome][0]
		var m := _erguer(_alturas([a]))
		var tri := _triangulos(m)
		m.free()
		var largo: int = a[3] - a[1] + 1 if a[4] else a[2] - a[0] + 1
		for lado: float in [-3.0, 14.0]:
			for i in largo * 5:
				var u := (i + 0.5) / 5.0
				var alto := 2.0 + minf(u, largo - u)
				for y: float in [alto - 0.35, alto - 0.12, alto + 0.03]:
					var de := Vector3(O) + (Vector3(lado, y, u) if a[4] else Vector3(u, y, lado))
					var ate := de + (Vector3(6.0 * -signf(lado), 0, 0) if a[4] else Vector3(0, 0, 6.0 * -signf(lado)))
					if _bate(tri, de, ate).is_empty():
						print("   ", nome, ": fresta na empena a ", u, ", altura ", y)
						return false
	return true

# Na empena a parede segue até o telhado, sem escadinha de viga no meio.
func test_a_empena_nao_ganha_viga() -> bool:
	var m := _erguer(_alturas(CASAS["duas águas, par"]))
	var tri := _triangulos(m)
	m.free()
	var de := Vector3(O) + Vector3(-1, 2.5, 3.0)
	var certo := true
	for p: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0.55, 0.02), Vector3(0, 1.2, 0.0), Vector3(0, -0.45, -1.5), Vector3(0, 0.1, 1.6)]:
		var achou := _bate(tri, de + p, de + p + Vector3(2, 0, 0))
		if achou.is_empty() or achou[1] != Formas.pele(Mundo.Bloco.TABUA, true):
			print("   em ", p, " apareceu ", achou)
			certo = false
	return certo

func _corpo(m: Mundo, onde: Vector3) -> CorpoVoxel:
	var c := CorpoVoxel.new()
	c.mundo = m
	c.position = onde
	return c

# Dá pra subir andando pela água e descer do outro lado, meio degrau por vez, sem prender nem afundar.
func test_se_anda_por_cima_do_telhado() -> bool:
	var m := _erguer(_alturas(CASAS["duas águas, par"]))
	for x in range(-4, 14):
		for z in range(-6, 14):
			m.definir_bloco(O + Vector3i(x, 1, z), Mundo.Bloco.TERRA) if z < 0 or z > 5 else null
	var c := _corpo(m, Vector3(O) + Vector3(4.5, 2, -2.5))
	var maior := 0.0
	var salto := 0.0
	for i in 240:
		var era := c.position.y
		c.mover(Vector3(0, 0, 4.2), 1 / 60.0)
		salto = maxf(salto, c.position.y - era)
		maior = maxf(maior, c.position.y)
	var certo := absf(maior - (O.y + 5.0)) < 0.01 and salto < 0.51 and absf(c.position.y - (O.y + 2.0)) < 0.01 and c.position.z > O.z + 7.0
	if not certo:
		print("   subiu até ", maior - O.y, ", maior salto ", salto, ", acabou em ", c.position - Vector3(O))
	c.free()
	m.free()
	return certo

func test_cai_e_fica_em_cima() -> bool:
	var m := Mundo.new()
	m.definir_bloco(O, T)  # sozinha: meio metro de altura cheia
	var c := _corpo(m, Vector3(O) + Vector3(0.5, 4, 0.5))
	for i in 120:
		c.mover(Vector3.ZERO, 1 / 60.0)
	var certo := c.no_chao and absf(c.position.y - (O.y + 0.5)) < 0.01
	c.position = Vector3(O) + Vector3(0.5, 0.1, 0.5)  # nasceu dentro dela: sai por cima
	c.mover(Vector3.ZERO, 1 / 60.0)
	certo = certo and absf(c.position.y - (O.y + 0.5)) < 0.01
	c.free()
	m.free()
	return certo

# A mira passa por cima da parte vazia, e o contorno abraça o que existe.
func test_a_mira_segue_a_forma() -> bool:
	var mira := Mira.new()
	mira.mundo = Mundo.new()
	mira.mundo.definir_bloco(O, T)
	mira.mundo.definir_bloco(O + Vector3i(0, 0, -3), Mundo.Bloco.PEDRA)
	var por_cima := mira.raio(Vector3(O) + Vector3(0.5, 0.75, 3), Vector3(0, 0, -1), 9.0)
	var nela := mira.raio(Vector3(O) + Vector3(0.5, 0.25, 3), Vector3(0, 0, -1), 9.0)
	var de_cima := mira.raio(Vector3(O) + Vector3(0.5, 3, 0.5), Vector3.DOWN, 9.0)
	var certo: bool = por_cima.get("bloco") == O + Vector3i(0, 0, -3) and nela.get("bloco") == O and nela.get("normal") == Vector3i(0, 0, 1) \
		and de_cima.get("normal") == Vector3i.UP and de_cima.get("caixa") == AABB(Vector3(O), Vector3(1, 0.5, 1))
	if not certo:
		print("   ", por_cima, nela, de_cima)
	mira.mundo.free()
	return certo

func test_o_telhado_abriga_e_vai_pro_save() -> bool:
	var m := _erguer(_alturas(CASAS["em L"]))
	var dentro := Vector3(O) + Vector3(2.5, 0.5, 2.5)
	var certo := m.coberto(dentro) and not m.coberto(dentro + Vector3(20, 0, 0)) and not m.apoia(O + Vector3i(2, 4, 2))
	var guardado: Variant = JSON.parse_string(JSON.stringify(m.salvar()))
	var antes := str(_triangulos(m))
	m.definir_bloco(O + Vector3i(2, 4, 2), Mundo.Bloco.AR)
	certo = certo and str(_triangulos(m)) != antes  # tirou uma, as vizinhas mudam
	m.carregar(guardado)
	certo = certo and str(_triangulos(m)) == antes
	m.free()
	return certo

# O celular é fraco.
func test_custa_pouco() -> bool:
	var m := _erguer(_alturas(CASAS["duas águas, par"]), false)
	var quantos := _triangulos(m).size()
	m.free()
	if quantos > 54 * 14:
		print("   ", quantos, " triângulos em 54 telhas")
	return quantos <= 54 * 14
