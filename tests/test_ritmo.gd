extends RefCounted
# A ordem sorteada, o golpe que segura e o combo dos chefes (tarefa L147).

const Dungeon := preload("res://tests/dungeon_de_teste.gd")
const DT := 1.0 / 60.0
const CHEFES := ["rei_da_mina", "dragao", "aranha_rainha"]

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _golpe() -> Dictionary:
	return {"avisa": 1.0, "bate": 0.2, "descansa": 1.0, "folga": 0.4}

func test_as_mesmas_porcoes_sem_tres_iguais_e_cada_luta_diferente() -> bool:
	var certo := []
	var vistas := {}
	for semente in 12:
		for bicho: String in CHEFES + ["ogro"]:
			var linha := Animal.linha(bicho)
			for ordem: Array in [linha["sequencia"], linha["furia"].get("sequencia", linha["sequencia"])]:
				var r := Ritmo.new(linha["ritmo"], semente)
				var saiu := []
				for k in ordem.size() * 12:
					var qual := r.proximo(ordem)
					certo.append(r.proximo(ordem) == qual)  # olhar não gasta
					r.dar(_golpe(), qual, false)
					saiu.append(qual)
				for k in range(2, saiu.size()):
					certo.append(not (saiu[k] == saiu[k - 1] and saiu[k] == saiu[k - 2]))
				for unica: String in linha["ritmo"].get("sozinho", []):
					for k in range(1, saiu.size()):
						certo.append(not (saiu[k] == unica and saiu[k - 1] == unica))
				for qual: String in ordem:
					certo.append(absf(float(saiu.count(qual)) / saiu.size() - float(ordem.count(qual)) / ordem.size()) < 0.08)
				vistas["%s %s" % [bicho, saiu.slice(0, 8)]] = true
	certo.append(vistas.size() > 50)
	return _deu(certo.filter(func(c: bool) -> bool: return not c), "vistas %d" % vistas.size()) and vistas.size() > 50

func test_so_os_tres_seguram_e_so_de_vez_em_quando() -> bool:
	var certo := []
	for bicho: String in CHEFES:
		var linha := Animal.linha(bicho)
		var r := Ritmo.new(linha["ritmo"], 3)
		for qual: String in linha["golpes"]:
			var segurou := 0
			for k in 300:
				var g := _golpe()
				r.dar(g, qual, false)
				if g.has("segura"):
					segurou += 1
					certo.append(g["segura"] >= 0.4 and g["segura"] <= 0.75)
			certo.append(segurou > 60 and segurou < 150 if qual in linha["ritmo"]["segura"] else segurou == 0)
	certo.append(not Animal.linha("ogro")["ritmo"].has("segura") and not Animal.linha("ogro")["ritmo"].has("combo"))
	return _deu([not certo.has(false)])

# Emenda dois ou três, e o descanso de verdade é só no último. Antes da metade da vida, nenhum.
func test_o_combo_so_na_furia_e_descansa_no_fim() -> bool:
	var certo := []
	for bicho: String in CHEFES:
		var linha := Animal.linha(bicho)
		var qual: String = linha["ritmo"]["segura"][0]
		var r := Ritmo.new(linha["ritmo"], 5)
		var seguidos := 0
		var tamanhos := {}
		for k in 200:
			var g := _golpe()
			r.dar(g, qual, true)
			seguidos += 1
			if not g.has("emenda"):
				tamanhos[seguidos] = true
				seguidos = 0
				certo.append(g["descansa"] > 1.0)
			else:
				certo.append(g["descansa"] < 0.5 and g["avisa"] == 1.0)  # o aviso não encolhe
		certo.append(tamanhos.keys().all(func(n: int) -> bool: return n in [2, 3]) and tamanhos.size() == 2)
		var calmo := _golpe()
		r.parar()
		r.dar(calmo, qual, false)
		certo.append(not calmo.has("emenda") and calmo["descansa"] == 1.0)
	return _deu([not certo.has(false)])

# No jogo: o aviso dura o de sempre mais o que segurou, parado no meio, e o "!" ainda clareia antes de bater.
func test_segurar_estica_o_aviso_e_a_mira_so_trava_no_fim() -> bool:
	var t := Dungeon.new()
	var d := t.montar(5, 0, {}, "mina")
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	var m := d.miolo(Planta.CHEFE)
	t.j._pular_pra(Vector3(m.get_center().x, m.position.y, m.get_center().z) + Vector3(0, 0, 9))
	t.olhar()
	t.olhar()
	var rei: ReiDaMina = d.vivas.salas[Planta.CHEFE].bichos[0]
	var certo := []
	for segura: float in [0.0, 0.6]:
		var g: Dictionary = rei.dados()["golpes"]["disparada"].duplicate()
		if segura > 0.0:
			g["segura"] = segura
		rei.ataque.comecar(g)
		var avisou := 0.0
		var segurou := 0.0
		var travado := 0.0
		while rei.ataque.fase == Ataque.Fase.AVISA and avisou < 5.0:
			rei.ataque.passo(DT)
			avisou += DT
			if rei.ataque.segurando():
				segurou += DT
				certo.append(not rei.ataque.preso())
			elif segurou > 0.0:
				travado += DT
		certo.append_array([absf(avisou - g["avisa"] - segura) < 0.05, absf(segurou - segura) < 0.05, segura == 0.0 or travado > 0.35])
		rei.ataque.largar()
	t.limpar()
	return _deu(certo)

func test_todo_golpe_que_segura_ainda_avisa_no_fim() -> bool:
	var certo := []
	for bicho: String in CHEFES:
		var linha := Animal.linha(bicho)
		for qual: String in linha["ritmo"]["segura"]:
			var g: Dictionary = linha["golpes"][qual].duplicate()
			for f: float in [1.0, linha["furia"]["avisa"]]:
				g["avisa"] = linha["golpes"][qual]["avisa"] * f
				var p := Ataque.segura_em(g)
				certo.append((1.0 - p) * g["avisa"] >= g["trava"] + 0.1 and p > 0.35)
	return _deu(certo)

# Emendando, a lanterna fica fechada; batendo na pedra, ele perde o combo e abre.
func test_a_lanterna_do_rei_so_abre_no_fim_do_combo() -> bool:
	var t := Dungeon.new()
	var d := t.montar(5, 0, {}, "mina")
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	var m := d.miolo(Planta.CHEFE)
	t.j._pular_pra(Vector3(m.get_center().x, m.position.y, m.get_center().z) + Vector3(0, 0, 9))
	t.olhar()
	t.olhar()
	var rei: ReiDaMina = d.vivas.salas[Planta.CHEFE].bichos[0]
	var certo := []
	for caso: Array in [[true, false, false], [false, false, true], [true, true, true]]:  # emenda, bateu, abre
		rei.ataque.largar()
		rei.ponto.aberto = false
		rei.ponto._era = Ataque.Fase.NADA
		rei.bateu = caso[1]
		rei.golpe_atual = "disparada"
		var g: Dictionary = rei.dados()["golpes"]["disparada"].duplicate()
		if caso[0]:
			g["emenda"] = true
		rei.ataque.golpe = g
		rei._acabou()
		rei.ataque.derrubar(g)
		rei.ponto.passo(DT)
		certo.append(rei.ponto.aberto == caso[2])
	t.limpar()
	return _deu(certo)

# Segurando, o corpo encolhe e a mancha e o "!" ficam amarelos; fora disso, tudo como sempre.
func test_segurar_se_ve_no_corpo_e_no_chao() -> bool:
	var t := Dungeon.new()
	var d := t.montar(5, 0, {}, "mina")
	for k in d.planta.portas.size():
		d.estado.abertas[k] = true
	var m := d.miolo(Planta.CHEFE)
	t.j._pular_pra(Vector3(m.get_center().x, m.position.y, m.get_center().z) + Vector3(0, 0, 9))
	t.olhar()
	t.olhar()
	var rei: ReiDaMina = d.vivas.salas[Planta.CHEFE].bichos[0]
	var g: Dictionary = rei.dados()["golpes"]["picaretada"].duplicate()
	g["segura"] = 0.6
	rei.golpe_atual = "picaretada"
	rei.ataque.comecar(g)
	rei._chao.comecar(rei)
	var baixo := 1.0
	var certo := []
	while rei.ataque.fase == Ataque.Fase.AVISA:
		rei.ataque.passo(DT)
		rei._segurar(DT)
		rei._chao.passar(rei.ataque)
		baixo = minf(baixo, rei._modelo.scale.y)
		certo.append((rei._chao._tinta.get_shader_parameter("segura") > 0.0) == rei.ataque.segurando())
	for k in 20:
		rei._segurar(DT)
	certo.append_array([baixo < 0.82, rei._modelo.scale.is_equal_approx(Vector3.ONE), MarcaDeGolpe.tintas().size() == 3])
	t.limpar()
	return _deu([not certo.has(false)], "encolheu a %.2f" % baixo)
