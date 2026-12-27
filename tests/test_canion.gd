extends RefCounted
# A ilha do cânion (Y1, Y2): os blocos dela, a forma, o caminho a pé e de barco, e a partida de quem já jogava antes dela existir.

const SEMENTES := [777, 12345, 31, 92848, 4, 58]
const DE_ANTES := 3180402676  # as outras três ilhas, nas sementes 1 a 59, de antes desta existir

func _certo(lista: Array) -> bool:
	if lista.has(false):
		print("   ", lista)
	return not lista.has(false)

static func _info(semente: int) -> Dictionary:
	return Ilhas.lista(semente).filter(func(i: Dictionary) -> bool: return i["id"] == "canion")[0]

func _ilha(semente: int) -> Ilha:
	return Ilha.new(_info(semente), semente).levantar()

static func _em(ilha: Ilha, p: Vector3i) -> int:
	return ilha.trecho.blocos[p.x + p.z * ilha.lado + p.y * ilha.lado * ilha.lado]

# O primeiro ar em cima do chão, em (u, v). O arco e o chapéu das pedras contam como chão de cima.
static func _pe(ilha: Ilha, u: float, v: float) -> Vector3i:
	var c := ilha.pra_local(u, v)
	var y := Mundo.TAM.y - 1
	while y > 0 and _em(ilha, Vector3i(c.x, y, c.y)) == Mundo.Bloco.AR:
		y -= 1
	return Vector3i(c.x, y + 1, c.y)

# O mesmo, sem contar o que alguém ergueu em cima: o círculo de pedra fica numa das mesas.
static func _terra(ilha: Ilha, u: float, v: float) -> int:
	var c := ilha.pra_local(u, v)
	return ilha.trecho.topo[c.x + c.y * ilha.lado] + 1

func test_as_de_antes_ficam_onde_estavam() -> bool:
	var tudo := ""
	for s in range(1, 60):
		tudo += str(Ilhas.lista(s).filter(func(i: Dictionary) -> bool: return not i["id"] in Ilhas.NOVAS))
	return hash(tudo) == DE_ANTES

func test_areia_e_terra_vermelha_se_pegam_e_se_poem() -> bool:
	var certo := []
	for par: Array in [[Mundo.Bloco.AREIA, 21, &"areia"], [Mundo.Bloco.TERRA_VERMELHA, 22, &"terra_vermelha"]]:
		certo.append_array([par[0] == par[1], Acoes.quebra(par[0]) == ["terra", par[2], 1], Acoes.SOLTOS[par[2]] == par[0], not Formas.de_obra(par[0]), Dados.nome(par[2]) != "", Dados.icone(par[2]) != null])
		certo.append_array([Lascas.DE_BLOCO.has(par[0]), FolhasDoMapa.CHAO.has(par[0]), Modelos.item(par[2]).get_faces().size() > 0, Toque.se_coloca(par[2])])
	certo.append(Canion.FAIXAS.size() == Mundo.TAM.y - Canion.FAIXA_DE)
	return _certo(certo)

# Três mesas de topo reto em alturas diferentes, com parede em pé, e uma delas furada de lado a lado.
func test_tres_mesas_e_um_arco() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var altas: Array = [_terra(ilha, Canion.ALTA.x, Canion.ALTA.y), _terra(ilha, Canion.OUTRA.x, Canion.OUTRA.y), _pe(ilha, Canion.ARCO.x, Canion.ARCO.y).y].map(func(y: int) -> int: return y - Mundo.NIVEL_AGUA - 1)
		certo.append(altas == [int(Canion.ALTA_H), int(Canion.PONTE_H), int(Canion.ARCO_H)])
		for c: Vector2 in [Canion.ALTA, Canion.OUTRA]:  # reto: 9 pontos em volta do meio, todos iguais
			for g in 8:
				var d := Vector2.from_angle(g * PI / 4.0) * 9.0
				certo.append(_terra(ilha, c.x + d.x, c.y + d.y) == _terra(ilha, c.x, c.y))
		for alto: int in [5, 9, 12]:  # pelo furo, quem vem de casa vê o outro lado
			var livre := true
			for u in range(-60, 100):
				var c := ilha.pra_local(u, Canion.ARCO.y)
				livre = livre and _em(ilha, Vector3i(c.x, Mundo.NIVEL_AGUA + alto, c.y)) == Mundo.Bloco.AR
			certo.append(livre)
		var cor := {}
		for y in range(Mundo.NIVEL_AGUA + 2, 50):  # a parede é vermelha até o pé: nada de pedra cinza
			var c := ilha.pra_local(Canion.OUTRA.x, Canion.OUTRA.y)
			cor[_em(ilha, Vector3i(c.x, y, c.y))] = true
		certo.append(cor.keys() == [Mundo.Bloco.TERRA_VERMELHA])
	return _certo(certo)

# A pé, um degrau de cada vez, da praia até tudo que interessa. E a praia é rampa, não barranco.
func test_da_praia_se_sobe_a_pe() -> bool:
	var certo := []
	for semente: int in SEMENTES:
		var ilha := _ilha(semente)
		var visto := {}
		var fila: Array[Vector3i] = [_pe(ilha, Canion.AGUA_ATE - 4.0, Canion.eixo(Canion.AGUA_ATE - 4.0))]
		visto[fila[0]] = true
		while not fila.is_empty():
			var c: Vector3i = fila.pop_back()
			for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
				for sobe: int in [1, 0, -1]:
					var n := c + d + Vector3i(0, sobe, 0)
					if visto.has(n) or n.x < 1 or n.z < 1 or n.x > ilha.lado - 2 or n.z > ilha.lado - 2 or n.y > 61:
						continue
					if _em(ilha, n) == Mundo.Bloco.AR and _em(ilha, n + Vector3i.UP) == Mundo.Bloco.AR and _em(ilha, n + Vector3i.DOWN) not in [Mundo.Bloco.AR, Mundo.Bloco.AGUA]:
						visto[n] = true
						fila.append(n)
		var onde := {"topo": _pe(ilha, Canion.ALTA.x + 4, Canion.ALTA.y + 4), "varanda": _pe(ilha, 34, 30), "chapada": _pe(ilha, -40, 25), "fundos": _pe(ilha, -88, Canion.eixo(-88)), "campina": _pe(ilha, 66, 40), "do outro lado": _pe(ilha, 60, -45)}
		for nome: String in onde:
			certo.append(visto.has(onde[nome]))
			if not visto.has(onde[nome]):
				print("   semente ", semente, ": não se chega a pé: ", nome, " ", onde[nome])
		var barranco := 0
		var areia := 0
		for z in range(1, ilha.lado - 1):
			for x in range(1, ilha.lado - 1):
				var i := x + z * ilha.lado
				var y: int = ilha.trecho.topo[i]
				if y == 0 or _em(ilha, Vector3i(x, y, z)) != Mundo.Bloco.AREIA:
					continue
				areia += 1
				for viz: int in [i - 1, i + 1, i - ilha.lado, i + ilha.lado]:
					var outro: int = ilha.trecho.topo[viz]
					if outro > 0 and y - outro > 1:
						barranco += 1
						break
		certo.append(areia > 5000 and barranco < areia / 200)
		if barranco >= areia / 200:
			print("   semente ", semente, ": ", barranco, " colunas de areia em barranco, de ", areia)
	return _certo(certo)

# O mar entra no cânion, e o barco vai junto, até a praia de dentro.
func test_o_barco_entra_no_canion() -> bool:
	var certo := []
	for semente: int in SEMENTES.slice(0, 3):
		var ilha := _ilha(semente)
		var m := Mundo.new()
		m.por_terra(ilha.trecho)
		var meta := ilha.pra_local(Canion.AGUA_ATE + 9.0, Canion.eixo(Canion.AGUA_ATE + 9.0)) + ilha.origem
		var visto := {ilha.pra_local(122.0, 0.0) + ilha.origem: true}
		var fila: Array = visto.keys()
		while not fila.is_empty() and not visto.has(meta):
			var c: Vector2i = fila.pop_front()
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not visto.has(c + d) and Vector2(c + d - ilha.origem - Vector2i.ONE * (ilha.lado / 2)).length() < 123.0 and Barco.cabe(m, Vector2(c + d) + Vector2.ONE * 0.5):
					visto[c + d] = true
					fila.append(c + d)
		certo.append(visto.has(meta))
		if not visto.has(meta):
			print("   semente ", semente, ": o barco não chega na praia de dentro")
		m.free()
	return _certo(certo)

# Partida de antes dela: entra se o lugar está livre, fica pra sempre depois que entrou, e não entra em cima do que é de alguém.
func test_partida_de_antes_dela() -> bool:
	var info := _info(777)
	var c: Vector2i = info["centro"]
	var mar := Vector2(info["origem"]) + Vector2(4, 4)
	var grande: Vector2i = Ilhas.lista(777).filter(func(i: Dictionary) -> bool: return i["id"] == "grande")[0]["centro"]
	var bloco := Mundo.indice(Vector3i(int(mar.x), 33, int(mar.y)))
	var certo := []
	for caso: Array in [
			[{}, true], [{"jogador": {"pos": [128, 40, 128]}}, true],
			[{"mundo": {"diferencas": [bloco, 11]}}, false],
			[{"mundo": {"diferencas": [bloco, 11]}, "arquipelago": {"novas": ["canion"]}}, true],
			[{"drops": {"itens": [["pedra", 1, c.x, 33.0, c.y]]}}, false],
			[{"mundo": {"diferencas": [Mundo.indice(Vector3i(grande.x, 40, grande.y)), 11]}}, true],
			[{"barcos": {"lista": [[mar.x, mar.y, 0.0]]}}, true],  # de passagem, onde continua sendo mar
			[{"barcos": {"lista": [[c.x + 0.5, c.y + 0.5, 0.0]]}}, false],
			[{"jogador": {"pos": [c.x, 33.0, c.y]}}, false]]:
		var nao := Arquipelago.sem_lugar(777, caso[0])
		certo.append(nao.is_empty() == caso[1])
		if nao.is_empty() != caso[1]:
			print("   ", caso)
	return _certo(certo)

func _abrir() -> Principal:
	Jogo.semente = 777
	Jogo.tempo = 0.0
	Salvar.caminho = "user://canion_%d.json" % OS.get_process_id()
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	for no: Node in [p, p.jogador, Jogo.fauna, Jogo.mapa]:
		no.set_process(false)
		no.set_physics_process(false)
	return p

# A plataforma de quem construiu no meio do mar continua no mar, com tudo; e o dia em que ela sai de lá, a ilha chega.
func test_a_ilha_espera_o_lugar_ficar_livre() -> bool:
	var info := _info(777).duplicate()
	var c: Vector2i = info["centro"]
	var bloco := Vector3i(c.x, 33, c.y)
	Ilhas.tirar(["canion"] as Array[String])  # como era o mundo antes dela
	Jogo.semente = 777
	var p := _abrir()
	Ilhas.tirar(["canion"] as Array[String])
	Jogo.mundo.definir_bloco(bloco, Mundo.Bloco.TABUA)
	var certo := [Salvar.salvar() == OK]
	p.free()
	p = _abrir()
	certo.append_array([not Ilhas.lista(777).any(func(i: Dictionary) -> bool: return i["id"] == "canion"), Ilhas.lista(777).size() == 4])
	certo.append_array([Jogo.mundo.bloco(bloco) == Mundo.Bloco.TABUA, Jogo.mundo.bloco(bloco + Vector3i.DOWN) == Mundo.Bloco.AGUA, Ilhas.em(Vector3(bloco)).is_empty()])
	Jogo.mundo.definir_bloco(bloco, Mundo.Bloco.AR)
	Salvar.salvar()
	p.free()
	p = _abrir()
	certo.append(Ilhas.lista(777).size() == 5)
	Jogo.arquipelago.garantir("canion")
	var la := Vector3i(c.x, Jogo.mundo.altura(c.x, c.y), c.y)
	Jogo.mundo.definir_bloco(la, Mundo.Bloco.TABUA)
	Salvar.salvar()
	p.free()
	p = _abrir()
	var ilha := Ilha.new(info, 777)
	var no_braco := ilha.pra_local(40.0, Canion.eixo(40.0)) + ilha.origem  # é mar, mas o ar é o do cânion
	certo.append_array([Jogo.mundo.bioma(Vector3(no_braco.x, 50, no_braco.y)) == Terreno.Bioma.MAR, Ilhas.ar(Vector3(no_braco.x, 50, no_braco.y)) == Terreno.Bioma.CANION, Ilhas.ar(Vector3(128, 33, 270)) == Terreno.Bioma.MAR])
	certo.append_array([Ilhas.lista(777).size() == 5, Jogo.mundo.bloco(la) == Mundo.Bloco.TABUA, Jogo.mundo.bioma(Vector3(la)) == Terreno.Bioma.CANION])
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0
	Ilhas.tirar([] as Array[String])
	for fim: String in [".json", ".tmp"]:
		if FileAccess.file_exists(Salvar.caminho.get_basename() + fim):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho.get_basename() + fim))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	return _certo(certo)
