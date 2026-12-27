extends RefCounted
# Parado, a mão da arma fica do lado do corpo, e nada do que ele fez antes deixa o braço torcido.

const DT := 1 / 60.0
const LADO := -0.27   # daqui pra fora: a coxa vai até 0,2 e a barra do casaco até 0,25

func _novo(arma: StringName, segunda: StringName = &"") -> Boneco:
	var b := Boneco.new()
	b.montar()
	b.equipar(arma, segunda)
	return b

func _parar(b: Boneco) -> void:
	for i in 90:
		b.animar(DT, false, false, 0.0)

func _no_corpo(b: Boneco, no: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while no != b:
		t = no.transform * t
		no = no.get_parent()
	return t

func _torto(b: Boneco) -> float:
	var maior := 0.0
	for no: Node3D in b.bracos + b.pernas:
		maior = maxf(maior, absf(no.rotation.y))
	return maior

func _armas() -> Array:
	return Dados.itens.keys().filter(func(id: StringName) -> bool: return Dados.item(id).get("tool", "") not in ["", "shield", "armor"])

func test_todo_golpe_devolve_o_braco() -> bool:
	for jeito: Golpe.Jeito in Golpe.Jeito.values():
		var b := _novo(&"espada_bronze", &"escudo_madeira")
		b.luta = Golpe.new(null)
		b.luta.jeito = jeito
		b.luta.numero = 1
		for i in 26:
			b.luta.p = i / 26.0
			b.animar(DT, false, false, 0.0)
		b.luta.p = 1.0
		_parar(b)
		var certo := _torto(b) < 0.02 and _no_corpo(b, b.mao).origin.x < LADO
		b.free()
		if not certo:
			return false
	return true

func test_o_escudo_e_a_cambalhota_devolvem_o_braco() -> bool:
	var b := _novo(&"espada_bronze", &"escudo_madeira")
	b.defesa.sobe = 1.0
	for i in 20:
		b.animar(DT, false, false, 0.0)
	b.defesa.sobe = 0.0
	_parar(b)
	var solto := _torto(b) < 0.02
	b.rola = Rolamento.new(null)
	b.rola.numero = 1
	_parar(b)
	var certo := solto and _torto(b) < 0.02 and _no_corpo(b, b.mao).origin.x < LADO
	b.free()
	return certo

func test_parado_a_arma_descansa_do_lado() -> bool:
	for id: StringName in _armas():
		var b := _novo(id)
		_parar(b)
		var caixa := b.ferramenta.mesh.get_aabb()
		var t := _no_corpo(b, b.ferramenta)
		var baixo := INF
		for k in 8:
			baixo = minf(baixo, (t * caixa.get_endpoint(k)).y)
		var pe := t * Vector3.ZERO
		var ponta := t * Vector3(0, caixa.end.y, 0)
		var mao := _no_corpo(b, b.mao).origin
		b.free()
		var de_pe: bool = Dados.item(id)["tool"] in ["spear", "rod"]
		if mao.x > LADO or mao.y > 0.95 or absf(mao.z) > 0.25:
			print("  mão fora do lugar: ", id, " ", mao)
			return false
		if baixo < 0.02 or ponta.x > pe.x or (ponta.y > pe.y) != de_pe:
			print("  arma fora do lugar: ", id, " pé ", pe, " ponta ", ponta, " mais baixo ", baixo)
			return false
	return true

func test_a_tocha_continua_em_pe() -> bool:
	var b := _novo(&"tocha")
	_parar(b)
	var certo := (_no_corpo(b, b.ferramenta).basis * Vector3.UP).y > 0.6
	b.free()
	return certo
