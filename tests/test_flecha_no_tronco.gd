extends RefCounted
# A flecha crava no que se vê (tarefa O20), e não na caixa: na madeira da árvore, na pedra, no móvel. Onde não tem nada desenhado, passa.

const DT := 1.0 / 60.0
const Y := 51
const ONDE := Vector3i(128, Y, 128)
const FUNDO := 122          # a parede atrás
const MADEIRA := ["tronco", "raiz", "galho", "marca", "caule", "torrao", "coco"]
const ARVORES := {"arvore": ["arvore", "arvore_2"], "arvore_mata": ["arvore_mata", "arvore_mata_2"], "pinheiro_neve": ["pinheiro_neve", "pinheiro_neve_2"], "arvore_brejo": ["arvore_brejo", "arvore_brejo_2"],
	"palmeira": ["palmeira"], "arvore_outono": ["arvore_outono", "arvore_outono_2"], "bordo": ["bordo", "bordo_2"], "meia_arvore": ["arvore", "arvore_2"], "meia_brejo": ["arvore_brejo", "arvore_brejo_2"], "muda_arvore": ["muda_arvore"]}

var p: Principal
var j: Jogador

func _abrir() -> void:
	p = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	j = p.jogador
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)
	for x in range(118, 139):
		for z in range(FUNDO, 140):
			Jogo.mundo.definir_bloco(Vector3i(x, Y - 1, z), Mundo.Bloco.TERRA)
			for y in range(Y, Y + 13):
				Jogo.mundo.definir_bloco(Vector3i(x, y, z), Mundo.Bloco.PEDRA if z == FUNDO else Mundo.Bloco.AR)
	j.set_physics_process(false)
	j._pular_pra(Vector3(128.5, Y, 138.5))
	Jogo.flechas.set_physics_process(false)
	Jogo.flechas.quebra = 0.0

func _planta(tipo: String, onde := ONDE) -> ObjetoMundo:
	var o: ObjetoMundo = Estrutura.new() if Estrutura.ESTRUTURAS.has(tipo) else ObjetoMundo.new()
	o.configurar(tipo, onde)
	o.fincar(Jogo.mundo)
	Jogo.mundo.add_child(o)
	return o

# Os triângulos de uma malha, no mundo, três pontos cada.
func _soltos(malha: Mesh, onde: Transform3D) -> PackedVector3Array:
	return onde * malha.get_faces()

# A madeira dela, tirada do GLB: peça por peça, sem passar pelo jogo.
func _madeira(o: ObjetoMundo) -> PackedVector3Array:
	var saida := PackedVector3Array()
	var m: MeshInstance3D = o.get_child(0)
	for nome: String in ARVORES[o.tipo]:
		if m.mesh != Modelos.malha(nome):
			continue
		var cena: Node = load("res://assets/modelos/%s.glb" % nome).instantiate()
		for peca: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
			if MADEIRA.any(func(c: String) -> bool: return String(peca.name).begins_with(c)):
				saida.append_array(_soltos(peca.mesh, o.transform * m.transform * Modelos._na_cena(peca)))
		cena.free()
	return saida

func _toca(tris: PackedVector3Array, a: Vector3, b: Vector3) -> bool:
	for i in range(0, tris.size(), 3):
		if Geometry3D.segment_intersects_triangle(a, b, tris[i], tris[i + 1], tris[i + 2]) != null:
			return true
	return false

# Também de raspão, num tampo quase deitado.
func _encosta(tris: PackedVector3Array, ponta: Vector3) -> bool:
	return [Vector3.BACK, Vector3.UP, Vector3.RIGHT].any(func(e: Vector3) -> bool: return _toca(tris, ponta + e * 0.04, ponta - e * 0.04))

# Atira reto pro fundo. Devolve [por onde a ponta passou, a flecha que ficou ou null].
func _atirar(de: Vector3) -> Array:
	for d in Jogo.drops.lista():
		d.free()
	var f := Jogo.flechas.atirar(j, &"flecha", de, Vector3.FORWARD, 1.0)
	var caminho: Array[Vector3] = [de]
	while not Jogo.flechas.voando().is_empty() and caminho.size() < 200:
		Jogo.flechas.passo(DT)
		caminho.append(f.position)
	var la := Jogo.drops.lista()
	return [caminho, la[0] if not la.is_empty() else null]

# Por dentro da folha, no meio da árvore, sem sumir inteira nela.
func _na_copa(o: ObjetoMundo, caminho: Array) -> bool:
	var m: MeshInstance3D = o.get_child(0)
	var fim: Vector3 = caminho[-1]
	var tudo := _soltos(m.mesh, o.transform * m.transform)
	return _toca(tudo, caminho[0], fim) and not _toca(tudo, caminho[0], fim + Vector3(0, 0, Flecha.TAMANHO * 0.6)) and fim.z > o.position.z - 0.1

func test_mirando_no_meio_da_copa_ela_nao_atravessa_a_arvore() -> bool:
	_abrir()
	var certo := true
	for tipo: String in ["arvore", "pinheiro_neve", "arvore_mata", "arvore_outono", "bordo"]:
		var o := _planta(tipo)
		var fim: Vector3 = _atirar(o.position + Vector3(0, 1.7, 4.0))[0][-1]
		if absf(fim.z - o.position.z) > 1.2:
			print(tipo, ": passou direto pelo meio, até ", fim.z - o.position.z)
			certo = false
		o.arrancar()
		o.free()
	p.free()
	return certo

func test_crava_na_madeira_e_passa_do_lado() -> bool:
	_abrir()
	var certo := true
	for tipo: String in ARVORES:
		var cravou := 0
		var passou := 0
		for k in 3:
			var o := _planta(tipo, ONDE + Vector3i(k * 3 - 3, 0, 0))
			var madeira := _madeira(o)
			for lado: float in [-1.0, -0.7, -0.42, -0.2, 0.0, 0.2, 0.42, 0.7, 1.0]:
				for alto: float in [0.2, 0.8, 1.6, 2.3, 3.0, 3.6]:
					if madeira.is_empty():
						continue
					var foi := _atirar(o.position + Vector3(lado, alto, 4.0))
					var caminho: Array = foi[0]
					var na_parede: bool = absf(caminho[-1].z - FUNDO - 1) < 0.1 or caminho[-1].y < Y + 0.05
					var antes := false
					for i in caminho.size() - 1:
						var ate: Vector3 = caminho[i + 1]
						if i == caminho.size() - 2 and not na_parede:
							ate -= (ate - caminho[i]).normalized() * 0.03
						antes = antes or _toca(madeira, caminho[i], ate)
					var no_miolo := lado == 0.0 and alto > 0.7 and not na_parede and _na_copa(o, caminho)
					var nela := na_parede or no_miolo or _encosta(madeira, caminho[-1])
					cravou += int(not na_parede)
					passou += int(na_parede)
					if antes or not nela:
						if certo:
							print(tipo, " a ", lado, " do meio e ", alto, " de alto: ", "atravessou madeira" if antes else "parou no ar, em %s" % (caminho[-1] - o.position))
						certo = false
			o.arrancar()
			o.free()
		if passou == 0 or cravou == 0:
			print(tipo, ": cravou ", cravou, ", passou ", passou)
			certo = false
	p.free()
	return certo

# Todos os triângulos à vista debaixo do nó.
func _a_vista(no: Node, onde: Transform3D) -> PackedVector3Array:
	var saida := PackedVector3Array()
	for filho in no.get_children():
		if filho is Node3D and filho.visible:
			if filho is MeshInstance3D and filho.mesh != null:
				saida.append_array(_soltos(filho.mesh, onde * filho.transform))
			saida.append_array(_a_vista(filho, onde * filho.transform))
	return saida

func test_na_pedra_e_no_que_se_constroi_tambem() -> bool:
	_abrir()
	var certo := true
	for tipo: String in ["pedra", "veio_ferro_rico", "arbusto", "cacto", "coluna", "tronco", "cerca", "bau", "oficina", "fornalha", "cama", "gerador", "serraria", "quebrador", "colocador", "roda_agua", "moinho"]:
		var o := _planta(tipo)
		var tudo := _a_vista(o, o.transform)
		var cravou := 0
		var ar := 0
		var c := o.caixa()
		for lado in 9:
			for alto in 6:
				var foi := _atirar(Vector3(c.position.x + c.size.x * (lado + 0.5) / 9.0, Y + 0.12 + c.size.y * (alto + 0.3) / 6.0, o.position.z + 5.5))
				var fim: Vector3 = foi[0][-1]
				if absf(fim.z - FUNDO - 1) < 0.1 or fim.y < Y + 0.05:
					continue
				cravou += 1
				ar += int(not _encosta(tudo, fim))
		if cravou == 0 or ar > 0:
			print(tipo, ": cravou ", cravou, ", das quais no ar ", ar)
			certo = false
		o.arrancar()
		o.free()
	p.free()
	return certo

# Na pá e na roda, que giram, ela não fica presa no ar: bate e cai.
func test_no_que_gira_ela_bate_e_cai() -> bool:
	_abrir()
	var o := _planta("roda_agua")
	var fixa := _soltos((o as Estrutura)._malha.mesh, o.transform * (o as Estrutura)._malha.transform)
	var cairam := 0
	var certo := true
	for lado: float in [-1.0, -0.6, -0.2, 0.2, 0.6, 1.0]:
		for alto: float in [0.5, 1.0, 1.7, 2.2]:
			var foi := _atirar(o.position + Vector3(lado, alto, 4.0))
			var fim: Vector3 = foi[0][-1]
			if absf(fim.z - FUNDO - 1) < 0.1 or fim.y < Y + 0.05:
				continue
			var na_fixa := _encosta(fixa, fim)
			cairam += int(not na_fixa)
			certo = certo and foi[1] != null and (foi[1] as Drop).fincado == na_fixa
	if not certo or cairam == 0:
		print("na roda caíram ", cairam)
	p.free()
	return certo and cairam > 0

# O fio da rainha prende no mesmo lugar em que a flecha crava.
func test_o_fio_passa_do_lado_do_tronco() -> bool:
	_abrir()
	var o := _planta("arvore")
	var certo := []
	for lado: float in [0.0, 0.45]:
		j._pular_pra(o.position + Vector3(lado, 0, 4.0))
		j.raio = {"origem": j.corpo.position + Vector3(0, 0.5, 0), "dir": Vector3.FORWARD}
		j.estamina = 100.0
		j.puxao._atirar()
		var longe := o.position.z - j.puxao.ponto.z
		certo.append(absf(longe) < 0.35 if lado == 0.0 else longe > 4.0)
	if certo.has(false):
		print("o fio: ", certo)
	p.free()
	return not certo.has(false)
