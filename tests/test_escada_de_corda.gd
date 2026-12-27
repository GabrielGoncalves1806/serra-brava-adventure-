extends RefCounted
# A escada de corda (tarefa T2): prende na beirada, desenrola até o chão, não barra ninguém, e nela se sobe e desce só andando, nos quatro jeitos, porque só olha pra que lado se anda.

var _mundo: Mundo
var _obras: Construcao

func _deu(certo: Array) -> bool:
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)

# Um platô de rocha até o y 20, com um poço de 5 x 5 e 12 de fundo em x 100 a 104, z 100 a 104. O chão do poço é o y 9.
func _montar() -> void:
	_mundo = Mundo.new()
	var blocos := PackedByteArray()
	blocos.resize(Mundo.AREA * 21)
	blocos.fill(Mundo.Bloco.PEDRA)
	blocos.resize(Mundo.CASA)
	_mundo.iniciar(blocos)
	for x in range(100, 105):
		for z in range(100, 105):
			for y in range(9, 21):
				_mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AR)
	_obras = Construcao.new()
	_obras.montar(_mundo)

func _largar() -> void:
	_obras.free()
	_mundo.free()

# Mirando no chão da beirada em x = 99, de costas pra parede.
func _por() -> EscadaDeCorda:
	var onde := _obras.encaixe(&"escada_corda", Vector3i(99, 21, 102), 0, Vector3(95.5, 21, 102.5), Vector3i.UP)
	if _obras.pode_colocar(&"escada_corda", onde["p"], onde["dir"]) != "":
		return null
	_obras.colocar(&"escada_corda", onde["p"], onde["dir"])
	return _obras.em(onde["p"]) as EscadaDeCorda

func _corpo(onde: Vector3, sabe := true) -> CorpoVoxel:
	var c := CorpoVoxel.new()
	c.mundo = _mundo
	c.escala = sabe
	c.position = onde
	return c

func _andar(c: CorpoVoxel, pra: Vector3, s: float, pula := false) -> void:
	for k in int(s * 60.0):
		if pula:
			c.pular()
		c.mover(pra, 1.0 / 60.0)

func test_prende_na_beirada_e_vai_ate_o_chao() -> bool:
	_montar()
	var e := _por()
	var certo := [e != null]
	if e != null:
		certo.append_array([e.celula == Vector3i(100, 20, 102), e.parede() == Vector3i.LEFT, e.comprida == 12, _obras.em(Vector3i(100, 9, 102)) == e, not _mundo.barra(Vector3i(100, 12, 102))])
		_mundo.definir_bloco(Vector3i(100, 8, 102), Mundo.Bloco.AR)   # cavou embaixo dela
		certo.append(e.comprida == 13)
		_mundo.definir_bloco(Vector3i(100, 8, 102), Mundo.Bloco.PEDRA)
		certo.append(e.comprida == 12)
		# volta do save, e cai quando some a pedra que segura
		var salvo: Dictionary = JSON.parse_string(JSON.stringify(_obras.salvar()))
		_obras.carregar(salvo)
		e = _obras.em(Vector3i(100, 20, 102)) as EscadaDeCorda
		certo.append(e != null and e.comprida == 12 and e.parede() == Vector3i.LEFT)
	# no meio do chão não tem onde prender, nem num degrau só
	var chato := _obras.encaixe(&"escada_corda", Vector3i(60, 21, 60), 0, Vector3(58, 21, 60), Vector3i.UP)
	certo.append(_obras.pode_colocar(&"escada_corda", chato["p"], chato["dir"]) != "")
	_mundo.definir_bloco(Vector3i(70, 20, 70), Mundo.Bloco.AR)
	var raso := _obras.encaixe(&"escada_corda", Vector3i(69, 21, 70), 0, Vector3(66, 21, 70), Vector3i.UP)
	certo.append(_obras.pode_colocar(&"escada_corda", raso["p"], raso["dir"]) != "")
	_largar()
	return _deu(certo)

# Do chão do poço, andando pra parede, até ficar em pé lá em cima; e de volta, saindo pela beirada.
func test_sobe_e_desce_andando() -> bool:
	_montar()
	_por()
	var c := _corpo(Vector3(102.5, 9, 102.5))
	var pra := Vector3.LEFT * 4.2
	_andar(c, pra, 6.0)
	var certo := [c.position.y >= 21.0, c.position.x < 99.9]
	_andar(c, Vector3.ZERO, 0.5)
	certo.append(is_equal_approx(c.position.y, 21.0))
	c.position = Vector3(98.5, 21, 102.5)
	var mais_depressa := 0.0
	for k in 300:
		var antes := c.position.y
		c.mover(Vector3.RIGHT * 4.2, 1.0 / 60.0)
		mais_depressa = maxf(mais_depressa, antes - c.position.y)
	certo.append_array([is_equal_approx(c.position.y, 9.0), mais_depressa < 0.2])   # desceu por ela, e não caindo
	c.free()
	_largar()
	return _deu(certo)

# Embaixo da beirada a parede recua: andando pra ela, não se atravessa a escada.
func test_sobe_onde_a_parede_recua() -> bool:
	_montar()
	for x in range(94, 100):
		for z in range(100, 105):
			for y in range(9, 18):
				_mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.AR)
	var e := _por()
	var c := _corpo(Vector3(100.5, 9, 102.5))
	_andar(c, Vector3.LEFT * 4.2, 6.0)
	var certo := [e != null, c.position.y >= 21.0, c.position.x < 99.9]
	c.free()
	_largar()
	return _deu(certo)

func test_parado_fica_de_lado_sai_e_pular_sobe() -> bool:
	_montar()
	_por()
	var c := _corpo(Vector3(100.5, 9, 102.5))
	_andar(c, Vector3.LEFT * 4.2, 1.5)
	var y := c.position.y
	_andar(c, Vector3.ZERO, 1.0)
	var certo := [y > 12.0, absf(c.position.y - y) < 0.01]
	_andar(c, Vector3.ZERO, 0.5, true)
	certo.append(c.position.y > y + 1.0)
	_andar(c, Vector3.FORWARD * 4.2, 1.5)
	certo.append(is_equal_approx(c.position.y, 9.0))
	# quem passa andando pelo pé dela não é agarrado, e bicho não sobe
	c.position = Vector3(100.5, 9, 104.5)
	_andar(c, Vector3.FORWARD * 4.2, 0.9)
	certo.append_array([is_equal_approx(c.position.y, 9.0), c.position.z < 101.5])
	var bicho := _corpo(Vector3(100.5, 9, 102.5), false)
	_andar(bicho, Vector3.LEFT * 4.2, 2.0)
	certo.append(is_equal_approx(bicho.position.y, 9.0))
	bicho.free()
	c.free()
	_largar()
	return _deu(certo)
