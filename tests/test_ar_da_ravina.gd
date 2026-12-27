extends RefCounted
# O ar dentro da ravina (tarefa T8): a neblina da mata, vista lá de baixo, virava um bloco de vidro leitoso na parede de longe.

const X := 160
const Z := 128

func _claro(c: Clima) -> float:
	return c.neblina(Color("#9fc9d8"), 1.0).get_luminance()

func _passar(c: Clima, y: float, x := X) -> void:
	Jogo.jogador.corpo.position = Vector3(x + 0.5, y, Z + 0.5)
	for i in 80:
		c.passar(0.1)

func test_la_embaixo_o_ar_e_limpo_e_escuro() -> bool:
	var m := Mundo.new()
	var blocos := PackedByteArray()
	blocos.resize(Mundo.AREA * 34)
	blocos.fill(Mundo.Bloco.PEDRA)
	blocos.resize(Mundo.CASA)
	var biomas := PackedByteArray()
	biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	biomas.fill(Terreno.Bioma.MATA)
	var topo := PackedByteArray()
	topo.resize(Mundo.TAM.x * Mundo.TAM.z)
	topo.fill(33)
	m.iniciar(blocos, {}, biomas, topo)
	var cava := {}
	var abertas := {}
	for x in range(X - 3, X + 4):
		for z in range(Z - 3, Z + 4):
			abertas[Vector2i(x, z)] = 7
			for y in range(8, 34):
				cava[Vector3i(x, y, z)] = Mundo.Bloco.AR
	m.assentar(cava)
	m.abrir_rasgo(abertas)
	Jogo.mundo = m
	Jogo.pessoas.clear()
	Jogo.jogador = Jogador.new()
	Jogo.jogador.montar(m)
	Jogo.jogador.corpo.position = Vector3(X - 30.5, 34, Z + 0.5)
	var c := Clima.new()
	c.passar(0.0)
	var em_cima := _claro(c)
	var certo := [absf(c.nevoa_de - 10.0) < 0.1]
	Jogo.jogador.corpo.position = Vector3(X + 0.5, 8, Z + 0.5)
	c.passar(0.1)
	certo.append(_claro(c) > em_cima * 0.8)   # muda devagar, não pisca
	_passar(c, 8.0)
	certo.append_array([c.nevoa_de > 22.0, _claro(c) < em_cima * 0.75, c.embaixo < 0.1])
	certo.append(absf(c.neblina(Color("#9fc9d8"), 1.0, true).get_luminance() - em_cima) < 0.02)   # o céu que se vê lá de baixo é o de sempre
	_passar(c, 30.0)   # quatro metros abaixo da beirada já conta
	certo.append(_claro(c) < em_cima * 0.9)
	_passar(c, 34.0, X - 6)   # na beirada: a cor é a da mata, mas a neblina já recuou, senão a parede de lá some
	certo.append_array([c.nevoa_de > 22.0, absf(_claro(c) - em_cima) < 0.02])
	_passar(c, 34.0, X - 14)   # e a uns passos dela é a mata de sempre
	certo.append_array([absf(c.nevoa_de - 10.0) < 0.5, absf(_claro(c) - em_cima) < 0.02])
	_passar(c, 8.0, X - 30)   # dentro da rocha, longe do rasgo: é caverna
	certo.append_array([c.embaixo > 0.9, _claro(c) < 0.05])
	if certo.has(false):
		push_error("%s de %.1f ate %.1f claro %.3f em cima %.3f" % [certo, c.nevoa_de, c.nevoa_ate, _claro(c), em_cima])
	c.free()
	Jogo.jogador.free()
	Jogo.jogador = null
	Jogo.mundo = null
	m.free()
	return not certo.has(false)
