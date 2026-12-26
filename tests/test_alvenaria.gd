extends RefCounted
# A planta virando pedra no mundo (tarefa W11): dá pra andar por ela toda, e não tem buraco na casca.

const PLANAS := 16       # ilhas chatas, só de pedra: rápidas
const CHAO := 40
const PE := 14

var _m: Mundo
var _s: Masmorras

func _chato() -> Mundo:
	var b := PackedByteArray()
	b.resize(Mundo.AREA * CHAO)
	b.fill(Mundo.Bloco.PEDRA)
	b.resize(Mundo.CASA)
	var topo := PackedByteArray()
	topo.resize(Mundo.AREA)
	topo.fill(CHAO - 1)
	var m := Mundo.new()
	m.iniciar(b, {}, PackedByteArray(), topo)
	return m

func _por_no_chato(semente: int, giro := 0) -> Masmorra:
	_m = _chato()
	_s = Masmorras.new()
	_s.montar(_m)
	return _s.por(Planta.gerar("prova", semente), {"canto": Vector3i(120, PE, 120), "giro": giro, "desce": CHAO - PE - 1})

func _fim() -> void:
	_s.free()
	_m.free()

# Todas as células de ar ligadas a esta, sem sair da caixa.
func _ar(de: Vector3i, caixa: AABB) -> Dictionary:
	var visto := {de: true}
	var fila: Array[Vector3i] = [de]
	while not fila.is_empty():
		var c: Vector3i = fila.pop_back()
		for d: Vector3i in [Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			if not visto.has(c + d) and not _m.solido(c + d) and caixa.has_point(Vector3(c + d)):
				visto[c + d] = true
				fila.append(c + d)
	return visto

func test_da_rua_se_chega_em_toda_sala() -> bool:
	for k in PLANAS:
		var d := _por_no_chato(k * 13 + 2, k % 4)
		d.estado.vitorias = 1  # com as portas abertas
		for x in range(-7, 8):  # um cercado em volta da saída, pra conta não se espalhar pelo campo
			for z in range(-7, 8):
				if maxi(absi(x), absi(z)) == 7:
					for y in 3:
						_m.definir_bloco(d.porta_de_fora() + Vector3i(x, y, z), Mundo.Bloco.PEDRA)
		var chao := Trilha.chao(_m, d.porta_de_fora(), 900, 9000)
		var certo := _m.solido(d.porta_de_fora() + Vector3i.DOWN)
		for sala in d.planta.salas.size():
			var pisa := chao.keys().filter(func(c: Vector3i) -> bool: return d.sala_em(Vector3(c) + Vector3.ONE * 0.5) == sala)
			var lado: int = d.planta.salas[sala].lado * Alvenaria.PASSO - 3
			certo = certo and pisa.size() > lado * lado * 0.6
		for p in d.pecas:  # dá pra encostar em tudo que tem lá dentro
			certo = certo and Trilha.LADOS.any(func(l: Vector3i) -> bool: return chao.has(p["onde"] + l)) and not _m.solido(p["onde"])
		_fim()
		if not certo:
			push_error("semente %d, giro %d" % [k * 13 + 2, k % 4])
			return false
	return true

# O ar de dentro só encontra o de fora no alto da escada, e tudo que encosta nele é da dungeon, com casca de sobra.
func test_a_casca_nao_tem_buraco() -> bool:
	for k in PLANAS:
		var d := _por_no_chato(k * 13 + 2, k % 4)
		var meio := Vector3i(d.miolo(Planta.CENTRO).get_center())
		var certo := true
		for c: Vector3i in _ar(meio, d.caixa.grow(3)):
			if c.y >= CHAO:
				continue
			for x: Vector3i in [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.DOWN]:
				for longe in range(0, Alvenaria.CASCA + 1):
					certo = certo and (d.dela(c + x * longe) or c.y + x.y * longe >= CHAO or c.y > CHAO - Alvenaria.ESCADA - 3)
		_fim()
		if not certo:
			push_error("semente %d, giro %d" % [k * 13 + 2, k % 4])
			return false
	return true

# Toda parede, chão e teto que se vê é de ruína, também onde ela passa embaixo de rio ou de mar.
func test_por_dentro_e_tudo_ruina() -> bool:
	_m = _chato()
	for x in range(100, 150):
		for z in Mundo.TAM.z:
			_m.topo[x + z * Mundo.TAM.x] = 0  # como o gerador anota a água
	_s = Masmorras.new()
	_s.montar(_m)
	var d := _s.por(Planta.gerar("prova", 5), {"canto": Vector3i(120, PE, 120), "giro": 1, "desce": CHAO - PE - 1})
	var fora := 0
	var vistas := 0
	for k in d.planta.salas.size():
		var m := d.miolo(k)
		for x in range(int(m.position.x) - 1, int(m.end.x) + 1):
			for y in range(PE - 1, int(m.end.y) + 1):
				for z in range(int(m.position.z) - 1, int(m.end.z) + 1):
					var na_beira := int(x < m.position.x or x >= m.end.x) + int(y < PE or y >= m.end.y) + int(z < m.position.z or z >= m.end.z) == 1
					if na_beira and _m.solido(Vector3i(x, y, z)):
						vistas += 1
						fora += 1 if _m.bloco(Vector3i(x, y, z)) != Mundo.Bloco.RUINA else 0
	_fim()
	if fora > 0 or vistas < 3000:
		push_error("%d de %d não são de ruína" % [fora, vistas])
	return fora == 0 and vistas >= 3000

func test_nao_vai_pras_diferencas_e_volta_do_save() -> bool:
	var d := _por_no_chato(5, 3)
	var certo := [_m.diferencas.is_empty(), _m.salvar()["diferencas"].is_empty()]
	var antes := _m.blocos.duplicate()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify({"masmorras": _s.salvar(), "mundo": _m.salvar()}))
	var pecas := str(d.pecas)
	# os últimos degraus são a céu aberto: a luz do dia desce até eles, também depois de abrir a partida
	var degrau := d.no_mundo(Alvenaria.pe_da_escada(d.planta) + Vector3i(0, d.desce - 1, d.desce - 2))
	var luz := _m.topo_da_luz(degrau.x, degrau.z)
	certo.append(luz == degrau.y - 1)
	_fim()
	_m = _chato()
	_s = Masmorras.new()
	_s.montar(_m)
	certo.append(_m.blocos != antes)
	_s.preparar(salvo)
	_m.carregar(salvo["mundo"])
	certo.append(_m.topo_da_luz(degrau.x, degrau.z) == luz)
	certo.append(_m.blocos == antes and _s.lista.size() == 1 and str(_s.lista[0].pecas) == pecas)
	_s.preparar(salvo)  # carregar de novo com o jogo aberto não põe outra
	certo.append(_s.lista.size() == 1)
	_fim()
	if certo.has(false):
		push_error(str(certo))
	return not certo.has(false)
