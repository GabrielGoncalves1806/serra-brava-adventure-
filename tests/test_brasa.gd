extends RefCounted
# A presa do dragão (tarefa L139): esquenta a cada golpe que pega, em brasa machuca mais e clareia, e esfria em quem para. Casca de chefe não esquenta.

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const PRESA := &"presa_em_brasa"
const DT := 1.0 / 60.0

var t := Dungeon.new()

func _certo(lista: Array, extra: Variant = "") -> bool:
	if lista.has(false):
		print("   ", lista, " ", extra)
	return not lista.has(false)

func _abrir(arma := PRESA) -> Animal:
	t.montar(5, 0, {}, "mina")
	t.j.inventario.slots[0] = {"id": arma, "n": 1}
	t.j.inventario.slots[1] = {"id": &"espada_ferro", "n": 1}
	t.j.selecionar(0)
	var a: Animal = Jogo.fauna.criar("ogro", t.j.corpo.position + Vector3(1.7, 0, 0))
	a.vida = 9999.0
	return a

# Um golpe que pega: quanto tirou.
func _bate(a: Animal, arma := PRESA) -> float:
	t.j.golpe.comecar(arma, a)
	var antes := a.vida
	t.j.acoes.golpear({"bloco": Vector3i(a.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, t.j)
	return antes - a.vida

func _passa(s: float) -> void:
	for k in roundi(s / DT):
		t.j.brasa.passar(DT)

func test_quatro_golpes_e_ela_fica_em_brasa() -> bool:
	var a := _abrir()
	var tirou := []
	for k in 6:
		tirou.append(_bate(a))
		_passa(0.6)
	var item := Dados.item(PRESA)
	var certo := [tirou.slice(0, 4).all(func(x: float) -> bool: return is_equal_approx(x, item["dano"])), tirou.slice(4).all(func(x: float) -> bool: return is_equal_approx(x, item["dano"] * item["esquenta"]))]
	certo.append(t.j.brasa.viva and t.j.alumia())
	_passa(Brasa.ESPERA_S + 0.2)  # ainda dá tempo de achar outro
	certo.append(t.j.brasa.viva)
	_passa(1.0 / Brasa.ESFRIA)
	certo.append(not t.j.brasa.viva and not t.j.alumia() and is_equal_approx(_bate(a), item["dano"]))
	t.limpar()
	return _certo(certo, tirou)

func test_um_golpe_em_tres_esquenta_uma_vez() -> bool:
	var a := _abrir()
	t.j.golpe.comecar(PRESA, a)
	for k in 3:
		t.j.acoes.golpear({"bloco": Vector3i(a.corpo.position.floor()), "normal": Vector3i.ZERO, "objeto": null, "bicho": a}, t.j)
	var certo := [is_equal_approx(t.j.brasa.calor, Brasa.POR_GOLPE)]
	t.limpar()
	return _certo(certo)

func test_so_ela_esquenta_e_trocar_de_arma_esfria() -> bool:
	var a := _abrir()
	t.j.selecionar(1)
	for k in 5:
		_bate(a, &"espada_ferro")
	var certo := [t.j.brasa.calor == 0.0]
	t.j.selecionar(0)
	for k in 5:
		_bate(a)
	certo.append(t.j.brasa.viva and is_equal_approx(t.j.brasa.quanto(&"espada_ferro"), 1.0))
	t.j.selecionar(1)
	_passa(DT)
	certo.append(not t.j.brasa.viva and t.j.brasa.calor == 0.0)
	t.limpar()
	return _certo(certo)

# No chefe de ponto fechado nada entra, e nada esquenta.
func test_casca_nao_esquenta() -> bool:
	_abrir()
	var tirou := _bate(Jogo.fauna.criar("chefe_mina", t.j.corpo.position + Vector3(-1.7, 0, 0)))
	var certo := [tirou == 0.0, t.j.brasa.calor == 0.0]
	t.limpar()
	return _certo(certo, tirou)

# Em brasa o desenho muda na mão, e volta. A luz sai dela se não há outra.
func test_se_ve_na_mao() -> bool:
	var a := _abrir()
	t.j.boneco.equipar(PRESA)
	var no := t.j.boneco.ferramenta
	var fria := no.mesh
	for k in 4:
		_bate(a)
	t.j.brasa.pintar(no)
	var certo := [fria == Modelos.item(PRESA), no.mesh == Modelos.malha("presa_quente")]
	var fogo := Fogo.da_tocha()
	t.j.lampiao.alumiar(fogo, Vector3.ZERO, 0.0)
	certo.append(fogo.visible)
	_passa(9.0)
	t.j.brasa.pintar(no)
	t.j.lampiao.alumiar(fogo, Vector3.ZERO, 0.0)
	certo.append_array([no.mesh == fria, not fogo.visible])
	fogo.free()
	t.limpar()
	return _certo(certo)

# Mais forte que a de ferro pra quem não para, e mais fraca pra quem bate e sai.
func test_vale_pra_quem_nao_para() -> bool:
	var ela := Dados.item(PRESA)
	var ferro := Acoes.dano_em_bicho(&"espada_ferro") * Golpe.por_segundo(&"espada_ferro")
	var fria := Acoes.dano_em_bicho(PRESA) * Golpe.por_segundo(PRESA)
	return _certo([fria < ferro, fria * ela["esquenta"] > ferro * 1.2, fria * ela["esquenta"] < ferro * 1.6], [fria, ferro])
