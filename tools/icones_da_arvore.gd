extends "res://tools/icones.gd"
# Os desenhos da árvore de caminhos que não são item: bicho, ilha, mapa. Grava assets/icones/ui_<nome>.png.
# Precisa de janela: godot --path . res://tools/icones_da_arvore.tscn   (depois: godot --headless --path . --import)

const DE_CIMA := Vector3(0.5, 0.85, 1.0)
const PEDRA := Color("#a3a5ab")
const PAPEL := Color("#ecd9ac")

func _ready() -> void:
	_montar()
	for bicho: String in ["morcego"]:  # os dos bichos de pele inteira ficaram os de antes, da cabeça de peças
		await _gravar("ui_" + bicho, Modelos.partes(bicho)["cabeca"]["malha"], Vector3(0.55, 0.22, 1.0))
	await _gravar("ui_aranha", _so("aranha", ["cabeca", "palpebra_e", "palpebra_d", "presa_e", "presa_d", "palpo_e", "palpo_d"]), Vector3(0.45, 0.22, 1.0))
	await _gravar("ui_sapo", _so("sapo", ["cabeca", "queixo", "papo", "lirio", "palpebra_e", "palpebra_d"]), Vector3(0.45, 0.25, 1.0))
	await _gravar("ui_ruina", Modelos.malha("coluna_quebrada"), DE_LADO)
	await _gravar("ui_farol", _farol(), DE_LADO)
	await _gravar("ui_ilha", _anel(), DE_CIMA)
	await _gravar("ui_canion", _canion(), DE_LADO)
	await _gravar("ui_outono", _outono(), Vector3(0.6, 0.28, 1.0))
	await _gravar("ui_serra", _serra(), DE_LADO)
	await _gravar("ui_mapa", _mapa(), Vector3(0.0, 0.0, 1.0))
	await _gravar("ui_aparo", _aparo(), Vector3(0.0, 0.0, 1.0))
	await _gravar("ui_cintura", _cintura(), Vector3(0.0, 0.1, 1.0))
	await _gravar("ui_mina", Modelos.malha("torre_da_mina"), DE_LADO)
	await _gravar("ui_porta", Ferragem.porta(Planta.Liga.MESTRA), Vector3(0.25, 0.1, 1.0))
	await _gravar("ui_arvore", Copa.arvore(true), DE_LADO)
	await _gravar("ui_rainha", _pele("aranha_rainha"), Vector3(0.55, 0.42, 1.0))
	await _gravar("ui_fechos", Ferragem.de_fechos(3), Vector3(0.25, 0.1, 1.0))
	await _gravar("ui_gelada", Modelos.malha("boca_da_geleira"), Vector3(0.45, 0.3, 1.0))
	await _gravar("ui_dragao", _dragao(), Vector3(0.85, 0.2, 1.0))
	await _gravar("ui_slime", _sem("slime", ["flor", "cogumelo", "sobr_e", "sobr_d"]), Vector3(0.35, 0.28, 1.0))
	await _gravar("ui_slime_rei", _sem("slime_rei", ["sobr_e", "sobr_d"]), Vector3(0.35, 0.28, 1.0))
	await _gravar("ui_raposa", _so("raposa", ["cabeca", "mandibula", "olhos", "orelha_e", "orelha_d", "nuca"]), Vector3(0.75, 0.25, 1.0))
	await _gravar("ui_cabra", _so("cabra", ["cabeca", "mandibula", "olhos", "orelha_e", "orelha_d", "nuca"]), Vector3(0.75, 0.25, 1.0))
	await _gravar("ui_cavaleiro", _so("cavaleiro", ["cabeca", "mandibula", "olhos", "testa", "barba_1", "barba_2", "pluma_1", "pluma_2", "pescoco"]), Vector3(0.55, 0.15, 1.0))
	await _gravar("ui_mimico", _sem("mimico", ["olho_e", "olho_d"]), Vector3(0.45, 0.35, 1.0))
	await _gravar("ui_ravina", _ravina(), Vector3(0.35, 0.85, 1.0))
	await _gravar("ui_geodo", _geodo(), Vector3(0.3, 0.35, 1.0))
	print("Ícones da árvore gravados")
	get_tree().quit()

# Um pedaço de chão com o rasgo no meio, e a ponte por cima.
func _ravina() -> ArrayMesh:
	var m := Molde.new()
	var grama := Color("#6f9e4c")
	for lado: float in [-1.0, 1.0]:
		for k in 5:
			var x := (k - 2) * 0.34
			var entra: float = [0.10, 0.02, 0.07, 0.0, 0.09][k] * lado
			m.caixa(Vector3(x, 0.40, lado * 0.52 + entra), Vector3(0.34, 0.14, 0.52), grama)
			m.caixa(Vector3(x, 0.26, lado * 0.52 + entra), Vector3(0.34, 0.14, 0.52), Color("#7a5232"))
			m.caixa(Vector3(x, -0.20, lado * 0.55 + entra * 1.4), Vector3(0.34, 0.78, 0.46), PEDRA.darkened(0.06 * (k % 2)))
	m.caixa(Vector3(0, -0.56, 0), Vector3(1.7, 0.08, 1.0), Color("#4c7a38"))
	m.caixa(Vector3(0.34, 0.36, 0), Vector3(0.24, 0.12, 0.66), PEDRA)
	return m.malha()

# Meia pedra redonda, partida, com o cristal dentro.
func _geodo() -> ArrayMesh:
	var m := Molde.new()
	Torno.roda(m, [[0.0, -0.62], [0.42, -0.50], [0.62, -0.16], [0.60, 0.16], [0.46, 0.34], [0.34, 0.30], [0.36, 0.0], [0.24, -0.26], [0.0, -0.34]], 9, [PEDRA.darkened(0.12), PEDRA, PEDRA, PEDRA.lightened(0.05), Color("#e8e2f4"), Color("#8a63e0"), Color("#6a48c8"), Color("#5636ac")], Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), 0.05)
	for k in 9:
		var a := k * 2.4
		var r := 0.05 + 0.03 * k
		var pe := Basis(Vector3.RIGHT, 0.5) * Vector3(cos(a) * r, -0.30, sin(a) * r)
		var pra := (Basis(Vector3.RIGHT, 0.5) * Vector3(-cos(a) * 0.12 + cos(a) * r, 1.0, -sin(a) * 0.12 + sin(a) * r)).normalized()
		var alto := 0.62 - 0.028 * k
		Torno.tubo(m, PackedVector3Array([pe, pe + pra * alto * 0.7, pe + pra * alto]), [0.075, 0.085, 0.0], 5, [Color("#8a63e0").lerp(Color("#c9b4ff"), k % 3 * 0.4), Color("#d9c9ff")])
	return m.malha()

# Um bicho de pele inteira, parado, com o material dos outros.
func _pele(nome: String) -> ArrayMesh:
	var pai := Node3D.new()
	var tudo := Esqueleto.new(nome, pai).pele.mesh.surface_get_arrays(0)
	tudo[Mesh.ARRAY_CUSTOM0] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tudo)
	m.surface_set_material(0, Malha.material())
	pai.free()
	return m

# E só as destes: a cabeça de quem tem corpo comprido.
func _so(nome: String, ossos: Array) -> ArrayMesh:
	return _sem(nome, Esqueleto._pronto(nome)["nomes"].filter(func(o: String) -> bool: return not o in ossos))

# O mesmo, sem as faces destes ossos: o enfeite que ele não está usando.
func _sem(nome: String, ossos: Array) -> ArrayMesh:
	var nomes: Array = Esqueleto._pronto(nome)["nomes"]
	var a: Array = Esqueleto._pronto(nome)["malha"].surface_get_arrays(0)
	var de: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var faces := PackedInt32Array()
	var todas: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, todas.size(), 3):
		if not nomes[floori(de[todas[t] * 4])] in ossos:
			faces.append_array(todas.slice(t, t + 3))
	a[Mesh.ARRAY_INDEX] = faces
	a[Mesh.ARRAY_CUSTOM0] = null
	a[Mesh.ARRAY_TEX_UV] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, Malha.material())
	return m

# Um tronco de cone de `lados` faces.
func _cone(m: Malha, onde: Vector3, baixo: float, cima: float, alto: float, cor: Color, lados := 9, topo := true) -> void:
	for k in lados:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / lados)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (k + 1) / lados)
		var p: Array[Vector3] = [onde + a * baixo, onde + b * baixo, onde + a * cima + Vector3.UP * alto, onde + b * cima + Vector3.UP * alto]
		m.triangulo(p[0], p[2], p[1], cor)
		m.triangulo(p[1], p[2], p[3], cor)
		if topo and cima > 0.0:
			m.triangulo(p[2], onde + Vector3.UP * alto, p[3], cor)

# A cabeça dele, tirada da pele inteira: as faces que são dos ossos dela.
func _dragao() -> ArrayMesh:
	var pele := Esqueleto._pronto("dragao")
	var da_cabeca := range(pele["nomes"].size()).filter(func(k: int) -> bool: return ["cabeca", "mandibula", "olho", "palpebra", "orelha"].any((pele["nomes"][k] as String).begins_with))
	var a: Array = pele["malha"].surface_get_arrays(0)
	var de: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var faces := PackedInt32Array()
	var todas: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, todas.size(), 3):
		if range(3).all(func(k: int) -> bool: return floori(de[todas[t + k] * 4]) in da_cabeca):
			faces.append_array(todas.slice(t, t + 3))
	a[Mesh.ARRAY_INDEX] = faces
	a[Mesh.ARRAY_CUSTOM0] = null
	a[Mesh.ARRAY_TEX_UV] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, Malha.material())
	return m

func _farol() -> ArrayMesh:
	var m := Malha.new()
	_cone(m, Vector3.ZERO, 1.25, 0.95, 0.35, PEDRA.darkened(0.25))
	for k in 5:
		var r := 0.62 - k * 0.055
		_cone(m, Vector3(0, 0.35 + k * 0.48, 0), r, r - 0.055, 0.48, Color("#e2574a") if k % 2 == 0 else Color("#f3ece0"), 10)
	_cone(m, Vector3(0, 2.75, 0), 0.52, 0.52, 0.1, Color("#5b4632"), 10)
	_cone(m, Vector3(0, 2.85, 0), 0.3, 0.3, 0.42, Color("#ffe07a"), 8)
	_cone(m, Vector3(0, 3.27, 0), 0.46, 0.0, 0.42, Color("#c9433a"), 10)
	return m.fechar()

# A Ilha Partida: um anel de pedra aberto de um lado, com a água dentro.
func _anel() -> ArrayMesh:
	var m := Malha.new()
	_cone(m, Vector3(0, -0.12, 0), 1.55, 1.55, 0.1, Color("#3f93bd"), 20)
	for k in 13:
		var a := deg_to_rad(125.0 + k * 24.0)
		var onde := Vector3(cos(a), 0, sin(a)) * 1.02
		var alto: float = [0.5, 0.75, 1.05, 0.8, 0.6, 0.7, 0.95, 1.2, 0.9, 0.65, 0.8, 0.6, 0.45][k]
		_cone(m, onde, 0.36, 0.16, alto, PEDRA if k % 2 == 0 else PEDRA.darkened(0.12), 6)
		_cone(m, onde, 0.42, 0.34, 0.14, Color("#e3cf94"), 7)
	for k in 2:
		_cone(m, Vector3(-0.1, 0.0 + k * 0.26, -0.98 + 0.02 * k) + Vector3(0, 0.95, 0), 0.24 - k * 0.06, 0.0, 0.42, Color("#4f9a4a"), 7)
	return m.fechar()

# A ilha do cânion: duas mesas em faixas, com a ponte de corda por cima da água.
func _canion() -> ArrayMesh:
	var m := Malha.new()
	_cone(m, Vector3(0, -0.12, 0), 1.75, 1.75, 0.1, Color("#3f93bd"), 20)
	for mesa: Array in [[Vector3(-0.92, 0, -0.1), 0.74, 1.75], [Vector3(0.95, 0, 0.0), 0.66, 1.45]]:
		_cone(m, mesa[0], mesa[1] + 0.16, mesa[1] + 0.10, 0.10, Color("#ecca98"), 9)
		var y := 0.08
		for k in 6:
			var alto: float = mesa[2] * [0.20, 0.12, 0.24, 0.08, 0.18, 0.18][k]
			_cone(m, mesa[0] + Vector3.UP * y, mesa[1] * (1.0 - 0.02 * k), mesa[1] * (0.985 - 0.02 * k), alto, [Canion.TERRACOTA, Canion.VINHO, Canion.LARANJA, Canion.CREME, Canion.TERRACOTA, Canion.LARANJA][k], 9)
			y += alto
	for k in 7:  # as tábuas
		var t := (k + 0.5) / 7.0
		_cone(m, Vector3(lerpf(-0.30, 0.40, t), 1.42 - 0.85 * t * (1.0 - t), 0.12), 0.09, 0.09, 0.06, Color("#d8b27a"), 4)
	return m.fechar()

# O bosque de outono: o cogumelo gigante entre uma copa dourada e uma de bordo.
func _outono() -> ArrayMesh:
	var m := Malha.new()
	_cone(m, Vector3(0, -0.9, 0), 9.5, 8.6, 0.9, Color("#a8913f"), 16)
	m.somar(CogumeloGigante.molde(), Transform3D(Basis().scaled(Vector3(1.0, 0.86, 1.0)), Vector3.ZERO))
	var tudo := m.fechar()
	for a: Array in [["arvore_outono", Vector3(-6.4, 0, 3.6), 1.5], ["bordo", Vector3(5.6, 0, 4.4), 1.45], ["arvore_outono_2", Vector3(6.6, 0, -2.6), 1.45]]:
		var arr: Array = Modelos.malha(a[0]).surface_get_arrays(0)
		arr[Mesh.ARRAY_VERTEX] = Transform3D(Basis().scaled(Vector3.ONE * a[2]), a[1]) * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		tudo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		tudo.surface_set_material(tudo.get_surface_count() - 1, Malha.material())
	return tudo

func _serra() -> ArrayMesh:
	var m := Malha.new()
	_cone(m, Vector3(0, -0.14, 0), 1.9, 1.7, 0.2, Color("#6fae4d"), 14)
	for d: Array in [[Vector3(-0.1, 0, -0.25), 1.05, 2.0], [Vector3(0.85, 0, 0.1), 0.72, 1.25], [Vector3(-0.95, 0, 0.2), 0.68, 1.1]]:
		_cone(m, d[0], d[1], d[1] * 0.38, d[2] * 0.62, PEDRA.darkened(0.12), 7, false)
		_cone(m, d[0] + Vector3.UP * d[2] * 0.62, d[1] * 0.38, 0.0, d[2] * 0.38, Color("#f2f7fb"), 7)
	for x: Vector3 in [Vector3(0.25, 0.05, 1.15), Vector3(-0.45, 0.05, 1.2), Vector3(1.2, 0.05, 0.85)]:
		_cone(m, x, 0.24, 0.0, 0.62, Color("#3c8a4b"), 7)
	return m.fechar()

func _placa(m: Malha, pontos: Array, z: float, cor: Color) -> void:
	for k in range(1, pontos.size() - 1):
		m.triangulo(Vector3(pontos[0].x, pontos[0].y, z), Vector3(pontos[k + 1].x, pontos[k + 1].y, z), Vector3(pontos[k].x, pontos[k].y, z), cor)

func _mapa() -> ArrayMesh:
	var m := Malha.new()
	for k in 3:  # três dobras
		var x := -1.5 + k
		var sobe := 0.18 if k % 2 == 0 else -0.18
		_placa(m, [Vector2(x, -1.05 - sobe / 2), Vector2(x + 1, -1.05 + sobe / 2), Vector2(x + 1, 1.05 + sobe / 2), Vector2(x, 1.05 - sobe / 2)], 0.0, PAPEL if k % 2 == 0 else PAPEL.darkened(0.16))
	_placa(m, [Vector2(-1.1, -0.45), Vector2(-0.35, -0.7), Vector2(0.1, -0.3), Vector2(-0.2, 0.25), Vector2(-0.95, 0.2)], 0.02, Color("#7fb556"))
	_placa(m, [Vector2(0.55, 0.35), Vector2(1.1, 0.2), Vector2(1.15, 0.65), Vector2(0.7, 0.75)], 0.02, Color("#7fb556"))
	for par: Array in [[0.42, Color("#4a2016")], [0.32, Color("#ff5a4f")]]:
		var r: float = par[0]
		_placa(m, [Vector2(0.35, -0.1 - r), Vector2(0.35 + r, -0.1), Vector2(0.35, -0.1 + r), Vector2(0.35 - r, -0.1)], 0.04 + (0.42 - r), par[1])
	return m.fechar()

# O escudo com o clarão do aparo na frente.
func _aparo() -> ArrayMesh:
	var m := Malha.new()
	_placa(m, [Vector2(-1.0, 0.95), Vector2(-1.0, -0.15), Vector2(-0.6, -0.85), Vector2(0.0, -1.25), Vector2(0.6, -0.85), Vector2(1.0, -0.15), Vector2(1.0, 0.95), Vector2(0.0, 1.2)], 0.0, Color("#6e4a2b"))
	_placa(m, [Vector2(-0.8, 0.8), Vector2(-0.8, -0.1), Vector2(-0.48, -0.7), Vector2(0.0, -1.0), Vector2(0.48, -0.7), Vector2(0.8, -0.1), Vector2(0.8, 0.8), Vector2(0.0, 1.0)], 0.02, Color("#a87443"))
	for par: Array in [[1.25, 0.42, Color("#ff9d2e")], [0.95, 0.3, Color("#ffe78a")], [0.42, 0.2, Color("#ffffff")]]:
		for k in 8:
			var a := TAU * k / 8.0
			var ponta: Vector2 = Vector2.from_angle(a) * float(par[0]) * (1.0 if k % 2 == 0 else 0.62)
			_placa(m, [Vector2.ZERO, Vector2.from_angle(a - 0.38) * par[1], ponta, Vector2.from_angle(a + 0.38) * par[1]], 0.1 + (1.3 - par[0]), par[2])
	return m.fechar()

# O lampião pendurado no cinto.
func _cintura() -> ArrayMesh:
	var m := Malha.new()
	_placa(m, [Vector2(-0.34, 0.44), Vector2(0.34, 0.44), Vector2(0.34, 0.62), Vector2(-0.34, 0.62)], 0.0, Color("#4a3324"))
	_placa(m, [Vector2(-0.34, 0.585), Vector2(0.34, 0.585), Vector2(0.34, 0.605), Vector2(-0.34, 0.605)], 0.01, Color("#7a5a3c"))
	_placa(m, [Vector2(-0.27, 0.41), Vector2(-0.08, 0.41), Vector2(-0.08, 0.65), Vector2(-0.27, 0.65)], 0.02, Color("#e0b04c"))
	_placa(m, [Vector2(-0.225, 0.46), Vector2(-0.125, 0.46), Vector2(-0.125, 0.6), Vector2(-0.225, 0.6)], 0.03, Color("#4a3324"))
	_placa(m, [Vector2(0.095, 0.4), Vector2(0.165, 0.4), Vector2(0.165, 0.66), Vector2(0.095, 0.66)], 0.03, Color("#8b5f3a"))
	var pronta := m.fechar()
	var lampiao := Modelos.item(&"lampiao")
	for s in lampiao.get_surface_count():
		var arr := lampiao.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] += Vector3(0.13, -0.06, 0.18)
		arr[Mesh.ARRAY_VERTEX] = v
		pronta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		pronta.surface_set_material(pronta.get_surface_count() - 1, lampiao.surface_get_material(s))
	return pronta
