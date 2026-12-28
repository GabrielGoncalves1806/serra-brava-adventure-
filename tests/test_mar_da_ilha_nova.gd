extends RefCounted
# O mar não some quando a ilha aparece (tarefa J27): em todo pedaço de mar perto de quem joga, ou tem a placa lisa ou tem a água própria, nunca nenhuma nem as duas.

const SEMENTE := 12345
const FORA := Vector2i(272, 96)  # uma terra de mentira no mar, do lado de casa: 10 x 10 pedaços, com terra só no meio
const DELA := 160

func _terra() -> Trecho:
	var t := Trecho.new(FORA, Vector2i(DELA, DELA))
	t.blocos.resize(t.area() * Mundo.TAM.y)
	t.topo.resize(t.area())
	t.bioma.resize(t.area())
	for x in DELA:
		for z in DELA:
			var i := x + z * DELA
			var seco := x >= 70 and x < 90 and z >= 70 and z < 90
			t.topo[i] = 35 if seco else 0
			for y in 36:
				t.blocos[i + y * t.area()] = Mundo.Bloco.PEDRA if y < 28 or seco else Mundo.Bloco.AGUA if y <= Mundo.NIVEL_AGUA else Mundo.Bloco.AR
	return t

func _placas(v: VisaoMundo) -> Dictionary:
	var monte := v._liso._placas.multimesh.buffer
	var onde := {}
	for k in monte.size() / 12:
		var c := Vector2i(roundi(monte[k * 12 + 3]), roundi(monte[k * 12 + 11])) / Mundo.CHUNK
		if not v.mundo.tem_blocos(c) or v._liso._esperando.get(c, -1) == k:  # a que já foi coberta saiu da lista de espera
			onde[c] = onde.get(c, 0) + 1
	return onde

# Os pedaços de mar da terra nova em que falta, ou sobra, mar; e os de terra que ganharam placa.
func _errados(v: VisaoMundo) -> Array:
	var placas := _placas(v)
	var erros := []
	for x in range(FORA.x / 16, FORA.x / 16 + 10):
		for z in range(FORA.y / 16, FORA.y / 16 + 10):
			var c := Vector2i(x, z)
			var agua: bool = v._agua.has(Vector3i(x, 0, z)) and v._agua[Vector3i(x, 0, z)].mesh != null
			var quer := 1 if v.mundo.so_mar(c) else 0
			if placas.get(c, 0) + int(agua and quer == 1) != quer:
				erros.append([c, placas.get(c, 0), agua])
	return erros

func test_nunca_falta_mar_nem_tem_dois() -> bool:
	var v := VisaoMundo.new()
	v.montar(SEMENTE, false)
	v._paralelo = true
	v.ver_ate(80.0)
	var era := Jogo.jogador
	var quem := Jogador.new()  # o chão e o mar se montam em volta de quem joga nesta máquina
	quem.montar(v.mundo)
	Jogo.jogador = quem
	quem.corpo.position = Vector3(262, 33, 176)  # no mar, do lado dela
	Jogo.pessoas.append(quem)
	v._process(0.0)
	var certo := [_placas(v).has(Vector2i(18, 11))]
	v.somar(_terra())
	var pior := 0
	var passos := 0
	var pela_metade := false
	while passos < 4000:
		v._process(0.0)
		pior = maxi(pior, _errados(v).size())
		pela_metade = pela_metade or v._chao.has(Vector3i(17, 0, 11)) and not v.montado()
		passos += 1
		if v.montado():
			break
		OS.delay_usec(200)
	certo.append_array([pior == 0, pela_metade, v.montado(), v.mundo.so_mar(Vector2i(17, 6)), not v.mundo.so_mar(Vector2i(21, 10))])
	quem.corpo.position = Vector3(700, 33, 176)  # foi embora: o que ficou pra trás sai da memória, e voltar acha mar
	for k in 60:
		v._process(0.0)
	quem.corpo.position = Vector3(262, 33, 176)
	v._process(0.0)
	certo.append(_errados(v).is_empty())
	Jogo.pessoas.erase(quem)
	Jogo.jogador = era
	quem.free()
	v._exit_tree()  # fora da cena ninguém espera as contas que ficaram no meio
	v.free()
	if certo.has(false):
		print(certo, " pior: ", pior, " passos: ", passos)
	return not certo.has(false)
