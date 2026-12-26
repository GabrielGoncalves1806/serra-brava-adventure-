extends RefCounted
# A luz do dia não entra na rocha (tarefa K2).

# Um chão alto (topo em y=40) com uma sala fechada embaixo e uma vala a céu aberto do lado.
func _mundo() -> Mundo:
	var m := Mundo.new()
	for x in range(100, 140):
		for z in range(100, 140):
			for y in range(20, 41):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.PEDRA
	for x in range(110, 121):
		for z in range(110, 121):
			for y in range(25, 29):
				m.blocos[Mundo.indice(Vector3i(x, y, z))] = Mundo.Bloco.AR
	return m

func test_fundo_conta_a_rocha_de_cima() -> bool:
	var m := _mundo()
	var certo := m.fundo(Vector3(105.5, 41, 105.5)) == 0.0 and m.fundo(Vector3(115.5, 25, 115.5)) > 14.0
	# abriu um poço em cima: ali embaixo volta a ver o céu, e um pouco em volta
	for y in range(29, 41):
		m.definir_bloco(Vector3i(115, y, 115), Mundo.Bloco.AR)
	certo = certo and m.fundo(Vector3(115.5, 25, 115.5)) == 0.0 and m.fundo(Vector3(116.4, 25, 115.5)) == 0.0 and m.fundo(Vector3(119.5, 25, 115.5)) > 14.0
	m.free()
	return certo

func _altura(v: VisaoMundo, x: int, z: int) -> int:
	return int(roundf(v.luz.alturas.get_pixel(x, z).r * 255.0))

func test_mapa_da_luz_acompanha_quem_cava_e_quem_tapa() -> bool:
	var v := VisaoMundo.new()
	v.montar(12345, false)
	var t := Terreno.da(12345)
	var certo := true
	for p: Vector2i in [Vector2i(128, 128), Vector2i(140, 110), Vector2i(115, 140)]:
		var topo := t.topo[p.x + p.y * Mundo.TAM.x]
		certo = certo and _altura(v, p.x, p.y) == (topo if topo > 0 else Mundo.NIVEL_AGUA - 1)
	var topo := t.topo[128 + 128 * Mundo.TAM.x]
	v.mundo.definir_bloco(Vector3i(128, topo, 128), Mundo.Bloco.AR)
	v._process(0.0)
	certo = certo and _altura(v, 128, 128) == topo - 1
	v.mundo.definir_bloco(Vector3i(128, topo + 5, 128), Mundo.Bloco.TERRA)
	v._process(0.0)
	certo = certo and _altura(v, 128, 128) == topo + 5
	# e depois de carregar um save com as mesmas mudanças
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(v.mundo.salvar()))
	v.free()
	var outra := VisaoMundo.new()
	outra.montar(12345, false)
	outra.mundo.carregar(salvo)
	outra._process(0.0)
	if _altura(outra, 128, 128) != topo + 5:
		print("depois de carregar: ", _altura(outra, 128, 128), ", esperado ", topo + 5)
		certo = false
	outra.free()
	return certo

func test_o_ar_fica_preto_la_embaixo() -> bool:
	Jogo.mundo = _mundo()
	Jogo.pessoas.clear()
	var j := Jogador.new()
	j.montar(Jogo.mundo)
	Jogo.jogador = j
	j.corpo.position = Vector3(105.5, 41, 105.5)
	var c := Clima.new()
	c.passar(0.0)
	var dia := c.neblina(Color("#9fc9d8"), 1.0)
	j.corpo.position = Vector3(115.5, 25, 115.5)
	for i in 80:
		c.passar(0.1)
	var embaixo := c.neblina(Color("#9fc9d8"), 1.0)
	var certo := dia.get_luminance() > 0.5 and embaixo.get_luminance() < 0.03 and c.nevoa_ate < 60.0
	c.free()
	Jogo.jogador = null
	j.free()
	Jogo.mundo.free()
	return certo
