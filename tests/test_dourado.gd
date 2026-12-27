extends RefCounted
# O bicho dourado (tarefa J6): um em cada quarenta, só a cor muda, e o raro sai na certa.

const MEIO := Vector3(20.5, 34, 20.5)
var fauna: Fauna

func _montar() -> void:
	var m := Mundo.new()
	for x in 40:
		for z in 40:
			m.blocos[Mundo.indice(Vector3i(x, 33, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	fauna = Fauna.new()
	fauna.sorte.seed = 5
	fauna.montar(m)

func _limpar() -> void:
	fauna.free()
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _certo(nome: String, valor: bool, veio: Variant = "") -> bool:
	if not valor:
		print(nome, ": ", veio)
	return valor

func _peles(a: Animal) -> Array:
	return a._modelo.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.mesh is ArrayMesh)

func test_um_em_cada_quarenta() -> bool:
	_montar()
	var bichos: Array[Animal] = [fauna.criar("coelho", MEIO)]
	var n := 0
	for i in 8000:
		fauna.talvez_dourado(bichos[0])
		if bichos[0].dourado != null:
			n += 1
			bichos[0].dourado.free()
			bichos[0].dourado = null
	_limpar()
	return _certo("dourados em 8000", absi(n - 200) <= 56, n)  # quatro desvios

func test_todos_ficam_dourados_e_so_na_cor() -> bool:
	_montar()
	var certo := true
	for e: String in Animal.ESPECIES:
		if Raros.de(e).is_empty() or Animal.linha(e).has("chefe"):
			continue
		var comum := fauna.criar(e, MEIO)
		var ouro := fauna.criar(e, MEIO + Vector3(3, 0, 0))
		var antes := _peles(ouro).map(func(m: MeshInstance3D) -> Mesh: return m.mesh)
		if ouro is Golem:
			(ouro as Golem).sono = Golem.Sono.DE_PE
			(comum as Golem).sono = Golem.Sono.DE_PE
		if ouro is Mimico:
			(ouro as Mimico).fechado = false
			(comum as Mimico).fechado = false
		ouro.dourar()
		var depois := _peles(ouro)
		var trocou := 0
		for i in depois.size():
			var a: ArrayMesh = antes[i]
			var b: ArrayMesh = depois[i].mesh
			trocou += int(a != b)
			certo = _certo(e + " mudou de forma", a.get_aabb().is_equal_approx(b.get_aabb()) and a.get_surface_count() == b.get_surface_count()) and certo
			for s in a.get_surface_count():  # a pele inteira leva os ossos em CUSTOM0
				certo = _certo(e + " perdeu os ossos", (a.surface_get_arrays(s)[Mesh.ARRAY_CUSTOM0] == null) == (b.surface_get_arrays(s)[Mesh.ARRAY_CUSTOM0] == null)) and certo
		certo = _certo(e + " não trocou a cor", trocou == depois.size() and trocou > 0, [trocou, depois.size()]) and certo
		certo = _certo(e + " pintou o vizinho", _peles(comum).all(func(m: MeshInstance3D) -> bool: return m.mesh in antes)) and certo
		certo = _certo(e + " vida", ouro.vida == comum.vida and ouro.caixa().size == comum.caixa().size) and certo
	_limpar()
	return certo

func test_solta_o_raro_na_certa_e_chefe_nao_doura() -> bool:
	_montar()
	var certo := true
	for e: String in ["coelho", "goblin", "aranha"]:
		for i in 20:
			for d in Jogo.drops.lista():
				d.free()
			var a := fauna.criar(e, MEIO)
			a.dourar()
			a.apanhar(999.0, MEIO + Vector3.BACK)
			a.free()
			certo = certo and Jogo.drops.lista().any(func(d: Drop) -> bool: return d.raridade != "")
	certo = _certo("o raro na certa", certo)
	var ogro := fauna.criar("ogro", MEIO)
	ogro.dourar()
	certo = _certo("ogro", ogro.dourado == null) and certo
	_limpar()
	return certo

# O golem que finge de pedra não pode se entregar: só doura de pé.
func test_golem_fingindo_nao_brilha() -> bool:
	_montar()
	var g: Golem = fauna.criar("golem", MEIO)
	g.fingir(Mundo.Bloco.COBRE, 0.0)
	var antes := _peles(g).map(func(m: MeshInstance3D) -> Mesh: return m.mesh)
	g.dourar()
	var certo := _certo("de pedra", g.disfarcado() and not g.dourado.visible and _peles(g).map(func(m: MeshInstance3D) -> Mesh: return m.mesh) == antes)
	g.sono = Golem.Sono.DE_PE
	g.dourado._process(0.1)
	certo = _certo("de pé", g.dourado.visible and _peles(g)[0].mesh != antes[0]) and certo
	_limpar()
	return certo
