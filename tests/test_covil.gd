extends RefCounted
# Onde o ogro mora e quando volta (tarefa L41). Ilha de verdade, com a partida inteira montada.

const DT := 0.1
const ILHAS := [12345, 777, 4242]

var p: Principal
var c: Covil

func _montar(semente: int) -> void:
	Jogo.semente = semente
	Jogo.tempo = 5.0
	p = Principal.new()
	Engine.get_main_loop().root.add_child(p)
	c = Jogo.covil
	c.set_physics_process(false)
	p.objetos.terminar()
	Jogo.fauna.set_physics_process(false)
	for a: Animal in Jogo.fauna.bichos.duplicate():
		Jogo.fauna.sumir(a)

func _limpar() -> void:
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _passar(segundos: float) -> void:
	for i in int(segundos / DT):
		c._physics_process(DT)

func _longe_dele(m: float) -> void:
	var pra := (Vector3(Mundo.MEIO, 0, Mundo.MEIO) - c.lugar)
	pra.y = 0.0
	var onde := c.lugar + pra.normalized() * m
	Jogo.jogador._pular_pra(Vector3(onde.x, Jogo.mundo.altura(int(onde.x), int(onde.z)), onde.z))

func test_mora_no_alto_da_serra_longe_de_tudo() -> bool:
	var certo := true
	for semente: int in ILHAS:
		_montar(semente)
		_passar(1.0)
		var onde := c.lugar
		var do_centro := Fauna._distancia(onde, Vector3(Mundo.MEIO, 0, Mundo.MEIO))
		var perto := INF
		for b: Dictionary in Terreno.da(semente).cavernas.bocas + Terreno.da(semente).ruinas.lista:
			perto = minf(perto, Fauna._distancia(onde, Vector3(b["pos"])))
		if onde == Vector3.INF or Jogo.mundo.bioma(onde) != Terreno.Bioma.SERRA or do_centro < 55.0 or do_centro > 100.0 or perto < 14.0 or onde.y < Mundo.NIVEL_AGUA + 8:
			print("ilha ", semente, ": ", onde, " a ", do_centro, " m do centro e ", perto, " m de caverna ou ruína")
			certo = false
		if semente == ILHAS[0]:  # a mesma ilha dá sempre o mesmo lugar
			_limpar()
			_montar(semente)
			_passar(1.0)
			certo = certo and c.lugar == onde
		_limpar()
	return certo

func test_aparece_so_quando_alguem_chega_perto_e_fora_da_vista() -> bool:
	_montar(12345)
	_passar(1.0)
	_longe_dele(92.0)
	_passar(2.0)
	var no_comeco := c.ogro == null
	_longe_dele(68.0)
	_passar(2.0)
	var apareceu := c.ogro != null and Fauna._distancia(c.ogro.corpo.position, c.lugar) < 3.0 and c.ogro.casa.distance_to(c.lugar) < 3.0
	var solto := apareceu and not c.ogro.corpo._colide_em(c.ogro.corpo.position + Vector3(0, 0.01, 0))
	_longe_dele(92.0)
	_passar(2.0)
	var sumiu := c.ogro == null and Jogo.fauna.bichos.is_empty()
	Jogo.jogador._pular_pra(c.lugar)  # em cima do lugar: não nasce na cara de ninguém
	_passar(3.0)
	var nao_na_cara := c.ogro == null
	var certo := no_comeco and apareceu and solto and sumiu and nao_na_cara
	if not certo:
		print("começo ", no_comeco, ", apareceu ", apareceu, ", solto ", solto, ", sumiu ", sumiu, ", não na cara ", nao_na_cara)
	_limpar()
	return certo

func test_derrotado_demora_dias_e_o_save_lembra() -> bool:
	_montar(12345)
	_passar(1.0)
	_longe_dele(70.0)
	_passar(2.0)
	if c.ogro == null:
		print("não nasceu")
		_limpar()
		return false
	c.ogro.apanhar(9999.0, Vector3.ZERO)
	_passar(1.0)
	var apagou := not c._fogo._aceso and c._acampamento.visible and not c.aquece(c.lugar)
	var dia: float = Dados.const_("dia_segundos")
	_longe_dele(68.0)
	Jogo.tempo += dia * (Covil.DIAS - 0.5)
	_passar(3.0)
	var ainda_nao := c.ogro == null
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	c.carregar({})  # partida de antes dele existir: já está lá
	_passar(3.0)
	var na_antiga := c.ogro != null
	c.carregar(guardado)
	_passar(3.0)
	var lembra := c.ogro == null
	Jogo.tempo += dia
	_passar(3.0)
	var voltou: bool = c.ogro != null and c.ogro.vida == c.ogro.vida_cheia()
	var certo := Covil.DIAS >= 3 and apagou and c._fogo._aceso and ainda_nao and na_antiga and lembra and voltou
	if not certo:
		print("ainda não ", ainda_nao, ", na antiga ", na_antiga, ", lembra ", lembra, ", voltou ", voltou)
	_limpar()
	return certo

func test_nao_nasce_em_cima_de_casa() -> bool:
	_montar(12345)
	_passar(1.0)
	var antes := c.lugar
	var pe := Vector3i(antes.floor())
	for d: Vector3i in [Vector3i(1, 0, 1), Vector3i(-2, 0, 0)]:
		var chao := Vector3i(pe.x + d.x, Jogo.mundo.altura(pe.x + d.x, pe.z + d.z), pe.z + d.z)
		Jogo.construcao.colocar(&"fogueira", chao, 0)
	c.carregar(c.salvar())
	_passar(1.0)
	var mudou := c.lugar != antes and c.lugar != Vector3.INF
	var perto := INF
	for e: Estrutura in Jogo.construcao.todas():
		if e.tipo == "fogueira":
			perto = minf(perto, Fauna._distancia(e.position, c.lugar))
	var certo := mudou and perto >= Covil.LONGE_DE_OBRA_MIN
	if not certo:
		print("de ", antes, " foi pra ", c.lugar, ", a ", perto, " m da obra")
	_limpar()
	return certo

func test_lobo_fica_longe_e_o_fogo_dele_esquenta() -> bool:
	_montar(12345)
	_passar(1.0)
	Jogo.tempo = 190.0  # noite: lobo anda em todo lugar
	var certo := not Jogo.fauna.terra_de_lobo(c.lugar) and Jogo.fauna.terra_de_lobo(Vector3(Mundo.MEIO, 34, Mundo.MEIO)) and c.aquece(c.lugar) and not c.aquece(c.lugar + Vector3(12, 0, 0))
	_limpar()
	return certo

func test_couro_vira_pele() -> bool:
	var inv := Inventario.new()
	inv.adicionar(&"couro_ogro", 1)
	var r: Dictionary = Dados.receitas().filter(func(x: Dictionary) -> bool: return x["custo"].has("couro_ogro"))[0]
	return Craft.fabricar(r, inv, []) and inv.contar(&"pele") == 3
