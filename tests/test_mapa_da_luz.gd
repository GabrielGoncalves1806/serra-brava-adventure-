extends RefCounted
# O mapa da luz dá a volta a cada 512 colunas (tarefa O18): dois pedaços longe um do outro moram no mesmo lugar dele. Quem pula longe (desmaia e acorda em casa) monta o chão novo antes de soltar o velho, e o velho não pode apagar o novo.

const A := Vector2i(2, 3)
const B := Vector2i(2 + MapaDaLuz.EM_PEDACOS, 3)  # o mesmo lugar no mapa

# Um trecho com tudo que o mapa guarda: altura, bloco na altura da água, cor da grama e correnteza.
func _trecho(c: Vector2i, alto: int, bioma: int, corre: Vector2i) -> Trecho:
	var t := Trecho.de_mar(c)
	t.topo.fill(alto)
	t.bioma.fill(bioma)
	for x in Mundo.CHUNK:
		for z in 4:
			t.rio[t.origem + Vector2i(x, z + 4 + 4 * absi(corre.x))] = corre
			t.blocos[t.indice(Vector3i(t.origem.x + x, Mundo.NIVEL_AGUA, t.origem.y + z))] = Mundo.Bloco.PEDRA if corre.x == 0 else Mundo.Bloco.TERRA
	return t

func _mundo() -> Mundo:
	var m := Mundo.new()
	var biomas := PackedByteArray()
	biomas.resize(Mundo.TAM.x * Mundo.TAM.z)
	m.iniciar(m.blocos.duplicate(), {}, biomas)
	m.por_terra(_trecho(A + Vector2i(64, 0), 40, Terreno.Bioma.MATA, Vector2i.RIGHT))
	m.por_terra(_trecho(B, 36, Terreno.Bioma.OUTONO, Vector2i.DOWN))
	return m

func _luz(m: Mundo) -> MapaDaLuz:
	var agua := ShaderMaterial.new()
	agua.shader = load("res://scripts/mundo/agua.gdshader")
	var luz := MapaDaLuz.new()
	luz.montar(m, agua)
	return luz

# O que os cinco mapas dizem naquele lugar.
func _lido(luz: MapaDaLuz) -> Array:
	var onde := Rect2i(MapaDaLuz._canto(A), Vector2i.ONE * Mundo.CHUNK)
	return [luz.alturas, luz._perto, luz._agua, luz._corre].map(func(i: Image) -> PackedByteArray: return i.get_region(onde).get_data()) \
		+ [luz._tintas.get_region(Rect2i(onde.position / MapaDaLuz.POR_TINTA, onde.size / MapaDaLuz.POR_TINTA)).get_data()]

func _sozinho(m: Mundo, c: Vector2i) -> Array:
	var luz := _luz(m)
	luz.por(c)
	return _lido(luz)

func test_quem_sai_nao_apaga_quem_chegou() -> bool:
	var m := _mundo()
	var longe := A + Vector2i(64, 0)
	var de_a := _sozinho(m, longe)
	var de_b := _sozinho(m, B)
	var mar := _lido(_luz(m))
	var certo := []
	for k in 5:
		certo.append(de_a[k] != de_b[k] and de_b[k] != mar[k])  # senão o teste não provaria nada
	var luz := _luz(m)
	luz.por(longe)
	luz.por(B)
	certo.append(_lido(luz) == de_b)      # nem sobra correnteza do outro
	luz.tirar(longe)
	certo.append(_lido(luz) == de_b)
	luz.tirar(B)
	certo.append(_lido(luz) == mar)
	luz.por(longe)
	luz.por(B)
	luz.tirar(B)                          # foi e voltou antes de soltar: o de lá volta a valer
	certo.append(_lido(luz) == de_a)
	luz.por(B)
	luz.por(longe)
	luz.por(longe)                        # refeito
	certo.append(_lido(luz) == de_a)
	m.free()
	if certo.has(false):
		print(certo)
	return not certo.has(false)

# Cavaram no pedaço que já não manda no lugar: o de quem manda fica como está.
func test_mexer_no_velho_nao_suja_o_novo() -> bool:
	var m := _mundo()
	var longe := A + Vector2i(64, 0)
	var luz := _luz(m)
	luz.por(longe)
	luz.por(B)
	var antes := _lido(luz)
	var p := Vector3i(longe.x * Mundo.CHUNK + 5, Mundo.NIVEL_AGUA, longe.y * Mundo.CHUNK + 5)
	m.definir_bloco(p, Mundo.Bloco.TIJOLO)
	luz.mexeu(p)
	var certo := _lido(luz) == antes
	m.free()
	return certo
