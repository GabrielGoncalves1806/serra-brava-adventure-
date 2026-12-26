extends RefCounted
# Carvão de pedra na caverna (tarefa L35): perto da boca, com qualquer picareta, sem mexer no que já nascia.

const SEMENTES := [1, 777, 12345, 99147, 99999]
const TAM := Mundo.TAM.x
const AREA := TAM * TAM
# o que nascia antes dele, na ilha 777 e na 12345: [filões de metal, o resto da ilha]
const DE_ANTES := {777: ["5c34282634092c54770e5858bef7c3c5", "6b67e946f1227e0e5b443f22008d1405"], 12345: ["034ca77f44c5817bfb6c9a3f94580736", "a29ac60bae9f0f6208d8d555d399ec6a"]}

func _na_rocha(semente: int) -> Array:
	var blocos := Gerador.gerar(semente)
	var achados := []
	var i := blocos.find(Mundo.Bloco.CARVAO)
	while i >= 0:
		achados.append(i)
		i = blocos.find(Mundo.Bloco.CARVAO, i + 1)
	return achados

func _no_chao(semente: int) -> Array:
	return Gerador.objetos(semente, PackedByteArray()).filter(func(o: Dictionary) -> bool: return o["tipo"] == "veio_carvao")

func test_nao_tira_nada_do_lugar() -> bool:
	var certo := true
	for semente: int in DE_ANTES:
		var filoes := Filoes.achar(Terreno.da(semente))
		var texto := ""
		var ids := filoes.keys()
		ids.sort()
		for i: int in ids:
			if filoes[i] != Mundo.Bloco.CARVAO:
				texto += "%d:%d " % [i, filoes[i]]
		var resto := ""
		for o: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			if o["tipo"] != "veio_carvao":
				resto += "%s%s " % [o["tipo"], o["pos"]]
		if [texto.md5_text(), resto.md5_text()] != DE_ANTES[semente]:
			print("Semente ", semente, ": mudou ", [texto.md5_text(), resto.md5_text()])
			certo = false
	return certo

func test_so_dentro_da_rocha_e_da_caverna() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var t := Terreno.da(semente)
		var errados := 0
		for i: int in _na_rocha(semente):
			var topo := t.topo[i % AREA]
			errados += 1 if t.cavernas.vazios.has(i) or t.cavernas.vazios.has(i + AREA) or t.ruinas.blocos.has(i) or t.ruinas.reservadas.has(i) or topo > 0 and i / AREA > topo - 3 else 0
		for o: Dictionary in _no_chao(semente):
			errados += 0 if t.cavernas.vazios.has(Mundo.indice(o["pos"])) else 1
		if errados > 0:
			print("Semente ", semente, ": ", errados, " fora do lugar")
			certo = false
	return certo

# Dá pra fundir a fábrica grande inteira só com ele, e sobra; e a maior parte está no andar de cima.
func test_tem_bastante_e_perto_da_boca() -> bool:
	var certo := true
	for semente: int in SEMENTES:
		var rocha := _na_rocha(semente)
		var chao := _no_chao(semente)
		var quanto := rocha.size() * int(Acoes.BLOCOS[Mundo.Bloco.CARVAO][2]) + chao.size() * int(ObjetoMundo.TIPOS["veio_carvao"]["solta"]["carvao_pedra"])
		var em_cima := rocha.filter(func(i: int) -> bool: return i / AREA >= 19).size()
		var passos := _passos_ate(semente, rocha, chao)
		if quanto < 180 or quanto > 480 or em_cima < rocha.size() * 0.35 or passos < 0 or passos > 45:
			print("Semente ", semente, ": ", quanto, " carvões, ", em_cima, " de ", rocha.size(), " blocos em cima, a ", passos, " passos da boca")
			certo = false
	return certo

# Da boca mais perto do começo até encostar no primeiro.
func _passos_ate(semente: int, rocha: Array, chao: Array) -> int:
	var t := Terreno.da(semente)
	var tem := {}
	for i: int in rocha:
		tem[i] = true
	for o: Dictionary in chao:
		tem[Mundo.indice(o["pos"])] = true
	var longe := func(b: Dictionary) -> float: return Vector2(b["pos"].x - Mundo.MEIO, b["pos"].z - Mundo.MEIO).length()
	var boca: Dictionary = t.cavernas.bocas.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if longe.call(a) < longe.call(b) else b)
	var onde := {}
	for p in t.cavernas.pisos:
		onde[Mundo.indice(p)] = true
	for i: int in t.cavernas.rampas:
		onde[i + (t.topo[i] + 1) * AREA] = true
	var passos := {Mundo.indice(boca["pos"]): 0}
	var fila := [Mundo.indice(boca["pos"])]
	var k := 0
	while k < fila.size():
		var a: int = fila[k]
		k += 1
		for d: int in [1, -1, TAM, -TAM]:
			for alto in 3:
				if tem.has(a + d + alto * AREA):
					return passos[a]
			for sobe: int in [0, AREA, -AREA]:
				if onde.has(a + d + sobe) and not passos.has(a + d + sobe):
					passos[a + d + sobe] = passos[a] + 1
					fila.append(a + d + sobe)
	return -1

func _golpes(p: Principal, onde: Vector3i, arma: StringName) -> int:
	p.jogador.inventario.slots[0] = {"id": arma, "n": 1}
	p.jogador.selecionar(0)
	for n in range(1, 40):
		var acoes := p.jogador.acoes
		if acoes.golpear({"bloco": onde, "normal": Vector3i.UP, "objeto": null}, p.jogador) != "":
			return 0
		if Jogo.mundo.bloco(onde) == Mundo.Bloco.AR:
			return n
	return -1

func test_quebra_com_qualquer_picareta() -> bool:
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	await Engine.get_main_loop().process_frame
	var onde := Vector3i(64, 44, 64)
	p.jogador._pular_pra(Vector3(65.5, 45, 64.5))
	var levou := []
	for arma: StringName in [&"machado4", &"picareta1", &"picareta2", &"picareta4"]:
		for y in range(43, 50):
			for x in range(62, 68):
				Jogo.mundo.definir_bloco(Vector3i(x, y, 64), Mundo.Bloco.PEDRA if y < 45 else Mundo.Bloco.AR)
		Jogo.mundo.definir_bloco(onde, Mundo.Bloco.CARVAO)
		levou.append(_golpes(p, onde, arma))
	var caiu := 0
	for d in Jogo.drops.lista():
		caiu += d.n if d.id == &"carvao_pedra" else 0
	var certo: bool = levou[0] == 0 and levou[1] > 3 and levou[1] <= 8 and levou[2] < levou[1] and levou[3] < levou[2] and caiu == 9
	if not certo:
		print(levou, " caiu ", caiu)
	p.free()
	return certo and ObjetoMundo.TIPOS["veio_carvao"]["dureza"] == "carvao" and Regua.minimo("carvao") == 1

# O número do bloco vai na transparência da cor. Antes cabiam 16; agora 64, e quem está a céu aberto continua marcado à parte.
func test_cabem_mais_blocos_no_desenho() -> bool:
	var m := Mundo.new()
	m.definir_bloco(Vector3i(1, 1, 1), Mundo.Bloco.CARVAO)
	m.definir_bloco(Vector3i(1, 2, 1), Mundo.Bloco.TIJOLO)
	var arr := MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)
	m.free()
	var codigos := {}  # do carvão: a face é pedra, e o número dele vem nos cristais (L94)
	for cor: Color in arr[Mesh.ARRAY_COLOR]:
		codigos[cor.a8] = true
	var certo: bool = codigos == {int(Mundo.Bloco.PEDRA): true, int(Mundo.Bloco.CARVAO): true, Mundo.Bloco.TIJOLO + MalhaChunk.ABERTO: true, Vigamento.PELE: true} and MalhaChunk.ABERTO == 64 and Mundo.Bloco.size() <= 64
	for nome: String in ["chao", "chao_leve"]:
		var fonte: String = (load("res://scripts/mundo/%s.gdshader" % nome) as Shader).code
		certo = certo and fonte.contains("const int ABERTO = 64;") and not fonte.contains("& 15") and not fonte.contains(">= 16")
	if not certo:
		print(codigos)
	return certo

func test_tocha_de_carvao_rende_o_dobro() -> bool:
	var certo := true
	for id: StringName in [&"carvao", &"carvao_pedra"]:
		var inv := Inventario.new()
		inv.adicionar(id, 1)
		inv.adicionar(&"graveto", 1)
		var r: Array = Dados.receitas().filter(func(x: Dictionary) -> bool: return x["saida"] == "tocha" and x["custo"].has(String(id)))
		certo = certo and r.size() == 1 and Craft.fabricar(r[0], inv) and inv.contar(&"tocha") == 4
	return certo
